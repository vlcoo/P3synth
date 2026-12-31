![P3synth](data/graphics/logo.png)

A cross-platform MIDI file player and visualisation program created with Processing 4.
Supports playback of .mid and .kar files, with super simple .sf2 and .dls loading if you want it to sound different.

### Quickstart
Get the executable JAR file from the [releases](https://github.com/vlcoo/P3synth/releases/latest) page. You will need Java 17 or newer! There's also a build for Windows that's got the runtime bundled in case you just want an .exe.

Upon opening, simply drag and drop a MIDI or Soundfont file onto it to begin! This program also supports command line args and Open With associations.

![Preview1](https://raw.githubusercontent.com/vlcoo/vlcoo.github.io/main/assets/p3synth_pic_expand.png)

### Source code
The project is a plain old Processing 4 sketch folder. Clone the repo and open P3synth.pde in your PDE. You'll have to install these libraries:
- Sound 2.4.0+

The `code` folder has some extra dependencies that you don't need to worry about.

The `old-java8` branch is the legacy codebase that was written in Processing 3. It's deprecated and hasn't been updated since version 23.35 of P3synth!

### Features
- Fallback oscillator-based synthesizer in case you don't have any soundfonts.
- See the state of each of the 16 channels: notes, velocity, volume, pitchbend, pan, instrument...
- Beat-snapped looping.
- View metadata and real-time lyrics in the song.
- Add folders and songs to a playlist for autoplay.
- Automatic loading of Soundfonts that sit next to the MIDI file you're playing.
- Export MIDI files to WAV (experimental).
- The UI looks charming and is all human-made :]

![Preview2](https://raw.githubusercontent.com/vlcoo/vlcoo.github.io/main/assets/p3synth_pic_other.png)
