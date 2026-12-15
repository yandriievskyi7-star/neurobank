# «ВТОРОЙ ШАНС» — Часть 1

Горизонтальный ролик для YouTube: 1920×1080, 60 fps, 2:55, русский язык.
Картинку собирает Remotion (React + SVG), озвучку делает локальный TTS, а музыку и шумы синтезирует Python.

- `out/vtoroy_shans_ch1.mp4`: готовый ролик.
- `out/vtoroy_shans_ch1.ru.srt`: субтитры для загрузки на YouTube.
- `SCRIPT.md`: концепция, варианты названия и режиссёрский сценарий.
- `SCRIPT_TIMED.md`: монтажный лист с точными таймкодами реплик и звуков.

## Как устроено

```
tools/story.py      сценарий: реплики, паузы, метки сцен, звуковые события
tools/tts.py        озвучка (sherpa-onnx, голоса Piper RU) → build/vo/*.wav + meta.json
                    6 дублей на реплику, ASR GigaAM выбирает самый разборчивый
tools/timeline.py   story + длительности озвучки → src/timeline.json (секунды, слова, метки, SFX)
tools/audio.py      SFX, музыка и атмосфера (numpy), сведение с дакингом → out/mix.wav (-14 LUFS)
src/                сцены Remotion; все тайминги берутся из timeline.json
```

## Сборка

```bash
npm install
pip install sherpa-onnx==1.12.40 soundfile numpy scipy   # нужен только для tts.py
npm run build        # timeline → audio → render → mux
```

Озвучка уже лежит в `build/vo`. Переозвучивать нужно только после правок текста в `story.py`.
Для этого распакуйте в `tools/voices/` модели `vits-piper-ru_RU-{ruslan,irina,denis}-medium`, а в `tools/asr/` модель `sherpa-onnx-nemo-ctc-giga-am-russian-2024-10-24`.
Обе лежат в релизах `k2-fsa/sherpa-onnx` на GitHub. Затем запустите `npm run tts` (или `python3 tools/tts.py s1 s2`, чтобы переозвучить отдельные реплики).

Предпросмотр: `npm run studio`.
Кадры для проверки: `node tools/stills.mjs out/stills 0.5 marks`, затем `python3 tools/sheet.py out/stills out/sheet`.
