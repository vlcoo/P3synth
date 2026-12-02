import java.io.*;
import java.util.Map.*;
import java.util.List;
import java.awt.*;
import java.awt.Frame;
import processing.awt.PSurfaceAWT;
import java.awt.datatransfer.DataFlavor;
import java.awt.datatransfer.UnsupportedFlavorException;
import java.awt.dnd.*;
import javax.swing.JFileChooser;
import javax.swing.JOptionPane;
import javax.swing.filechooser.FileNameExtensionFilter;
import java.util.Locale;

final processing.core.PApplet PARENT = this;
final float VERCODE = 30.00;
final float OVERALL_VOL = 0.8;
final float HIRES_MULT = 2;

String process_id = "p3synth-newly";
Frame frame;
String osname;
Player player;
LabsModule win_labs;
PlaylistModule win_plist;
/*DnDMidListener dnd_mid;
DnDSfListener dnd_sf;*/
PlayerDropper dnd;
PImage[] logo_anim;
PImage[] osc_type_textures;
PImage midi_program_icon;
PImage logo_icon;
PFont[] fonts;
SoundFile[] samples;
ThemeEngine t;
boolean is_newbie;
ButtonToolbar media_buttons;
ButtonToolbar setting_buttons;
Button b_labs;
Button curr_mid_pressed;
/*WaitingDialog dialog_meta_msgs;
Form dialog_settings;*/
boolean show_key_hints = false;
boolean key_control = false;
boolean hi_res = false;
boolean low_frate = false;
int frame_height;
boolean expanded = false;
String popup = "";
int popup_time = -1;
JFileChooser chooser;

static {
    System.setProperty("sun.java2d.uiScale", "1.00");
}


void settings() {
    if (setup_process_lock()) {
        System.exit(0);
        return;
    }
    
    size(724, 420);
    
    // i think this only works on windows lol
    Thread.setDefaultUncaughtExceptionHandler(new Thread.UncaughtExceptionHandler() {
        @Override
        public void uncaughtException(Thread t, Throwable e) {
            //ui.showException("Please restart P3synth.", "An error occured", new Exception(e));
        }
    });
}


void setup() {
    t = new ThemeEngine();
    surface.setTitle("P3synth");
    frame = ( (PSurfaceAWT.SmoothCanvas)surface.getNative() ).getFrame();
    // frame.setSize(new Dimension(724, 460));
    frame_height = frame.getSize().height;
    frame.addWindowListener(new java.awt.event.WindowAdapter() {
        public void windowClosing(java.awt.event.WindowEvent windowEvent) {
            player.quit_all();
            print("Closed");
        }
    });
    
    setup_images();
    setup_buttons();
    setup_config();
    setup_fonts();
    setup_alt_resources();
    chooser = new JFileChooser();
    
    player = new Player();
    dnd = new PlayerDropper(this, DropperType.Player);
    dnd.setDefaultActions(DnDConstants.ACTION_MOVE);
    frame.setDropTarget(dnd);
    
    /*SDrop drop = new SDrop(PARENT);
    dnd_mid = new DnDMidListener();
    dnd_sf = new DnDSfListener();
    drop.addDropListener(dnd_mid);
    drop.addDropListener(dnd_sf);*/
    
    
    if (prefs.getBoolean("media keys", false)) {
        try {
            GlobalScreen.registerNativeHook();
            GlobalScreen.addNativeKeyListener(new MediaKeysListener());
        }
        catch (NativeHookException nhe) {
            println("nhe on media keys");
        }
    }
    
    if (is_newbie) {
        popup = "Welcome! New user\nconfig has been created.";
        /*ui.showInfoDialog(
            "Welcome! Please check your audio levels.\n\n" +
            
            "Feel free to check the usage guide via the HELP button.\n",
        "Hello");
        if (new File("P3synth config").exists()) ui.showWarningDialog(
            "This version uses a new settings backend, and the old config file will be ignored!\n" +
            "It's recommended to delete the 'P3synth config' file from the executable's directory.",
        "Settings conflict");*/
        prefs.putBoolean("new user", false);
    }
    
    request_media_buttons_refresh();
    //redraw_all();
    
    if (args != null && args.length > 0) {
        player.vu_anim_val = -1.0;
        try_play_from_args(args.length > 1 ? args[1] : "", args[0]);
    }
    
    beginDiscordActivity();
}


void exit() {
    DiscordRPC.discordShutdown();
    store_control_memory();
    
    super.exit();
}
    

double div = 4;
void draw() {
    updateDiscordActivity();
    if (!frame.isVisible()) return;
    
    if (t.is_extended_theme) gradientRect(0, 0, width, frame_height, (int) t.theme[2], t.theme[5], 0, this);
    else background(t.theme[2]);
    
    media_buttons.redraw();
    setting_buttons.redraw();
    b_labs.redraw_at_pos(353, player.disp.POS_Y_POSBAR + 7);
    player.redraw();
    
    if (player.playing_state == 1) {
        int n = (int) (player.seq.getTickPosition() / (player.midi_resolution/div)) % 8;
        image(logo_anim[abs(n)], 311, 10);
    }
    else {
        image(logo_anim[0], 311, 10);
        if (player.vu_anim_val >= 0.0) {
            player.vu_anim_step();
        }
    }
    
    if (popup != "") {
        var pX = 202;
        var pY = 166;
        var alpha = 255.0;
        
        if (popup_time > 0) {
            popup_time--;
            alpha = map(popup_time, 10, 0, 255.0, 0.0);
        }
        else if (popup_time == 0) {
            popup_time = -1;
            popup = "";
            alpha = 0.0;
        }
        
        push();
        noStroke();
        fill(0xa0000000, alpha);
        rect(pX + 8, pY + 8, 320, 50);
        fill(t.theme[2], alpha);
        stroke(t.theme[1], alpha);
        strokeWeight(2);
        rect(pX, pY, 320, 50);
        fill(t.theme[0], alpha);
        textFont(fonts[2]);
        textAlign(CENTER, CENTER);
        text(popup, 362, 192);
        pop();
    }
    
    if (dnd.draggedKind != "") player.custom_info_msg = "OK! (" + dnd.draggedKind + ")";
    else player.custom_info_msg = "";
    
    /*if (dnd_mid.draggedOnto) player.custom_info_msg = "OK! (Audio file)";
    else if (dnd_sf.draggedOnto) player.custom_info_msg = "OK! (MIDI Soundfont)";
    else player.custom_info_msg = "";*/
}


boolean setup_process_lock() {
    try {
        JUnique.acquireLock(process_id, new MessageHandler() {
            public String handle(String message) {
                if (!message.equals("")) {
                    String[] split_msg = message.split("\n");
                    try_play_from_args(split_msg.length > 1 ? split_msg[1] : "", split_msg[0]);
                }
                else {
                    frame.toFront();
                    frame.setState(Frame.NORMAL);
                }
                return "gotcha";
            }
        });
    }
    catch (AlreadyLockedException ale) {
        String msg_to_send = "";
        if (args != null && args.length > 0) msg_to_send = args[0] + "\n" + (args.length > 1 ? args[1] : "");
        if (JUnique.sendMessage(process_id, msg_to_send).equals("gotcha")) {
            return true;
        }
        else JUnique.releaseLock(process_id);
    }
    
    return false;
}


void setup_alt_resources() {
    samples = new SoundFile[4];
    for (int i = 1; i <= samples.length; i++) {
        samples[i-1] = new SoundFile(PARENT, "samples/" + i + ".wav");
    }
    
    key_transforms.put("Major", new int[] {-1, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1});
    key_transforms.put("Minor", new int[] {-1, 0, -1, 0, 0, 0, 0, -1, 0, 0, 0, 0});
    key_transforms.put("Natural minor (Aeolian)", new int[] {-1, 0, -1, 0, 0, 0, 0, -1, 0, 0, 0, 0});
    key_transforms.put("Lydian", new int[] {0, 1, 0, 0, 0, 0, 1, 0, 1, 0, 0, 1});
    key_transforms.put("Mixolydian", new int[] {0, 0, -1, 0, 0, 0, 1, 0, 0, 0, 0, 1});
    key_transforms.put("Dorian", new int[] {0, 0, -1, 0, 0, 0, 0, -1, 0, 0, 0, 1});
    key_transforms.put("Phrygian", new int[] {-1, 0, -1, 0, 0, -1, 0, -1, 0, 0, 0, 0});
    key_transforms.put("Locrian", new int[] {-1, 0, -1, 0, 0, -1, 0, -1, 0, 0, -1, 0});
    key_transforms.put("Monotonic", new int[] {6, 5, 4, 3, 2, 1, 0, -1, -2, -3, -4, -5});
    key_transforms.put("Reversed", new int[] {12, 10, 8, 6, 4, 2, 0, -2, -4, -6, -8, -10});
    key_transforms.put("** Restore original", new int[] {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0});
}


void setup_images() {
    logo_anim = new PImage[8];
    for (int i = 0; i < 8; i++) {
        PImage img = loadImage("graphics/logo" + i + ".png");
        logo_anim[i] = img;
    }
    
    osc_type_textures = new PImage[6];
    for (int i = -1; i < 5; i++) {
        PImage img = loadImage("graphics/osc_" + i + ".png");
        osc_type_textures[i+1] = img;
    }
    midi_program_icon = loadImage("graphics/midi_program.png");
    
    logo_icon = loadImage("graphics/icon.png");
    surface.setIcon(logo_icon);
}


void setup_fonts() {
    fonts = new PFont[6];
    fonts[0] = loadFont("TerminusTTF-12.vlw");
    fonts[1] = loadFont("TerminusTTF-14.vlw");
    fonts[2] = loadFont("TerminusTTF-Bold-14.vlw");
    fonts[3] = loadFont("TerminusTTF-Bold_Italic-14.vlw");
    fonts[4] = loadFont("AtariST8x16SystemFont-16.vlw");
    fonts[5] = fonts[4];
}


void setup_buttons() {
    Button b1 = new Button(12, 376, "previous", "Replay");
    b1.set_key_hint("Home");
    Button b2 = new Button("stop", "Stop");
    b2.set_key_hint("End");
    Button b3 = new Button("pause", "Pause");
    b3.set_key_hint("Space");
    Button[] buttons_ctrl = {b1, b3, b2};
    media_buttons = new ButtonToolbar(160, 16, 1.4, 0, buttons_ctrl);
    
    b1 = new Button("question", "About");
    //b1.set_key_hint("F1");
    b2 = new Button("settings", "Config");
    b2.set_key_hint("F2");
    //b3 = new Button("update", "Update");
    Button[] buttons_set = {b2, b1};
    setting_buttons = new ButtonToolbar(464, 16, 1.4, 0, buttons_set);
    
    b_labs = new Button(353, 390, "caret-down", "Labs");
    b_labs.w = 15;
    b_labs.h = 15;
    b_labs.set_key_hint("F3");
}


void setup_media_keys() {
    /*ui.showInfoDialog("Global media keys have been enabled.\nPlease follow this wizard to assign the correct keys.", "Setting up media keys");
    mk_setup = "play";
    ui.showInfoDialog("PRESS PLAY KEY NOW, then click OK.\nDon't worry if the PLAY and PAUSE is the same key for you.", "Setting up media keys");
    mk_setup = "pause";
    ui.showInfoDialog("PRESS PAUSE KEY NOW, then click OK.\nDon't worry if the PLAY and PAUSE is the same key for you.", "Setting up media keys");
    mk_setup = "back";
    ui.showInfoDialog("PRESS BACK/PREVIOUS SONG KEY NOW, then click OK.", "Setting up media keys");
    mk_setup = "forward";
    ui.showInfoDialog("PRESS FORWARD/NEXT SONG KEY NOW, then click OK.", "Setting up media keys");
    mk_setup = "stop";
    ui.showInfoDialog("PRESS STOP KEY NOW, then click OK.", "Setting up media keys");
    
    ui.showInfoDialog("Done. This will apply after a program restart.", "Finished setting");
    mk_setup = "";*/
}


void request_media_buttons_refresh() {
    if (player == null) return;
    
    media_buttons.get_button("Pause").set_pressed(player.playing_state == 0);
    media_buttons.get_button("Stop").set_pressed(player.playing_state == -1);
}


void toggle_labs_win() {
    if (win_labs == null) {
        cursor(WAIT);
            win_labs = new LabsModule(frame);
            String[] args = {""};
            runSketch(args, win_labs);
        cursor(ARROW);
    }
    else {
        if (win_labs.isLooping()) {
            win_labs.selfFrame.setVisible(false);
            win_labs.noLoop();
        }
        else {
            win_labs.selfFrame.setVisible(true);
            win_labs.loop();
        }
    }
    
    win_labs.reposition();
    b_labs.set_pressed(!b_labs.pressed);
}


void toggle_playlist_win() {
    if (win_plist == null) {
        cursor(WAIT);
        win_plist = new PlaylistModule(frame, this);
        String[] args = {""};
        runSketch(args, win_plist);
        cursor(ARROW);
    }
    else {
        if (win_plist.isLooping()) {
            win_plist.selfFrame.setVisible(false);
            win_plist.noLoop();
        }
        else {
            win_plist.selfFrame.setVisible(true);
            win_plist.loop();
        }
    }
    
    win_plist.reposition();
    /*if (player != null && win_plist.isLooping()) {
        player.seq.setLoopCount(0);
        player.disp.b_loop.set_pressed(false);
    }*/
}


void toggle_expanded() {
    expanded = !expanded;
    windowResize(expanded ? 980 : 724, 420);
    popup = "Window size changed";
    popup_time = 120;
}


void set_small_height(boolean how) {
    frame.setSize(new Dimension(724, how ? 180 : 460));
    frame_height = frame.getSize().height;
}


void keyPressed() {
    if (keyCode == ALT) {        // ALT
        show_key_hints = true;
    }
    
    if (keyCode == CONTROL) {
        key_control = true;
    }
    
    if (keyCode == 120) {        // F9
        toggle_expanded();
    }
    
    if (key == ' ') {
        if (player.playing_state == -1) return;
        Button b = media_buttons.get_button("Pause");
        player.set_playing_state( b.pressed ? 1 : 0 );
    }
    
    else if (key == 'o') {
        /*File file = ui.showFileSelection("MIDI files", "mid", "midi");
        try_play_file(file);*/
        chooser.setFileFilter(new FileNameExtensionFilter("MIDI files", "mid", "midi"));
        if (chooser.showOpenDialog(frame) == JFileChooser.APPROVE_OPTION) {
            cursor(WAIT);
            try_play_file(chooser.getSelectedFile());
            cursor(ARROW);
        }
    }
    
    else if (key == 'l') {
        if (player.seq == null) return;
        
        int n = player.disp.b_loop.pressed ? 0 : 64;
        player.seq.setLoopCount(n);
        player.disp.b_loop.set_pressed(!player.disp.b_loop.pressed);
    }
    
    else if (key == 'm') {
        //ui.showTableImmutable(player.get_metadata_table(), Arrays.asList("Parameter", "Value"), "Files' metadata");
        popup = "NOT IMPLEMENTED";
        popup_time = 120;
    }
    
    else if (key == 'n') {
        /*if (dialog_meta_msgs != null) dialog_meta_msgs.close();
        dialog_meta_msgs = ui.showWaitingDialog(
            "These are lyrics, comments, or other text in the MIDI file.",
            "Meta message history", player.history_text_messages
        );*/
        popup = "NOT IMPLEMENTED";
        popup_time = 120;
    }
    
    else if (key == 's') {
        chooser.setFileFilter(new FileNameExtensionFilter("Instrument patch files", "sf2", "dls"));
        if (chooser.showOpenDialog(frame) == JFileChooser.APPROVE_OPTION) {
            cursor(WAIT);
            try_load_sf(chooser.getSelectedFile());
            cursor(ARROW);
        }
    }
    
    else if (keyCode == 112) {        // F1
        
    }
    
    else if (keyCode == 113) {
        open_config_dialog();
    }
    
    else if (keyCode == 114) {        // F3
        toggle_labs_win();
    }
    
    else if (keyCode == 115) {        // F4
        cursor(WAIT);
        player.set_seq_synth(!player.system_synth);
        cursor(ARROW);
    }
    
    else if (keyCode == 116) {        // F5
        toggle_playlist_win();
    }
    
    else if (keyCode == 36) {        // HOME
        player.reload_curr_file(false);
    }
    
    else if (keyCode == 35) {        // END
        if (player.playing_state == -1) return;
        player.set_playing_state(-1);
        if (win_plist != null) win_plist.set_current_item(-1);
    }
    
    if (win_plist != null) {
        if (keyCode == 33) {        // PGUP
            win_plist.previous();
        }
        
        else if (keyCode == 34) {        // PGDOWN
            win_plist.next();
        }
    }
    
    if (player.playing_state != -1) {
        if (keyCode == LEFT) {
            player.seq.setMicrosecondPosition(player.seq.getMicrosecondPosition() - 2500000);
        }
        
        else if (keyCode == RIGHT) {
            player.seq.setMicrosecondPosition(player.seq.getMicrosecondPosition() + 2500000);
        }
    }
    
    if (Character.isDigit(key)) {
        int chan = Integer.parseInt(String.valueOf(key)) - 1;
        if (chan == -1) chan = 9;
        player.set_channel_muted(!player.channels[chan].silenced, chan);
    }
}


void keyReleased() {
    show_key_hints = false;
    key_control = false;
}


void mousePressed() {
    if (popup != "") popup_time = 10;
    
    for (Button b : media_buttons.buttons.values()) {
        if (b.icon_filename.equals("pause") || b.icon_filename.equals("stop")) continue;
        if (b.collided()) curr_mid_pressed = b;
    }
    for (Button b : setting_buttons.buttons.values()) {
        if (b.collided()) curr_mid_pressed = b;
    }
    if (player.disp.b_metadata.collided()) curr_mid_pressed = player.disp.b_metadata;
    else if (player.disp.b_prev.collided()) curr_mid_pressed = player.disp.b_prev;
    else if (player.disp.b_next.collided()) curr_mid_pressed = player.disp.b_next;
    
    if (curr_mid_pressed != null) curr_mid_pressed.set_pressed(true);
    else if (player != null) {
        player.vgm_disp.check_buttons(mouseButton);
        if (player.mod_disp != null) player.mod_disp.check_buttons(mouseButton);
    }
}


void mouseReleased() {
    show_key_hints = false;
    if (curr_mid_pressed != null) {
        curr_mid_pressed.set_pressed(false);
        curr_mid_pressed = null;
    }
    
    if (mouseButton == LEFT) {
        if(media_buttons.collided("Stop")) {
            if (player.playing_state == -1) return;
            player.set_playing_state(-1);
            if (win_plist != null) win_plist.set_current_item(-1);
        }
        
        else if(media_buttons.collided("Pause")) {
            if (player.playing_state == -1) return;
            Button b = media_buttons.get_button("Pause");
            player.set_playing_state( b.pressed ? 1 : 0 );
        }
        
        else if(media_buttons.collided("Replay")) {
            player.reload_curr_file(false);
        }
        
        else if(setting_buttons.collided("Config")) {
            open_config_dialog();
        }
        
        else if(setting_buttons.collided("About")) {
            popup = String.format(Locale.US, "P3synth v%.02f\nvlcoo.net", VERCODE);
        }
        
        else if(player.disp.collided_metamsg_rect() && player != null) {
            /*if (dialog_meta_msgs != null) dialog_meta_msgs.close();
            dialog_meta_msgs = ui.showWaitingDialog(
                "These are lyrics, comments, or other text in the MIDI file.",
                "Meta message history", player.history_text_messages
            );*/
            popup = "NOT IMPLEMENTED";
            popup_time = 120;
        }
        
        else if(setting_buttons.collided("Update")) {
            cursor(WAIT);
            //WaitingDialog wd = ui.showWaitingDialog("Checking for updates...", "Please wait");
            float v = check_if_newer_ver();
            cursor(ARROW);
            //wd.close();
            
            if (v > 0 && JOptionPane.showConfirmDialog(frame, "There is a newer release available. Download it?", "Update", JOptionPane.YES_NO_OPTION) == 0) {
                download_latest_ver();
            }
        }
        
        else if(b_labs.collided()) {
            toggle_labs_win();
        }
        
        else if (player.disp.collided_sfload_rect()) {
            if (!player.system_synth && player.sf_filename.equals("Default") && !prefs.getBoolean("dismiss sf tip", false)) {
                popup = "Tip: drag and drop a\nsoundfont file to load it!";
                prefs.putBoolean("dismiss sf tip", true);
            }
            cursor(WAIT);
            player.set_seq_synth(!player.system_synth);
            cursor(ARROW);
        }
        
        else if (player.disp.collided_queue_rect()) {
            toggle_playlist_win();
        }
    }
    
    else if (mouseButton == RIGHT) {
        if(media_buttons.collided("Replay")) {
            player.reload_curr_file(true);
        }
    }
    
    player.disp.check_buttons(mouseButton);
    player.check_chan_disp_buttons(mouseButton);   // check for any presses on the channel display
}


void mouseDragged() {
    if (mouseButton == LEFT) {
        player.disp.check_buttons(mouseButton, true);
    }
}


void mouseMoved() {
    if (player.disp.collided_sfload_rect() ||
        player.disp.collided_metamsg_rect() ||
        player.disp.collided_queue_rect() ||
        player.disp.collided_posbar()
    ) cursor(HAND);
    else cursor(ARROW);
}


// this doesn't stand for dungeons and dragons
/*
class DnDMidListener extends DropListener {
    boolean draggedOnto = false;
    int PADDING = 64;
    
    DnDMidListener() {
        setTargetRect(PADDING, PADDING, width-PADDING*2, height-PADDING*2);
    }
    
    void dropEnter() {
        draggedOnto = true;
    }
    
    void dropLeave() {
        draggedOnto = false;
    }
    
    void dropEvent(DropEvent e) {
        cursor(WAIT);
        if (try_play_file(e.file())) {
            media_buttons.get_button("Pause").set_pressed(false);
        }
        cursor(ARROW);
    }
}


class DnDSfListener extends DropListener {
    boolean draggedOnto = false;
    int PADDING = 64;
    
    DnDSfListener() {
        setTargetRect(width-138, 8, 106, 48);
    }
    
    void dropEnter() {
        draggedOnto = true;
    }
    
    void dropLeave() {
        draggedOnto = false;
    }
    
    void dropEvent(DropEvent e) {
        cursor(WAIT);
        try_load_sf(e.file());
        cursor(ARROW);
    }
}
*/

enum DropperType {
    Player, Playlist
}

class PlayerDropper extends DropTarget {
    DropperType type;
    PApplet win;
    String draggedKind = "";
    
    public PlayerDropper(PApplet parent, DropperType dropperType) {
        win = parent;
        type = dropperType;
    }
    
    @Override
    public void dragEnter(DropTargetDragEvent dtde) {
        try {
            var list = (List<File>) dtde.getTransferable().getTransferData(DataFlavor.javaFileListFlavor);
            if (list.size() == 1) {
                File f = list.get(0);
                if (f.isDirectory()) draggedKind = replace_playlist_folder ? "Play folder" : "Queue folder";
                else {
                    if (file_is_extension(f, mid_extensions)) {
                        switch (type) {
                            case Player:
                                draggedKind = "Play MIDI";
                                break;
                            case Playlist:
                                draggedKind = "Queue file";
                                break;
                        }
                    }
                    else if (file_is_extension(f, sf_extensions)) draggedKind = "Load Soundfont";
                }
            }
            else if (list.size() > 1) {
                draggedKind = "Queue multiple files";
            }
        } catch (UnsupportedFlavorException e) {
            draggedKind = "";
        } catch (IOException e) {
            draggedKind = "";
        }
    }
    
    @Override
    public void dragOver(DropTargetDragEvent dtde) {
        if (draggedKind == "") dtde.rejectDrag();
    }

    @Override
    public void dragExit(DropTargetEvent dte) {
        draggedKind = "";
    }
    
    @Override
    public void drop(DropTargetDropEvent dtde) {
        dtde.acceptDrop(DnDConstants.ACTION_MOVE);
        popup = "";
        try {
            var list = (List<File>) dtde.getTransferable().getTransferData(DataFlavor.javaFileListFlavor);
            if (list.size() == 1) {
                win.cursor(WAIT);
                File f = list.get(0);
                if (f.isDirectory()) {
                    if (win_plist == null || !win_plist.selfFrame.isVisible()) toggle_playlist_win();
                    win_plist.try_add_file(f, false);
                }
                else {
                    if (file_is_extension(f, mid_extensions)) {
                        switch (type) {
                            case Player:
                                if (try_play_file(f)) media_buttons.get_button("Pause").set_pressed(false);
                                break;
                            case Playlist:
                                if (win_plist == null || !win_plist.selfFrame.isVisible()) toggle_playlist_win();
                                win_plist.try_add_file(f, false);
                                break;
                        }
                    }
                    
                    else if (file_is_extension(f, sf_extensions) && try_load_sf(f)) {
                    }
                    
                    else {
                        popup = "Unsupported! Only MIDIs,\nSF2s and DLSs, please.";
                    }
                }
                win.cursor(ARROW);
            }
            else if (list.size() > 1) {
                if (win_plist == null || !win_plist.selfFrame.isVisible()) toggle_playlist_win();
                win_plist.try_add_files(list);
            }
        } catch (UnsupportedFlavorException e) {
            popup = "Not a file!";
        } catch (IOException e) {
            popup = "Unreadable file!";
        }
        dtde.dropComplete(true);
        draggedKind = "";
    }
}


boolean try_play_file(File selection, boolean invoked_from_playlist) {
    if (selection != null) {
        String s = selection.getAbsolutePath();
        String response = player.play_file(s);
        
        if (!response.equals("")) {
            popup = "Can't play!\n" + response;
            return false;
        }
        if (player.vu_anim_val >= 0.0) player.vu_anim_val = -1.0;
        if (!invoked_from_playlist && win_plist != null) win_plist.set_current_item(-1);
        return true;
    }
    return false;
}


boolean try_play_file(File selection) {
    return try_play_file(selection, false);
}


boolean try_load_sf(File selection) {
    if (selection != null) {
        String response = player.load_soundfont(selection);
        
        if (!response.equals("")) {
            popup = "Can't load!\n" + response;
            return false;
        }
        return true;
    }
    return false;
}


void try_play_from_args(String sf, String mid) {
    if (!sf.equals("")) try_load_sf(new File(sf));
    try_play_file(new File(mid));
}
