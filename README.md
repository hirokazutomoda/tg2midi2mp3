# TuxGuitar to MIDI and MP3

Convert TuxGuitar 1.5 scores to MIDI, or render a full mix and a channel 10 drum solo for each song. Each MP3 pair starts together and has the same duration.

## Batch conversion

Put your `.tg` files directly in `input/`. From the folder containing the scripts, run

```bash
(cd input && bash ../batch.sh)
```

The script scans the current directory for lowercase `.tg` files. Each run creates a fresh `input/mp3.XXXXXXXX/` folder and prints its path. Open `sources.txt` there to match each numbered pair to its original filename, including Japanese names.

| File | Contents |
| --- | --- |
| `song_01_full.mp3` | All instruments |
| `song_01_drums.mp3` | MIDI channel 10 only |
| `sources.txt` | Song numbers and source filenames in processing order |

The batch uses temporary MIDI files. It continues after a failed conversion and returns a nonzero exit status if any song failed. Check the terminal for `Failed:` lines.

Git ignores `input/` and its contents. After a fresh checkout, run `mkdir -p input` to create the folder.

## Requirements

Tested on Ubuntu with TuxGuitar 1.5.6, OpenJDK 21, TiMidity++, SoX and FFmpeg. To install the dependencies on Ubuntu, run

```bash
sudo apt install tuxguitar openjdk-21-jdk-headless timidity fluid-soundfont-gm sox ffmpeg
```

`tg2midi.sh` uses the TuxGuitar 1.5 Java libraries under `/usr/share/tuxguitar/`. TiMidity uses the system instrument configuration by default. To select a General MIDI SoundFont for a batch, pass its path as the only argument.

```bash
(cd input && bash ../batch.sh /usr/share/sounds/sf2/TimGM6mb.sf2)
```

## Convert one song

Run these commands from the scripts folder to keep the MIDI and both MP3s. Substitute your own input filename and choose a fresh output name.

```bash
bash tg2midi.sh input/example.tg input/example.mid
bash midi2mp3.sh input/example.mid input/example
```

- `bash tg2midi.sh INPUT.tg [OUTPUT.mid]` defaults to `output.mid`. The MIDI filename must use printable ASCII and end in `.mid` or `.midi`.
- `bash midi2mp3.sh INPUT.mid OUTPUT_PREFIX [SOUNDFONT.sf2]` writes `_full.mp3` and `_drums.mp3` at 44.1 kHz and 320 kbps. Use ASCII letters, digits, dots, underscores or hyphens for the prefix. A silent drum solo can indicate that the MIDI uses a different percussion channel.

Both converters require an existing output directory and refuse to overwrite existing files. The batch generates numbered filenames. The friendly names and Japanese ID3 tags in the earlier export were applied manually.
