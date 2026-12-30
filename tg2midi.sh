#!/bin/bash
set -eu
if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    echo 'Usage: bash tg2midi.sh INPUT.tg [OUTPUT.mid]' >&2
    exit 2
fi
output=${2:-output.mid}
if ! LC_ALL=C grep -Eq '^[ -~]+[.](mid|midi)$' <<< "${output##*/}"; then
    echo 'Use an ASCII filename ending in .mid or .midi' >&2
    exit 2
fi

work=$(mktemp -d)
trap 'rm -f "$work/Convert.java"; rmdir "$work"' EXIT
cat > "$work/Convert.java" <<'JAVA'
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import javax.sound.midi.MidiSystem;
import org.herac.tuxguitar.io.base.TGSongReaderHandle;
import org.herac.tuxguitar.io.base.TGSongStreamContext;
import org.herac.tuxguitar.io.base.TGSongWriterHandle;
import org.herac.tuxguitar.io.midi.MidiSongWriter;
import org.herac.tuxguitar.io.tg.TGSongReaderImpl;
import org.herac.tuxguitar.song.factory.TGFactory;

class Convert {
    public static void main(String[] args) throws Exception {
        var factory = new TGFactory();
        var reader = new TGSongReaderHandle();
        reader.setFactory(factory);
        reader.setContext(new TGSongStreamContext());
        try (var input = Files.newInputStream(Path.of(args[0]))) {
            reader.setInputStream(input);
            new TGSongReaderImpl().read(reader);
        }

        var song = reader.getSong();
        var buffer = new ByteArrayOutputStream();
        var writer = new TGSongWriterHandle();
        writer.setFactory(factory);
        writer.setContext(new TGSongStreamContext());
        writer.setSong(song);
        writer.setOutputStream(buffer);
        new MidiSongWriter().write(writer);

        var bytes = buffer.toByteArray();
        var midi = MidiSystem.getSequence(new ByteArrayInputStream(bytes));
        if (midi.getTracks().length != song.countTracks() + 1) {
            throw new IllegalStateException("Unexpected MIDI track count");
        }
        Files.write(Path.of(args[1]), bytes, StandardOpenOption.CREATE_NEW);
        System.out.printf("%s: %d parts, %d measures, %.1f seconds%n",
            args[1], song.countTracks(), song.countMeasureHeaders(),
            midi.getMicrosecondLength() / 1e6);
    }
}
JAVA

tg=/usr/share/tuxguitar
java -Djava.awt.headless=true -cp "$tg/lib/tuxguitar-lib.jar:$tg/lib/tuxguitar-gm-utils.jar:$tg/plugins/tuxguitar-midi.jar" "$work/Convert.java" "$1" "$output"
