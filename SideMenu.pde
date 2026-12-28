import java.util.ConcurrentModificationException;

final int GAP_MULTI = 54;

String side_menu = "metadata";
Button b_collapse, b_browse_p_soundfont, b_check_autoload, b_check_recursive, b_check_interpolation;
float scroll = 0;
float scroll_target = 0;
float scroll_length = 0;
java.util.List menus_need_scrolling = Arrays.asList("metadata", "settings");

ButtonToolbar buttons_theme, buttons_visualizer, buttons_decay, buttons_time1, buttons_time2, buttons_notes1, buttons_notes2;


void setup_side_menu() {
    b_collapse = new Button(721, 4, "caret-left", "");
    b_collapse.w = 15;
    b_collapse.h = 15;
    b_collapse.shortcut = "F9";
    
    buttons_theme = new ButtonToolbar(738, 46 + (0*GAP_MULTI) - int(scroll), 1, 0, new Button[] {
        new Button("ink-blue", "Fresh Blue", true),
        new Button("ink-red", "Hot Red", true), 
        new Button("ink-green", "Crisp Green", true), 
        new Button("ink-yellow", "Summer Yellow", true), 
        new Button("ink-peach", "GX Peach", true), 
        new Button("ink-gray", "Metallic Grayscale", true), 
        new Button("ink-gradient1", "Sick Gradient", true)
    });
    buttons_theme.set_all_sizes(22, 22);
    buttons_visualizer = new ButtonToolbar(738, 46 + (1*GAP_MULTI) - int(scroll), 1, 0, new Button[] {
        new Button("viz-vu", "VUWindows"), 
        new Button("viz-bars", "VerticalBars"),
    });
    buttons_decay = new ButtonToolbar(876, 46 + (1*GAP_MULTI) - int(scroll), 1, 0, new Button[] {
        new Button("decay-slow", "Slow"), 
        new Button("decay-mid", "Smooth"),
        new Button("decay-fast", "Instant"),
    });
    buttons_time1 = new ButtonToolbar(738, 46 + (2*GAP_MULTI) - int(scroll), 1, 0, new Button[] {
        new Button("", "m:ss"), 
        new Button("", "ticks"),
    });
    buttons_time1.set_all_sizes(46, 19);
    buttons_time1.set_all_inner(true);
    buttons_time2 = new ButtonToolbar(876, 46 + (2*GAP_MULTI) - int(scroll), 1, 0, new Button[] {
        new Button("", "Elapse"), 
        new Button("", "Remain"),
    });
    buttons_time2.set_all_sizes(46, 19);
    buttons_time2.set_all_inner(true);
    buttons_notes1 = new ButtonToolbar(738, 46 + (3*GAP_MULTI) - int(scroll), 1, 0, new Button[] {
        new Button("", "Letter"), 
        new Button("", "Sol-fa"),
    });
    buttons_notes1.set_all_sizes(46, 19);
    buttons_notes1.set_all_inner(true);
    buttons_notes2 = new ButtonToolbar(876, 46 + (3*GAP_MULTI) - int(scroll), 1, 0, new Button[] {
        new Button("", "Sharp"), 
        new Button("", "Flat"),
    });
    buttons_notes2.set_all_sizes(46, 19);
    buttons_notes2.set_all_inner(true);
    b_browse_p_soundfont = new Button(738, 46 + (4*GAP_MULTI) - int(scroll), "file", "Browse default SF");
    b_browse_p_soundfont.w = 22;
    b_browse_p_soundfont.h = 22;
    b_check_autoload = new Button(738, 46 + (5*GAP_MULTI) - int(scroll), "check", "Autoload SF");
    b_check_autoload.w = 22;
    b_check_autoload.h = 22;
    b_check_recursive = new Button(738, 46 + (6*GAP_MULTI) - int(scroll), "check", "Add folder recursively");
    b_check_recursive.w = 22;
    b_check_recursive.h = 22;
    b_check_interpolation = new Button(738, 46 + (7*GAP_MULTI) - int(scroll), "check", "Point interpolation");
    b_check_interpolation.w = 22;
    b_check_interpolation.h = 22;
}


void draw_side_menu() {
    float scroll_lerp_diff = scroll_target - scroll;
    if (scroll_lerp_diff != 0) {
        buttons_theme.set_pos(738, 46 + (0*GAP_MULTI) - int(scroll));
        buttons_visualizer.set_pos(738, 46 + (1*GAP_MULTI) - int(scroll));
        buttons_decay.set_pos(876, 46 + (1*GAP_MULTI) - int(scroll));
        buttons_time1.set_pos(738, 46 + (2*GAP_MULTI) - int(scroll));
        buttons_time2.set_pos(876, 46 + (2*GAP_MULTI) - int(scroll));
        buttons_notes1.set_pos(738, 46 + (3*GAP_MULTI) - int(scroll));
        buttons_notes2.set_pos(876, 46 + (3*GAP_MULTI) - int(scroll));
        b_browse_p_soundfont.set_pos(738, 46 + (4*GAP_MULTI) - int(scroll));
        b_check_autoload.set_pos(738, 46 + (5*GAP_MULTI) - int(scroll));
        b_check_recursive.set_pos(738, 46 + (6*GAP_MULTI) - int(scroll));
        b_check_interpolation.set_pos(738, 46 + (7*GAP_MULTI) - int(scroll));
        if (scroll_lerp_diff > SCROLL_LERP_QUICKNESS/2) {
            scroll += SCROLL_LERP_QUICKNESS * abs(scroll_lerp_diff/2);
        }
        else if (scroll_lerp_diff < -SCROLL_LERP_QUICKNESS/2) {
            scroll -= SCROLL_LERP_QUICKNESS * abs(scroll_lerp_diff/2);
        }
    }
    
    String title = "";
    push();
    fill(t.theme[0]);
    noStroke();
    
    switch (side_menu) {
    default:
        pop();
        return;
    
    case "settings":
        title = "Settings";
        textAlign(LEFT, TOP);
        textFont(fonts[2]);
        text("Theme", 722, 32 + (0*GAP_MULTI) - scroll);
        text("Viz style", 722, 32 + (1*GAP_MULTI) - scroll);
        text("Meter decay rate", 860, 32 + (1*GAP_MULTI) - scroll);
        text("Time unit", 722, 32 + (2*GAP_MULTI) - scroll);
        text("Time display", 860, 32 + (2*GAP_MULTI) - scroll);
        text("Note names", 722, 32 + (3*GAP_MULTI) - scroll);
        text("Note accidentals", 860, 32 + (3*GAP_MULTI) - scroll);
        text("Default soundfont", 722, 32 + (4*GAP_MULTI) - scroll);
        text("Autoload SF with same name as MIDI", 722, 32 + (5*GAP_MULTI) - scroll);
        text("Adding folder to queue is recursive", 722, 32 + (6*GAP_MULTI) - scroll);
        text("Point interpolation (sounds crispy)", 722, 32 + (7*GAP_MULTI) - scroll);
        textFont(fonts[0]);
        text(p_default_soundfont, 766, 48 + (4*GAP_MULTI) - scroll, 260, 24);
        buttons_theme.redraw();
        buttons_visualizer.redraw();
        buttons_decay.redraw();
        buttons_time1.redraw();
        buttons_time2.redraw();
        buttons_notes1.redraw();
        buttons_notes2.redraw();
        b_browse_p_soundfont.redraw();
        b_check_autoload.redraw();
        b_check_recursive.redraw();
        b_check_interpolation.redraw();
        scroll_length = 48 + 7 * GAP_MULTI;
        break;
    
    case "messages":
        title = "Message history";
        textAlign(LEFT, BOTTOM);
        textFont(fonts[0]);
        text(wrap_line(player.history_text_messages, 46), 724, 396);
        scroll_length = 0;
        break;

    case "metadata":
        title = "File metadata";
        textAlign(LEFT, TOP);
        if (player.playing_state == -1) {
            textFont(fonts[1]);
            text("Nothing playing!", 722, 32);
            scroll_length = 0;
            break;
        }
        stroke(t.theme[0]);
        fill(t.theme[1]);
        rect(722, 32 - scroll, player.gm_kind == 0 ? 79 : 120, 19, 6, 0, 0, 0);
        fill(t.theme[2]);
        rect(842, 32 - scroll, 159, 19, 0, 6, 0, 0);
        rect(722, 51 - scroll, 279, 19, 0, 0, 6, 6);
        //line(843, 32 - scroll, 843, 51 - scroll);
        line(922, 32 - scroll, 922, 51 - scroll);
        fill(t.theme[4]);
        textFont(fonts[2]);
        textAlign(RIGHT, TOP);
        text(floor(player.tempo), 761, 37 - scroll);
        textAlign(CENTER, TOP);
        if (player.gm_kind == 0) {
            textFont(fonts[1]);
            fill(t.theme[0]);
            line(801, 32 - scroll, 843, 32 - scroll);
            line(810, 35 - scroll, 833, 48 - scroll);
            line(833, 35 - scroll, 810, 48 - scroll);
            text("GM", 822, 37 - scroll);
        }
        else {
            text("GM" + (player.gm_kind == 2 ? "2" : ""), 822, 37 - scroll);
            textFont(fonts[1]);
            fill(t.theme[0]);
            line(801, 32 - scroll, 801, 51 - scroll);
        }
        text(player.key_signature, 882, 37 - scroll);
        text(player.time_signature, 961, 37 - scroll);
        textAlign(LEFT, TOP);
        textFont(fonts[0]);
        text(player.manufacturer, 728, 57 - scroll);
        int i = 0;
        boolean should_show_sf_map = player.system_synth && !player.sf_metadata_map.isEmpty();
        int separator_offset = 2;
        try {
            for (Entry<String, String> pair : player.metadata_map.entrySet()) {
                String v = pair.getValue().trim();
                if (v == null || v.isEmpty()) continue;
                textFont(fonts[2]);
                text(pair.getKey(), 722, 80 + (i*38) - scroll);
                textFont(fonts[0]);
                text(v, 738, (v.length() > 32 ? 94 : 96) + (i*38) - scroll, 260, 24);
                i++;
                separator_offset = (v.length() > 32 ? 6 : 0);
            }
            if (should_show_sf_map) {
                stroke(t.theme[1]);
                float line_y = 77 + (i*38) - scroll + separator_offset;
                line(738, line_y, 986, line_y);
                for (Entry<String, String> pair : player.sf_metadata_map.entrySet()) {
                    String v = pair.getValue().trim();
                    if (v == null || v.isEmpty()) continue;
                    textFont(fonts[2]);
                    text(pair.getKey(), 722, 90 + (i*38) - scroll);
                    textFont(fonts[0]);
                    text(v, 738, (v.length() > 32 ? 104 : 106) + (i*38) - scroll, 260, 24);
                    i++;
                }
            }
        }
        catch (ConcurrentModificationException cme) {
            println("cme on metadata map");
        }
        fill(t.theme[4]);
        text("BPM", 767, 39 - scroll);
        scroll_length = (i * 38) + 48 + (should_show_sf_map ? 10 : 0);
        break;
    }
    
    fill(t.theme[1]);
    stroke(t.theme[1]);
    strokeWeight(3);
    rect(716, 0, 298, 24);
    noFill();
    rect(716, 24, 298, 398);
    /*strokeWeight(1);
    stroke(t.theme[3]);
    line(1009, 26, 1009, 417);
    line(718, 417, 1009, 417);
    stroke(t.theme[0]);
    line(718, 25, 1009, 25);
    line(718, 25, 718, 417);*/
    noStroke();
    fill(t.theme[4]);
    textAlign(CENTER, CENTER);
    textFont(fonts[4]);
    text(title, 860, 12);
    
    if (scroll_length > 388) {
        float scrollbar_height = (382 / scroll_length * 382);
        float scrollbar_y = constrain(map(scroll, 0.0, scroll_length - 382, 32, 416-scrollbar_height), 32, 416-scrollbar_height);
        noStroke();
        fill(t.theme[0]);
        rect(1006, scrollbar_y, 2, scrollbar_height);
    }
    
    pop();
    b_collapse.redraw();
}


void check_side_menu_buttons(int mButton) {
    if (mButton == LEFT) {
        if (b_collapse.collided() && expanded) {
            set_side_menu("");
        }
        if (side_menu == "settings") {
            if (b_browse_p_soundfont.collided()) {
                chooser.setFileFilter(new FileNameExtensionFilter("Instrument patch files", "sf2", "dls"));
                if (chooser.showOpenDialog(frame) == JFileChooser.APPROVE_OPTION) {
                   save_p("sf path", chooser.getSelectedFile().getPath());
                }
            }
            if (b_check_autoload.collided()) save_p("autoload sf", !p_autoload_sf);
            if (b_check_recursive.collided()) save_p("recursive folder", !p_recursive_folder);
            if (b_check_interpolation.collided()) save_p("point interpolation", !p_point_interpolation);
            
            Button setting_b = buttons_theme.get_collided();
            if (setting_b != null) save_p("theme", setting_b.label);
            setting_b = buttons_visualizer.get_collided();
            if (setting_b != null && !setting_b.label.equals(p_visualizer)) save_p("viz style v2", setting_b.label);
            setting_b = buttons_decay.get_collided();
            if (setting_b != null) save_p("meter decay", setting_b.label);
            setting_b = buttons_time1.get_collided();
            if (setting_b != null) save_p("ticks timer", setting_b.label == "ticks");
            setting_b = buttons_time2.get_collided();
            if (setting_b != null) save_p("remaining timer", setting_b.label == "Remain");
            setting_b = buttons_notes1.get_collided();
            if (setting_b != null) save_p("note name kind", setting_b.label);
            setting_b = buttons_notes2.get_collided();
            if (setting_b != null) save_p("note accidental kind", setting_b.label);
        }
    }
    
    else if (mButton == RIGHT) {
        if (side_menu == "settings" && b_browse_p_soundfont.collided()) save_p("sf path", "");
    }
}


void update_settings_buttons() {
    buttons_theme.toggle_one_button(p_theme);
    buttons_visualizer.toggle_one_button(p_visualizer);
    buttons_decay.toggle_one_button(p_decay_rate);
    buttons_time1.toggle_one_button(p_ticks_instead_of_minsec ? "ticks" : "m:ss");
    buttons_time2.toggle_one_button(p_remaining_instead_of_elapsed ? "Remain" : "Elapse");
    buttons_notes1.toggle_one_button(p_note_name);
    buttons_notes2.toggle_one_button(p_note_accidental);
    b_check_autoload.set_pressed(p_autoload_sf);
    b_check_recursive.set_pressed(p_recursive_folder);
    b_check_interpolation.set_pressed(p_point_interpolation);
}
