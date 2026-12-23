"""Синтезирует фоновую музыку игры: python3 tools/make_music.py (нужны numpy и ffmpeg)."""
import pathlib, subprocess
import numpy as np

SR, BAR, rng = 44100, 6.0, np.random.default_rng(30)
# Ре минор, 16 тактов по 6 секунд, цикл без шва: хвосты заворачиваются в начало.
CHORDS = [(38, 53, 57, 60, 64), (34, 53, 58, 62, 65), (41, 53, 57, 60, 67), (36, 52, 55, 60, 62)] * 2 + \
         [(43, 50, 58, 62, 65), (38, 53, 57, 62, 64), (34, 50, 58, 62, 69), (33, 52, 55, 61, 64)] * 2
N = int(len(CHORDS) * BAR * SR)
mix = np.zeros((N, 2))
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)


def add(sig, at, pan, gain):
    idx = (int(at * SR) + np.arange(len(sig))) % N
    np.add.at(mix[:, 0], idx, sig * gain * np.cos(pan * np.pi / 2))
    np.add.at(mix[:, 1], idx, sig * gain * np.sin(pan * np.pi / 2))


for b, ch in enumerate(CHORDS):
    t = np.arange(int((BAR + 4) * SR)) / SR
    env = np.clip(t / 2.5, 0, 1) ** 1.5 * np.clip((BAR + 4 - t) / 4, 0, 1) ** 1.5
    for i, m in enumerate(ch[1:]):
        for d, pan in ((-0.07, 0.15), (0.0, 0.5), (0.08, 0.85)):
            f = hz(m + d)
            s = sum(np.sin(2 * np.pi * f * k * t + rng.uniform(0, 6.28)) / k ** 2.1 for k in range(1, 6))
            add(s * env * (0.8 + 0.2 * np.sin(2 * np.pi * 0.13 * t + i)), b * BAR, pan, 0.035)
    t2 = np.arange(int(BAR * SR)) / SR
    bass = np.sin(2 * np.pi * hz(ch[0]) * t2) + 0.25 * np.sin(4 * np.pi * hz(ch[0]) * t2)
    add(bass * np.clip(t2 / 0.05, 0, 1) * np.exp(-t2 / 2.6) * np.clip((BAR - t2) / 0.3, 0, 1), b * BAR, 0.5, 0.17)
    # Редкие «капли» и тихий пульс, как у работающей техники.
    for s in range(12):
        if rng.random() < (0.28 if b % 4 else 0.12):
            f, t3 = hz(rng.choice(ch[1:]) + 12), np.arange(int(3.2 * SR)) / SR
            drop = (np.sin(2 * np.pi * f * t3) + 0.3 * np.sin(2 * np.pi * f * 2.76 * t3) * np.exp(-t3 * 6)) * np.exp(-t3 * 1.9) * np.clip(t3 / 0.004, 0, 1)
            for e in range(4):
                add(drop, b * BAR + s * 0.5 + e * 0.75, 0.25 + 0.5 * ((s + e) % 2), 0.05 * 0.45 ** e)
        t4 = np.arange(int(0.22 * SR)) / SR
        if b >= 4:
            add(np.sin(2 * np.pi * (48 * t4 + 1.6 * (1 - np.exp(-t4 * 30)))) * np.exp(-t4 * 16) * np.clip(t4 / 0.003, 0, 1), b * BAR + s * 0.5, 0.5, 0.10 if s % 4 == 0 else 0.035)

mix = np.tanh(mix / np.abs(mix).max() * 1.1) * 0.8
out = pathlib.Path(__file__).parent.parent / "assets/music/under_the_mountain.ogg"
subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", str(out)],
               input=mix.astype("<f4").tobytes(), check=True)
print(out, round(out.stat().st_size / 1e6, 2), "МБ", N / SR, "с")
