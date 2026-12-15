import React from 'react';
import {Img, staticFile} from 'remotion';
import {clamp, rnd} from '../anim';

export const Vignette: React.FC<{k?: number}> = ({k = 0.55}) => (
  <div style={{position: 'absolute', inset: 0, background: `radial-gradient(ellipse at 50% 46%, rgba(0,0,0,0) 52%, rgba(0,0,0,${k}) 100%)`, pointerEvents: 'none'}} />
);

export const Grain: React.FC<{f: number; o?: number}> = ({f, o = 0.07}) => {
  const i = Math.floor(f / 2) % 6;
  const dx = Math.floor(rnd(f, 2) * 200);
  const dy = Math.floor(rnd(f, 4) * 200);
  return (
    <div style={{position: 'absolute', inset: 0, overflow: 'hidden', opacity: o, mixBlendMode: 'overlay', pointerEvents: 'none'}}>
      <Img src={staticFile(`grain/g${i}.png`)} style={{position: 'absolute', left: -dx, top: -dy, width: 2400, height: 1350, imageRendering: 'pixelated'}} />
    </div>
  );
};

export const Scanlines: React.FC<{o?: number; f?: number}> = ({o = 0.25, f = 0}) => (
  <div style={{position: 'absolute', inset: 0, opacity: o, pointerEvents: 'none',
    background: `repeating-linear-gradient(0deg, rgba(0,0,0,0.5) 0 2px, transparent 2px 6px)`, backgroundPosition: `0 ${(f * 2) % 6}px`}} />
);

export const Flash: React.FC<{f: number; at: number; d?: number; color?: string; peak?: number}> = ({f, at, d = 14, color = '#FFFFFF', peak = 1}) => {
  if (f < at || f > at + d) return null;
  const p = 1 - (f - at) / d;
  return <div style={{position: 'absolute', inset: 0, background: color, opacity: peak * p * p}} />;
};

/** Глитч: копии сцены, нарезанные полосами со сдвигом + цветные полосы */
export const Glitch: React.FC<{f: number; at: number; d?: number; amp?: number; children: React.ReactNode}> = ({f, at, d = 18, amp = 1, children}) => {
  const on = f >= at && f <= at + d;
  if (!on) return <>{children}</>;
  const k = (1 - (f - at) / d) * amp;
  const bands = Array.from({length: 5}).map((_, i) => {
    const y = rnd(f * 7 + i, 1) * 100;
    const h = 2 + rnd(f * 3 + i, 2) * 12;
    const dx = (rnd(f * 5 + i, 3) - 0.5) * 160 * k;
    return {y, h, dx, tint: i % 2 === 0 ? 'rgba(255,0,90,0.35)' : 'rgba(0,230,255,0.35)'};
  });
  const jx = (rnd(f, 11) - 0.5) * 30 * k;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <div style={{position: 'absolute', inset: 0, transform: `translateX(${jx}px)`}}>{children}</div>
      {bands.map((b, i) => (
        <div key={i} style={{position: 'absolute', inset: 0, clipPath: `inset(${b.y}% 0 ${clamp(100 - b.y - b.h, 0, 100)}% 0)`, transform: `translateX(${b.dx}px)`}}>
          {children}
          <div style={{position: 'absolute', inset: 0, background: b.tint, mixBlendMode: 'screen'}} />
        </div>
      ))}
      {Array.from({length: 4}).map((_, i) => (
        <div key={'n' + i} style={{position: 'absolute', left: `${rnd(f + i, 21) * 90}%`, top: `${rnd(f + i, 22) * 95}%`, width: 40 + rnd(f + i, 23) * 260, height: 4 + rnd(f + i, 24) * 18, background: i % 2 ? '#FF2D6F' : '#2DF0FF', opacity: 0.55 * k, mixBlendMode: 'screen'}} />
      ))}
    </div>
  );
};

/** Пылинки в луче света */
export const Dust: React.FC<{f: number; n?: number; x: number; y: number; w: number; h: number; color?: string; seed?: number; o?: number}> = ({f, n = 40, x, y, w, h, color = '#FFF3D0', seed = 1, o = 0.7}) => (
  <g>
    {Array.from({length: n}).map((_, i) => {
      const px = x + ((rnd(i, seed) * w + f * (0.15 + rnd(i, seed + 1) * 0.3)) % w);
      const py = y + ((rnd(i, seed + 2) * h + Math.sin(f * 0.02 + i) * 10 - f * 0.08) % h + h) % h;
      const r = 1 + rnd(i, seed + 3) * 2.4;
      const tw = 0.4 + 0.6 * Math.abs(Math.sin(f * 0.03 + i));
      return <circle key={i} cx={px} cy={py} r={r} fill={color} opacity={o * tw} />;
    })}
  </g>
);
