import {Easing} from 'remotion';
import {noise2D} from '@remotion/noise';

export type Ease = (x: number) => number;
export const clamp = (x: number, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const lerp = (a: number, b: number, t: number) => a + (b - a) * t;
export const ease: Ease = Easing.bezier(0.45, 0, 0.2, 1);
export const easeOut: Ease = Easing.bezier(0.16, 1, 0.3, 1);
export const easeIn: Ease = Easing.bezier(0.7, 0, 0.84, 0);
export const whip: Ease = Easing.bezier(0.85, 0, 0.15, 1);
export const back: Ease = Easing.bezier(0.34, 1.56, 0.64, 1);

/** 0..1 прогресс между кадрами a и b */
export const ramp = (f: number, a: number, b: number, e: Ease = ease) => e(clamp((f - a) / Math.max(1, b - a)));
/** Окно: плавно 0→1 на [a, a+fi], держит, 1→0 на [b-fo, b] */
export const win = (f: number, a: number, b: number, fi = 12, fo = 12) =>
  Math.min(ramp(f, a, a + fi), 1 - ramp(f, b - fo, b));

export type K<T> = {t: number; d?: number; e?: Ease; v: Partial<T>};
/** Трек ключей: с кадра t за d кадров плавно переходит к значениям v (d=0 — склейка). */
export function track<T extends Record<string, number>>(f: number, init: T, ks: K<T>[]): T {
  const cur = {...init} as Record<string, number>;
  const sorted = [...ks].sort((a, b) => a.t - b.t);
  for (const k of sorted) {
    if (f < k.t) break;
    const d = k.d ?? 40;
    const p = d <= 0 ? 1 : (k.e ?? ease)(clamp((f - k.t) / d));
    for (const key of Object.keys(k.v)) {
      const target = (k.v as Record<string, number>)[key];
      cur[key] = lerp(cur[key], target, p);
    }
  }
  return cur as T;
}

export type Shake = {t: number; amp: number; d: number};
export const shakeAt = (f: number, ev: Shake[], seed = 's') => {
  let x = 0, y = 0, r = 0;
  for (const s of ev) {
    if (f < s.t || f > s.t + s.d) continue;
    const k = Math.pow(1 - (f - s.t) / s.d, 2) * s.amp;
    x += noise2D(seed + 'x', f * 0.45, s.t) * k;
    y += noise2D(seed + 'y', f * 0.45, s.t) * k;
    r += noise2D(seed + 'r', f * 0.3, s.t) * k * 0.04;
  }
  return {x, y, r};
};

/** Медленный «ручной» дрейф камеры */
export const drift = (f: number, amp = 6, seed = 'd') => ({
  x: noise2D(seed + 'x', f * 0.006, 0) * amp,
  y: noise2D(seed + 'y', f * 0.006, 3) * amp * 0.6,
  r: noise2D(seed + 'r', f * 0.004, 7) * amp * 0.02,
});

export const rnd = (i: number, salt = 1) => {
  const x = Math.sin(i * 127.1 + salt * 311.7) * 43758.5453;
  return x - Math.floor(x);
};

/** Моргание: 0..1 */
export const blinkAt = (f: number, seed = 0, period = 200) => {
  const off = Math.floor(rnd(seed, 9) * period);
  const p = (f + off) % period;
  const q = (f + off) % (period * 3);
  if (p < 8) return Math.sin((p / 8) * Math.PI);
  if (q > period * 2 && q < period * 2 + 8) return Math.sin(((q - period * 2) / 8) * Math.PI);
  return 0;
};
