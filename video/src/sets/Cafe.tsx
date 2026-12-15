import React from 'react';
import {rnd} from '../anim';
import {CrookedSun} from '../components/Text';
import {MiniBottle} from '../components/Props';
import {HAND} from '../fonts';

/** Кафе «Кривое солнце». Мир 2400×1200, пол y=900, стойка x 1150..2150, верх стойки y=640. */
export const CAFE = {floor: 900, counterTop: 640, counterX0: 1150, counterX1: 2150, door: 360, s: 0.9};

export const CafeBack: React.FC<{f: number; mode?: 'morning' | 'night'; door?: number; closed?: boolean}> = ({f, mode = 'morning', door = 0, closed}) => {
  const night = mode === 'night';
  const F = CAFE.floor;
  const wall = night ? '#3A2E2A' : '#F3E3C7';
  const wood = night ? '#4A3020' : '#B9794A';
  return (
    <g>
      <rect x={-300} y={-200} width={3000} height={1400} fill={wall} />
      {/* полоса обоев */}
      {Array.from({length: 30}).map((_, i) => <rect key={i} x={-300 + i * 100} y={-200} width={50} height={700} fill={night ? '#43352F' : '#F7EAD3'} />)}
      {/* деревянные панели */}
      <rect x={-300} y={500} width={3000} height={F - 500} fill={wood} />
      {Array.from({length: 28}).map((_, i) => <rect key={i} x={-300 + i * 110} y={500} width={4} height={F - 500} fill="#000" opacity={0.15} />)}
      <rect x={-300} y={494} width={3000} height={12} fill={night ? '#5A3A26' : '#8A5530'} />
      {/* большое окно */}
      <rect x={520} y={110} width={560} height={420} fill={night ? '#0E1530' : '#BFE3F7'} />
      {!night ? (
        <g opacity={0.8}>
          <rect x={540} y={330} width={160} height={200} fill="#D9C7B0" />
          <rect x={720} y={280} width={140} height={250} fill="#C9B8A0" />
          <rect x={880} y={350} width={180} height={180} fill="#E2D2BC" />
        </g>
      ) : (
        Array.from({length: 18}).map((_, i) => <circle key={i} cx={540 + rnd(i, 3) * 520} cy={130 + rnd(i, 4) * 380} r={2} fill="#FFF3C4" opacity={0.6} />)
      )}
      <rect x={520} y={110} width={560} height={420} fill="none" stroke={night ? '#2A1C14' : '#6B4A32'} strokeWidth={16} />
      <rect x={792} y={110} width={16} height={420} fill={night ? '#2A1C14' : '#6B4A32'} />
      {/* надпись на окне */}
      <text x={800} y={200} textAnchor="middle" fontFamily={HAND} fontWeight={700} fontSize={54} fill={night ? '#FFD43B' : '#E8590C'} opacity={0.85}>
        лимонады · кофе
      </text>
      {/* дверь */}
      <g transform={`translate(${CAFE.door} 0)`}>
        <rect x={-110} y={300} width={220} height={F - 300} fill="#2A1C14" />
        <rect x={-100} y={310} width={200 * (1 - door * 0.8)} height={F - 310} fill={night ? '#5A3A26' : '#7A4A2A'} />
        <rect x={-80} y={340} width={160 * (1 - door * 0.8)} height={220} fill={night ? '#16203A' : '#CFE9F7'} />
        {door > 0 ? <rect x={-100 + 200 * (1 - door * 0.8)} y={310} width={200 * door * 0.8} height={F - 310} fill={night ? '#0E1530' : '#FFF3D6'} opacity={0.9} /> : null}
        {/* колокольчик */}
        <g transform={`translate(0 290) rotate(${Math.sin(f * 0.6) * 18 * door})`}>
          <line x1={0} y1={-20} x2={0} y2={0} stroke="#8A6A3A" strokeWidth={3} />
          <path d="M -16 22 Q -16 0 0 0 Q 16 0 16 22 Z" fill="#E0B04A" />
          <circle cx={0} cy={24} r={4} fill="#B8862A" />
        </g>
        {closed ? (
          <g transform="translate(0 420)">
            <rect x={-70} y={-26} width={140} height={52} rx={6} fill="#FFFFFF" />
            <text x={0} y={10} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={26} fill="#C92A2A">
              ЗАКРЫТО
            </text>
          </g>
        ) : null}
      </g>
      {/* меловая доска */}
      <g transform="translate(1650 120)">
        <rect x={-260} y={0} width={520} height={330} rx={8} fill="#2E3B32" stroke="#8A5530" strokeWidth={14} />
        <CrookedSun x={-170} y={80} r={46} color="#FFD43B" />
        <text x={-100} y={95} fontFamily={HAND} fontWeight={700} fontSize={56} fill="#FFFFFF">
          Кривое солнце
        </text>
        {['Лимонад домашний ...... 250', 'Мята + лайм ............. 280', 'Секретный ............... ???'].map((t, i) => (
          <text key={i} x={-220} y={170 + i * 52} fontFamily={HAND} fontWeight={700} fontSize={36} fill="#EDEDED" opacity={0.9}>
            {t}
          </text>
        ))}
      </g>
      {/* неоновая вывеска */}
      <g transform="translate(1000 60)">
        <text x={0} y={0} textAnchor="middle" fontFamily={HAND} fontWeight={700} fontSize={70} fill={night ? '#FFE066' : '#E8590C'} style={{filter: night ? 'drop-shadow(0 0 12px #FFB400)' : undefined}}>
          «Кривое солнце»
        </text>
      </g>
      {/* полки за стойкой */}
      {[380, 470].map((y, j) => (
        <g key={y}>
          <rect x={1250} y={y} width={300} height={12} fill="#6B4A32" />
          {Array.from({length: 5}).map((_, i) => (
            <MiniBottle key={i} x={1280 + i * 58} y={y} s={0.42} tint={['#FFE36E', '#FF9EB5', '#9BE15D', '#FFE36E', '#FF8A8A'][(i + j) % 5]} />
          ))}
        </g>
      ))}
      {/* лампы */}
      {[700, 1400, 1900].map((x, i) => (
        <g key={x}>
          <line x1={x} y1={-200} x2={x} y2={120 + (i % 2) * 30} stroke="#222" strokeWidth={3} />
          <path d={`M ${x - 40} ${150 + (i % 2) * 30} L ${x - 22} ${120 + (i % 2) * 30} L ${x + 22} ${120 + (i % 2) * 30} L ${x + 40} ${150 + (i % 2) * 30} Z`} fill="#2B2B2B" />
          <circle cx={x} cy={154 + (i % 2) * 30} r={12} fill="#FFE9A8" />
          <circle cx={x} cy={170 + (i % 2) * 30} r={140} fill="#FFE9A8" opacity={night ? 0.16 : 0.1} />
        </g>
      ))}
      {/* пол */}
      <rect x={-300} y={F} width={3000} height={400} fill={night ? '#2A1E18' : '#D9B48A'} />
      {Array.from({length: 30}).map((_, i) => <rect key={i} x={-300 + i * 100} y={F} width={4} height={400} fill="#000" opacity={0.1} />)}
      {/* столик у окна */}
      <g transform="translate(800 900)">
        <rect x={-120} y={-190} width={240} height={16} rx={6} fill="#8A5530" />
        <rect x={-8} y={-176} width={16} height={176} fill="#3A2A20" />
        <rect x={-60} y={-8} width={120} height={8} fill="#3A2A20" />
        <rect x={-14} y={-240} width={28} height={50} rx={4} fill="#CFE9F7" opacity={0.7} />
        <ellipse cx={0} cy={-240} rx={9} ry={14} fill="#5DBB63" />
      </g>
      {night ? <rect x={-300} y={-200} width={3000} height={1400} fill="#0A0A20" opacity={0.25} /> : null}
    </g>
  );
};

/** Передняя часть стойки — рисуется ПОВЕРХ бариста */
export const CafeCounter: React.FC<{f: number; mode?: 'morning' | 'night'; items?: React.ReactNode}> = ({mode = 'morning', items}) => {
  const night = mode === 'night';
  const {counterTop: T, counterX0: x0, counterX1: x1, floor: F} = CAFE;
  return (
    <g>
      <rect x={x0} y={T} width={x1 - x0} height={F - T} fill={night ? '#3A2416' : '#8A5530'} />
      {Array.from({length: 9}).map((_, i) => <rect key={i} x={x0 + 20 + i * 110} y={T + 30} width={90} height={F - T - 60} rx={6} fill="#000" opacity={0.12} />)}
      <rect x={x0 - 20} y={T - 22} width={x1 - x0 + 40} height={26} rx={6} fill={night ? '#6B4A32' : '#E9D3B0'} />
      <g transform={`translate(${(x0 + x1) / 2} ${T + 130})`}>
        <CrookedSun x={0} y={0} r={50} />
      </g>
      {items}
    </g>
  );
};

/** Стакан лимонада на стойке */
export const Glass: React.FC<{x: number; y: number; s?: number; level?: number; tilt?: number; o?: number}> = ({x, y, s = 1, level = 0.8, tilt = 0, o = 1}) => (
  <g transform={`translate(${x} ${y}) rotate(${tilt}) scale(${s})`} opacity={o}>
    <path d="M -34 -110 L 34 -110 L 28 0 L -28 0 Z" fill="#E8F6FF" opacity={0.55} />
    <path d={`M ${-34 + 6 * (1 - level)} ${-110 * level} L ${34 - 6 * (1 - level)} ${-110 * level} L 28 0 L -28 0 Z`} fill="#FFE36E" opacity={0.85} />
    <circle cx={-10} cy={-60 * level} r={14} fill="#FFF3A0" stroke="#F2C230" strokeWidth={3} />
    <ellipse cx={14} cy={-100 * level} rx={7} ry={14} fill="#5DBB63" transform={`rotate(30 14 ${-100 * level})`} />
    <rect x={-26} y={-104} width={6} height={96} fill="#FFFFFF" opacity={0.5} />
    <line x1={16} y1={-150} x2={6} y2={-40} stroke="#E64980" strokeWidth={6} strokeLinecap="round" />
  </g>
);
