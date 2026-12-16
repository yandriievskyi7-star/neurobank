import React from 'react';
import {V, VERT} from '../vert';
import {back, clamp, easeOut, ramp} from '../anim';
import {DISPLAY, HAND, MONO, RUBIK, SANS} from '../fonts';

/** Кривое солнышко — главный символ истории */
export const CrookedSun: React.FC<{x: number; y: number; r: number; color?: string; stroke?: number; spin?: number}> = ({x, y, r, color = '#F59E0B', stroke, spin = 0}) => {
  const sw = stroke ?? r * 0.16;
  return (
    <g transform={`translate(${x} ${y}) rotate(${spin - 8})`}>
      <path d={`M ${-r * 0.62} ${-r * 0.05} C ${-r * 0.7} ${-r * 0.72} ${r * 0.2} ${-r * 0.78} ${r * 0.6} ${-r * 0.35} C ${r * 0.85} ${r * 0.05} ${r * 0.5} ${r * 0.72} ${-r * 0.05} ${r * 0.62} C ${-r * 0.5} ${r * 0.58} ${-r * 0.66} ${r * 0.3} ${-r * 0.62} ${-r * 0.05} Z`} fill="#FFD43B" stroke={color} strokeWidth={sw} strokeLinejoin="round" />
      {Array.from({length: 9}).map((_, i) => {
        const a = (i / 9) * Math.PI * 2 + (i % 2 ? 0.12 : -0.08);
        const r1 = r * (0.85 + (i % 3) * 0.04);
        const r2 = r * (1.18 + (i % 2) * 0.16);
        return <line key={i} x1={Math.cos(a) * r1} y1={Math.sin(a) * r1} x2={Math.cos(a + 0.06) * r2} y2={Math.sin(a + 0.06) * r2} stroke={color} strokeWidth={sw} strokeLinecap="round" />;
      })}
      <circle cx={-r * 0.2} cy={-r * 0.1} r={sw * 0.6} fill={color} />
      <circle cx={r * 0.22} cy={-r * 0.16} r={sw * 0.6} fill={color} />
      <path d={`M ${-r * 0.3} ${r * 0.16} Q ${r * 0.02} ${r * 0.42} ${r * 0.34} ${r * 0.08}`} stroke={color} strokeWidth={sw * 0.8} fill="none" strokeLinecap="round" />
    </g>
  );
};

/** Титр части */
export const TitleCard: React.FC<{f: number; from: number; to: number; part: number; title: string}> = ({f, from, to, part, title}) => {
  if (f < from || f > to) return null;
  const a = ramp(f, from, from + 14, easeOut);
  const out = 1 - ramp(f, to - 12, to);
  const sc = 0.86 + 0.14 * back(clamp((f - from) / 22));
  const letters = title.split('');
  return (
    <div style={{position: 'absolute', inset: 0, background: `rgba(8,6,10,${0.72 * Math.min(a, out)})`, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', opacity: out}}>
      <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', transform: `scale(${VERT.on ? Math.min(1, 860 / (title.length * (title.length > 14 ? 118 : 150) * 0.66)) : 1})`}}>
      <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 30, letterSpacing: 12, color: '#FFD43B', opacity: a, marginBottom: 18}}>ЧАСТЬ {part}</div>
      <div style={{fontFamily: RUBIK, fontWeight: 900, fontSize: title.length > 14 ? 118 : 150, color: '#FFFFFF', transform: `scale(${sc})`, letterSpacing: 2, textShadow: '0 10px 0 #E0882A, 0 18px 40px rgba(0,0,0,0.6)'}}>
        {letters.map((ch, i) => {
          const d = clamp((f - from - i * 1.6) / 10);
          return (
            <span key={i} style={{display: 'inline-block', opacity: d, transform: `translateY(${(1 - easeOut(d)) * 40}px)`}}>
              {ch === ' ' ? ' ' : ch}
            </span>
          );
        })}
      </div>
      <svg width={220} height={220} style={{marginTop: 10, opacity: a}}>
        <CrookedSun x={110} y={110} r={62} spin={Math.sin(f * 0.05) * 6} />
      </svg>
      </div>
    </div>
  );
};

/** Карточка героя: имя + описание, выезжает сбоку */
export const NameCard: React.FC<{f: number; from: number; to: number; name: string; sub: string; x: number; y: number; color?: string; side?: 'L' | 'R'}> = ({
  f, from, to, name, sub, x, y, color = '#E23B3B', side = 'L',
}) => {
  if (f < from - 2 || f > to) return null;
  const a = ramp(f, from, from + 16, back);
  const out = 1 - ramp(f, to - 10, to);
  const dx = (1 - a) * (side === 'L' ? -260 : 260);
  return (
    <V x={x} w={560}>
    <div style={{position: 'absolute', left: x, top: y, transform: `translateX(${dx}px) rotate(${side === 'L' ? -3 : 3}deg)`, opacity: Math.min(1, a * 1.4) * out}}>
      <div style={{background: color, color: '#FFFFFF', fontFamily: RUBIK, fontWeight: 900, fontSize: 64, padding: '6px 26px 10px', borderRadius: 10, boxShadow: '0 10px 0 rgba(0,0,0,0.25)', display: 'inline-block'}}>{name}</div>
      <div style={{fontFamily: HAND, fontWeight: 700, fontSize: 46, color: '#FFFFFF', marginTop: 10, marginLeft: 8, textShadow: '0 3px 0 rgba(0,0,0,0.7), 0 0 12px rgba(0,0,0,0.7)', maxWidth: 620, lineHeight: 1.05}}>{sub}</div>
    </div>
    </V>
  );
};

/** Выноска «ЗАПОМНИТЕ» с нарисованным кружком вокруг цели (экранные координаты) */
export const Callout: React.FC<{f: number; from: number; to: number; x: number; y: number; r: number; text: string; tx: number; ty: number; color?: string}> = ({
  f, from, to, x, y, r, text, tx, ty, color = '#FF3B5C',
}) => {
  if (f < from || f > to) return null;
  const draw = ramp(f, from, from + 22, easeOut);
  const out = 1 - ramp(f, to - 10, to);
  const per = 2 * Math.PI * r * 1.15;
  const txtA = ramp(f, from + 10, from + 24, back);
  return (
    <div style={{position: 'absolute', inset: 0, opacity: out, pointerEvents: 'none'}}>
      <svg width={1920} height={1080} style={{position: 'absolute', inset: 0}}>
        <ellipse cx={x} cy={y} rx={r * 1.15} ry={r} fill="none" stroke={color} strokeWidth={9} strokeLinecap="round" strokeDasharray={per} strokeDashoffset={per * (1 - draw)} transform={`rotate(-12 ${x} ${y})`} />
        <path d={`M ${tx + (x > tx ? 160 : -10)} ${ty + 40} Q ${(x + tx) / 2} ${ty - 40} ${x - (x > tx ? r * 0.9 : -r * 0.9)} ${y - r * 0.5}`} stroke={color} strokeWidth={7} fill="none" strokeLinecap="round" strokeDasharray={900} strokeDashoffset={900 * (1 - draw)} />
      </svg>
      <V x={tx} w={text.length * 34}>
      <div style={{position: 'absolute', left: tx, top: ty, transform: `scale(${0.6 + 0.4 * txtA}) rotate(-4deg)`, transformOrigin: '0 50%', opacity: Math.min(1, txtA * 1.5), fontFamily: HAND, fontWeight: 700, fontSize: 70, color: '#FFFFFF', textShadow: `0 4px 0 ${color}, 0 0 16px rgba(0,0,0,0.6)`}}>
        {text}
      </div>
      </V>
    </div>
  );
};

/** Плашка времени/места */
export const Stamp: React.FC<{f: number; from: number; to: number; text: string; sub?: string; x?: number; y?: number}> = ({f, from, to, text, sub, x = 70, y = 60}) => {
  if (f < from || f > to) return null;
  const a = ramp(f, from, from + 12, easeOut);
  const out = 1 - ramp(f, to - 10, to);
  return (
    <V x={x} w={Math.max(text.length, (sub ?? '').length * 0.6) * 30 + 60}>
    <div style={{position: 'absolute', left: x, top: y, opacity: Math.min(a, out), transform: `translateY(${(1 - a) * -20}px)`}}>
      <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 40, color: '#FFFFFF', background: 'rgba(10,10,14,0.65)', padding: '8px 18px', borderLeft: '8px solid #FFD43B', letterSpacing: 4}}>{text}</div>
      {sub ? <div style={{fontFamily: SANS, fontWeight: 700, fontSize: 26, color: '#FFE9A8', marginTop: 8, marginLeft: 4, textShadow: '0 2px 8px #000'}}>{sub}</div> : null}
    </div>
    </V>
  );
};

/** Финальная карточка серии */
export const EndCard: React.FC<{f: number; from: number; next?: number; final?: boolean}> = ({f, from, next, final}) => {
  if (f < from) return null;
  const a = ramp(f, from, from + 18, easeOut);
  const t = ramp(f, from + 14, from + 36, back);
  const pulse = 1 + 0.03 * Math.sin((f - from) * 0.12);
  return (
    <div style={{position: 'absolute', inset: 0, background: `rgba(6,5,8,${0.82 * a})`, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center'}}>
      <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', transform: `scale(${VERT.on ? 0.78 : 1})`}}>
      <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 30, letterSpacing: 10, color: '#FFD43B', opacity: a}}>ЧУЖОЙ ЛИМОНАД</div>
      <div style={{fontFamily: RUBIK, fontWeight: 900, fontSize: 132, color: '#FFFFFF', marginTop: 16, transform: `scale(${(0.7 + 0.3 * t) * pulse})`, opacity: t, textShadow: '0 10px 0 #E0882A, 0 0 40px rgba(255,180,60,0.4)'}}>
        {final ? 'КОНЕЦ' : 'ПРОДОЛЖЕНИЕ'}
      </div>
      {!final && next ? (
        <div style={{marginTop: 26, fontFamily: DISPLAY, fontWeight: 900, fontSize: 48, color: '#0A0A0E', background: '#FFD43B', padding: '12px 34px', borderRadius: 14, opacity: ramp(f, from + 30, from + 44), transform: `translateY(${(1 - ramp(f, from + 30, from + 44, back)) * 30}px)`}}>
          ЧАСТЬ {next} →
        </div>
      ) : null}
      {final ? <div style={{marginTop: 24, fontFamily: HAND, fontWeight: 700, fontSize: 56, color: '#FFE9A8', opacity: ramp(f, from + 30, from + 50)}}>…или нет?</div> : null}
      </div>
    </div>
  );
};

/** Короткий текст-«удар» поверх кадра (экранные координаты) */
export const Punch: React.FC<{f: number; from: number; to: number; text: string; x: number; y: number; size?: number; color?: string; rot?: number; font?: string}> = ({
  f, from, to, text, x, y, size = 90, color = '#FFFFFF', rot = -4, font = RUBIK,
}) => {
  if (f < from || f > to) return null;
  const a = ramp(f, from, from + 10, back);
  const out = 1 - ramp(f, to - 8, to);
  return (
    <V x={x - (text.length * size * 0.33)} w={text.length * size * 0.66}>
    <div style={{position: 'absolute', left: x, top: y, transform: `translate(-50%,-50%) scale(${0.4 + 0.6 * a}) rotate(${rot}deg)`, opacity: Math.min(1, a * 2) * out, fontFamily: font, fontWeight: 900, fontSize: size, color, whiteSpace: 'nowrap', textShadow: '0 6px 0 rgba(0,0,0,0.55), 0 0 20px rgba(0,0,0,0.5)'}}>
      {text}
    </div>
    </V>
  );
};
