import React from 'react';
import {FPS, TL, Word} from '../tl';
import {clamp} from '../anim';
import {MONO, SANS} from '../fonts';

type Chunk = {words: Word[]; s: number; e: number; speaker: string; lineEnd: number; nextStart: number};

const LABEL: Record<string, {t: string; c: string; hl: string}> = {
  SONYA: {t: '', c: '#FFD84D', hl: '#FFD84D'},
  SONYA_D: {t: 'СОНЯ', c: '#FFB347', hl: '#FFC56B'},
  DEN: {t: 'ДЕНИС', c: '#FF5A5A', hl: '#FF8A8A'},
  ILYA: {t: 'ИЛЬЯ', c: '#7CC8FF', hl: '#9BD6FF'},
  ILYA_L: {t: 'ПИСЬМО ИЛЬИ', c: '#C9E7FF', hl: '#BFE3FF'},
  HOST: {t: 'ВЕДУЩИЙ', c: '#B794F6', hl: '#D2B8FF'},
};

const buildChunks = (MAXC: number): Chunk[] => {
  const out: Chunk[] = [];
  TL.lines.forEach((ln, li) => {
    const next = TL.lines[li + 1];
    const nextStart = next ? next.start : TL.duration;
    let cur: Word[] = [];
    let len = 0;
    const flush = () => {
      if (cur.length) out.push({words: cur, s: cur[0].s, e: cur[cur.length - 1].e, speaker: ln.speaker, lineEnd: ln.end, nextStart});
      cur = [];
      len = 0;
    };
    ln.words.forEach((w, i) => {
      if (len + w.w.length + 1 > MAXC && cur.length) flush();
      cur.push(w);
      len += w.w.length + 1;
      const rest = ln.words.slice(i + 1).reduce((a, x) => a + x.w.length + 1, 0);
      if (/[.!?…]$/.test(w.w) && len > 14 && rest > 6) flush();
    });
    flush();
  });
  // каждому чанку — конец показа: до начала следующего чанка (или +0.6с после реплики)
  out.forEach((c, i) => {
    const nx = out[i + 1];
    const hold = Math.min(c.e + 0.7, c.nextStart - 0.05);
    c.e = nx && nx.s < hold ? nx.s - 0.02 : Math.max(c.e + 0.1, hold);
  });
  return out;
};

const CACHE = new Map<unknown, Chunk[]>();
const CACHE_V = new Map<unknown, Chunk[]>();
const chunks = (vert: boolean): Chunk[] => {
  const c = vert ? CACHE_V : CACHE;
  if (!c.has(TL)) c.set(TL, buildChunks(vert ? 26 : 40));
  return c.get(TL)!;
};

/** vert: вариант для Shorts — крупнее, уже, прижат к верху своего контейнера */
export const Subtitles: React.FC<{f: number; vert?: boolean}> = ({f, vert = false}) => {
  const t = f / FPS;
  const c = chunks(vert).find((x) => t >= x.s - 0.06 && t <= x.e);
  if (!c) return null;
  const lab = LABEL[c.speaker];
  const isSys = false;
  const appear = clamp((t - (c.s - 0.06)) / 0.1);
  const vanish = clamp((c.e - t) / 0.08);
  const a = Math.min(appear, vanish);
  return (
    <div style={{position: 'absolute', left: 0, right: 0, ...(vert ? {top: 0} : {bottom: 64}), display: 'flex', flexDirection: 'column', alignItems: 'center', opacity: a}}>
      {lab.t ? (
        <div style={{fontFamily: MONO, fontWeight: 800, fontSize: vert ? 32 : 28, letterSpacing: 3, color: '#0A0D14', background: lab.c, padding: '3px 12px', borderRadius: 5, marginBottom: 10, transform: `translateY(${(1 - appear) * 8}px)`}}>
          {lab.t}
        </div>
      ) : null}
      <div
        style={{
          maxWidth: vert ? 1000 : 1500, textAlign: 'center', fontFamily: isSys ? MONO : SANS, fontWeight: isSys ? 800 : 800,
          fontSize: vert ? 66 : 52, lineHeight: 1.18, color: '#FFFFFF', padding: '10px 28px 14px',
          background: 'rgba(5,7,14,0.5)', borderRadius: 14,
          textShadow: '0 3px 0 rgba(0,0,0,0.85), 0 0 14px rgba(0,0,0,0.9), 2px 0 0 #000, -2px 0 0 #000, 0 -2px 0 #000',
          transform: `translateY(${(1 - appear) * 10}px)`, fontStyle: c.speaker === 'ILYA_L' ? 'italic' : 'normal',
        }}
      >
        {c.words.map((w, i) => {
          const active = t >= w.s && t <= w.e + 0.04;
          const done = t > w.e + 0.04;
          const pop = active ? 1 + 0.06 * Math.sin(clamp((t - w.s) / Math.max(0.05, w.e - w.s)) * Math.PI) : 1;
          return (
            <span key={i} style={{display: 'inline-block', marginRight: vert ? 16 : 14, color: active ? lab.hl : done ? '#FFFFFF' : 'rgba(255,255,255,0.78)', transform: `scale(${pop})`}}>
              {w.w}
            </span>
          );
        })}
      </div>
    </div>
  );
};
