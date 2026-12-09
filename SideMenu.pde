String side_menu = "metadata";
Button b_collapse;
float scroll = 0;
float scroll_target = 0;
float scroll_length = 0;
java.util.List menus_need_scrolling = Arrays.asList("metadata", "settings");


void setup_side_menu() {
    b_collapse = new Button(721, 4, "caret-left", "");
    b_collapse.w = 15;
    b_collapse.h = 15;
    b_collapse.shortcut = "F9";
}


void draw_side_menu() {
    float scroll_lerp_diff = scroll_target - scroll;
    if (scroll_lerp_diff > SCROLL_LERP_QUICKNESS/2) {
        scroll += SCROLL_LERP_QUICKNESS * abs(scroll_lerp_diff/2);
    }
    else if (scroll_lerp_diff < -SCROLL_LERP_QUICKNESS/2) {
        scroll -= SCROLL_LERP_QUICKNESS * abs(scroll_lerp_diff/2);
    }
    
    var title = "";
    push();
    fill(t.theme[0]);
    noStroke();
    
    switch (side_menu) {
    default:
        pop();
        return;
    
    case "settings":
        textAlign(LEFT, TOP);
        title = "Settings";
        textFont(fonts[1]);
        text("sorry nothing", 720, 28);
        scroll_length = 0;
        break;
    
    case "messages":
        textAlign(LEFT, BOTTOM);
        title = "Message history";
        textFont(fonts[0]);
        text(player.history_text_messages, 724, 396);
        scroll_length = 0;
        break;

    case "metadata":
        textAlign(LEFT, TOP);
        title = "File metadata";
        if (player.playing_state == -1) {
            textFont(fonts[1]);
            text("Nothing playing!", 722, 32);
            scroll_length = 0;
            break;
        }
        var metadata = player.get_metadata_table();
        for (int i = 0; i < metadata.length; i++) {
            var k = metadata[i][0];
            var v = metadata[i][1];
            k = k == null ? "?" : k;
            v = v == null ? "?" : v;
            textFont(fonts[2]);
            text(k, 722, 32 + (i*38) - scroll);
            textFont(fonts[0]);
            text(v, 738, (v.length() > 32 ? 46 : 48) + (i*38) - scroll, 260, 24);
        }
        scroll_length = (metadata.length * 38);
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
            set_expanded(false);
        }
    }
}
