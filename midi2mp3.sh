#!/usr/bin/env bash
set -euo pipefail

if (( $# < 2 || $# > 3 )); then
    echo 'Usage: bash midi2mp3.sh INPUT.mid OUTPUT_PREFIX [SOUNDFONT.sf2]' >&2
    exit 2
fi
input=$(realpath -e -- "$1")
prefix=$2
if [[ ! ${prefix##*/} =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo 'Use an ASCII output prefix with letters, digits, dots, underscores or hyphens.' >&2
    exit 2
fi
for part in full drums; do
    if [[ -e ${prefix}_$part.mp3 ]]; then
        echo "Already exists: ${prefix}_$part.mp3" >&2
        exit 1
    fi
done

work=$(mktemp -d -- "$(dirname -- "$prefix")/.midi2mp3.XXXXXXXX")
work=$(realpath -- "$work")
trap 'rm -rf -- "$work"' EXIT
options=(--preserve-silence -Ow -s 44100 -A 30)
if (( $# == 3 )); then
    font=$(realpath -e -- "$3")
    ln -s -- "$font" "$work/bank.sf2"
    # Explicit system patch mappings take precedence over a soundfont directive.
    {
        echo "soundfont \"$work/bank.sf2\" order=0"
        for bank in 'bank 0' 'drumset 0'; do
            echo "$bank"
            printf '#extension undef %d\n' {0..127}
        done
    } > "$work/font.cfg"
    options+=(-c "$work/font.cfg")
fi

printf '%s\n' 'drumset 0' 'altassign 42 44 46' > "$work/hihat.cfg"
options+=(-c "$work/hihat.cfg")

timidity "${options[@]}" -o "$work/full.wav" "$input"
timidity "${options[@]}" -Q 0,-10 -o "$work/drums.wav" "$input"

# TiMidity can end the solo at the last drum hit.
samples=$(soxi -s "$work/full.wav" "$work/drums.wav" | sort -nr | head -1)
for part in full drums; do
    sox "$work/$part.wav" -t wav - gain -n -3 |
        ffmpeg -nostdin -v error -n -i - -af "apad=whole_len=$samples" -c:a libmp3lame -b:a 320k "$work/$part.mp3"
done
for part in full drums; do
    ln -- "$work/$part.mp3" "${prefix}_$part.mp3"
done
