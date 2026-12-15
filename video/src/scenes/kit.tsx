import React from 'react';
import {blinkAt, clamp, ramp, rnd} from '../anim';
import {Face, Kind, Look, Person, Pose, Hold, headOf} from '../components/Person';
import {mouthOpen} from '../tl';

/** Лицо говорящего: рот по таймингам слов + моргание */
export const fx = (f: number, spk: string[], seed: number, extra: Partial<Face> = {}): Partial<Face> => ({
  mouth: mouthOpen(spk, f),
  blink: blinkAt(f, seed, 210 + seed * 7),
  ...extra,
});

/** Лёгкое дыхание/покачивание */
export const breath = (f: number, k = 1, seed = 0) => Math.sin(f * 0.05 + seed) * 1.6 * k;

/** Переключатель значений по кадрам: [[кадр, значение], ...] — значение последнего прошедшего ключа */
export function at<T>(f: number, keys: [number, T][], init: T): T {
  let v = init;
  for (const [t, val] of keys) if (f >= t) v = val;
  return v;
}

/** Плавное смешивание числовых ключей: [[кадр, значение], ...] */
export const mix = (f: number, keys: [number, number][], d = 14) => {
  let v = keys[0][1];
  for (let i = 1; i < keys.length; i++) {
    const [t, val] = keys[i];
    if (f < t) break;
    v = v + (val - v) * ramp(f, t, t + d);
  }
  return v;
};

/** Обрезка всего, что ниже линии y (сидящие на полу) */
export const ClipAbove: React.FC<{id: string; y: number; children: React.ReactNode}> = ({id, y, children}) => (
  <g>
    <defs>
      <clipPath id={id}>
        <rect x={-4000} y={-4000} width={12000} height={4000 + y} />
      </clipPath>
    </defs>
    <g clipPath={`url(#${id})`}>{children}</g>
  </g>
);

/** Персонаж — короткая запись */
export const P: React.FC<{
  id: string; kind: Kind; look: Look; x: number; y: number; s: number; f: number; spk?: string[]; seed?: number;
  pose?: Partial<Pose>; face?: Partial<Face>; sit?: boolean; flip?: boolean; hold?: Hold; hold2?: Hold; holdSide?: 'L' | 'R'; opacity?: number; sticky?: boolean; pony?: number; back?: boolean;
}> = ({id, kind, look, x, y, s, f, spk = [], seed = 1, pose = {}, face = {}, sit, flip, hold, hold2, holdSide, opacity, sticky, pony, back}) => (
  <Person
    id={id} kind={kind} look={look} x={x} y={y} s={s} sit={sit} flip={flip} hold={hold ?? null} hold2={hold2 ?? null} holdSide={holdSide} opacity={opacity} sticky={sticky} back={back}
    pony={pony ?? Math.sin(f * 0.07 + seed) * 4}
    pose={{bob: breath(f, 1, seed), ...pose}}
    face={fx(f, spk, seed, face)}
  />
);

/** Точка головы для камеры */
export const head = (kind: Kind, x: number, y: number, s: number, sit = false) => headOf(kind, x, y, s, sit);

/** SVG-окно для комикс-панелей */
export const MiniSvg: React.FC<{vb: string; children: React.ReactNode; bg?: string}> = ({vb, children, bg}) => (
  <svg width="100%" height="100%" viewBox={vb} preserveAspectRatio="xMidYMid slice" style={{background: bg, display: 'block'}}>
    {children}
  </svg>
);

/** Покачивание «шагом» для переходов */
export const stepPh = (f: number, speed = 0.22) => f * speed;

/** Затемнение-переход */
export const Dip: React.FC<{f: number; at: number; d?: number; color?: string}> = ({f, at, d = 10, color = '#000'}) => {
  const k = 1 - Math.abs((f - at) / d);
  if (k <= 0) return null;
  return <div style={{position: 'absolute', inset: 0, background: color, opacity: clamp(k)}} />;
};

/** Белая вспышка-склейка */
export const Blink: React.FC<{f: number; at: number; d?: number}> = ({f, at, d = 8}) => {
  const t = f - at;
  if (t < 0 || t > d) return null;
  return <div style={{position: 'absolute', inset: 0, background: '#FFFFFF', opacity: 1 - t / d}} />;
};

/** Тряска «удар» для div-вставок */
export const jolt = (f: number, at: number, amp = 14, d = 16) => {
  const t = f - at;
  if (t < 0 || t > d) return {x: 0, y: 0};
  const k = (1 - t / d) * amp;
  return {x: (rnd(f, 1) - 0.5) * 2 * k, y: (rnd(f, 2) - 0.5) * 2 * k};
};
