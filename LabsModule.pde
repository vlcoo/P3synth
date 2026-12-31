import javax.swing.JFrame;
import java.util.Random;

Knob k_player_speed;
Knob k_pitchbend;
Knob k_volume;
Knob k_rt_adsr;
Knob k_rt_mod;
Button b_set;
Button b_beat;
Button b_export;

Knob[] all_knobs;
Knob curr_knob = null;
float starting_knob_value = 0; 
int starting_knob_mouse_Ypos = 0;


void redraw_labs() {
    if (player == null) return;
    
    fill(t.theme[0]);
    textFont(fonts[4]);
    text("x", 756, 306);
    text("x", 756, 376);
    textFont(fonts[2]);
    text("Experimental options! Use at\nyour own risk.", 722, 32);
    
    for (Knob k : all_knobs) {
        if ((k == k_rt_adsr || k == k_rt_mod) && player.system_synth) continue;
        k.redraw();
    }
    
    b_set.redraw();
    b_beat.redraw();
    b_export.redraw();
    
    /*if (curr_knob == null) {
        k_player_speed.value = player.seq.getTempoFactor();
        k_pitchbend.value = player.channels[15].curr_global_bend / player.channels[15].curr_bend_range;
    }*/
}


void setup_buttons_labs() {
    k_volume = new Knob(760, 96, "Master\nvolume", 0.0, 1.0, 1.0);
    k_player_speed = new Knob(760, 166, "Playback\nspeed", 0.02, 4.0, 1.0);
    k_pitchbend = new Knob(760, 236, "Pitchbend\noverride", -1.0, 1.0, 0);
    k_rt_adsr = new Knob(760, 306, "RT Env\nstrength", 0.0, 2.0, 1.0);
    k_rt_adsr.value = RTSoundObject.amp_env_start_ticks;
    k_rt_mod = new Knob(760, 376, "RT Mod\nstrength", 0.0, 2.0, 0.0);
    
    all_knobs = new Knob[] {k_player_speed, k_pitchbend, k_volume, k_rt_adsr, k_rt_mod};
    
    b_set = new Button(830, 96, "", "Key\nshift");
    b_set.show_label = true;
    b_set.w = 22;
    b_set.h = 22;
    b_beat = new Button(886, 96, "", "Beat\nMachine");
    b_beat.show_label = true;
    b_beat.w = 22;
    b_beat.h = 22;
    b_export = new Button(942, 96, "", "Export\nto WAV");
    b_export.show_label = true;
    b_export.w = 22;
    b_export.h = 22;
}


void mouse_pressed_labs() {
    if (mouseButton == RIGHT) {
        for (Knob k : all_knobs) {
            if (k.collided()) {
                curr_knob = k;
                k.value = k.neutral_value;
                sync_knobs_and_vals();
                return;
            }
        }
    }
    
    starting_knob_mouse_Ypos = mouseY;
    
    for (Knob k : all_knobs) {
        if (k.collided()) {
            curr_knob = k;
            k.show_value_hint = true;
            break;
        }
    }
    
    if (mouseButton == LEFT && b_set.collided()) curr_mid_pressed = b_set;
    if (mouseButton == LEFT && b_beat.collided()) curr_mid_pressed = b_beat;
    if (mouseButton == LEFT && b_export.collided()) curr_mid_pressed = b_export;
    
    if (curr_knob != null) starting_knob_value = curr_knob.value;
    if (curr_mid_pressed != null) curr_mid_pressed.set_pressed(true);
}


void mouse_released_labs() {
    if (curr_knob != null) {
        curr_knob.show_value_hint = false;
        curr_knob = null;
    }
    
    if (mouseButton == LEFT) {
        if (curr_mid_pressed != null) {
            curr_mid_pressed.set_pressed(false);
            curr_mid_pressed = null;
        }
        
        if (b_set.collided()) {
            if (player.playing_state == -1) return;
            
            Object[] possible_values = key_transforms.keySet().toArray();

            Object selectedValue = JOptionPane.showInputDialog(frame,
                "Applies to whole song, not fully accurate.", "Scale transform",
                JOptionPane.QUESTION_MESSAGE, null,
                possible_values, possible_values[0]
            );
            
            int[] new_key = key_transforms.get(selectedValue);
            if (new_key != null) {
                player.reload_prev_file();
                transform_sequence(player.mid, new_key);
            }
        }
        
        if (b_beat.collided()) {
            if (player.playing_state == -1) return;
            
            Object[] possibleValues = { "Skip every 2nd", "Swap 1st with 2nd" };
            Object selectedValue = JOptionPane.showInputDialog(frame,
                "Operation can't be undone!", "Beat modifiers",
                JOptionPane.QUESTION_MESSAGE, null,
                possibleValues, possibleValues[0]
            );
            
            if (selectedValue == possibleValues[0]) beat_skip_sequence(player.mid, 2);
            else if (selectedValue == possibleValues[1]) beat_swap_sequence(player.mid, 1, 2);
        }
        
        if (b_export.collided()) {
            if (player.playing_state > -1 && player.system_synth && choose_file(wav_extensions, true)) {
                cursor(WAIT);
                player.export_to_wav(chooser.getSelectedFile());
                cursor(ARROW);
            }
        }
    }
}


void mouse_dragged_labs() {
    if (curr_knob != null && mouseButton == LEFT) {
        //this.cursor(MOVE);
        if ((curr_knob == k_rt_adsr || curr_knob == k_rt_mod) && player.system_synth) return;
        curr_knob.value = constrain(map(mouseY, starting_knob_mouse_Ypos + 40, starting_knob_mouse_Ypos - 40, starting_knob_value - 1.0, starting_knob_value + 1.0), curr_knob.lower_bound, curr_knob.upper_bound);
    }
    //else this.cursor(ARROW);
    
    sync_knobs_and_vals();
}


void sync_knobs_and_vals() {
    if (curr_knob == k_player_speed) {
        player.seq.setTempoFactor(k_player_speed.value);
    }
    else if (curr_knob == k_pitchbend) {
        try {
            for (int i = 0; i < 16; i++) 
                player.event_listener.send(new ShortMessage(224, i, 0, floor(map(k_pitchbend.value, -1.0, 1.0, 0, 128))), 0);
        }
        catch (InvalidMidiDataException imde) {
            println("imde on labs pbend!!");
        }
    }
    else if (curr_knob == k_volume) {
        player.osc_synth_volume_mult = k_volume.value;
        if (player.system_synth) player.send_volume_msg(k_volume.value, true);
    }
    else if (curr_knob == k_rt_adsr && !player.system_synth) {
        RTSoundObject.amp_env_start_ticks = (int)(k_rt_adsr.value);
        RTSoundObject.amp_env_end_ticks = (int)(k_rt_adsr.value * 6);
    }
    else if (curr_knob == k_rt_mod && !player.system_synth) {
        RTSoundObject.freq_mod_mod = k_rt_mod.value * 2.5 + 1;
        RTSoundObject.freq_mod_limit = k_rt_mod.value * 4.5 + 2;
    }
    
    RTSoundObject.enabled = k_rt_adsr.value > 0.0 || k_rt_mod.value > 0.0;
}
