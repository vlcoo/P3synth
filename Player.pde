import javax.sound.midi.*;
import javax.sound.midi.Sequence;
import java.util.LinkedHashMap;
import java.util.HashSet;
import javax.sound.sampled.SourceDataLine;
import java.lang.reflect.Method;
import java.util.HashMap;
import java.util.Map;
import java.nio.charset.*;
import java.nio.ByteBuffer;

final Charset WINDOWS_1252 = Charset.forName("windows-1252");


class Player {
    final int LENGTH_THRESHOLD = 90000000;
    final int TEMPO_LIMIT = 1000;
    final String DEFAULT_EMPTY_MSGS = "• no messages •";
    final String DEFAULT_EMPTY_MANUFACTURER = "• no manufacturer •";
    
    Sequencer seq;
    Sequence mid;
    Soundbank sf;
    Synthesizer syn;
    Receiver rec;
    boolean system_synth = false;
    PlayerDisplay disp;
    int midi_resolution;
    int meta_channel_prefix = 0;
    int meta_curr_track = 0;
    int num_tracks = 0;
    ChannelOsc[] channels;
    long prev_position;
    String curr_filepath = "";
    String sf_filename = "Default";
    int curr_rpn = 0;
    int curr_bank = 0;
    int mid_rootnote = 0;      // C
    int mid_scale = 0;         // major
    int playing_state = -1;    // -1 no loaded, 0 paused, 1 playing
    float vu_anim_val = 0.0;
    boolean vu_anim_returning = false;
    float osc_synth_volume_mult = 1.0;
    boolean locked_vis_redraw = false;
    boolean is_loading = false;
    
    // values to be read by the display...
    String history_text_messages = "";              // keeping track of every text (meta) msg gotten
    String last_text_message = DEFAULT_EMPTY_MSGS;
    boolean last_text_message_was_lyrics = false;
    float last_freqDetune = 0.0;
    float last_noteDetune = 0.0;
    String custom_info_msg = "";
    HashMap<String, String> metadata_map;
    HashMap<String, String> sf_metadata_map;
    long epoch_at_begin = 0;
    HashSet<Long> marker_timestamps; 
    float tempo = 0;
    String time_signature = "-";
    String key_signature = "-";
    String manufacturer = DEFAULT_EMPTY_MANUFACTURER;
    
    
    Player() {
        channels = new ChannelOsc[16];
        metadata_map = new LinkedHashMap();
        sf_metadata_map = new LinkedHashMap();
        marker_timestamps = new HashSet();
        
        create_visualizer(true);
        create_display(0, 318);
        
        open_devices();
        boolean loop = prefs.getBoolean("remember looping", false);
        disp.b_loop.set_pressed(loop);
        seq.setLoopCount(loop ? -1 : 0);
        set_seq_synth(prefs.getBoolean("remember synth", true));
        if (system_synth && !p_default_soundfont.isEmpty()) load_soundfont(new File(p_default_soundfont), false);
    }
    
    
    void create_display(int x, int y) {
        PlayerDisplay d;
        d = new PlayerDisplay(x, y, this);
        this.disp = d;
    }
    
    
    void create_visualizer() {
        create_visualizer(false);
    }
    
    void create_visualizer(boolean also_osc_objects) {
        locked_vis_redraw = true;
        for (int i = 0; i < 16; i++) {
            if (also_osc_objects) {
                channels[i] = new ChannelOsc(-1);
                if (i == 9) channels[i] = new ChannelOsc(4);
            }
            
            channels[i].create_display(i, channel_disp_type);
            if (also_osc_objects) channels[i].disp.redraw();    // draw meters at value 0
            else if (playing_state == -1) {
                vu_anim_val = 0.0;
                vu_anim_returning = false;
            }
        }
        locked_vis_redraw = false;
    }
    
    
    String bytes_to_text(byte[] arr) {
        String text;
        try {
            text = StandardCharsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(arr)).toString();
        } catch (CharacterCodingException e) {
            text = new String(arr, WINDOWS_1252);
        }
        return text.trim().replace("\n", "");
    }
    
    
    protected void set_params_from_sysex(byte[] arr) {
        int man_id = arr[0];
        if (man_id < 0 || man_id == 127 || man_id == 126) return;
        if (manufacturer.equals(DEFAULT_EMPTY_MANUFACTURER)) manufacturer = "";
        
        switch(man_id) {
            case 67:        // Yamaha, XG
            if (!manufacturer.contains("XG")) manufacturer += "XG ";
            break;
            
            case 65:        // Roland, GS
            if (!manufacturer.contains("GS")) manufacturer += "GS ";
            break;
            
            default:        // check if GM or GM2
            if (arr[2] == 9 && !manufacturer.contains("GM")) manufacturer += arr[3] == 1 ? "GM " : arr[3] == 3 ? "GM2 " : "";
            // TODO placeholder, will add more later:
            else manufacturer = "ID " + arr[0] + " " + arr[1] + " " + + arr[2] + " " + + arr[3] + " ";
            break;
        }
    }
    
    
    protected void set_rpn_param_val(int chan, float value) {
        switch (curr_rpn) {
            case 0:
            channels[chan].curr_bend_range = value;
            break;
            
            default:
            break;
        }
    }
    
    
    protected void add_rpn_param_val(int chan, float value, boolean negative) {
        int mult = (negative ? -1 : 1);
        
        switch (curr_rpn) {
            case 0:
            channels[chan].curr_bend_range += value * mult;
            break;
            
            default:
            break;
        }
    }
    
    
    String play_file(String filename) {
        return play_file(filename, false);
    }
    
    
    String play_file(String filepath, boolean keep_paused) {
        is_loading = true;
        set_playing_state(-1);
        File file = new File(filepath);
        if (system_synth && p_autoload_sf) try_match_soundfont(filepath);
        
        try {
            mid = MidiSystem.getSequence(file);
            num_tracks = mid.getTracks().length;
            mid.createTrack();
            seq.setSequence(mid);
            //if (seq.getTempoInBPM() >= TEMPO_LIMIT) throw new InvalidMidiDataException();
            
            midi_resolution = mid.getResolution();
            curr_filepath = filepath;
            set_ticks(0);
            epoch_at_begin = java.time.Instant.now().getEpochSecond();
            cut_reverb();
            send_volume_msg();
            set_playing_state(keep_paused ? 0 : 1);
        }
        catch(InvalidMidiDataException imde) {
            is_loading = false;
            return "Invalid MIDI data!";
        }
        catch(FileNotFoundException ioe) {
            is_loading = false;
            return "File disappeared...";
        }
        catch(IOException ioe) {
            is_loading = false;
            return exception_to_human(ioe);
        }
        
        marker_timestamps.add(0l);
        for (Track track : mid.getTracks()) {
            for (int i = 0; i < track.size(); i++) {
                MidiEvent e = track.get(i);
                MidiMessage msg = e.getMessage();
                if (msg instanceof MetaMessage) {
                    MetaMessage meta = (MetaMessage)msg;
                    
                    int type = meta.getType();
                    if ((type == 6 || type == 7)) {
                        marker_timestamps.add(e.getTick());
                    }
                }
            }
        }
        marker_timestamps.add(seq.getTickLength());
        
        is_loading = false;
        return "";
    }
    
    
    boolean is_song_long() {
        return seq.getMicrosecondLength() > LENGTH_THRESHOLD;
    }
    
    
    void cut_reverb() {
        if (mid == null) return;
        try {
            for (int i = 0; i < num_tracks; i++) {
                ShortMessage msg = new ShortMessage(176, i, 91, 0);
                mid.getTracks()[i].add(new MidiEvent(msg, 0));
                rec.send(msg, -1);
            }
        }
        catch (InvalidMidiDataException imde) {}
    }
    
    
    void send_volume_msg() {
        send_volume_msg(win_labs == null ? 1.0 : win_labs.k_volume.value, true);
    }
    
    
    void send_volume_msg(float vol, boolean permanent) {
        try {
            SysexMessage msg = new SysexMessage(new byte[] {
                (byte)0xf0, 0x7f, 0x7f, 0x04, 0x01, 0x00, (byte)map(vol, 0.0, 1.0, 0x00, 0x4a), (byte)0xf7
            }, 8);
            if (permanent && mid != null) mid.getTracks()[num_tracks].add(new MidiEvent(msg, 0));
            rec.send(msg, -1);
        }
        catch (InvalidMidiDataException imde) {}
    }
    
    
    void reload_curr_file(boolean from_looppoint) {
        if (from_looppoint)
            set_ticks(seq.getLoopStartPoint());
        else {
            set_ticks(0);
            epoch_at_begin = java.time.Instant.now().getEpochSecond();
            clear_meta_msgs();
        }
    }
    
    
    void reload_prev_file() {
        if (curr_filepath == "") return;
        String response = play_file(curr_filepath);
        if (response != "") popup = response;
    }
    
    
    void try_match_soundfont(String mid_filename) {
        mid_filename = mid_filename.replaceFirst("[.][^.]+$", "");
        File f = new File(mid_filename + ".dls");
        if (!f.exists() || f.isDirectory()) {
            f = new File(mid_filename + ".sf2");
        }
        if (f.exists() && !f.isDirectory()) {
            load_soundfont(f);
        }
        else return;
    }
    
    
    String load_soundfont(File file) {
        return load_soundfont(file, true);
    }
    
    
    String load_soundfont(File file, boolean switch_mode) {
        is_loading = true;
        int playing_state_before = playing_state;
        if (playing_state == 1) set_playing_state(0);
        try {
            popup = "Applying soundfont...";
            if (sf != null) syn.unloadAllInstruments(sf);
            sf_filename = check_and_shrink_string(file.getName().replaceFirst("[.][^.]+$", ""), 16);
            sf = MidiSystem.getSoundbank(file);
            if (switch_mode && !system_synth) set_seq_synth(true);
            syn.loadAllInstruments(sf);
            if (playing_state_before == 1) set_playing_state(1);
            popup = "";
            
            sf_metadata_map.put("Soundfont", sf.getName());
            sf_metadata_map.put("Vendor", sf.getVendor());
            sf_metadata_map.put("Description", sf.getDescription());
        }
        catch (InvalidMidiDataException imd) {
            is_loading = false;
            return "Invalid SF data!";
        }
        catch (IOException ioe) {
            is_loading = false;
            return exception_to_human(ioe);
        }
        is_loading = false;
        return "";
    }
    
    
    void open_devices() {
        int playing_state_before = -1;
        int prev_ticks = 0;
        long[] prev_looppoints = new long[2];
        boolean prev_looping = disp.b_loop.pressed;
        boolean first_open = true;
        
        if (seq != null && seq.isOpen()) {
            set_seq_synth(true);
            first_open = false;
            
            playing_state_before = playing_state;
            prev_ticks = seq == null ? 0 : int(seq.getTickPosition());
            prev_looppoints[0] = seq.getLoopStartPoint();
            prev_looppoints[1] = seq.getLoopEndPoint();
            
            quit_all();
        }
        
        try {
            seq = MidiSystem.getSequencer(false);
            seq.open();
            seq.addMetaEventListener(meta_listener);
            Transmitter transmitter = seq.getTransmitter();
            syn = MidiSystem.getSynthesizer();
            
            try {
                Class<?> syn_class = Class.forName("com.sun.media.sound.AudioSynthesizer");
                if (syn_class.isInstance(syn)) {
                    HashMap<String, Object> info = new HashMap<>();
                    // bye bye latency (why is the default so high wow)
                    info.put("latency", 40000L);
                    info.put("max polyphony", 256);
                    info.put("interpolation", p_point_interpolation ? "point" : "lanczos");
                    info.put("control rate", 441.0);
                    syn_class.getMethod("open", SourceDataLine.class, Map.class).invoke(syn, null, info);
                }
                else syn.open();
            }
            catch (IllegalAccessException | NoSuchMethodException | ClassNotFoundException | java.lang.reflect.InvocationTargetException re) {
                println("reflection fail!");
                syn.open();
            }
            
            rec = syn.getReceiver();
            transmitter.setReceiver(event_listener);
        }
        catch (MidiUnavailableException mue) {
            popup = "MIDI device unavailable!";
            println("no midi device");
            return;
        }
        
        if (!first_open) {
            seq.setLoopCount(prev_looping ? -1 : 0);
            disp.b_loop.set_pressed(prev_looping);
            if (sf != null) syn.loadAllInstruments(sf);
        }
        
        if (playing_state_before >= 0) {
            play_file(curr_filepath, playing_state_before == 0);
            seq.setLoopStartPoint(prev_looppoints[0]);
            seq.setLoopEndPoint(prev_looppoints[1]);
            set_ticks(prev_ticks);
            if (playing_state_before == 0) set_playing_state(0);
            popup_time = 120;
            popup = "MIDI device has reset!!";
        }
    }
    
    
    void set_seq_synth(boolean is_system) {
        system_synth = is_system;
        Sound.volume(is_system ? 0 : OVERALL_VOL);
        if (is_system) {
            cut_reverb();
            send_volume_msg();
        }
        else {
            send_volume_msg(0, false);
        }
        
        if (is_system && !p_default_soundfont.equals("") && sf_filename == "Default") {
            load_soundfont(new File(p_default_soundfont), false);
        }
    }
    
    
    void reset_looppoints() {
        seq.setLoopEndPoint(-1);
        seq.setLoopStartPoint(0);
    }
    
    
    void set_all_freqDetune(float freq_detune) {
        last_freqDetune = freq_detune;
        for (ChannelOsc c : channels) {
            c.set_all_oscs_freqDetune(freq_detune);
        }
    }
    
    void set_all_noteDetune(float note_detune) {
        last_noteDetune = note_detune;
        for (ChannelOsc c : channels) {
            c.set_all_oscs_noteDetune(note_detune);
        }
    }
    
    
    void set_all_osc_types(float osc_type) {
        for (ChannelOsc c : channels) {
            c.set_osc_type(osc_type);
        }
    }
    
    
    void vu_anim_step() {
        if (locked_vis_redraw) return;
        
        for (ChannelOsc c : channels) {
            c.disp.meter_vu_lerped = vu_anim_val;
            c.disp.redraw();
        }
        
        if (!vu_anim_returning && vu_anim_val <= 0.99) vu_anim_val = 1 - (1 - vu_anim_val) * 0.76;
        else vu_anim_returning = true;
        if (vu_anim_returning) vu_anim_val *= 0.9;
    }
    
    
    void set_ticks(long ticks) {
        seq.setTickPosition(ticks);
        meta_curr_track = 1;
    }
    
    
    void set_playing_state(int how) {
        if (seq == null || how == playing_state) return;
        if (win_labs != null)
            win_labs.k_pitchbend.value = win_labs.k_pitchbend.neutral_value;
        
        how = constrain(how, -1, 1);
        shut_up_all();
        switch (how) {
            case -1:
            seq.stop();
            reset_all_params();
            break;
            
            case 0:
            seq.stop();
            break;
            
            case 1:
            seq.start();
            seq.setTempoFactor(win_labs == null ? 1 : win_labs.k_player_speed.value);
            break;
        }
        
        playing_state = how;
        request_media_buttons_refresh();
    }
    
    
    void shut_up_all() {
        for (ChannelOsc c : channels) c.shut_up();
        for (MidiChannel c : syn.getChannels()) {
            if (c != null) c.allSoundOff();
        }
    }
    
    void quit_all() {
        set_playing_state(-1);
        seq.close();
        syn.close();
    }
    
    
    void reset_all_params() {
        for (ChannelOsc c : channels) c.reset_params();
        set_ticks(0);
        
        clear_meta_msgs();
        clear_metadata_map_keep_sf();
        curr_rpn = 0;
        curr_bank = 0;
        mid_rootnote = 0;
        mid_scale = 0;
        //curr_filepath = "";
        epoch_at_begin = 0;
        marker_timestamps.clear();
        tempo = 0;
        time_signature = "-";
        key_signature = "-";
        manufacturer = DEFAULT_EMPTY_MANUFACTURER;
        
        reset_looppoints();
    }
    
    
    void clear_meta_msgs() {
        last_text_message = DEFAULT_EMPTY_MSGS;
        last_text_message_was_lyrics = false;
        history_text_messages = "";
    }
    
    
    void clear_metadata_map_keep_sf() {
        metadata_map.clear();
        
        if (side_menu == "metadata") scroll_target = 0;
    }
    
    
    void set_channel_muted(boolean how, int chan) {
        channels[chan].set_muted(how);
        if (syn != null) syn.getChannels()[chan].setMute(how);
    }
    
    
    void set_channel_solo(boolean how, int chan) {
        if (how) {
            for (ChannelOsc c : channels) {
                if (c.id == chan) set_channel_muted(false, c.id);
                else set_channel_muted(true, c.id);
            }
        }
        else {
            for (ChannelOsc c : channels) {
                set_channel_muted(!c.silenced, c.id);
            }
        }
    }
    
    
    void check_chan_disp_buttons(int mButton) {
        for (ChannelOsc c : channels) c.disp.check_buttons(mButton);
    }
    
    
    void redraw() {
        if (locked_vis_redraw) return;
        for (ChannelOsc c : channels) {
            c.redraw_playing();
        }
        
        this.disp.redraw(true);
    }
    
    
    Receiver event_listener = new Receiver() {
        void send(MidiMessage msg, long timeStamp) {
            
            if (msg instanceof ShortMessage) {
                ShortMessage event = (ShortMessage) msg;
                int chan = event.getChannel();
                int comm = event.getCommand();
                int data1 = event.getData1();
                int data2 = event.getData2();
                
                if (comm == ShortMessage.NOTE_ON && data2 > 0) {
                    channels[chan].play_note(data1, data2);
                }
                
                else if (comm == ShortMessage.NOTE_OFF || (comm == ShortMessage.NOTE_ON && data2 <= 0)) {
                    channels[chan].stop_note(data1);
                }
                
                else if (comm == ShortMessage.PROGRAM_CHANGE) {
                    if (chan == 9) {
                        channels[chan].set_osc_type(4);
                    }
                    else {
                        channels[chan].set_osc_type(prog_osc_relationship[data1]);
                    }
                    channels[chan].midi_program = data1;
                }
                
                else if (comm == ShortMessage.PITCH_BEND) {
                    channels[chan].set_bend(data1, data2);
                }
                
                else if (comm == ShortMessage.CONTROL_CHANGE) {
                    switch (data1) {
                        case 0:                              // bank select
                        curr_bank = data2;
                        break;
                        
                        case 7:
                        channels[chan].set_volume(data2);    // chan vol
                        break;
                        
                        case 10:                             // chan pan
                        channels[chan].set_pan(data2);
                        break;
                        
                        case 11:                             // chan expression
                        channels[chan].set_expression(data2);
                        break;
                        
                        case 100:
                        curr_rpn = data2;                    // rpn set
                        break;
                        
                        case 98:
                        curr_rpn = data2;
                        break;
                        
                        case 6:
                        set_rpn_param_val(chan, data2);      // data entry
                        break;
                        
                        case 64:                             // hold pedal
                        channels[chan].set_hold(data2);
                        break;
                        
                        case 66:                             // sostenuto pedal
                        channels[chan].set_sostenuto(data2);
                        break;
                        
                        case 67:                             // soft pedal
                        channels[chan].set_soft(data2);
                        break;
                        
                        case 96:
                        add_rpn_param_val(chan, data2, false);    // data increment
                        break;
                        
                        case 97:
                        add_rpn_param_val(chan, data2, true);     // data decrement
                        break;
                        
                        default:
                        break;
                    }
                }
                
                rec.send(msg, timeStamp);
            }
            
            else if (msg instanceof SysexMessage) {
                set_params_from_sysex(((SysexMessage) msg).getData());
                /*if (data.length >= 3 && data[3] == 1) return;
                rec.send(msg, timeStamp);*/
            }
            
            else {
                println("got msg of unknown type");
                rec.send(msg, timeStamp);
            }
        }
        
        void close() {}
    };
    
    
    MetaEventListener meta_listener = new MetaEventListener() {
        void meta(MetaMessage msg) {
            int type = msg.getType();
            byte[] data = msg.getData();
            
            if (type == 32) {        // Channel prefix
                meta_channel_prefix = (int) data[0];
            }
            
            else if (type == 2) {        // Copyright
                metadata_map.put("Copyright", bytes_to_text(data));
            }
            
            else if (type == 3) {        // Track name
                metadata_map.put(
                    num_tracks == 1 ? "Title" : 
                    "Track " + meta_curr_track,
                bytes_to_text(data));
                meta_curr_track++;
            }
            
            else if (type == 4) {        // Instrument name
                metadata_map.put("Channel " + (meta_channel_prefix+1), bytes_to_text(data));
            }
            
            else if (type == 1 || type == 5 || type == 6 || type == 7) {        // Lyrics or text
                String text = bytes_to_text(data);
                if ((type == 6 || type == 7)) {
                    text = "• " + text + " •";
                }
                if (!text.equals("")) {
                    last_text_message = text;
                    history_text_messages = history_text_messages + "\n" + text;
                    last_text_message_was_lyrics = type == 5;
                }
            }
            
            else if (type == 81) {        // Tempo
                tempo = seq.getTempoInBPM();
            }
            
            else if (type == 88) {        // Time signature
                time_signature = data[0] + "/" + (int)pow(2, data[1]);
            } 
            
            else if (type == 89) {        // Key signature
                mid_scale = data[data.length - 1];
                if (mid_scale == 0) mid_rootnote = major_rootnotes[data[0] + 7];
                else if (mid_scale == 1) mid_rootnote = minor_rootnotes[data[0] + 7];
                key_signature = note_names[mid_rootnote].replace(" ", "") + " " + (mid_scale == 0 ? "major" : "minor");
                return;
            }
            
            else if (type == 47) {        // End
                player.set_playing_state(-1);
                if (win_plist != null && win_plist.active) win_plist.set_current_item(win_plist.current_item + 1);
                return;
            }
        }
    };
}
