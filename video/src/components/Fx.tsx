import React from 'react';
import {clamp, rnd} from '../anim';

/** Искорки-звёздочки (SVG, в координатах сцены) */
export const Sparkles: React.FC<{f: number; x: number; y: number; w: number; h: number; n?: number; color?: string; k?: number; seed?: number; size?: number}> = ({
  f, x, y, w, h, n = 14, color = '#FFF6C9', k = 1, seed = 3, size = 1,
}) => {
  if (k <= 0.01) return null;
  return (
    <g opacity={k}>
      {Array.from({length: n}).map((_, i) => {
        const per = 50 + rnd(i, seed) * 50;
        const ph = ((f + rnd(i, seed + 1) * per) % per) / per;
        const a = Math.sin(ph * Math.PI);
        const px = x + rnd(i, seed + 2) * w;
        const py = y + rnd(i, seed + 3) * h - ph * 20;
        const r = (6 + rnd(i, seed + 4) * 12) * a * size;
        return (
          <path
            key={i}
            d={`M ${px} ${py - r} Q ${px} ${py} ${px + r} ${py} Q ${px} ${py} ${px} ${py + r} Q ${px} ${py} ${px - r} ${py} Q ${px} ${py} ${px} ${py - r} Z`}
            fill={color}
            opacity={0.9}
          />
        );
      })}
    </g>
  );
};

/** Сердечки, всплывающие вверх */
export const Hearts: React.FC<{f: number; from: number; x: number; y: number; n?: number; spread?: number; color?: string; dur?: number}> = ({
  f, from, x, y, n = 7, spread = 160, color = '#FF5C8A', dur = 90,
}) => {
  const t = f - from;
  if (t < 0 || t > dur + 40) return null;
  return (
    <g>
      {Array.from({length: n}).map((_, i) => {
        const d = t - i * 5;
        if (d < 0 || d > dur) return null;
        const p = d / dur;
        const px = x + (rnd(i, 7) - 0.5) * spread + Math.sin(d * 0.08 + i) * 14;
        const py = y - p * (180 + rnd(i, 8) * 140);
        const k = (14 + rnd(i, 9) * 14) * Math.min(1, d / 10);
        const o = 1 - Math.pow(p, 2);
        return (
          <path
            key={i}
            d={`M ${px} ${py + k * 0.9} C ${px - k * 1.6} ${py - k * 0.2} ${px - k * 0.7} ${py - k * 1.4} ${px} ${py - k * 0.45} C ${px + k * 0.7} ${py - k * 1.4} ${px + k * 1.6} ${py - k * 0.2} ${px} ${py + k * 0.9} Z`}
            fill={color}
            opacity={o}
          />
        );
      })}
    </g>
  );
};

/** Боке (div-оверлей): мягкие круги света */
export const Bokeh: React.FC<{f: number; n?: number; color?: string; o?: number; seed?: number}> = ({f, n = 16, color = '255,214,140', o = 0.5, seed = 5}) => (
  <div style={{position: 'absolute', inset: 0, pointerEvents: 'none', opacity: o}}>
    {Array.from({length: n}).map((_, i) => {
      const r = 40 + rnd(i, seed) * 120;
      const x = (rnd(i, seed + 1) * 2100 + f * (0.2 + rnd(i, seed + 2) * 0.4)) % 2200 - 140;
      const y = rnd(i, seed + 3) * 1080 + Math.sin(f * 0.01 + i) * 20;
      return (
        <div key={i} style={{position: 'absolute', left: x - r, top: y - r, width: r * 2, height: r * 2, borderRadius: '50%', background: `radial-gradient(circle, rgba(${color},0.55) 0%, rgba(${color},0.25) 55%, rgba(${color},0) 72%)`}} />
      );
    })}
  </div>
);

/** Аниме-линии скорости / фокуса к центру */
export const FocusLines: React.FC<{f: number; k: number; cx?: number; cy?: number; color?: string}> = ({f, k, cx = 960, cy = 540, color = '#FFFFFF'}) => {
  if (k <= 0.01) return null;
  return (
    <svg width={1920} height={1080} style={{position: 'absolute', inset: 0, pointerEvents: 'none', opacity: k}}>
      {Array.from({length: 46}).map((_, i) => {
        const a = (i / 46) * Math.PI * 2 + rnd(i + Math.floor(f / 3), 2) * 0.05;
        const r1 = 520 + rnd(i + Math.floor(f / 3), 3) * 260;
        const r2 = 1400;
        const w = 3 + rnd(i, 4) * 10;
        const x1 = cx + Math.cos(a) * r1, y1 = cy + Math.sin(a) * r1;
        const x2 = cx + Math.cos(a + w * 0.002) * r2, y2 = cy + Math.sin(a + w * 0.002) * r2;
        const x3 = cx + Math.cos(a - w * 0.002) * r2, y3 = cy + Math.sin(a - w * 0.002) * r2;
        return <path key={i} d={`M ${x1} ${y1} L ${x2} ${y2} L ${x3} ${y3} Z`} fill={color} opacity={0.75} />;
      })}
    </svg>
  );
};

/** Дождь (div-оверлей) */
export const Rain: React.FC<{f: number; o?: number; n?: number; angle?: number}> = ({f, o = 0.35, n = 90, angle = 12}) => (
  <svg width={1920} height={1080} style={{position: 'absolute', inset: 0, pointerEvents: 'none', opacity: o}}>
    {Array.from({length: n}).map((_, i) => {
      const sp = 26 + rnd(i, 1) * 18;
      const x = (rnd(i, 2) * 2200 + f * sp * 0.2) % 2200 - 140;
      const y = ((rnd(i, 3) * 1200 + f * sp) % 1300) - 120;
      const l = 30 + rnd(i, 4) * 50;
      const dx = Math.tan((angle * Math.PI) / 180) * l;
      return <line key={i} x1={x} y1={y} x2={x - dx} y2={y - l} stroke="#CFE3FF" strokeWidth={1.5 + rnd(i, 5) * 1.5} opacity={0.5 + rnd(i, 6) * 0.5} />;
    })}
  </svg>
);

/** Снег (div-оверлей) */
export const Snow: React.FC<{f: number; o?: number; n?: number}> = ({f, o = 0.9, n = 70}) => (
  <svg width={1920} height={1080} style={{position: 'absolute', inset: 0, pointerEvents: 'none', opacity: o}}>
    {Array.from({length: n}).map((_, i) => {
      const sp = 1 + rnd(i, 1) * 2.2;
      const x = (rnd(i, 2) * 2000 + Math.sin(f * 0.02 + i) * 30 + f * 0.4) % 2000 - 40;
      const y = ((rnd(i, 3) * 1150 + f * sp) % 1150) - 40;
      const r = 2 + rnd(i, 4) * 5;
      return <circle key={i} cx={x} cy={y} r={r} fill="#FFFFFF" opacity={0.6 + rnd(i, 5) * 0.4} />;
    })}
  </svg>
);

/** Тёплый засвет плёнки */
export const LightLeak: React.FC<{f: number; k?: number; color?: string}> = ({f, k = 0.4, color = '255,170,80'}) => {
  const x = 30 + Math.sin(f * 0.012) * 20;
  return <div style={{position: 'absolute', inset: 0, pointerEvents: 'none', mixBlendMode: 'screen', opacity: k, background: `radial-gradient(ellipse at ${x}% 10%, rgba(${color},0.7) 0%, rgba(${color},0.15) 35%, rgba(0,0,0,0) 60%)`}} />;
};

/** Перемотка назад: VHS-полосы и счётчик */
export const Rewind: React.FC<{f: number; from: number; d: number; label?: string}> = ({f, from, d, label}) => {
  const t = f - from;
  if (t < 0 || t > d) return null;
  const k = Math.sin((t / d) * Math.PI);
  return (
    <div style={{position: 'absolute', inset: 0, pointerEvents: 'none'}}>
      {Array.from({length: 9}).map((_, i) => (
        <div key={i} style={{position: 'absolute', left: 0, right: 0, top: `${(rnd(i + Math.floor(t / 2), 1) * 100).toFixed(1)}%`, height: 6 + rnd(i, 2) * 26, background: 'rgba(255,255,255,0.35)', mixBlendMode: 'screen', opacity: k}} />
      ))}
      <div style={{position: 'absolute', inset: 0, background: 'rgba(30,40,60,0.25)', opacity: k}} />
      {label ? (
        <div style={{position: 'absolute', left: 60, top: 50, fontFamily: 'JBMono', fontWeight: 800, fontSize: 52, color: '#FFFFFF', textShadow: '0 0 12px #000', opacity: clamp(k * 2)}}>
          ◀◀ {label}
        </div>
      ) : null}
    </div>
  );
};

/** Цветокоррекция-обёртка */
export const Grade: React.FC<{sat?: number; bri?: number; con?: number; hue?: number; sepia?: number; children: React.ReactNode}> = ({sat = 1, bri = 1, con = 1, hue = 0, sepia = 0, children}) => (
  <div style={{position: 'absolute', inset: 0, filter: `saturate(${sat}) brightness(${bri}) contrast(${con}) hue-rotate(${hue}deg) sepia(${sepia})`}}>{children}</div>
);

/** Капли конденсата на стекле (SVG) */
export const Drops: React.FC<{x: number; y: number; w: number; h: number; n?: number; seed?: number; f?: number}> = ({x, y, w, h, n = 22, seed = 4, f = 0}) => (
  <g>
    {Array.from({length: n}).map((_, i) => {
      const fall = i % 7 === 0 ? ((f * 0.6 + rnd(i, seed) * 200) % (h * 1.2)) : 0;
      const px = x + rnd(i, seed + 1) * w;
      const py = y + rnd(i, seed + 2) * h + fall;
      if (py > y + h) return null;
      const r = 2 + rnd(i, seed + 3) * 5;
      return (
        <g key={i}>
          <ellipse cx={px} cy={py} rx={r * 0.8} ry={r} fill="#FFFFFF" opacity={0.55} />
          <circle cx={px - r * 0.25} cy={py - r * 0.3} r={r * 0.3} fill="#FFFFFF" opacity={0.9} />
        </g>
      );
    })}
  </g>
);
