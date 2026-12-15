import React from 'react';
import {rnd} from '../anim';
import {MONO} from '../fonts';

/** Набережная на закате — дальний план (небо, город, мост). Ширина 2800. */
export const EmbSky: React.FC<{f: number; frozen?: number}> = ({f, frozen = 0}) => {
  const tt = f * (1 - frozen);
  return (
    <g>
      <defs>
        <linearGradient id="em-sky" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#1C1342" />
          <stop offset="0.35" stopColor="#5A2A6E" />
          <stop offset="0.62" stopColor="#D2546C" />
          <stop offset="0.82" stopColor="#F79A5A" />
          <stop offset="1" stopColor="#FFC27A" />
        </linearGradient>
        <radialGradient id="em-sun">
          <stop offset="0" stopColor="#FFF1C9" />
          <stop offset="0.25" stopColor="#FFD38A" stopOpacity="0.95" />
          <stop offset="1" stopColor="#FF8A5A" stopOpacity="0" />
        </radialGradient>
        <linearGradient id="em-cloud" x1="0" x2="1">
          <stop offset="0" stopColor="#FF9AA8" stopOpacity="0" />
          <stop offset="0.5" stopColor="#FFB3A8" stopOpacity="0.55" />
          <stop offset="1" stopColor="#FF9AA8" stopOpacity="0" />
        </linearGradient>
      </defs>
      <rect x={-300} y={-200} width={3400} height={800} fill="url(#em-sky)" />
      <circle cx={1700} cy={548} r={330} fill="url(#em-sun)" />
      <circle cx={1700} cy={548} r={72} fill="#FFE9B8" />
      {[0, 1, 2, 3].map((i) => (
        <ellipse key={i} cx={(300 + i * 700 + tt * 0.15) % 3200 - 200} cy={170 + i * 70} rx={360} ry={18} fill="url(#em-cloud)" />
      ))}
      {/* город */}
      <path
        d={`M-300 560 ${Array.from({length: 44}).map((_, i) => {
          const x = -300 + i * 80;
          const h = 420 + rnd(i, 3) * 110 - (i === 30 ? 160 : 0);
          return `L${x} ${h} L${x + 70} ${h}`;
        }).join(' ')} L3200 560 Z`}
        fill="#3A2150"
      />
      <rect x={2090} y={250} width={14} height={180} fill="#3A2150" />
      <circle cx={2097} cy={300} r={20} fill="#3A2150" />
      <circle cx={2097} cy={252} r={4} fill="#FF4D5E" opacity={0.6 + 0.4 * Math.sin(tt * 0.1)} />
      {Array.from({length: 60}).map((_, i) => (
        <rect key={i} x={-280 + rnd(i, 5) * 3400} y={440 + rnd(i, 6) * 110} width={6} height={8} fill="#FFC86B" opacity={0.5 * rnd(i, 7)} />
      ))}
      {/* мост */}
      <g fill="#2C1840">
        <rect x={-300} y={500} width={1700} height={16} />
        {Array.from({length: 6}).map((_, i) => (
          <path key={i} d={`M${-260 + i * 280} 560 Q${-120 + i * 280} 470 ${20 + i * 280} 560 L${20 + i * 280} 516 L${-260 + i * 280} 516 Z`} />
        ))}
        {Array.from({length: 18}).map((_, i) => (
          <circle key={'l' + i} cx={-280 + i * 95} cy={494} r={3.5} fill="#FFD28A" opacity={0.85} />
        ))}
      </g>
      {/* чайки */}
      {Array.from({length: 5}).map((_, i) => {
        const bx = ((rnd(i, 11) * 2600 + tt * (1.2 + rnd(i, 12))) % 3000) - 200;
        const by = 160 + rnd(i, 13) * 200 + Math.sin(tt * 0.05 + i) * 10;
        const fl = Math.sin(tt * 0.35 + i * 2) * 10 * (1 - frozen) + frozen * 4;
        return <path key={i} d={`M${bx - 18} ${by - fl} Q${bx - 8} ${by - 6} ${bx} ${by} Q${bx + 8} ${by - 6} ${bx + 18} ${by - fl}`} stroke="#2A1638" strokeWidth={3.5} fill="none" />;
      })}
    </g>
  );
};

/** Набережная — река (средний план) */
export const EmbRiver: React.FC<{f: number; frozen?: number}> = ({f, frozen = 0}) => {
  const tt = f * (1 - frozen);
  return (
    <g>
      <defs>
        <linearGradient id="em-river" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#B4566E" />
          <stop offset="0.3" stopColor="#6A3266" />
          <stop offset="1" stopColor="#2A1A3F" />
        </linearGradient>
      </defs>
      <rect x={-300} y={558} width={3400} height={220} fill="url(#em-river)" />
      {Array.from({length: 26}).map((_, i) => {
        const y = 568 + i * 7.5;
        const w = 160 - i * 4 + Math.sin(tt * 0.08 + i) * 30;
        return <rect key={i} x={1700 - w / 2 + Math.sin(tt * 0.05 + i * 1.7) * 14} y={y} width={w} height={3} fill="#FFD9A0" opacity={0.75 - i * 0.025} />;
      })}
      {Array.from({length: 40}).map((_, i) => (
        <rect key={'w' + i} x={((rnd(i, 1) * 3400 + tt * 0.4) % 3400) - 300} y={575 + rnd(i, 2) * 190} width={40 + rnd(i, 3) * 90} height={2} fill="#F7B3C0" opacity={0.25} />
      ))}
    </g>
  );
};

/** Набережная — передний план (парапет, ограда, фонари, тротуар). Земля ≈ y 960. */
export const EmbFront: React.FC<{f: number}> = ({f}) => (
  <g>
    <defs>
      <radialGradient id="em-lamp">
        <stop offset="0" stopColor="#FFE3A6" stopOpacity="0.95" />
        <stop offset="1" stopColor="#FFB45A" stopOpacity="0" />
      </radialGradient>
      <linearGradient id="em-walk" x1="0" x2="0" y1="0" y2="1">
        <stop offset="0" stopColor="#4A3550" />
        <stop offset="1" stopColor="#231828" />
      </linearGradient>
    </defs>
    <rect x={-300} y={770} width={3400} height={60} fill="#5A4462" />
    <rect x={-300} y={764} width={3400} height={12} fill="#7B6284" />
    {/* ограда */}
    <rect x={-300} y={660} width={3400} height={8} fill="#1A1220" />
    <rect x={-300} y={750} width={3400} height={6} fill="#1A1220" />
    {Array.from({length: 120}).map((_, i) => (
      <rect key={i} x={-300 + i * 28} y={664} width={5} height={90} fill="#1A1220" />
    ))}
    {Array.from({length: 60}).map((_, i) => (
      <circle key={'c' + i} cx={-286 + i * 56} cy={708} r={16} fill="none" stroke="#1A1220" strokeWidth={4} />
    ))}
    <rect x={-300} y={826} width={3400} height={400} fill="url(#em-walk)" />
    {Array.from({length: 6}).map((_, i) => (
      <line key={i} x1={-300} x2={3100} y1={860 + i * i * 9} y2={860 + i * i * 9} stroke="#2A1D30" strokeWidth={3} />
    ))}
    {/* фонари */}
    {[200, 900, 1500, 2250, 2700].map((x, i) => (
      <g key={i}>
        <ellipse cx={x} cy={960} rx={190} ry={36} fill="#FFC872" opacity={0.18} />
        <rect x={x - 7} y={430} width={14} height={530} fill="#1A1220" />
        <rect x={x - 18} y={948} width={36} height={14} rx={3} fill="#1A1220" />
        <path d={`M${x} 440 Q${x + 40} 400 ${x + 62} 432`} stroke="#1A1220" strokeWidth={8} fill="none" />
        <circle cx={x + 62} cy={452} r={90} fill="url(#em-lamp)" opacity={0.85 + 0.1 * Math.sin(f * 0.15 + i)} />
        <path d={`M${x + 46} 436 L${x + 78} 436 L${x + 72} 466 L${x + 52} 466 Z`} fill="#FFE7B0" />
      </g>
    ))}
  </g>
);

/** Карта города (монтаж). 1920×1080. */
export const CityMap: React.FC<{f: number; drawRoute: number; purple: number}> = ({f, drawRoute, purple}) => (
  <g>
    <defs>
      <linearGradient id="cm-river" x1="0" x2="1">
        <stop offset="0" stopColor="#123561" />
        <stop offset="1" stopColor="#1C4C86" />
      </linearGradient>
    </defs>
    <rect x={-400} y={-300} width={2720} height={1700} fill="#0A1324" />
    {Array.from({length: 18}).map((_, i) =>
      Array.from({length: 11}).map((__, j) => {
        const x = -300 + i * 142;
        const y = -200 + j * 142;
        const park = rnd(i * 11 + j, 4) > 0.9;
        return <rect key={i + '-' + j} x={x} y={y} width={118} height={118} rx={10} fill={park ? '#0F2E2A' : '#121F38'} />;
      }),
    )}
    <path d="M-400 1180 C 300 1000, 700 1060, 1100 880 S 1800 740, 2400 820 L2400 1400 L-400 1400 Z" fill="url(#cm-river)" />
    <path d="M-400 1180 C 300 1000, 700 1060, 1100 880 S 1800 740, 2400 820" stroke="#3E7BC2" strokeWidth={6} fill="none" opacity={0.7} />
    <text x={1750} y={920} fontFamily={MONO} fontWeight={700} fontSize={24} fill="#5E93D6" opacity={0.7} letterSpacing={6}>РЕКА</text>
    {[-158, 268, 694, 1120, 1546].map((x) => (
      <rect key={x} x={x - 2} y={-300} width={16} height={1700} fill="#1A2C4E" />
    ))}
    {[126, 552, 978].map((y) => (
      <rect key={y} x={-400} y={y - 2} width={2720} height={16} fill="#1A2C4E" />
    ))}
    <text x={290} y={118} fontFamily={MONO} fontSize={20} fill="#4A6694" letterSpacing={2}>ул. Садовая</text>
    <text x={1140} y={544} fontFamily={MONO} fontSize={20} fill="#4A6694" letterSpacing={2}>пр. Мира</text>
    {/* маршруты к набережной */}
    <path d="M560 610 L560 760 L1130 760 L1130 820 L1500 820" stroke="#49D2FF" strokeWidth={6} strokeDasharray="18 14" fill="none" pathLength={1000} style={{strokeDashoffset: 0}} opacity={0.9} strokeLinecap="round"
      clipPath="none" />
    <path d="M1130 300 L1130 760" stroke="#FF5A6E" strokeWidth={6} strokeDasharray="18 14" fill="none" opacity={0.9 * drawRoute} strokeLinecap="round" />
    {purple > 0 ? (
      <circle cx={1500} cy={820} r={60 + 30 * Math.sin(f * 0.2)} fill="#B67CFF" opacity={0.25 * purple} />
    ) : null}
  </g>
);
