import java.util.prefs.Preferences;

Preferences prefs;
ChannelDisplayTypes channel_disp_type;
String[] note_names;

String p_theme, p_visualizer, p_decay_rate, p_default_soundfont, p_note_name, p_note_accidental;
boolean p_autoload_sf, p_remaining_instead_of_elapsed, p_ticks_instead_of_minsec, p_recursive_folder, p_should_open_queue, p_point_interpolation;


void setup_config() {
    prefs = Preferences.userRoot().node("com.vlcoo.p3synth");
    
    is_newbie = prefs.getBoolean("new user", true);
    p_theme = prefs.get("theme", "Fresh Blue");
    p_visualizer = prefs.get("viz style v2", "VUWindows");
    p_decay_rate = prefs.get("meter decay", "Slow");
    p_default_soundfont = prefs.get("sf path", "");
    p_note_name = prefs.get("note name kind", "Letter");
    p_note_accidental = prefs.get("note accidental kind", "Sharp");
    p_autoload_sf = prefs.getBoolean("autoload sf", true);
    p_remaining_instead_of_elapsed = prefs.getBoolean("remaining timer", false);
    p_ticks_instead_of_minsec = prefs.getBoolean("ticks timer", false);
    p_recursive_folder = prefs.getBoolean("recursive folder", false);
    p_point_interpolation = prefs.getBoolean("point interpolation", false);
    
    t.set_theme(p_theme);
    
    try {
        channel_disp_type = ChannelDisplayTypes.valueOf(p_visualizer);
    }
    catch (IllegalArgumentException iae) {
        println("P3synth warning: an invalid visualizer was found in user's settings.");
        channel_disp_type = ChannelDisplayTypes.VUWindows;
        prefs.put("viz style v2", "VUWindows");
    }
    
    recalc_note_names_from_settings();
    
    p_should_open_queue = prefs.getBoolean("remember opened queue", false);
}


void recalc_note_names_from_settings() {
    switch (p_note_name + " " + p_note_accidental) {
        default:
        case "Letter Sharp":
        note_names = new String[] {"A", "A#", "B", "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#"};
        break;
        
        case "Sol-fa Sharp":
        note_names = new String[] {"La ", "La# ", "Si ", "Do ", "Do# ", "Re ", "Re# ", "Mi ", "Fa ", "Fa# ", "Sol ", "Sol#"};
        break;
        
        case "Letter Flat":
        note_names = new String[] {"A", "Bb", "B", "C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab"};
        break;
        
        case "Sol-fa Flat":
        note_names = new String[] {"La ", "Sib ", "Si ", "Do ", "Reb ", "Re ", "Mib ", "Mi ", "Fa ", "Solb", "Sol ", "Lab "};
        break;
    }
}


void store_control_memory() {
    if (player == null) return;
    prefs.putBoolean("remember synth", player.system_synth);
    prefs.putBoolean("remember opened queue", win_plist != null && win_plist.isLooping());
    prefs.putBoolean("remember looping", player.disp.b_loop.pressed);
    if (win_plist != null) {
        prefs.put("remember queue winsize", win_plist.size_to_string());
        prefs.putBoolean("remember queue shuffle", win_plist.shuffled);
        prefs.putBoolean("remember queue pinned", win_plist.pinned);
    }
    if (chooser != null) {
        prefs.put("remember chooser folder", chooser.getCurrentDirectory().getPath());
    }
}


void save_p(String p_key, String value) {
    switch (p_key) {
        default:
        break;
        
        case "theme":
        p_theme = value;
        t.set_theme(value);
        break;
        
        case "viz style v2":
        p_visualizer = value;
        channel_disp_type = ChannelDisplayTypes.valueOf(value);
        player.create_visualizer();
        break;
        
        case "meter decay":
        p_decay_rate = value;
        for (ChannelOsc c : player.channels) { 
            c.disp.recalc_quickness();
        } 
        break;
        
        case "note name kind":
        p_note_name = value;
        recalc_note_names_from_settings();
        break;
        
        case "note accidental kind":
        p_note_accidental = value;
        recalc_note_names_from_settings();
        break;
        
        case "sf path":
        p_default_soundfont = value;
        break;
    }
    
    prefs.put(p_key, value);
    update_settings_buttons();
}


void save_p(String p_key, boolean value) {
    switch (p_key) {
        default:
        break;
        
        case "autoload sf":
        p_autoload_sf = value;
        break;
        
        case "remaining timer":
        p_remaining_instead_of_elapsed = value;
        break;
        
        case "ticks timer":
        p_ticks_instead_of_minsec = value;
        break;
        
        case "recursive folder":
        p_recursive_folder = value;
        break;
        
        case "point interpolation":
        p_point_interpolation = value;
        //popup = "Setting will have an effect\nafter program restart!";
        player.open_devices();
        break;
    }
    
    prefs.putBoolean(p_key, value);
    update_settings_buttons();
}
