import React from 'react';
import {clamp, rnd} from '../anim';
import {shade} from '../components/Person';

/** Остановка на рассвете. Земля (тротуар) y=880, дорога 900–1010. busX — центр автобуса. */
export const BusStop: React.FC<{f: number; busX?: number; busOn?: boolean; face?: React.ReactNode}> = ({f, busX = 3000, busOn = false, face}) => {
  return (
    <g>
      <defs>
        <linearGradient id="bs-sky" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#7E9CC8" />
          <stop offset="0.6" stopColor="#E7B9B0" />
          <stop offset="1" stopColor="#FAD8B8" />
        </linearGradient>
        <radialGradient id="bs-sun">
          <stop offset="0" stopColor="#FFF3D6" stopOpacity="1" />
          <stop offset="1" stopColor="#FFE0B0" stopOpacity="0" />
        </radialGradient>
      </defs>
      <rect x={-500} y={-300} width={3200} height={1300} fill="url(#bs-sky)" />
      <circle cx={1500} cy={640} r={420} fill="url(#bs-sun)" />
      <circle cx={1500} cy={640} r={60} fill="#FFF6E4" opacity={0.9} />
      {/* дальние дома — силуэты в дымке */}
      {Array.from({length: 16}).map((_, i) => (
        <rect key={i} x={-400 + i * 190} y={560 - rnd(i, 2) * 220} width={150} height={400} fill="#9E8FA8" opacity={0.55} />
      ))}
      {Array.from({length: 14}).map((_, i) => <circle key={'t' + i} cx={-300 + i * 220} cy={760 - rnd(i, 3) * 40} r={80 + rnd(i, 4) * 30} fill="#7C8A78" opacity={0.7} />)}
      {/* тротуар, бордюр, дорога */}
      <rect x={-500} y={830} width={3200} height={70} fill="#B8B0A8" />
      <rect x={-500} y={895} width={3200} height={14} fill="#D9D2C9" />
      <rect x={-500} y={909} width={3200} height={300} fill="#5C5A60" />
      {Array.from({length: 14}).map((_, i) => <rect key={'m' + i} x={-480 + i * 260} y={985} width={130} height={10} fill="#E9E4DA" opacity={0.8} />)}
      {/* остановка */}
      <g transform="translate(700 880)">
        <rect x={-260} y={-330} width={520} height={22} fill="#2F4A7A" />
        <rect x={-250} y={-308} width={8} height={308} fill="#5A6475" />
        <rect x={242} y={-308} width={8} height={308} fill="#5A6475" />
        <rect x={-242} y={-300} width={484} height={240} fill="#CFE7F5" opacity={0.35} />
        <rect x={-200} y={-120} width={400} height={16} rx={4} fill="#8E5A3A" />
        <rect x={-190} y={-104} width={10} height={104} fill="#444" />
        <rect x={180} y={-104} width={10} height={104} fill="#444" />
        <rect x={-120} y={-290} width={110} height={130} fill="#FFFFFF" opacity={0.85} />
        {[0, 1, 2, 3, 4, 5].map((i) => <line key={i} x1={-110} x2={-24} y1={-276 + i * 18} y2={-276 + i * 18} stroke="#9AA" strokeWidth={3} />)}
        <g transform="translate(330 -360)">
          <rect x={-4} y={0} width={8} height={360} fill="#5A6475" />
          <rect x={-46} y={-70} width={92} height={74} rx={8} fill="#1C7ED6" />
          <text x={0} y={-22} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={38} fill="#FFFFFF">А</text>
        </g>
      </g>
      {/* фонарь */}
      <g transform="translate(1300 880)">
        <rect x={-6} y={-520} width={12} height={520} fill="#4A4F5C" />
        <path d="M 0 -520 Q 60 -540 90 -510" stroke="#4A4F5C" strokeWidth={10} fill="none" />
        <rect x={70} y={-512} width={50} height={16} rx={6} fill="#4A4F5C" />
      </g>
      {/* автобус */}
      {busOn ? (
        <g transform={`translate(${busX} 900)`}>
          <rect x={-380} y={-330} width={760} height={300} rx={36} fill="#F2C230" />
          <rect x={-380} y={-130} width={760} height={60} fill="#E8EDF2" />
          <rect x={-380} y={-140} width={760} height={12} fill="#D9480F" />
          {[-330, -200, -70, 60, 190].map((x, i) => (
            <g key={i}>
              <rect x={x} y={-300} width={110} height={130} rx={10} fill="#2C3E50" />
              <rect x={x + 6} y={-294} width={98} height={118} rx={8} fill="#7FA6C9" opacity={0.85} />
              <path d={`M ${x + 14} ${-200} L ${x + 64} ${-290} L ${x + 80} ${-290} L ${x + 30} ${-200} Z`} fill="#FFFFFF" opacity={0.25} />
            </g>
          ))}
          {face ? <g transform="translate(-145 -235)">{face}</g> : null}
          <rect x={310} y={-300} width={58} height={230} rx={8} fill="#2C3E50" />
          {[-250, 250].map((x) => (
            <g key={x}>
              <circle cx={x} cy={-20} r={56} fill="#1D1F24" />
              <circle cx={x} cy={-20} r={24} fill="#9AA3AE" />
            </g>
          ))}
          <rect x={366} y={-90} width={20} height={26} rx={4} fill="#FFF1A8" />
        </g>
      ) : null}
    </g>
  );
};

/** Ярмарка вечером. Сцена (помост) x 560–1360, пол сцены y=700. Толпа — отдельный слой спереди. */
export const FairBack: React.FC<{f: number; spot?: number}> = ({f, spot = 0}) => {
  return (
    <g>
      <defs>
        <linearGradient id="fr-sky" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#2B2A5C" />
          <stop offset="0.55" stopColor="#B4567A" />
          <stop offset="1" stopColor="#F7A35C" />
        </linearGradient>
        <radialGradient id="fr-bulb">
          <stop offset="0" stopColor="#FFF4C2" stopOpacity="1" />
          <stop offset="1" stopColor="#FFC94D" stopOpacity="0" />
        </radialGradient>
        <linearGradient id="fr-spot" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#FFF6D0" stopOpacity="0.55" />
          <stop offset="1" stopColor="#FFF6D0" stopOpacity="0" />
        </linearGradient>
      </defs>
      <rect x={-500} y={-300} width={2900} height={1300} fill="url(#fr-sky)" />
      {/* колесо обозрения */}
      <g transform={`translate(1700 420)`}>
        <g transform={`rotate(${f * 0.15})`}>
          <circle r={300} fill="none" stroke="#3B2E5A" strokeWidth={10} />
          {Array.from({length: 12}).map((_, i) => (
            <g key={i} transform={`rotate(${i * 30})`}>
              <line x1={0} y1={0} x2={0} y2={-300} stroke="#3B2E5A" strokeWidth={5} />
              <circle cx={0} cy={-300} r={10} fill={i % 2 ? '#FFD43B' : '#FF6B9A'} />
            </g>
          ))}
        </g>
        <path d="M -120 480 L 0 0 L 120 480" stroke="#3B2E5A" strokeWidth={14} fill="none" />
      </g>
      {/* палатки */}
      {[-200, 180, 1950, 2300].map((x, i) => (
        <g key={i} transform={`translate(${x} 760)`}>
          <rect x={-150} y={-150} width={300} height={170} fill="#3F2D4F" />
          <path d="M -170 -150 L 170 -150 L 150 -230 L -150 -230 Z" fill={i % 2 ? '#E8590C' : '#1C7ED6'} />
          {Array.from({length: 6}).map((_, j) => <path key={j} d={`M ${-170 + j * 57} -150 L ${-170 + j * 57 + 28} -150 L ${-150 + j * 50 + 25} -230 L ${-150 + j * 50} -230 Z`} fill="#FFFFFF" opacity={0.85} />)}
          <rect x={-120} y={-120} width={240} height={60} fill="#FFDCA8" opacity={0.5} />
        </g>
      ))}
      {/* гирлянды */}
      {[0, 1].map((r) => (
        <g key={r}>
          <path d={`M -400 ${140 + r * 90} Q 960 ${360 + r * 80} 2400 ${140 + r * 90}`} stroke="#2A2238" strokeWidth={3} fill="none" />
          {Array.from({length: 30}).map((_, i) => {
            const t = i / 29;
            const x = -400 + t * 2800;
            const y = (1 - t) * (1 - t) * (140 + r * 90) + 2 * (1 - t) * t * (360 + r * 80) + t * t * (140 + r * 90);
            const tw = 0.7 + 0.3 * Math.sin(f * 0.1 + i * 1.7 + r);
            return (
              <g key={i}>
                <circle cx={x} cy={y + 14} r={30} fill="url(#fr-bulb)" opacity={0.6 * tw} />
                <circle cx={x} cy={y + 14} r={7} fill={['#FFE066', '#FF8FAB', '#8CE99A', '#74C0FC'][i % 4]} />
              </g>
            );
          })}
        </g>
      ))}
      {/* помост */}
      <rect x={520} y={700} width={880} height={160} fill="#5C3D2E" />
      <rect x={520} y={690} width={880} height={18} fill="#8A5A3C" />
      {Array.from({length: 9}).map((_, i) => <rect key={i} x={540 + i * 98} y={712} width={6} height={140} fill="#4A2F22" />)}
      {/* баннер */}
      <g transform="translate(960 250)">
        <rect x={-430} y={-14} width={8} height={460} fill="#3A2A22" />
        <rect x={422} y={-14} width={8} height={460} fill="#3A2A22" />
        <rect x={-420} y={0} width={840} height={130} rx={10} fill="#FFF4D6" />
        <rect x={-420} y={0} width={840} height={130} rx={10} fill="none" stroke="#F59F00" strokeWidth={8} />
        <text x={0} y={52} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={44} fill="#E8590C">КОНКУРС</text>
        <text x={0} y={104} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={40} fill="#2B8A3E">ДОМАШНЕГО ЛИМОНАДА</text>
        {[-380, 380].map((x) => (
          <g key={x} transform={`translate(${x} 64)`}>
            <ellipse cx={0} cy={0} rx={30} ry={22} fill="#FFE14D" />
            <ellipse cx={0} cy={0} rx={20} ry={14} fill="#FFF3A6" />
          </g>
        ))}
      </g>
      {/* столик с бутылками на сцене */}
      <g transform="translate(1210 700)">
        <rect x={-110} y={-90} width={220} height={14} rx={4} fill="#F1E3C8" />
        <rect x={-100} y={-76} width={10} height={76} fill="#6B4A32" />
        <rect x={90} y={-76} width={10} height={76} fill="#6B4A32" />
        {[-70, -30, 10, 50, 85].map((x, i) => (
          <g key={i} transform={`translate(${x} -90)`}>
            <path d="M -11 0 L -11 -46 Q -11 -56 -5 -60 L -5 -74 L 5 -74 L 5 -60 Q 11 -56 11 -46 L 11 0 Z" fill={['#FFE98A', '#FF9EAE', '#B9F2A8', '#FFD8A8', '#FFE98A'][i]} opacity={0.92} />
          </g>
        ))}
      </g>
      {/* прожекторы */}
      {spot > 0
        ? [700, 1220].map((x, i) => (
            <path key={i} d={`M ${x + (i ? 300 : -300)} -100 L ${960 - 140 + i * 40} 700 L ${960 + 100 + i * 40} 700 Z`} fill="url(#fr-spot)" opacity={spot * (0.8 + 0.2 * Math.sin(f * 0.07 + i))} />
          ))
        : null}
    </g>
  );
};

/** Толпа: ряд силуэтов (голова+плечи), качаются; clap — 0..1 поднятые руки */
export const Crowd: React.FC<{f: number; y: number; n?: number; x0?: number; dx?: number; color?: string; clap?: number; seed?: number; s?: number; skip?: number[]; phones?: number}> = ({
  f, y, n = 16, x0 = -200, dx = 150, color = '#2A1E3A', clap = 0, seed = 1, s = 1, skip = [], phones = 0,
}) => (
  <g>
    {Array.from({length: n}).map((_, i) => {
      if (skip.includes(i)) return null;
      const x = x0 + i * dx + (rnd(i, seed) - 0.5) * 40;
      const hh = (rnd(i, seed + 1) - 0.5) * 30;
      const bob = Math.sin(f * 0.12 + i * 1.3) * (2 + clap * 6);
      const sc = s * (0.9 + rnd(i, seed + 2) * 0.2);
      const up = clap > 0 && rnd(i, seed + 3) > 0.3;
      const ph = phones > 0 && rnd(i, seed + 5) < phones;
      const clapK = Math.abs(Math.sin(f * 0.45 + i));
      return (
        <g key={i} transform={`translate(${x} ${y + hh + bob}) scale(${sc})`}>
          <path d="M -70 120 Q -70 10 0 10 Q 70 10 70 120 Z" fill={shade(color, rnd(i, seed + 4) * 0.12)} />
          <circle cx={0} cy={-34} r={40} fill={shade(color, rnd(i, seed + 4) * 0.12)} />
          {up ? (
            <g>
              <path d={`M -50 30 L ${-22 - clapK * 10} ${-90 - clap * 20}`} stroke={color} strokeWidth={22} strokeLinecap="round" />
              <path d={`M 50 30 L ${22 + clapK * 10} ${-90 - clap * 20}`} stroke={color} strokeWidth={22} strokeLinecap="round" />
            </g>
          ) : null}
          {ph ? (
            <g>
              <path d="M 40 40 L 30 -90" stroke={color} strokeWidth={22} strokeLinecap="round" />
              <rect x={14} y={-140} width={36} height={56} rx={6} fill="#111" />
              <rect x={18} y={-136} width={28} height={48} rx={4} fill="#9FD8FF" opacity={0.9} />
            </g>
          ) : null}
        </g>
      );
    })}
  </g>
);

/** Конфетти (div-оверлей) */
export const Confetti: React.FC<{f: number; from: number; dur?: number; n?: number}> = ({f, from, dur = 200, n = 90}) => {
  const t = f - from;
  if (t < 0 || t > dur) return null;
  const fade = clamp((dur - t) / 40);
  return (
    <svg width={1920} height={1080} style={{position: 'absolute', inset: 0, pointerEvents: 'none', opacity: fade}}>
      {Array.from({length: n}).map((_, i) => {
        const x0 = rnd(i, 1) * 1920;
        const vy = 4 + rnd(i, 2) * 6;
        const x = x0 + Math.sin(t * 0.08 + i) * 40;
        const y = -60 + t * vy - rnd(i, 3) * 400;
        if (y < -40) return null;
        const rot = t * (4 + rnd(i, 4) * 8) + i * 30;
        const col = ['#FFD43B', '#FF6B9A', '#69DB7C', '#4DABF7', '#FFFFFF', '#FF922B'][i % 6];
        return <rect key={i} x={x} y={y} width={12} height={20} fill={col} transform={`rotate(${rot} ${x + 6} ${y + 10})`} />;
      })}
    </svg>
  );
};
