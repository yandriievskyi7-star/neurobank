#!/usr/bin/env bash
# Полная сборка одной части: звук → картинка → склейка → субтитры.
#   bash tools/build_part.sh 1|2|3
set -euo pipefail
P="${1:?номер части: 1, 2 или 3}"
cd "$(dirname "$0")/.."
python3 tools/mix.py "$P"
npx remotion render src/index.ts "Part$P" "out/part${P}_silent.mp4" --muted
ffmpeg -y -loglevel error -i "out/part${P}_silent.mp4" -i "out/part${P}_mix.wav" -map 0:v -map 1:a \
  -vf "scale=in_range=full:out_range=tv,format=yuv420p" -c:v libx264 -preset medium -crf 18 \
  -color_range tv -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 320k -ar 48000 -shortest -movflags +faststart "out/chuzhoy_limonad_ch${P}.mp4"
python3 tools/srt.py "$P"
echo "готово: out/chuzhoy_limonad_ch${P}.mp4"
