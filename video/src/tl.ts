import data from './timeline.json';

export const FPS = 60;
export type Word = {w: string; s: number; e: number};
export type Line = {id: string; scene: string; speaker: string; text: string; start: number; end: number; words: Word[]};
type Timeline = {
  duration: number;
  scenes: {id: string; start: number; end: number}[];
  lines: Line[];
  marks: Record<string, number>;
  sfx: {name: string; t: number; gain: number; scene: string}[];
};
export const TL = data as unknown as Timeline;

export const sec = (s: number) => Math.round(s * FPS);
export const TOTAL_FRAMES = sec(TL.duration);

export const scene = (id: string) => {
  const s = TL.scenes.find((x) => x.id === id);
  if (!s) throw new Error('Нет сцены ' + id);
  return {id, s: sec(s.start), e: sec(s.end)};
};

/** Абсолютный кадр метки "сцена.метка" */
export const M = (key: string) => {
  const v = TL.marks[key];
  if (v === undefined) throw new Error('Нет метки ' + key);
  return sec(v);
};

/** Абсолютные кадры начала/конца реплики */
export const L = (id: string) => {
  const l = TL.lines.find((x) => x.id === id);
  if (!l) throw new Error('Нет реплики ' + id);
  return {s: sec(l.start), e: sec(l.end), line: l};
};

/** Кадр, когда в реплике начинается слово с индексом i */
export const W = (id: string, i: number) => {
  const l = L(id).line;
  return sec(l.words[Math.min(i, l.words.length - 1)].s);
};

const VOW = /[аеёиоуыэюяАЕЁИОУЫЭЮЯ]/g;

/** Открытость рта (0..1) для говорящего персонажа в кадре f */
export const mouthOpen = (speakers: string[], f: number) => {
  const t = f / FPS;
  for (const ln of TL.lines) {
    if (!speakers.includes(ln.speaker)) continue;
    if (t < ln.start - 0.03 || t > ln.end + 0.03) continue;
    for (const w of ln.words) {
      if (t >= w.s && t <= w.e) {
        const syl = Math.max(1, (w.w.match(VOW) || []).length);
        const ph = ((t - w.s) / Math.max(0.01, w.e - w.s)) * syl;
        const fr = ph - Math.floor(ph);
        return 0.12 + 0.88 * Math.pow(Math.sin(Math.PI * fr), 0.7);
      }
    }
    return 0.04;
  }
  return 0;
};

export const speaking = (speakers: string[], f: number) => {
  const t = f / FPS;
  return TL.lines.some((ln) => speakers.includes(ln.speaker) && t >= ln.start && t <= ln.end);
};
