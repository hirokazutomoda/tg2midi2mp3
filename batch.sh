#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

if (( $# > 1 )); then
    echo 'Usage: bash batch.sh [SOUNDFONT.sf2]' >&2
    exit 2
fi
scripts=$(dirname -- "$0")
files=(./*.tg)
if (( ${#files[@]} == 0 )); then
    echo 'No .tg files in the current directory.' >&2
    exit 1
fi

out=$(mktemp -d ./mp3.XXXXXXXX)
echo "Output folder: $out"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
failed=0
for i in "${!files[@]}"; do
    file=${files[i]}
    printf -v name 'song_%02d' "$((i + 1))"
    echo "$name  ${file#./}" | tee -a "$out/sources.txt"
    if bash "$scripts/tg2midi.sh" "$file" "$work/$name.mid" &&
       bash "$scripts/midi2mp3.sh" "$work/$name.mid" "$out/$name" "$@"; then
        echo "Done: $name"
    else
        echo "Failed: $file" >&2
        failed=$((failed + 1))
    fi
done
echo "$failed of ${#files[@]} conversions failed. Output folder: $out"
exit "$((failed > 0))"
