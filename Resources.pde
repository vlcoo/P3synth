import static java.util.Map.entry;

FileNameExtensionFilter mid_extensions = new FileNameExtensionFilter("MIDI files", "mid", "midi", "kar");
FileNameExtensionFilter sf_extensions = new FileNameExtensionFilter("Instrument patch files", "sf2", "dls");
FileNameExtensionFilter playlist_extensions = new FileNameExtensionFilter("Playlist files", "m3u");
FileNameExtensionFilter wav_extensions = new FileNameExtensionFilter("WAV audio files", "wav");


boolean file_is_extension(File file, String[] possible_extensions) {
    String path = file.getAbsolutePath();
    return Arrays.asList(possible_extensions).contains(path.toLowerCase(Locale.ROOT).substring(path.lastIndexOf('.') + 1));
}


String seconds_to_time(long ms) {
    return ms / 60 + ":" + String.format("%02d", ms % 60);
}


int snap_number(int num, int mult) {
    if (mult == 0) return num;
    return ((num + mult - 1) / mult) * mult;
}


float snap_number(float num, float mult) {
    if (mult == 0) return num;
    return ((num + mult - 1) / mult) * mult;
}


long snap_number(long num, HashSet<Long> array) {
    long distance = Long.MAX_VALUE;
    long snapped = num;
    for (long i : array) {
        long num_distance = Math.abs(i - num);
        if (num_distance < distance) {
            snapped = i;
            distance = num_distance;
        }
    }
    return snapped;
}


String check_and_shrink_string(String original, int max_len, boolean use_alt_ellipses) {
    if (max_len < 1) return (use_alt_ellipses ? "..." : "…");
    if (original.length() > max_len) original = original.substring(0, max_len - 1) + (use_alt_ellipses ? "..." : "…");
    return original;
}

String check_and_shrink_string(String original, int max_len) {
     return check_and_shrink_string(original, max_len, false);
}


class ThemeEngine {
    HashMap<String, int[]> available_themes = new HashMap<String, int[]>();
    int[] theme;
    String curr_theme_name;
    boolean is_extended_theme;


    ThemeEngine() {
        load_themes();
    }
    
    
    void set_theme(String theme_name) {
        theme = available_themes.get(theme_name);
        if (theme == null) theme = available_themes.get("Fresh Blue");
        else curr_theme_name = theme_name;
        is_extended_theme = theme.length > 5;
    }


    private void load_themes() {
        // theme is an array of ints (colors in hex) in order: darker, dark, neutral, bright, brigthest, optional
        int[] theme_01 = {#000000, #5151cf, #809fff, #bfcfff, #ffffff};
        available_themes.put("Fresh Blue", theme_01);
        int[] theme_03 = {#240506, #a80003, #df4247, #ff8587, #fbeaea};
        available_themes.put("Hot Red", theme_03);
        int[] theme_04 = {#000000, #009248, #00e676, #66ffa6, #ffffff};
        available_themes.put("Crisp Green", theme_04);
        int[] theme_06 = {#000000, #a68700, #fdd835, #ffff6b, #ffffff};
        available_themes.put("Summer Yellow", theme_06);
        int[] theme_02 = {#5c1f09, #b2593f, #df825f, #ffd2a2, #ffffff};
        available_themes.put("GX Peach", theme_02);
        int[] theme_05 = {#141414, #595959, #9e9e9e, #c9c9c9, #f2f2f2, #808080};
        available_themes.put("Metallic Grayscale", theme_05);
        int[] theme_07 = {#0a0c37, #375971, #ff9900, #5cecff, #f4ff61, #ff61c6};
        available_themes.put("Sick Gradient", theme_07);
    }
}


int[] major_rootnotes = {
    2, 9, 4, 11, 6, 1, 8, 3, 10, 5, 0, 7, 2, 9, 4
};

int[] minor_rootnotes = {
    11, 6, 1, 8, 3, 10, 5, 0, 7, 2, 9, 4, 11, 6, 1
};


float[] prog_osc_relationship = {
    2, 1, 1, .25, .75, .25, .125, .125, .75, 1, 1, 1, 1, .25,
    .125, .125, 1, 1, 1, .5, .5, .125, .5, .125, 2, 1, 2,
    .125, 1, .125, .125, 3, 1, 1, 3, 1, 1, 1, 1, 1, 3, 3,
    3, .5, 3, 2, 1, 1, 3, .5, .5, .5, 1, 1, .25, .25, .125,
    .125, .125, .75, .25, .25, .25, .75, .25, .25, .25, .75,
    1, .25, .25, 2, 1, 2, 2, 1, .25, .25, 1, 2, .5, 3, .25,
    .5, .125, .125, .5, 1, .125, .5, .5, .5, .75, .125, .5,
    .25, .125, .75, .125, .5, .5, .125, 1, .125, .125, .125,
    .125, .75, .125, .125, 1, 1, .25, 4, 4, 4, 4, 4, 4, 4,
    4, 4, 4, 4, 4, 4, 4, 4
};


// 1 → closed hihat, 2 → open hihat, 3 → snare, 4 → tom
int[] notecode_perc_relationship = {
    4, 4, 4, 3, 3, 3, 4, 1, 4, 1, 4, 2,
    4, 4, 2, 4, 2, 2, 1, 3, 2, 1, 2, 4,
    3, 3, 3, 2, 2, 2, 3, 1, 4, 4, 2, 1,
    3, 4, 1, 2, 3, 2, 3, 4, 1, 2, 3
};

int note_code_to_percussion(int note_code) {
    return notecode_perc_relationship[constrain(note_code, 35, 81) - 35];
};


Map<Integer, String> manufacturers = Map.ofEntries(
    entry(0x010000, "Sequential Circuits"),
    entry(0x040000, "Moog Music"),
    entry(0x060000, "Lexicon Inc."),
    entry(0x070000, "Kurzweil / Young Chang"),
    entry(0x080000, "Fender"),
    entry(0x0f0000, "Ensoniq"),
    entry(0x100000, "Oberheim / Gibson Labs"),
    entry(0x110000, "Apple"),
    entry(0x180000, "E-mu"),
    entry(0x330000, "Clavia Digital Instruments"),
    entry(0x3e0000, "Waldorf Electronics GmbH"),
    entry(0x400000, "Kawai Musical Instruments MFG. CO. Ltd"),
    entry(0x410000, "Roland Corporation"),
    entry(0x420000, "Korg Inc."),
    entry(0x430000, "Yamaha Corporation"),
    entry(0x440000, "Casio Computer Co. Ltd"),
    entry(0x470000, "Akai Electric Co. Ltd."),
    entry(0x4b0000, "Fujitsu Limited"),
    entry(0x4c0000, "Sony Corporation"),
    entry(0x00000e, "Alesis Studio Electronics"),
    entry(0x00003b, "Mark Of The Unicorn"),
    entry(0x00003f, "Ad Lib. Inc."),
    entry(0x000041, "Microsoft"),
    entry(0x000042, "Mindscape (Software Toolworks)"),
    entry(0x000105, "M-Audio (Midiman)"),
    entry(0x002029, "Focusrite / Novation"),
    entry(0x002032, "Behringer GmbH"),
    entry(0x002033, "Access Music Electronics"),
    entry(0x00206b, "Arturia"),
    entry(0x002076, "Teenage Engineering"),
    entry(0x002109, "Native Instruments"),
    entry(0x00211d, "Ableton")
);


ChannelDisplay get_new_display(ChannelDisplayTypes type, int id, ChannelOsc obj) {
    switch (type) {
        case VUWindows:
            return new ChannelDisplayVUWindows(id, obj);
        case VerticalBars:
            return new ChannelDisplayVerticalBars(id, obj);
        // ← Add more cases as needed here...
        default:
            println("P3synth warning: an invalid visualizer was found in user's settings.");
            prefs.put("viz style v2", "VUWindows");
            return new ChannelDisplayVUWindows(id, obj);
    }
}


HashMap<String, int[]> key_transforms = new HashMap<String, int[]>();

Sequence transform_sequence(Sequence og_seq, int[] new_key) {
    if (player.seq == null || player.playing_state == -1) return null;
    
    for (Track track : og_seq.getTracks()) {
        for (int i = 0; i < track.size(); i++) {
            MidiMessage msg = track.get(i).getMessage();
            if (!(msg instanceof ShortMessage)) continue;
            
            ShortMessage event = (ShortMessage)msg;
            if (event.getChannel() != 9 && (event.getCommand() == ShortMessage.NOTE_ON || event.getCommand() == ShortMessage.NOTE_OFF)) { 
                try {
                    int new_note = event.getData1() + new_key[Math.floorMod(event.getData1() + 6 - player.mid_rootnote, 12)];
                    event.setMessage(event.getCommand(), event.getChannel(), new_note, event.getData2());
                }
                catch (InvalidMidiDataException imde) {
                    println("imde on transform");
                }
            }
        }
    }
    
    return og_seq;
}

Random rng = new Random();

Sequence beat_skip_sequence(Sequence og_seq, int every_nth) {
    if (player.seq == null || player.playing_state == -1) return null;
    int beat_marker = player.midi_resolution;
    
    for (Track track : og_seq.getTracks()) {
        for (int i = 0; i < track.size(); i++) {
            MidiEvent event = track.get(i);
            MidiMessage msg = event.getMessage();
            if (!(msg instanceof ShortMessage)) continue;
            
            ShortMessage note = (ShortMessage)msg;
            if (!(note.getCommand() == ShortMessage.NOTE_ON || note.getCommand() == ShortMessage.NOTE_OFF)) continue;
            
            if ((event.getTick() + 1) % (beat_marker * every_nth) > beat_marker) {
                try {
                    int new_note = note.getData1();
                    note.setMessage(note.getCommand(), note.getChannel(), new_note, 0);
                }
                catch (InvalidMidiDataException imde) {
                    println("imde on beat skip mute");
                }
            }
            long substract_ticks = (floor(event.getTick() / beat_marker)) / every_nth;
            substract_ticks *= beat_marker;
            //if ((event.getTick()) % (beat_marker * every_nth) < beat_marker) substract_ticks -= beat_marker;
            event.setTick(event.getTick() - substract_ticks);
        }
    }
    
    try_play_file(save_sequence_to_file(og_seq));
    return og_seq;
}


Sequence beat_swap_sequence(Sequence og_seq, int swap_a, int swap_b) {
    if (player.seq == null || player.playing_state == -1) return null;
    int beat_marker = player.midi_resolution * 4;
    ArrayList already_processed_events = new ArrayList<MidiEvent>();
    boolean last_note_was_on = false;
    long last_diff = 0;
    
    for (Track track : og_seq.getTracks()) {
        last_diff = 0;
        for (int i = 0; i < track.size(); i++) {
            MidiEvent event = track.get(i);
            if (already_processed_events.contains(event)) continue;
            MidiMessage msg = event.getMessage();
            if (!(msg instanceof ShortMessage)) continue;
            
            ShortMessage note = (ShortMessage)msg;
            if (!(note.getCommand() == ShortMessage.NOTE_ON || note.getCommand() == ShortMessage.NOTE_OFF)) continue;
            
            if (!(note.getCommand() == ShortMessage.NOTE_OFF && (note.getCommand() == ShortMessage.NOTE_ON && note.getData2() == 0))) {
                if ((event.getTick()) % (beat_marker * 2) < beat_marker) last_diff = beat_marker;
                else last_diff = -beat_marker;
            }
            
            event.setTick(event.getTick() + last_diff);
            
            already_processed_events.add(event);
            last_note_was_on = note.getCommand() == ShortMessage.NOTE_ON;
        }
    }
    
    try_play_file(save_sequence_to_file(og_seq));
    return og_seq;
}


File save_sequence_to_file(Sequence sequence) {
    File f = new File(System.getProperty("java.io.tmpdir"), "autogen.mid");
    try {
        int[] fileTypes = MidiSystem.getMidiFileTypes(sequence);
        if (fileTypes.length == 0) {
            println("Can't save sequence");
        } else {
            if (MidiSystem.write(sequence, fileTypes[0], f) == -1) {
                throw new IOException("Problems writing to file");
            }
        }
    } catch (SecurityException ex) {
        ex.printStackTrace();
    } catch (Exception ex) {
        ex.printStackTrace();
    }
    return f;
}


String exception_to_human(Exception e) {
    String exception_name = e.getClass().getSimpleName();
    return (exception_name.equals("Exception") ? exception_name : exception_name.replace("Exception", "")).replaceAll(
        // https://stackoverflow.com/a/2560017 thank you
        String.format("%s|%s|%s",
            "(?<=[A-Z])(?=[A-Z][a-z])",
            "(?<=[^A-Z])(?=[A-Z])",
            "(?<=[A-Za-z])(?=[^A-Za-z])"
        ),
        " "
    );
}


String cut_to_n_lines(String s, int n, boolean reverse) {
    String[] lines = s.split("\n");
    String so = "";
    if (reverse) for (int i = n; i >= 0; i--) so = lines[i] + "\n" + so;
    else for (int i = 0; i < n; i++) so = so + "\n" + lines[i];
    return so;
}


String wrap_line(String s, int n) {
    String so = "";
    int ii = 0;
    for (int i = 0; i < s.length(); i++) {
        char c = s.charAt(i);
        if (c == '\n') ii = 0;
        if (ii == n) {
            ii = 0;
            so += "\n ";
        }
        so += c;
        ii++;
    }
    return so;
}


HashMap<String, PImage> graphics_cache = new HashMap<>();
PImage loadImageCached(String path) {
    PImage img = graphics_cache.get(path);
    if (img == null) {
        img = loadImage(path);
        graphics_cache.put(path, img);
    }
    return img;
}


boolean choose_file(FileNameExtensionFilter file_filter, boolean save) {
    if (!lazy_chooser || chooser == null) setup_file_chooser();
    chooser.removeChoosableFileFilter(chooser.getFileFilter());
    chooser.setFileFilter(file_filter);
    chooser.setFileSelectionMode(JFileChooser.FILES_ONLY);
    chooser.setMultiSelectionEnabled(false);
    return (save ? chooser.showSaveDialog(frame) : chooser.showOpenDialog(frame)) == JFileChooser.APPROVE_OPTION;
}


boolean choose_files(FileNameExtensionFilter file_filter) {
    if (!lazy_chooser || chooser == null) setup_file_chooser();
    chooser.removeChoosableFileFilter(chooser.getFileFilter());
    chooser.setFileFilter(file_filter);
    chooser.setFileSelectionMode(JFileChooser.FILES_AND_DIRECTORIES);
    chooser.setMultiSelectionEnabled(true);
    return chooser.showOpenDialog(frame) == JFileChooser.APPROVE_OPTION;
}
