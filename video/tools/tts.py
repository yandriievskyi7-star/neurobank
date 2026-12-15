"""Озвучка всех реплик: sherpa-onnx (Piper VITS, русские голоса) + обработка ffmpeg.

Выход: build/vo/<id>.wav (48 kHz mono) и build/vo/meta.json с длительностями
и оценкой таймингов слов (для караоке-субтитров и липсинка).
"""
import json
import os
import re
import subprocess
import sys

import difflib

import numpy as np
import sherpa_onnx
import soundfile as sf
from scipy.signal import resample_poly

sys.path.insert(0, os.path.dirname(__file__))
import story  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
VOICES_DIR = os.path.join(ROOT, "tools", "voices")
OUT = os.path.join(ROOT, "build", "vo")
SR_OUT = 48000

FX = {
    "nar": "highpass=f=75,equalizer=f=160:t=q:w=1:g=2,equalizer=f=3200:t=q:w=1.4:g=2.5,"
           "acompressor=threshold=-21dB:ratio=3:attack=4:release=90:makeup=2",
    "kid": "rubberband=pitch=1.34:formant=shifted,highpass=f=140,equalizer=f=3800:t=q:w=1:g=2,"
           "acompressor=threshold=-21dB:ratio=3:attack=4:release=90:makeup=2",
    "lena": "highpass=f=95,equalizer=f=250:t=q:w=1:g=1,equalizer=f=5200:t=q:w=1:g=2,"
            "acompressor=threshold=-21dB:ratio=3:attack=4:release=90:makeup=2",
    "memory": "rubberband=pitch=0.95,highpass=f=220,lowpass=f=4600,"
              "aecho=0.8:0.75:70|160|290:0.38|0.26|0.16,acompressor=threshold=-20dB:ratio=3:makeup=2",
    "intimate": "rubberband=pitch=0.965,highpass=f=90,lowpass=f=9000,equalizer=f=220:t=q:w=1:g=2.5,"
                "aecho=0.8:0.6:45|95:0.14|0.08,acompressor=threshold=-22dB:ratio=3:makeup=2",
    "system": "rubberband=pitch=0.9:formant=shifted,highpass=f=90,"
              "chorus=0.8:0.9:40:0.22:0.3:1.6,tremolo=f=38:d=0.1,"
              "aecho=0.8:0.6:85|170:0.24|0.12,acompressor=threshold=-20dB:ratio=4:makeup=3",
}

DEFAULT_GAP = {"NAR": 0.42, "TEMA": 0.34, "LENA": 0.34, "LENA_ECHO": 0.4, "LENA_ADULT": 0.6, "SYS": 0.3}

_tts_cache = {}
TAKES = int(os.environ.get("TTS_TAKES", "6"))
ASR_DIR = os.path.join(ROOT, "tools", "asr")
_asr = None


def asr_text(x, sr):
    """Распознаёт дубль (GigaAM CTC) — для выбора самого разборчивого."""
    global _asr
    if _asr is None:
        _asr = sherpa_onnx.OfflineRecognizer.from_nemo_ctc(
            model=os.path.join(ASR_DIR, "model.int8.onnx"), tokens=os.path.join(ASR_DIR, "tokens.txt"), num_threads=4)
    pad = np.zeros(int(0.25 * sr), dtype=np.float32)
    y = resample_poly(np.concatenate([pad, x, pad]), 16000, sr).astype(np.float32)
    st = _asr.create_stream()
    st.accept_waveform(16000, y)
    _asr.decode_stream(st)
    return st.result.text


def norm(s):
    return re.sub(r"[^а-яё ]", "", s.lower().replace("ё", "е").replace("-", " ")).split()


def best_take(tts, seg, ref_words, speed):
    """Генерирует несколько дублей сегмента и выбирает самый разборчивый."""
    ref = norm(" ".join(ref_words))
    takes = []
    for _ in range(TAKES):
        a = tts.generate(seg, sid=0, speed=speed)
        x = trim(np.array(a.samples, dtype=np.float32), a.sample_rate)
        hyp = asr_text(x, a.sample_rate) if os.path.isdir(ASR_DIR) else ""
        score = difflib.SequenceMatcher(None, ref, norm(hyp)).ratio()
        takes.append((score, x, a.sample_rate, hyp))
        if not os.path.isdir(ASR_DIR):
            break
    durs = sorted(len(t[1]) for t in takes)
    med = durs[len(durs) // 2]
    takes.sort(key=lambda t: (-round(t[0], 2), abs(len(t[1]) - med)))
    return takes[0]


def get_tts(model):
    if model not in _tts_cache:
        d = os.path.join(VOICES_DIR, f"vits-piper-ru_RU-{model}-medium")
        cfg = sherpa_onnx.OfflineTtsConfig(
            model=sherpa_onnx.OfflineTtsModelConfig(
                vits=sherpa_onnx.OfflineTtsVitsModelConfig(
                    model=os.path.join(d, f"ru_RU-{model}-medium.onnx"),
                    tokens=os.path.join(d, "tokens.txt"),
                    data_dir=os.path.join(d, "espeak-ng-data"),
                ),
                num_threads=4,
            ),
            max_num_sentences=1,
        )
        _tts_cache[model] = sherpa_onnx.OfflineTts(cfg)
    return _tts_cache[model]


def split_segments(text):
    t = re.sub(r"([?!])\.\.(?!\.)", r"\1 <P> ", text)
    t = t.replace("...", " <P> ").replace("…", " <P> ")
    segs = [s.strip() for s in t.split("<P>")]
    return [s for s in segs if re.search(r"\w", s)]


def words_of(text):
    t = re.sub(r"([?!])\.\.(?!\.)", r"\1", text).replace("...", " ").replace("…", " ")
    return [w for w in t.split() if re.search(r"\w", w)]


VOWELS = set("аеёиоуыэюяАЕЁИОУЫЭЮЯ")


def word_weight(w):
    v = sum(1 for c in w if c in VOWELS)
    letters = sum(1 for c in w if c.isalpha())
    wt = max(v, 1) * 1.0 + letters * 0.06
    if re.search(r"[,.!?;:—–]$", w):
        wt += 0.55
    return wt


def trim(x, sr, thr_db=-48.0):
    env = np.abs(x)
    peak = env.max() + 1e-9
    thr = peak * 10 ** (thr_db / 20)
    win = max(1, int(sr * 0.01))
    sm = np.convolve(env, np.ones(win) / win, mode="same")
    idx = np.where(sm > thr)[0]
    if len(idx) == 0:
        return x
    a = max(0, idx[0] - int(0.04 * sr))
    b = min(len(x), idx[-1] + int(0.12 * sr))
    return x[a:b]


def fx(path_in, path_out, chain):
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", path_in, "-af",
         f"aresample=48000,{chain},aresample=48000", "-ac", "1", "-ar", str(SR_OUT), path_out],
        check=True,
    )


def main():
    os.makedirs(OUT, exist_ok=True)
    meta = {}
    only = set(sys.argv[1:])
    meta_path = os.path.join(OUT, "meta.json")
    if only and os.path.exists(meta_path):
        meta = json.load(open(meta_path))
    for scene, beats in story.SCENES:
        for b in beats:
            if b["t"] != "line":
                continue
            if only and b["id"] not in only:
                continue
            v = story.VOICES[b["speaker"]]
            tts = get_tts(v["model"])
            tts_sr = None
            gap = b["gap"] if b["gap"] is not None else DEFAULT_GAP[b["speaker"]]
            say_segs = split_segments(b["say"])
            disp_words = words_of(b["text"])
            pieces, seg_info = [], []
            cur = 0.0
            lead = 0.12 if b["say"].lstrip().startswith("...") else 0.0
            if lead:
                pieces.append(np.zeros(int(lead * 22050), dtype=np.float32))
                cur += lead
            wi = 0
            scores = []
            for si, seg in enumerate(say_segs):
                n = len(words_of(seg))
                seg_words = disp_words[wi:wi + n]
                wi += n
                score, x, tts_sr, hyp = best_take(tts, seg, seg_words, v["speed"])
                scores.append(score)
                dur = len(x) / tts_sr
                seg_info.append({"start": cur, "end": cur + dur, "words": seg_words})
                pieces.append(x)
                cur += dur
                if si < len(say_segs) - 1:
                    pieces.append(np.zeros(int(gap * tts_sr), dtype=np.float32))
                    cur += gap
            raw = np.concatenate(pieces)
            raw_path = os.path.join(OUT, f"{b['id']}_raw.wav")
            sf.write(raw_path, raw, tts_sr)
            out_path = os.path.join(OUT, f"{b['id']}.wav")
            fx(raw_path, out_path, FX[v["fx"]])
            os.remove(raw_path)
            y, _ = sf.read(out_path)
            # тайминги слов внутри сегментов (вес по слогам)
            words = []
            for s in seg_info:
                ws = [word_weight(w) for w in s["words"]]
                tot = sum(ws) or 1
                t = s["start"]
                span = s["end"] - s["start"]
                for w, wt in zip(s["words"], ws):
                    d = span * wt / tot
                    words.append({"w": w, "s": round(t, 3), "e": round(t + d, 3)})
                    t += d
            meta[b["id"]] = {
                "speaker": b["speaker"], "text": b["text"], "speech": round(cur, 3),
                "file_dur": round(len(y) / SR_OUT, 3), "words": words,
                "asr": round(min(scores), 2),
            }
            print(f"{b['id']:5s} {b['speaker']:10s} {cur:5.2f}s asr={min(scores):.2f}  {b['text']}")
    json.dump(meta, open(meta_path, "w"), ensure_ascii=False, indent=1)
    total = sum(m["speech"] for m in meta.values())
    print(f"\nВсего речи: {total:.1f}s, реплик: {len(meta)}, средняя разборчивость {np.mean([m['asr'] for m in meta.values()]):.3f}")


if __name__ == "__main__":
    main()
