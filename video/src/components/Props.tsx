import React from 'react';
import {clamp, ramp, rnd} from '../anim';
import {HAND} from '../fonts';
import {CrookedSun} from './Text';
import {shade} from './Person';

/** Письмо Ильи крупно (SVG, 1920×1080). lines — строки; reveal — сколько символов уже «написано» (Infinity — всё). */
export const LetterCU: React.FC<{
  f: number; lines: string[]; reveal?: number; x?: number; y?: number; s?: number; rot?: number; tear?: number; hl?: number[]; dim?: number; size?: number; scribble?: number;
}> = ({f, lines, reveal = 1e9, x = 960, y = 540, s = 1, rot = -2, tear = -1, hl = [], dim = 0, size = 46, scribble = 0}) => {
  let left = reveal;
  return (
    <g transform={`translate(${x} ${y}) rotate(${rot}) scale(${s})`}>
      <rect x={-560} y={-470} width={1120} height={960} rx={8} fill="#000" opacity={0.3} transform="translate(14 18)" />
      <rect x={-560} y={-470} width={1120} height={960} rx={8} fill="#FBF5E6" />
      {/* линейки тетради */}
      {Array.from({length: 17}).map((_, i) => <line key={i} x1={-560} x2={560} y1={-380 + i * 54} y2={-380 + i * 54} stroke="#BFD3EA" strokeWidth={2} />)}
      <line x1={-460} x2={-460} y1={-470} y2={490} stroke="#F2A0A0" strokeWidth={3} />
      {/* сгибы */}
      <line x1={-560} x2={560} y1={-150} y2={-150} stroke="#E4D9BF" strokeWidth={3} />
      <line x1={-560} x2={560} y1={170} y2={170} stroke="#E4D9BF" strokeWidth={3} />
      <CrookedSun x={440} y={-360} r={54} spin={Math.sin(f * 0.04) * 4} />
      {lines.map((ln, i) => {
        const n = Math.max(0, Math.min(ln.length, left));
        left -= ln.length;
        if (n <= 0) return null;
        const on = hl.includes(i);
        return (
          <g key={i}>
            {on ? <rect x={-440} y={-388 + i * 54 - 8} width={Math.min(900, ln.length * size * 0.42)} height={50} fill="#FFE066" opacity={0.6} rx={6} /> : null}
            <text x={-430} y={-392 + i * 54 + 34} fontFamily={HAND} fontWeight={700} fontSize={size} fill="#24356B">
              {ln.slice(0, Math.floor(n))}
            </text>
          </g>
        );
      })}
      {Array.from({length: scribble}).map((_, i) => {
        const yy = -392 + (lines.length + i) * 54 + 26;
        const w = i % 4 === 3 ? 420 : 860 - (i % 3) * 60;
        let d = `M -430 ${yy}`;
        for (let k = 0; k < w / 18; k++) d += ` q 9 ${k % 2 ? 12 : -14} 18 ${(rnd(i * 31 + k, 2) - 0.5) * 6}`;
        return <path key={'sc' + i} d={d} stroke="#24356B" strokeWidth={4} fill="none" opacity={0.75} strokeLinecap="round" />;
      })}
      {tear >= 0 ? (
        <g opacity={clamp(tear * 3)}>
          <ellipse cx={-120} cy={60} rx={40 + tear * 30} ry={30 + tear * 22} fill="#9FC3E6" opacity={0.35} />
          <ellipse cx={-120} cy={60} rx={30 + tear * 20} ry={22 + tear * 14} fill="none" stroke="#86A9CF" strokeWidth={2} opacity={0.5} />
        </g>
      ) : null}
      {dim > 0 ? <rect x={-560} y={-470} width={1120} height={960} fill="#000" opacity={dim} /> : null}
    </g>
  );
};

/** Падающая слеза (SVG) — летит от (x,y0) до (x,y1) за d кадров */
export const TearDrop: React.FC<{f: number; at: number; x: number; y0: number; y1: number; d?: number; s?: number}> = ({f, at, x, y0, y1, d = 30, s = 1}) => {
  const t = (f - at) / d;
  if (t < 0 || t > 1.4) return null;
  const y = y0 + (y1 - y0) * Math.min(1, t * t);
  if (t >= 1) {
    const k = (t - 1) / 0.4;
    return (
      <g opacity={1 - k}>
        {Array.from({length: 7}).map((_, i) => {
          const a = (i / 7) * Math.PI + Math.PI;
          return <circle key={i} cx={x + Math.cos(a) * k * 70 * s} cy={y1 + Math.sin(a) * k * 40 * s} r={5 * s} fill="#BFE0FF" />;
        })}
      </g>
    );
  }
  return <path d={`M ${x} ${y - 30 * s} C ${x + 16 * s} ${y - 6 * s} ${x + 16 * s} ${y + 12 * s} ${x} ${y + 12 * s} C ${x - 16 * s} ${y + 12 * s} ${x - 16 * s} ${y - 6 * s} ${x} ${y - 30 * s} Z`} fill="#BFE0FF" opacity={0.9} />;
};

/** Дверь квартиры в подъезде (SVG 1920×1080) — зелёная краска, дерматин, коврик */
export const DoorCU: React.FC<{f: number; open?: number; num?: string; light?: number}> = ({f, open = 0, num = '37', light = 1}) => (
  <g>
    <rect x={0} y={0} width={1920} height={1080} fill="#E8E2CF" />
    <rect x={0} y={520} width={1920} height={560} fill="#4F8A6B" />
    <rect x={0} y={516} width={1920} height={8} fill="#3B6B52" />
    {/* плитка пола */}
    <rect x={0} y={960} width={1920} height={120} fill="#B5764E" />
    {Array.from({length: 24}).map((_, i) => <rect key={i} x={i * 84} y={960 + (i % 2) * 60} width={80} height={56} fill="#C98A5E" opacity={0.6} />)}
    {/* наличник */}
    <rect x={620} y={110} width={680} height={850} fill="#7A4A32" />
    <rect x={650} y={140} width={620} height={820} fill="#2A1A12" />
    {/* открывающаяся дверь: сжимаем по X к петле справа */}
    <g transform={`translate(1270 0) scale(${1 - 0.82 * open} 1) translate(-1270 0)`}>
      <rect x={650} y={140} width={620} height={820} fill="#6B2E2A" />
      {[0, 1, 2, 3, 4].map((r) => [0, 1, 2].map((c) => <circle key={`${r}${c}`} cx={760 + c * 200} cy={240 + r * 160} r={9} fill="#C9A15A" />))}
      {[0, 1, 2, 3].map((r) => <line key={r} x1={660} x2={1260} y1={320 + r * 160} y2={320 + r * 160} stroke="#552220" strokeWidth={3} />)}
      <rect x={720} y={530} width={22} height={70} rx={8} fill="#D8B46A" />
      <circle cx={960} cy={300} r={16} fill="#1A1A1A" stroke="#C9A15A" strokeWidth={6} />
      <rect x={900} y={190} width={120} height={56} rx={6} fill="#D8B46A" />
      <text x={960} y={234} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={42} fill="#5A3A1A">
        {num}
      </text>
    </g>
    {open > 0 ? <rect x={650} y={140} width={620 * 0.82 * open} height={820} fill="#FFE3A8" opacity={0.25 * open} /> : null}
    {/* коврик */}
    <rect x={720} y={960} width={480} height={70} rx={8} fill="#8C6239" />
    <rect x={740} y={970} width={440} height={50} rx={6} fill="none" stroke="#6E4A28" strokeWidth={4} strokeDasharray="10 8" />
    {/* лампа */}
    <rect x={930} y={0} width={60} height={30} fill="#999" />
    <circle cx={960} cy={46} r={26} fill="#FFF3C4" opacity={light} />
    <circle cx={960} cy={46} r={160} fill="#FFF3C4" opacity={0.15 * light} />
  </g>
);

/** Велосипед (SVG) */
export const Bike: React.FC<{x: number; y: number; s?: number; color?: string; spin?: number; flip?: boolean}> = ({x, y, s = 1, color = '#2F7DD1', spin = 0, flip}) => (
  <g transform={`translate(${x} ${y}) scale(${flip ? -s : s} ${s})`}>
    {[-110, 110].map((wx) => (
      <g key={wx} transform={`translate(${wx} -70)`}>
        <circle r={68} fill="none" stroke="#222" strokeWidth={12} />
        <g transform={`rotate(${spin})`}>
          {Array.from({length: 8}).map((_, i) => <line key={i} x1={0} y1={0} x2={Math.cos(i * 0.785) * 62} y2={Math.sin(i * 0.785) * 62} stroke="#AAB" strokeWidth={2} />)}
        </g>
        <circle r={8} fill="#666" />
      </g>
    ))}
    <path d="M -110 -70 L -20 -70 L 40 -170 L -60 -170 Z M -20 -70 L -60 -190 M 40 -170 L 110 -70 M 40 -170 L 52 -205" stroke={color} strokeWidth={12} fill="none" strokeLinejoin="round" />
    <rect x={-84} y={-202} width={56} height={14} rx={7} fill="#222" />
    <path d="M 30 -205 L 78 -212" stroke="#222" strokeWidth={10} strokeLinecap="round" />
    <circle cx={-20} cy={-70} r={16} fill="none" stroke="#555" strokeWidth={6} />
  </g>
);

/** Маленькая тучка над головой */
export const RainCloud: React.FC<{f: number; x: number; y: number; s?: number; k?: number}> = ({f, x, y, s = 1, k = 1}) => {
  if (k <= 0.01) return null;
  return (
    <g transform={`translate(${x} ${y + Math.sin(f * 0.05) * 4}) scale(${s * (0.6 + 0.4 * k)})`} opacity={k}>
      <ellipse cx={0} cy={0} rx={60} ry={26} fill="#6E7687" />
      <ellipse cx={-30} cy={-16} rx={34} ry={26} fill="#7C8596" />
      <ellipse cx={22} cy={-22} rx={40} ry={30} fill="#7C8596" />
      {Array.from({length: 6}).map((_, i) => {
        const yy = 26 + ((f * 3 + i * 23) % 70);
        return <line key={i} x1={-40 + i * 16} x2={-44 + i * 16} y1={yy} y2={yy + 14} stroke="#8FB8E8" strokeWidth={4} strokeLinecap="round" />;
      })}
    </g>
  );
};

/** Обувная коробка «2015» (SVG) */
export const Box2015: React.FC<{x: number; y: number; s?: number; lid?: number; label?: string}> = ({x, y, s = 1, lid = 0, label = '2015'}) => (
  <g transform={`translate(${x} ${y}) scale(${s})`}>
    <rect x={-170} y={-110} width={340} height={110} fill="#C98A4B" />
    <rect x={-170} y={-110} width={340} height={16} fill="#A86F37" />
    <g transform={`translate(${-170} ${-110}) rotate(${-lid * 110}) translate(${170} ${110})`}>
      <rect x={-180} y={-140} width={360} height={36} fill="#D99A5B" />
      <rect x={-60} y={-136} width={120} height={28} fill="#FFF8E6" />
      <text x={0} y={-114} textAnchor="middle" fontFamily={HAND} fontWeight={700} fontSize={30} fill="#333">
        {label}
      </text>
    </g>
  </g>
);

/** Силуэты ругающихся родителей в окне (div-содержимое для Panel) */
export const ArguingWindow: React.FC<{f: number}> = ({f}) => {
  const w1 = Math.sin(f * 0.25) * 18;
  const w2 = Math.sin(f * 0.21 + 1) * 22;
  return (
    <svg width="100%" height="100%" viewBox="0 0 400 300" preserveAspectRatio="xMidYMid slice">
      <rect width={400} height={300} fill="#FFD98A" />
      <rect x={0} y={0} width={60} height={300} fill="#E8A66A" />
      <rect x={340} y={0} width={60} height={300} fill="#E8A66A" />
      {/* мама */}
      <g fill="#3A2C3A">
        <circle cx={130} cy={120} r={30} />
        <path d="M 95 300 L 100 170 Q 130 145 160 170 L 165 300 Z" />
        <path d={`M 150 180 L ${210 + w1} ${150 - w1}`} stroke="#3A2C3A" strokeWidth={16} strokeLinecap="round" />
      </g>
      {/* папа */}
      <g fill="#2A2A36">
        <circle cx={275} cy={110} r={32} />
        <path d="M 235 300 L 240 160 Q 275 135 310 160 L 315 300 Z" />
        <path d={`M 245 175 L ${190 - w2 * 0.5} ${130 + w2}`} stroke="#2A2A36" strokeWidth={16} strokeLinecap="round" />
      </g>
      <text x={200} y={60} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={46} fill="#C92A2A" transform={`rotate(${-6 + Math.sin(f * 0.3) * 3} 200 60)`}>
        !!!
      </text>
    </svg>
  );
};

/** Ряд одинаковых бутылок на полке/двери (мелкие, SVG) */
export const MiniBottle: React.FC<{x: number; y: number; s?: number; tint?: string; sun?: boolean; label?: string; o?: number}> = ({x, y, s = 1, tint = '#FFE36E', sun = true, label, o = 1}) => (
  <g transform={`translate(${x} ${y}) scale(${s})`} opacity={o}>
    <path d="M -26 0 L -26 -80 Q -26 -96 -14 -104 L -12 -128 L 12 -128 L 14 -104 Q 26 -96 26 -80 L 26 0 Q 26 6 20 6 L -20 6 Q -26 6 -26 0 Z" fill={tint} opacity={0.92} />
    <rect x={-14} y={-140} width={28} height={14} rx={3} fill="#3BA55C" />
    <rect x={-26} y={-66} width={52} height={40} fill="#FFFDF3" />
    {sun ? <CrookedSun x={0} y={-46} r={11} stroke={2.6} /> : null}
    {label ? (
      <text x={0} y={-38} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={13} fill="#E8590C">
        {label}
      </text>
    ) : null}
    <rect x={-20} y={-90} width={6} height={80} fill="#FFFFFF" opacity={0.4} />
  </g>
);

/** Сугроб с очками внутри (пасхалка: снежок кидал Илья) */
export const DriftGlasses: React.FC<{f: number; x: number; y: number; s?: number; peek?: number}> = ({f, x, y, s = 1, peek = 0}) => (
  <g transform={`translate(${x} ${y}) scale(${s})`}>
    <g transform={`translate(0 ${(1 - peek) * 40})`}>
      <circle cx={-26} cy={-70} r={20} fill="none" stroke="#333" strokeWidth={6} />
      <circle cx={26} cy={-70} r={20} fill="none" stroke="#333" strokeWidth={6} />
      <line x1={-6} x2={6} y1={-70} y2={-70} stroke="#333" strokeWidth={6} />
      <circle cx={-22} cy={-74} r={5} fill="#FFFFFF" opacity={0.9} />
      <path d="M -60 -96 Q 0 -128 60 -96" stroke="#F2CF6B" strokeWidth={14} fill="none" strokeLinecap="round" />
    </g>
    <path d="M -180 0 Q -150 -90 -60 -60 Q 0 -110 70 -62 Q 150 -90 190 0 Z" fill="#FFFFFF" />
    <path d="M -150 -20 Q -100 -50 -50 -30" stroke="#DCE8F2" strokeWidth={6} fill="none" />
  </g>
);

/** Летящий снежок по дуге */
export const ThrowArc: React.FC<{f: number; at: number; d: number; x0: number; y0: number; x1: number; y1: number; h?: number; r?: number}> = ({f, at, d, x0, y0, x1, y1, h = 120, r = 14}) => {
  const t = (f - at) / d;
  if (t < 0 || t > 1) return null;
  const x = x0 + (x1 - x0) * t;
  const y = y0 + (y1 - y0) * t - Math.sin(t * Math.PI) * h;
  return (
    <g>
      {[1, 2, 3].map((i) => {
        const tt = Math.max(0, t - i * 0.04);
        return <circle key={i} cx={x0 + (x1 - x0) * tt} cy={y0 + (y1 - y0) * tt - Math.sin(tt * Math.PI) * h} r={r * (1 - i * 0.2)} fill="#FFFFFF" opacity={0.3 - i * 0.07} />;
      })}
      <circle cx={x} cy={y} r={r} fill="#FFFFFF" stroke="#CFE2F2" strokeWidth={3} />
    </g>
  );
};

/** Брызги снега/осколки при попадании */
export const Burst: React.FC<{f: number; at: number; x: number; y: number; n?: number; color?: string; r?: number; d?: number}> = ({f, at, x, y, n = 12, color = '#FFFFFF', r = 90, d = 24}) => {
  const t = (f - at) / d;
  if (t < 0 || t > 1) return null;
  return (
    <g opacity={1 - t}>
      {Array.from({length: n}).map((_, i) => {
        const a = (i / n) * Math.PI * 2 + rnd(i, 3);
        const rr = r * (0.5 + rnd(i, 4) * 0.5) * Math.sqrt(t);
        return <circle key={i} cx={x + Math.cos(a) * rr} cy={y + Math.sin(a) * rr + t * t * 30} r={4 + rnd(i, 5) * 6} fill={color} />;
      })}
    </g>
  );
};

/** Лампа-фонарь «вспышка молнии» для ночи */
export const lightning = (f: number, at: number) => {
  const t = f - at;
  if (t < 0 || t > 26) return 0;
  return t < 4 ? 1 : t < 8 ? 0.2 : t < 12 ? 0.8 : Math.max(0, 1 - (t - 12) / 14) * 0.5;
};

/** Простой пол/фон-градиент для вставок */
export const Backdrop: React.FC<{a: string; b: string; rays?: number; f?: number; cx?: number; cy?: number}> = ({a, b, rays = 0, f = 0, cx = 960, cy = 540}) => (
  <g>
    <defs>
      <radialGradient id={`bd-${a.slice(1)}-${b.slice(1)}`} cx="50%" cy="50%" r="75%">
        <stop offset="0" stopColor={a} />
        <stop offset="1" stopColor={b} />
      </radialGradient>
    </defs>
    <rect x={-200} y={-200} width={2320} height={1480} fill={`url(#bd-${a.slice(1)}-${b.slice(1)})`} />
    {rays > 0 ? (
      <g opacity={rays} transform={`rotate(${f * 0.15} ${cx} ${cy})`}>
        {Array.from({length: 16}).map((_, i) => {
          const a0 = (i / 16) * Math.PI * 2;
          const a1 = a0 + 0.12;
          return <path key={i} d={`M ${cx} ${cy} L ${cx + Math.cos(a0) * 2000} ${cy + Math.sin(a0) * 2000} L ${cx + Math.cos(a1) * 2000} ${cy + Math.sin(a1) * 2000} Z`} fill="#FFFFFF" opacity={0.08} />;
        })}
      </g>
    ) : null}
  </g>
);

export const darker = shade;
export const k01 = (f: number, a: number, b: number) => ramp(f, a, b);
