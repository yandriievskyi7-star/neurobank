"""Вертикальные серии для Shorts (1080×1920): python3 tools/build_shorts.py [N ...]
Рендер композиции ShortN (без звука) → склейка с out/epNN_mix.wav → out/chuzhoy_limonad_short_epNN.mp4.
Нужны src/episodes.json и out/epNN_mix.wav (python3 tools/episodes.py && python3 tools/episodes.py audio)."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def run(cmd):
    print('+', ' '.join(cmd), flush=True)
    subprocess.run(cmd, check=True, cwd=ROOT)


def build(n):
    silent = f'build/short_ep{n:02d}_silent.mp4'
    out = f'out/chuzhoy_limonad_short_ep{n:02d}.mp4'
    run(['npx', 'remotion', 'render', 'src/index.ts', f'Short{n}', silent, '--muted', '--log=error'])
    run(['ffmpeg', '-y', '-loglevel', 'error', '-i', silent, '-i', f'out/ep{n:02d}_mix.wav',
         '-map', '0:v', '-map', '1:a', '-vf', 'fps=60,scale=in_range=full:out_range=tv,format=yuv420p',
         '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', '-color_range', 'tv', '-colorspace', 'bt709',
         '-color_primaries', 'bt709', '-color_trc', 'bt709', '-c:a', 'aac', '-b:a', '320k', '-ar', '48000',
         '-shortest', '-movflags', '+faststart', out])
    os.remove(os.path.join(ROOT, silent))
    print('OK', out, flush=True)


if __name__ == '__main__':
    ns = [int(x) for x in sys.argv[1:]] or list(range(1, 11))
    for n in ns:
        build(n)
