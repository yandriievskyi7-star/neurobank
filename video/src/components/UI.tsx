import React from 'react';
import {clamp, easeOut, ramp, rnd} from '../anim';
import {DISPLAY, MONO} from '../fonts';

export type Variant = 'info' | 'alert' | 'gold' | 'purple';
export const COL: Record<Variant, {c: string; bg: string; glow: string}> = {
  info: {c: '#49D2FF', bg: 'rgba(6,20,40,0.86)', glow: 'rgba(73,210,255,0.55)'},
  alert: {c: '#FF3B4E', bg: 'rgba(40,6,12,0.88)', glow: 'rgba(255,59,78,0.6)'},
  gold: {c: '#FFC24B', bg: 'rgba(36,24,4,0.86)', glow: 'rgba(255,194,75,0.55)'},
  purple: {c: '#B67CFF', bg: 'rgba(22,8,40,0.88)', glow: 'rgba(182,124,255,0.6)'},
};

export type Row = {k?: string; v: string; hl?: Variant; big?: boolean; quote?: boolean};

/** Печать текста: сколько символов видно к кадру */
const typed = (text: string, f: number, start: number, cps = 85) => {
  const n = Math.floor(((f - start) / 60) * cps);
  return text.slice(0, clamp(n, 0, text.length));
};

/** Большое голографическое окно Системы */
export const SysPanel: React.FC<{
  f: number; from: number; to: number; variant: Variant; title: string; rows: Row[];
  x?: number; y?: number; w?: number; header?: string; scale?: number;
}> = ({f, from, to, variant, title, rows, x = 960, y = 420, w = 1060, header = 'СИСТЕМА', scale = 1}) => {
  if (f < from || f > to) return null;
  const col = COL[variant];
  const open = ramp(f, from, from + 14, easeOut);
  const close = ramp(f, to - 12, to);
  const sy = Math.max(0.02, open) * (1 - close * 0.98);
  const flick = f - from < 10 ? (rnd(f, 3) > 0.35 ? 1 : 0.35) : 1;
  const alpha = (1 - close) * flick;
  let t0 = from + 12;
  const tw = (s: string) => {
    const start = t0;
    t0 += Math.ceil((s.length / 85) * 60) + 4;
    return typed(s, f, start);
  };
  const titleT = tw(title);
  return (
    <div
      style={{
        position: 'absolute', left: x - (w * scale) / 2, top: y, width: w, transform: `scale(${scale}, ${scale * sy})`,
        transformOrigin: '50% 0%', opacity: alpha,
      }}
    >
      <div
        style={{
          position: 'relative', background: col.bg, border: `2px solid ${col.c}`, borderRadius: 10,
          boxShadow: `0 0 40px ${col.glow}, inset 0 0 60px ${col.glow.replace(/0\.\d+\)/, '0.18)')}`,
          padding: '22px 40px 30px', overflow: 'hidden',
        }}
      >
        <div style={{position: 'absolute', inset: 0, background: 'repeating-linear-gradient(0deg, rgba(255,255,255,0.035) 0 2px, transparent 2px 5px)'}} />
        <div style={{display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontFamily: MONO, fontWeight: 700, fontSize: 22, color: col.c, letterSpacing: 4, opacity: 0.9}}>
          <span>◆ {header}</span>
          <span style={{opacity: 0.6}}>{variant === 'purple' ? 'ID ?-????' : 'ID 0x2011'}</span>
        </div>
        <div style={{height: 2, background: col.c, opacity: 0.5, margin: '14px 0 20px'}} />
        <div style={{fontFamily: DISPLAY, fontWeight: 900, fontSize: 46, color: '#FFFFFF', textShadow: `0 0 18px ${col.glow}`, letterSpacing: 1, minHeight: 56}}>
          {titleT}
        </div>
        <div style={{marginTop: 16}}>
          {rows.map((r, i) => {
            const full = (r.k ? r.k + ' ' : '') + r.v;
            const s = tw(full);
            const kLen = r.k ? r.k.length + 1 : 0;
            const kPart = s.slice(0, kLen);
            const vPart = s.slice(kLen);
            const hl = r.hl ? COL[r.hl].c : '#E9F3FF';
            return (
              <div key={i} style={{fontFamily: MONO, fontWeight: r.big ? 800 : 500, fontSize: r.big ? 40 : 30, lineHeight: 1.38, color: '#E9F3FF', marginTop: r.big ? 10 : 2, fontStyle: r.quote ? 'italic' : 'normal', minHeight: r.big ? 54 : 40}}>
                <span style={{color: col.c, opacity: 0.85}}>{kPart}</span>
                <span style={{color: hl, textShadow: r.hl ? `0 0 14px ${COL[r.hl].glow}` : undefined}}>{vPart}</span>
                {s.length > 0 && s.length < full.length ? <span style={{color: col.c}}>▌</span> : null}
              </div>
            );
          })}
        </div>
        {[0, 1, 2, 3].map((c) => (
          <div key={c} style={{position: 'absolute', width: 26, height: 26, borderColor: col.c, borderStyle: 'solid', borderWidth: 0,
            ...(c === 0 ? {left: 8, top: 8, borderLeftWidth: 4, borderTopWidth: 4} : c === 1 ? {right: 8, top: 8, borderRightWidth: 4, borderTopWidth: 4} : c === 2 ? {left: 8, bottom: 8, borderLeftWidth: 4, borderBottomWidth: 4} : {right: 8, bottom: 8, borderRightWidth: 4, borderBottomWidth: 4})}} />
        ))}
      </div>
    </div>
  );
};

/** Тост-апгрейд (слева сверху) */
export const Toast: React.FC<{f: number; from: number; dur: number; variant: Variant; title: string; text: string; icon: string; slot?: number}> = ({f, from, dur, variant, title, text, icon, slot = 0}) => {
  const to = from + dur;
  if (f < from || f > to) return null;
  const col = COL[variant];
  const inP = ramp(f, from, from + 16, easeOut);
  const outP = ramp(f, to - 14, to);
  const x = -620 * (1 - inP) - 620 * outP;
  const flick = f - from < 8 && rnd(f, 5) > 0.5 ? 0.4 : 1;
  const prog = clamp((f - from) / dur);
  return (
    <div style={{position: 'absolute', left: 48 + x, top: 48 + slot * 132, width: 600, opacity: flick}}>
      <div style={{display: 'flex', alignItems: 'center', gap: 18, background: col.bg, border: `2px solid ${col.c}`, borderRadius: 10, padding: '16px 20px', boxShadow: `0 0 28px ${col.glow}`, position: 'relative', overflow: 'hidden'}}>
        <div style={{width: 64, height: 64, flex: '0 0 64px', borderRadius: 8, border: `2px solid ${col.c}`, display: 'flex', alignItems: 'center', justifyContent: 'center', fontFamily: MONO, fontWeight: 800, fontSize: 34, color: col.c, background: 'rgba(255,255,255,0.04)'}}>
          {icon}
        </div>
        <div style={{flex: 1}}>
          <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 27, color: col.c, letterSpacing: 1.5}}>{title}</div>
          <div style={{fontFamily: MONO, fontWeight: 500, fontSize: 23, color: '#E9F3FF', marginTop: 4, lineHeight: 1.25}}>{text}</div>
        </div>
        <div style={{position: 'absolute', left: 0, bottom: 0, height: 4, width: `${(1 - prog) * 100}%`, background: col.c, opacity: 0.8}} />
      </div>
    </div>
  );
};

/** Метка-сканер, привязанная к персонажу в координатах сцены */
export const Tag: React.FC<{f: number; from: number; x: number; y: number; variant: Variant; title: string; sub?: string; side?: 'L' | 'R'; to?: number; scale?: number}> = ({f, from, x, y, variant, title, sub, side = 'R', to = 1e9, scale = 1}) => {
  if (f < from || f > to) return null;
  const col = COL[variant];
  const p = ramp(f, from, from + 18, easeOut);
  const out = ramp(f, to - 10, to);
  const lineLen = 90 * p;
  const flick = f - from < 10 && rnd(f, 8) > 0.5 ? 0.3 : 1;
  return (
    <div style={{position: 'absolute', left: x, top: y, opacity: (1 - out) * flick, transform: `scale(${scale})`, transformOrigin: '0 0'}}>
      <div style={{position: 'absolute', left: -9, top: -9, width: 18, height: 18, borderRadius: 9, border: `3px solid ${col.c}`, boxShadow: `0 0 14px ${col.glow}`}} />
      <div style={{position: 'absolute', left: side === 'R' ? 8 : -8 - lineLen, top: -1.5, width: lineLen, height: 3, background: col.c}} />
      <div
        style={{
          position: 'absolute', top: -34, [side === 'R' ? 'left' : 'right']: 100, whiteSpace: 'nowrap',
          background: col.bg, border: `2px solid ${col.c}`, borderRadius: 8, padding: '8px 16px', boxShadow: `0 0 22px ${col.glow}`,
          clipPath: `inset(0 ${(1 - p) * 100}% 0 0)`,
        } as React.CSSProperties}
      >
        <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 26, color: col.c, letterSpacing: 1}}>{title}</div>
        {sub ? <div style={{fontFamily: MONO, fontWeight: 500, fontSize: 21, color: '#E9F3FF'}}>{sub}</div> : null}
      </div>
    </div>
  );
};

/** Рамка прицела вокруг цели */
export const Reticle: React.FC<{f: number; from: number; x: number; y: number; w: number; h: number; variant: Variant; to?: number}> = ({f, from, x, y, w, h, variant, to = 1e9}) => {
  if (f < from || f > to) return null;
  const col = COL[variant];
  const p = ramp(f, from, from + 20, easeOut);
  const k = 1.6 - 0.6 * p;
  const L = 34;
  const st = {position: 'absolute' as const, width: L, height: L, borderColor: col.c, borderStyle: 'solid', borderWidth: 0, filter: `drop-shadow(0 0 6px ${col.glow})`};
  const ww = w * k, hh = h * k;
  return (
    <div style={{position: 'absolute', left: x - ww / 2, top: y - hh / 2, width: ww, height: hh, opacity: p * (1 - ramp(f, to - 10, to))}}>
      <div style={{...st, left: 0, top: 0, borderLeftWidth: 5, borderTopWidth: 5}} />
      <div style={{...st, right: 0, top: 0, borderRightWidth: 5, borderTopWidth: 5}} />
      <div style={{...st, left: 0, bottom: 0, borderLeftWidth: 5, borderBottomWidth: 5}} />
      <div style={{...st, right: 0, bottom: 0, borderRightWidth: 5, borderBottomWidth: 5}} />
    </div>
  );
};
