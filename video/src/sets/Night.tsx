import React from 'react';
import {rnd} from '../anim';
import {Dust} from '../components/Overlays';

/** Прихожая взрослого Макса (хук). Дверь по центру: проём x 760–1160, y 180–900. open 0..1 */
export const Hallway: React.FC<{f: number; open: number; afterSlam?: boolean}> = ({f, open, afterSlam}) => {
  const W = 400 * open;
  return (
    <g>
      <defs>
        <radialGradient id="hw-light" cx="0.5" cy="0.45" r="0.7">
          <stop offset="0" stopColor="#F2F7FF" />
          <stop offset="0.6" stopColor="#AFC4EA" />
          <stop offset="1" stopColor="#6F86B8" />
        </radialGradient>
        <linearGradient id="hw-beam" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#CFE0FF" stopOpacity="0.5" />
          <stop offset="1" stopColor="#CFE0FF" stopOpacity="0" />
        </linearGradient>
      </defs>
      <rect x={-200} y={-100} width={2320} height={1300} fill="#0D121C" />
      <rect x={-200} y={900} width={2320} height={300} fill="#090C13" />
      <rect x={720} y={150} width={480} height={760} fill="#1A2130" />
      {/* вешалка со шарфом */}
      <rect x={300} y={330} width={220} height={12} rx={4} fill="#20283A" />
      <path d="M380 342 q-14 120 8 260 q16 -100 24 -260 z" fill="#7A3A4E" opacity={0.85} />
      <rect x={1400} y={300} width={160} height={260} rx={8} fill="#141A27" stroke="#27324A" strokeWidth={4} />
      <rect x={1414} y={314} width={132} height={232} rx={4} fill="#1C2538" />
      {/* проём */}
      <rect x={760} y={180} width={W} height={720} fill="url(#hw-light)" />
      {open > 0.02 ? (
        <g opacity={open}>
          <path d={`M${760 + W * 0.15} 900 L${760 + W * 0.15} 560 L${760 + W * 0.9} 470`} stroke="#5D6F96" strokeWidth={10} fill="none" />
          {Array.from({length: 6}).map((_, i) => (
            <line key={i} x1={760 + W * (0.2 + i * 0.12)} y1={900 - i * 40} x2={760 + W * (0.2 + i * 0.12)} y2={560 - i * 15} stroke="#7F93BC" strokeWidth={4} opacity={0.6} />
          ))}
        </g>
      ) : null}
      {/* полотно двери */}
      <polygon points={`${760 + W},${180 - open * 30} 1160,180 1160,900 ${760 + W},${900 + open * 30}`} fill="#262E40" stroke="#33405A" strokeWidth={3} />
      <circle cx={760 + W + 26} cy={560} r={9} fill="#8C97AE" opacity={open < 0.9 ? 1 : 0} />
      {/* луч на пол */}
      {open > 0.02 ? <polygon points={`760,900 ${760 + W},900 ${960 + W * 1.6},1200 ${560 - W * 0.2},1200`} fill="url(#hw-beam)" opacity={open} /> : null}
      {open > 0.02 ? <Dust f={f} n={30} x={700} y={200} w={500} h={900} color="#E6EEFF" o={0.5 * open} /> : null}
      {afterSlam ? (
        <g>
          <rect x={760} y={896} width={400} height={6} fill="#DCE7FF" opacity={0.9} />
          <polygon points="760,902 1160,902 1300,1200 620,1200" fill="#9DB5E8" opacity={0.08} />
        </g>
      ) : null}
    </g>
  );
};

/** Ночная квартира взрослого Макса. Диван: сиденье y≈700, x 560–1360. */
export const Apartment: React.FC<{f: number}> = ({f}) => {
  const sec = Math.floor(f / 60);
  return (
    <g>
      <defs>
        <linearGradient id="ap-sky" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#070B1C" />
          <stop offset="1" stopColor="#1E2A52" />
        </linearGradient>
        <radialGradient id="ap-moon" cx="0.5" cy="0.35" r="0.6">
          <stop offset="0" stopColor="#5C78B8" stopOpacity="0.35" />
          <stop offset="1" stopColor="#5C78B8" stopOpacity="0" />
        </radialGradient>
      </defs>
      <rect x={-200} y={-100} width={2320} height={1300} fill="#0E1626" />
      <rect x={240} y={90} width={1440} height={650} fill="#0A101C" />
      <rect x={260} y={110} width={1400} height={610} fill="url(#ap-sky)" />
      {Array.from({length: 22}).map((_, i) => {
        const bx = 260 + i * 66 + (rnd(i, 1) - 0.5) * 20;
        const bh = 140 + rnd(i, 2) * 300;
        return (
          <g key={i}>
            <rect x={bx} y={720 - bh} width={58 + rnd(i, 3) * 20} height={bh} fill={i % 3 ? '#101932' : '#0C142A'} />
            {Array.from({length: 14}).map((_, j) => {
              const lit = rnd(i * 31 + j, 4) > 0.62;
              return lit ? <rect key={j} x={bx + 8 + (j % 3) * 16} y={720 - bh + 14 + Math.floor(j / 3) * 26} width={9} height={12} fill="#F6C66B" opacity={0.55 + 0.4 * rnd(j, i)} /> : null;
            })}
          </g>
        );
      })}
      {Array.from({length: 26}).map((_, i) => (
        <circle key={'b' + i} cx={280 + rnd(i, 7) * 1360} cy={560 + rnd(i, 8) * 150} r={3 + rnd(i, 9) * 6} fill={i % 4 ? '#F6C66B' : '#FF6B6B'} opacity={0.35} />
      ))}
      <rect x={256} y={110} width={10} height={610} fill="#1A2538" />
      <rect x={720} y={110} width={10} height={610} fill="#1A2538" />
      <rect x={1190} y={110} width={10} height={610} fill="#1A2538" />
      <rect x={1652} y={110} width={10} height={610} fill="#1A2538" />
      <rect x={-200} y={-100} width={2320} height={1300} fill="url(#ap-moon)" />
      <rect x={-200} y={850} width={2320} height={400} fill="#0A0F19" />
      {/* часы */}
      <g transform="translate(150 300)">
        <circle r={62} fill="#141C2C" stroke="#2C3A55" strokeWidth={6} />
        {Array.from({length: 12}).map((_, i) => (
          <line key={i} x1={0} y1={-50} x2={0} y2={-42} stroke="#6E80A8" strokeWidth={4} transform={`rotate(${i * 30})`} />
        ))}
        <line x1={0} y1={0} x2={0} y2={-30} stroke="#AFC0E6" strokeWidth={6} strokeLinecap="round" transform={`rotate(${93})`} />
        <line x1={0} y1={0} x2={0} y2={-44} stroke="#AFC0E6" strokeWidth={4} strokeLinecap="round" transform={`rotate(${42})`} />
        <line x1={0} y1={6} x2={0} y2={-48} stroke="#FF5A5A" strokeWidth={2} transform={`rotate(${(sec % 60) * 6 + 180})`} />
        <circle r={5} fill="#FF5A5A" />
      </g>
      {/* диван */}
      <rect x={540} y={560} width={840} height={150} rx={26} fill="#222B3D" />
      <rect x={500} y={640} width={90} height={190} rx={22} fill="#1C2433" />
      <rect x={1330} y={640} width={90} height={190} rx={22} fill="#1C2433" />
      <rect x={560} y={690} width={800} height={110} rx={18} fill="#283246" />
      <rect x={560} y={790} width={800} height={50} rx={10} fill="#1A2130" />
      {/* столик с перевёрнутой рамкой */}
      <rect x={1470} y={700} width={150} height={14} rx={4} fill="#1F2738" />
      <rect x={1488} y={714} width={12} height={136} fill="#171E2C" />
      <rect x={1590} y={714} width={12} height={136} fill="#171E2C" />
      <rect x={1500} y={690} width={90} height={12} rx={2} fill="#3A4660" />
      <rect x={1500} y={686} width={90} height={5} fill="#C9A86A" opacity={0.6} />
    </g>
  );
};
