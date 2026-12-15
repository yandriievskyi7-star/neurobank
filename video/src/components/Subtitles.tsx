import React from 'react';
import {FPS, TL, Word} from '../tl';
import {clamp} from '../anim';
import {MONO, SANS} from '../fonts';

type Chunk = {words: Word[]; s: number; e: number; speaker: string; lineEnd: number; nextStart: number};

const LABEL: Record<string, {t: string; c: string; hl: string}> = {
  NAR: {t: '', c: '#FFD84D', hl: '#FFD84D'},
  TEMA: {t: 'ТЁМА', c: '#7FE7FF', hl: '#7FE7FF'},
  LENA: {t: 'ЛЕНА', c: '#FF9CC2', hl: '#FF9CC2'},
  LENA_ECHO: {t: 'ЛЕНА', c: '#B9C6E0', hl: '#DDE6F7'},
  LENA_ADULT: {t: 'ЛЕНА', c: '#C59BFF', hl: '#D9B8FF'},
  SYS: {t: 'СИСТЕМА', c: '#49D2FF', hl: '#49D2FF'},
};

const MAXC = 40;

const buildChunks = (): Chunk[] => {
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

const CHUNKS = buildChunks();

export const Subtitles: React.FC<{f: number}> = ({f}) => {
  const t = f / FPS;
  const c = CHUNKS.find((x) => t >= x.s - 0.06 && t <= x.e);
  if (!c) return null;
  const lab = LABEL[c.speaker];
  const isSys = c.speaker === 'SYS';
  const appear = clamp((t - (c.s - 0.06)) / 0.1);
  const vanish = clamp((c.e - t) / 0.08);
  const a = Math.min(appear, vanish);
  return (
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 64, display: 'flex', flexDirection: 'column', alignItems: 'center', opacity: a}}>
      {lab.t ? (
        <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 22, letterSpacing: 3, color: '#0A0D14', background: lab.c, padding: '3px 12px', borderRadius: 5, marginBottom: 10, transform: `translateY(${(1 - appear) * 8}px)`}}>
          {lab.t}
        </div>
      ) : null}
      <div
        style={{
          maxWidth: 1500, textAlign: 'center', fontFamily: isSys ? MONO : SANS, fontWeight: isSys ? 800 : 800,
          fontSize: isSys ? 46 : 52, lineHeight: 1.18, color: '#FFFFFF', padding: '10px 28px 14px',
          background: 'rgba(5,7,14,0.5)', borderRadius: 14,
          textShadow: '0 3px 0 rgba(0,0,0,0.85), 0 0 14px rgba(0,0,0,0.9), 2px 0 0 #000, -2px 0 0 #000, 0 -2px 0 #000',
          transform: `translateY(${(1 - appear) * 10}px)`, fontStyle: c.speaker === 'LENA_ECHO' ? 'italic' : 'normal',
        }}
      >
        {c.words.map((w, i) => {
          const active = t >= w.s && t <= w.e + 0.04;
          const done = t > w.e + 0.04;
          const pop = active ? 1 + 0.06 * Math.sin(clamp((t - w.s) / Math.max(0.05, w.e - w.s)) * Math.PI) : 1;
          return (
            <span key={i} style={{display: 'inline-block', marginRight: 14, color: active ? lab.hl : done ? '#FFFFFF' : 'rgba(255,255,255,0.78)', transform: `scale(${pop})`}}>
              {w.w}
            </span>
          );
        })}
      </div>
    </div>
  );
};
