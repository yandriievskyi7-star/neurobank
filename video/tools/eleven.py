"""Озвучка через ElevenLabs: каждая реплика синтезируется целиком (без нарезки), с таймингами символов.

  python3 tools/eleven.py                 # всё, что ещё не озвучено (кэш по тексту и настройкам)
  python3 tools/eleven.py p1d5 p2k3       # переозвучить конкретные реплики (новый дубль)

Ключ API не хранится в коде: заголовок xi-api-key подставляет прокси окружения.
Выход: build/vo/<id>.wav (48 кГц моно), build/vo/meta.json (слова с таймингами, оценка ASR).
"""
import base64
import difflib
import hashlib
import json
import os
import re
import subprocess
import sys
import urllib.request

import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(__file__))
import story  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "build", "vo")
RAW = os.path.join(ROOT, "build", "vo_raw")
ASR_DIR = os.path.join(ROOT, "tools", "asr")
MODEL = "eleven_multilingual_v2"
SR = 48000
API = "https://api.elevenlabs.io/v1"
KEY = os.environ.get("ELEVEN_API_KEY", "proxy-injected")  # прокси перезаписывает заголовок


def api(path, body):
    req = urllib.request.Request(API + path, data=json.dumps(body).encode(), method="POST",
                                 headers={"xi-api-key": KEY, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=180) as r:
        return json.loads(r.read())


_asr = None


def asr_score(x16, text):
    global _asr
    if not os.path.isdir(ASR_DIR):
        return None
    if _asr is None:
        import sherpa_onnx
        _asr = sherpa_onnx.OfflineRecognizer.from_nemo_ctc(model=f"{ASR_DIR}/model.int8.onnx", tokens=f"{ASR_DIR}/tokens.txt", num_threads=4)
    s = _asr.create_stream()
    s.accept_waveform(16000, x16.astype(np.float32))
    _asr.decode_stream(s)
    norm = lambda t: re.sub(r"[^а-яё ]", "", t.lower().replace("ё", "е").replace("-", " ")).split()  # noqa: E731
    return round(difflib.SequenceMatcher(None, norm(text), norm(s.result.text)).ratio(), 3), s.result.text


def words_from_alignment(text, al):
    chars, st, en = al["characters"], al["character_start_times_seconds"], al["character_end_times_seconds"]
    words, cur = [], None
    for c, s, e in zip(chars, st, en):
        if c.isspace():
            if cur:
                words.append(cur)
            cur = None
            continue
        if cur is None:
            cur = {"w": c, "s": s, "e": e}
        else:
            cur["w"] += c
            cur["e"] = e
    if cur:
        words.append(cur)
    # тире и висячая пунктуация — к предыдущему слову («Денис —»)
    out = []
    for w in words:
        if out and not re.search(r"[0-9A-Za-zА-Яа-яЁё]", w["w"]):
            out[-1]["w"] += " " + w["w"] if w["w"] in "—–-" else w["w"]
            out[-1]["e"] = max(out[-1]["e"], w["e"])
        else:
            out.append(w)
    return out


def trim(x, thr_db=-45, pre=0.03, post=0.09):
    env = np.convolve(np.abs(x), np.ones(240) / 240, mode="same")
    on = np.where(env > 10 ** (thr_db / 20))[0]
    if not len(on):
        return x, 0.0
    a = max(0, on[0] - int(pre * SR))
    b = min(len(x), on[-1] + int(post * SR))
    return x[a:b], a / SR


def synth(ln, prev_text, next_text, take):
    v = story.VOICES[ln["speaker"]]
    body = {
        "text": ln["say"] or ln["text"],
        "model_id": MODEL,
        "language_code": "ru",
        "voice_settings": {"stability": v["stability"], "similarity_boost": v["similarity"], "style": v["style"],
                           "use_speaker_boost": True, "speed": v["speed"]},
    }
    if prev_text:
        body["previous_text"] = prev_text
    if next_text:
        body["next_text"] = next_text
    if take > 0:
        body["seed"] = 1000 + take
    vid = story.VOICE_IDS[v["voice"]]
    d = api(f"/text-to-speech/{vid}/with-timestamps?output_format=mp3_44100_128", body)
    os.makedirs(RAW, exist_ok=True)
    mp3 = os.path.join(RAW, f"{ln['id']}_t{take}.mp3")
    open(mp3, "wb").write(base64.b64decode(d["audio_base64"]))
    wav = subprocess.run(["ffmpeg", "-v", "error", "-i", mp3, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(wav, np.float32).astype(np.float64)
    return x, d["alignment"], len(body["text"])


def key_of(ln):
    v = story.VOICES[ln["speaker"]]
    return hashlib.sha1(json.dumps([ln["say"] or ln["text"], v, story.VOICE_IDS[v["voice"]], MODEL]).encode()).hexdigest()[:12]


def main():
    os.makedirs(OUT, exist_ok=True)
    mp = os.path.join(OUT, "meta.json")
    meta = json.load(open(mp)) if os.path.exists(mp) else {}
    force = set(sys.argv[1:])
    used = 0
    all_lines = story.lines()
    for i, ln in enumerate(all_lines):
        k = key_of(ln)
        old = meta.get(ln["id"])
        if old and old.get("key") == k and ln["id"] not in force and os.path.exists(os.path.join(OUT, ln["id"] + ".wav")):
            continue
        # соседние реплики того же голоса — для связной интонации
        voice = story.VOICES[ln["speaker"]]["voice"]
        prev_l = all_lines[i - 1] if i > 0 and all_lines[i - 1]["part"] == ln["part"] else None
        next_l = all_lines[i + 1] if i + 1 < len(all_lines) and all_lines[i + 1]["part"] == ln["part"] else None
        same = lambda o: o and story.VOICES[o["speaker"]]["voice"] == voice  # noqa: E731
        prev_text = (prev_l["say"] or prev_l["text"]) if same(prev_l) else None
        next_text = (next_l["say"] or next_l["text"]) if same(next_l) else None
        take = (old.get("take", 0) + 1) if (old and ln["id"] in force) else 0
        x, al, n = synth(ln, prev_text, next_text, take)
        used += n
        words = words_from_alignment(ln["say"] or ln["text"], al)
        x, off = trim(x)
        for w in words:
            w["s"] = round(max(0.0, w["s"] - off), 3)
            w["e"] = round(max(w["s"] + 0.02, w["e"] - off), 3)
        # громкость реплик к одному уровню (по RMS речи)
        rms = np.sqrt(np.mean(x[np.abs(x) > 0.01] ** 2)) if np.any(np.abs(x) > 0.01) else 0.1
        x = x * (0.12 / rms)
        x = x / max(1.0, np.max(np.abs(x)) / 0.97)
        sf.write(os.path.join(OUT, ln["id"] + ".wav"), x.astype(np.float32), SR)
        x16 = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(OUT, ln["id"] + ".wav"), "-ar", "16000", "-f", "f32le", "-"], capture_output=True).stdout
        sc = asr_score(np.frombuffer(x16, np.float32), ln["text"])
        meta[ln["id"]] = {"key": k, "take": take, "speaker": ln["speaker"], "text": ln["text"], "dur": round(len(x) / SR, 3),
                          "words": words, "asr": sc[0] if sc else None, "asr_text": sc[1] if sc else None}
        flag = "!!" if sc and sc[0] < 0.9 else "  "
        print(f"{flag} {ln['id']:6s} {ln['speaker']:8s} {len(x) / SR:5.2f}s asr={sc[0] if sc else '-'} | {ln['text'][:60]}", flush=True)
        json.dump(meta, open(mp, "w"), ensure_ascii=False, indent=1)
    print("символов потрачено:", used)


if __name__ == "__main__":
    main()
