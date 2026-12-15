# «ЧУЖОЙ ЛИМОНАД»: анимационный мини-сериал из 3 частей

Горизонтальные ролики для YouTube: 1920×1080, 60 fps, русский язык.

| Часть | Название | Длительность |
|---|---|---|
| 1 | ЧУЖОЙ ЛИМОНАД | 2:56 |
| 2 | РЕЦЕПТ | 2:52 |
| 3 | СЕКРЕТНЫЙ ИНГРЕДИЕНТ | 2:36 |

Как делается каждая часть:

- **Картинка:** Remotion (React + SVG, векторные персонажи с липсинком).
- **Голоса:** ElevenLabs.
- **Музыка и шумы:** синтезирует Python, без сэмплов.

Файлы:

- `out/chuzhoy_limonad_ch{1,2,3}.mp4`: готовые серии. Это файлы больше 100 МБ, поэтому в git их нет.
- `out/chuzhoy_limonad_ch{1,2,3}.ru.srt`: субтитры для загрузки на YouTube.
- `SCRIPT.md`: идея, персонажи, клиффхэнгеры, варианты названий и описания для YouTube.
- `SCRIPT_TIMED.md`: монтажный лист с точными таймкодами реплик, музыки и звуков.

## Как устроено

```
tools/story.py         сценарий всех частей: реплики, паузы, метки, звуковые сигналы, настроения музыки
tools/eleven.py        озвучка ElevenLabs (eleven_multilingual_v2, пословные тайминги) → build/vo/*.wav + meta.json
tools/timeline.py      story + длительности озвучки → src/timeline/part{1,2,3}.json
tools/mix.py N         музыка по настроениям, SFX, атмосфера, дакинг под голос → out/partN_mix.wav (-14 LUFS)
tools/dsp.py           синтезаторы и DSP для mix.py
tools/srt.py N         субтитры .srt из пословных таймингов
tools/build_part.sh N  mix → render → mux → srt
src/Part.tsx           композиции Part1..Part3; сцены в src/scenes/p{1,2,3}.tsx, декорации в src/sets
```

## Сборка

```bash
npm install
pip install soundfile scipy numpy pillow
npm run build            # таймлайн + все три части
bash tools/build_part.sh 2   # или одну часть
```

Озвучка уже лежит в `build/vo`. Переозвучивать нужно только после правок текста в `story.py`.
Для этого нужен ключ ElevenLabs: в облачной среде его подставляет прокси (заголовок `xi-api-key`), а в коде ключа нет.
После этого запустите `npm run voice` (или `python3 tools/eleven.py p1d5`, чтобы переозвучить одну реплику), затем `npm run timeline`.

Предпросмотр: `npm run studio`.
Кадры для проверки: `PART=2 node tools/stills.mjs out/stills_p2 0.33 marks`, затем `python3 tools/sheet.py out/stills_p2 out/sheet_p2 4 20`.
