import React from 'react';
import {Dust} from '../components/Overlays';
import {MONO, DISPLAY} from '../fonts';

/** Детская 2011 года. 1920×1080. Сиденье на кровати: y≈652, x≈1100–1300. Дверь слева. */
export const KidRoom: React.FC<{f: number; door?: number; warm?: number}> = ({f, door = 0, warm = 1}) => {
  const o = door;
  const leafW = 260 * (1 - o * 0.86);
  return (
    <g>
      <defs>
        <linearGradient id="kr-wall" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#8FB7DE" />
          <stop offset="1" stopColor="#A8C9E8" />
        </linearGradient>
        <pattern id="kr-cars" width="170" height="130" patternUnits="userSpaceOnUse">
          <g opacity="0.55" fill="#6F98C4">
            <rect x="20" y="40" width="58" height="18" rx="6" />
            <rect x="32" y="28" width="30" height="16" rx="5" />
            <circle cx="34" cy="60" r="7" fill="#4E739E" />
            <circle cx="66" cy="60" r="7" fill="#4E739E" />
            <path d="M120 95 l6 12 l13 2 l-10 9 l3 13 l-12 -7 l-12 7 l3 -13 l-10 -9 l13 -2 z" fill="#C9DDF0" />
          </g>
        </pattern>
        <linearGradient id="kr-sky" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#BFE3FF" />
          <stop offset="1" stopColor="#FFF0CC" />
        </linearGradient>
        <radialGradient id="kr-sun" cx="0.75" cy="0.2" r="0.6">
          <stop offset="0" stopColor="#FFFBE6" stopOpacity="1" />
          <stop offset="1" stopColor="#FFFBE6" stopOpacity="0" />
        </radialGradient>
        <linearGradient id="kr-ray" x1="1" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#FFF1C8" stopOpacity="0.55" />
          <stop offset="1" stopColor="#FFF1C8" stopOpacity="0" />
        </linearGradient>
        <linearGradient id="kr-hall" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#FFE7B8" />
          <stop offset="1" stopColor="#E7B676" />
        </linearGradient>
        <linearGradient id="kr-floor" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#9C6640" />
          <stop offset="1" stopColor="#7A4B2C" />
        </linearGradient>
        <linearGradient id="kr-crt" x1="0" x2="1" y1="0" y2="1">
          <stop offset="0" stopColor="#1F4E8C" />
          <stop offset="1" stopColor="#0E2448" />
        </linearGradient>
      </defs>

      {/* стена */}
      <rect x={-200} y={-100} width={2320} height={960} fill="url(#kr-wall)" />
      <rect x={-200} y={-100} width={2320} height={960} fill="url(#kr-cars)" />
      <rect x={-200} y={-100} width={2320} height={200} fill="#000" opacity={0.12} />

      {/* пол */}
      <rect x={-200} y={850} width={2320} height={330} fill="url(#kr-floor)" />
      {Array.from({length: 6}).map((_, i) => (
        <line key={i} x1={-200} x2={2120} y1={880 + i * 42} y2={880 + i * 42} stroke="#6A3F24" strokeWidth={3} opacity={0.5} />
      ))}
      {Array.from({length: 18}).map((_, i) => (
        <line key={'v' + i} x1={(i * 173) % 2300 - 150} x2={(i * 173) % 2300 - 150} y1={880 + (i % 6) * 42} y2={922 + (i % 6) * 42} stroke="#6A3F24" strokeWidth={3} opacity={0.5} />
      ))}
      <rect x={-200} y={836} width={2320} height={18} fill="#EFE8DB" />
      <ellipse cx={1010} cy={985} rx={420} ry={70} fill="#C9483F" />
      <ellipse cx={1010} cy={985} rx={330} ry={52} fill="none" stroke="#F2B35B" strokeWidth={8} />
      <ellipse cx={1010} cy={985} rx={230} ry={34} fill="none" stroke="#F2B35B" strokeWidth={6} />

      {/* дверь и коридор */}
      <rect x={206} y={246} width={308} height={608} fill="#EAE3D5" />
      <rect x={230} y={270} width={260} height={584} fill="url(#kr-hall)" />
      <rect x={230} y={270} width={260} height={584} fill="#3A2A1A" opacity={0.15 * (1 - o)} />
      <rect x={300} y={330} width={120} height={160} fill="#F7D9A4" opacity={0.6} />
      <rect x={230} y={790} width={260} height={64} fill="#B9874E" />
      <polygon
        points={`230,270 ${230 + leafW},${270 - o * 26} ${230 + leafW},${854 + o * 18} 230,854`}
        fill="#F5F0E7"
        stroke="#D8CFBF"
        strokeWidth={3}
      />
      <rect x={250} y={300} width={Math.max(0, leafW - 40)} height={230} fill="none" stroke="#DDD3C2" strokeWidth={4} opacity={leafW > 60 ? 1 : 0} />
      <rect x={250} y={570} width={Math.max(0, leafW - 40)} height={240} fill="none" stroke="#DDD3C2" strokeWidth={4} opacity={leafW > 60 ? 1 : 0} />
      <circle cx={230 + leafW - 26} cy={580} r={10} fill="#C9A14A" opacity={leafW > 60 ? 1 : 0} />
      {o > 0 ? <polygon points={`230,854 490,854 760,1080 60,1080`} fill="#FFE2A8" opacity={0.28 * o} /> : null}

      {/* календарь 2011 */}
      <g transform="translate(1188 236) rotate(-2)">
        <rect x={0} y={0} width={118} height={150} rx={4} fill="#FDFBF6" stroke="#C9C2B5" strokeWidth={2} />
        <rect x={0} y={0} width={118} height={44} rx={4} fill="#D93A3A" />
        <text x={59} y={32} textAnchor="middle" fontFamily={DISPLAY} fontWeight={900} fontSize={28} fill="#FFF">2011</text>
        <text x={59} y={70} textAnchor="middle" fontFamily={MONO} fontWeight={700} fontSize={15} fill="#333">СЕНТЯБРЬ</text>
        {Array.from({length: 20}).map((_, i) => (
          <rect key={i} x={12 + (i % 5) * 20} y={82 + Math.floor(i / 5) * 15} width={14} height={9} fill={i === 11 ? '#D93A3A' : '#BDB6A8'} />
        ))}
        <circle cx={59} cy={-6} r={5} fill="#777" />
      </g>

      {/* окно */}
      <rect x={1340} y={170} width={400} height={410} fill="#F4EFE6" />
      <rect x={1362} y={192} width={356} height={366} fill="url(#kr-sky)" />
      <rect x={1362} y={192} width={356} height={366} fill="url(#kr-sun)" />
      <g fill="#4E7A3A" opacity={0.9}>
        <circle cx={1390} cy={230} r={60} />
        <circle cx={1450} cy={200} r={50} />
        <circle cx={1370} cy={300} r={45} />
        <path d="M1362 380 Q1420 330 1480 300" stroke="#3D2A1C" strokeWidth={9} fill="none" />
      </g>
      <g fill="#6E9B4E" opacity={0.85}>
        <circle cx={1420} cy={250} r={34} />
        <circle cx={1480} cy={230} r={26} />
      </g>
      <rect x={1536} y={192} width={10} height={366} fill="#F4EFE6" />
      <rect x={1362} y={370} width={356} height={10} fill="#F4EFE6" />
      <rect x={1320} y={576} width={440} height={22} rx={4} fill="#EDE6D8" />
      <path d="M1290 150 L1395 150 Q1380 360 1405 590 L1290 590 Z" fill="#EF8743" />
      <path d="M1790 150 L1685 150 Q1700 360 1675 590 L1790 590 Z" fill="#EF8743" />
      <path d="M1320 150 L1330 590 M1352 150 L1362 590 M1760 150 L1750 590 M1725 150 L1716 590" stroke="#C9672D" strokeWidth={6} opacity={0.6} />
      <rect x={1270} y={140} width={540} height={16} rx={6} fill="#8A5A3B" />

      {/* лучи */}
      <g style={{mixBlendMode: 'screen'}} opacity={0.75 * warm}>
        <polygon points="1362,200 1718,200 1250,1080 560,1080" fill="url(#kr-ray)" opacity={0.55 + 0.08 * Math.sin(f * 0.03)} />
        <polygon points="1540,200 1718,300 1400,1080 1060,1080" fill="url(#kr-ray)" opacity={0.4} />
      </g>
      <Dust f={f} n={46} x={700} y={260} w={950} h={760} />

      {/* полка с игрушками */}
      <rect x={890} y={420} width={300} height={14} rx={3} fill="#8A5A3B" />
      <rect x={905} y={378} width={22} height={42} fill="#3F7FD1" />
      <rect x={930} y={384} width={18} height={36} fill="#E6C44A" />
      <rect x={950} y={372} width={24} height={48} fill="#D9534F" />
      <g transform="translate(1000 392)">
        <rect x={0} y={0} width={70} height={20} rx={6} fill="#E43C3C" />
        <rect x={12} y={-12} width={36} height={16} rx={5} fill="#E43C3C" />
        <circle cx={14} cy={22} r={7} fill="#222" />
        <circle cx={56} cy={22} r={7} fill="#222" />
      </g>
      <circle cx={1140} cy={398} r={22} fill="#F4F4F4" />
      <path d="M1122 390 Q1140 380 1158 392 M1124 408 Q1140 416 1158 404" stroke="#222" strokeWidth={3} fill="none" />

      {/* стол с ЭЛТ */}
      <rect x={560} y={602} width={300} height={18} rx={3} fill="#9B6A45" />
      <rect x={575} y={620} width={16} height={232} fill="#7E5235" />
      <rect x={830} y={620} width={16} height={232} fill="#7E5235" />
      <rect x={700} y={620} width={140} height={110} fill="#8A5B3A" />
      <rect x={598} y={462} width={170} height={140} rx={10} fill="#D8D0BC" />
      <rect x={614} y={476} width={138} height={104} rx={8} fill="url(#kr-crt)" />
      <rect x={614} y={476} width={138} height={104} rx={8} fill="#7FD3FF" opacity={0.12 + 0.05 * Math.sin(f * 0.2)} />
      <circle cx={683 + Math.sin(f * 0.02) * 40} cy={528 + Math.cos(f * 0.027) * 26} r={9} fill="#9EF0FF" opacity={0.8} />
      <rect x={652} y={600} width={60} height={6} fill="#BDB49F" />
      <rect x={610} y={588} width={146} height={14} rx={3} fill="#CFC6B0" />
      <g transform="translate(584 300) rotate(-3)">
        <rect x={0} y={0} width={176} height={130} fill="#1E2A4A" />
        <circle cx={130} cy={36} r={18} fill="#F5D76E" />
        <path d="M60 110 L80 40 L100 110 Z" fill="#E8E8E8" />
        <path d="M72 110 L80 124 L88 110 Z" fill="#FF8A3D" />
        <circle cx={80} cy={70} r={7} fill="#49D2FF" />
        {Array.from({length: 10}).map((_, i) => (
          <circle key={i} cx={12 + ((i * 37) % 160)} cy={10 + ((i * 53) % 110)} r={1.6} fill="#FFF" />
        ))}
      </g>

      {/* кровать */}
      <rect x={1430} y={470} width={180} height={300} rx={16} fill="#8A5A3B" />
      <rect x={860} y={738} width={730} height={64} rx={8} fill="#8A5A3B" />
      <rect x={876} y={800} width={26} height={56} fill="#6B4229" />
      <rect x={1548} y={800} width={26} height={56} fill="#6B4229" />
      <rect x={872} y={650} width={700} height={92} rx={10} fill="#ECEFF4" />
      <path d="M900 640 L1440 640 Q1470 700 1440 760 L940 760 Q900 740 900 640 Z" fill="#2E5FA8" />
      <path d="M900 640 L1440 640 L1440 664 L900 664 Z" fill="#244D8C" />
      {Array.from({length: 12}).map((_, i) => (
        <path key={i} d={`M${940 + (i * 47) % 480} ${676 + ((i * 29) % 70)} l3 7 l8 1 l-6 5 l2 8 l-7 -4 l-7 4 l2 -8 l-6 -5 l8 -1 z`} fill="#F6E27A" opacity={0.85} />
      ))}
      <rect x={1436} y={588} width={140} height={62} rx={26} fill="#FAFAFA" />
      <ellipse cx={1225} cy={855} rx={380} ry={14} fill="#000" opacity={0.18} />
    </g>
  );
};
