import React from 'react';
import {Dust} from '../components/Overlays';

/** Кухня 2011. Стол спереди: столешница y≈720. Тёма x≈700, Лена x≈1230 (сидят за столом). */
export const KitchenBack: React.FC<{f: number; warm?: number}> = ({f, warm = 0}) => {
  const min = 40 + Math.floor(f / 3600);
  return (
    <g>
      <defs>
        <linearGradient id="kt-wall" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#F1DDB8" />
          <stop offset="1" stopColor="#E8CFA2" />
        </linearGradient>
        <pattern id="kt-tile" width="64" height="64" patternUnits="userSpaceOnUse">
          <rect width="64" height="64" fill="#DCEAF1" />
          <rect width="64" height="64" fill="none" stroke="#B9CDD8" strokeWidth="4" />
          <circle cx="32" cy="32" r="6" fill="#9DBBD0" opacity="0.5" />
        </pattern>
        <linearGradient id="kt-sky" x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor="#A9D8FF" />
          <stop offset="1" stopColor="#FFF0C6" />
        </linearGradient>
        <linearGradient id="kt-ray" x1="0.5" x2="0.5" y1="0" y2="1">
          <stop offset="0" stopColor="#FFF0C4" stopOpacity="0.6" />
          <stop offset="1" stopColor="#FFF0C4" stopOpacity="0" />
        </linearGradient>
      </defs>
      <rect x={-200} y={-100} width={2320} height={1300} fill="url(#kt-wall)" />
      <rect x={-200} y={440} width={2320} height={340} fill="url(#kt-tile)" />
      <rect x={-200} y={430} width={2320} height={14} fill="#C79F6B" />
      {/* окно с занавесками */}
      <rect x={690} y={130} width={420} height={300} fill="#F7F2E8" />
      <rect x={708} y={148} width={384} height={264} fill="url(#kt-sky)" />
      <circle cx={980} cy={210} r={44} fill="#FFF7D6" opacity={0.9} />
      <g fill="#7FAF5E">
        <circle cx={760} cy={380} r={50} />
        <circle cx={830} cy={400} r={40} />
      </g>
      <rect x={895} y={148} width={10} height={264} fill="#F7F2E8" />
      <path d="M690 140 L900 140 L900 250 Q800 280 690 250 Z" fill="#E25B4A" />
      <path d="M900 140 L1110 140 L1110 250 Q1000 280 900 250 Z" fill="#E25B4A" />
      {Array.from({length: 13}).map((_, i) => (
        <line key={i} x1={690 + i * 32} y1={140} x2={690 + i * 32} y2={262} stroke="#FFFFFF" strokeWidth={6} opacity={0.45} />
      ))}
      <rect x={670} y={424} width={460} height={16} rx={4} fill="#EDE5D6" />
      <rect x={760} y={404} width={40} height={22} rx={4} fill="#5E9C55" />
      <circle cx={780} cy={392} r={16} fill="#6FB861" />
      {/* часы 7:40 */}
      <g transform="translate(420 240)">
        <circle r={62} fill="#FFFFFF" stroke="#C94A3A" strokeWidth={8} />
        {Array.from({length: 12}).map((_, i) => (
          <line key={i} x1={0} y1={-50} x2={0} y2={-42} stroke="#444" strokeWidth={4} transform={`rotate(${i * 30})`} />
        ))}
        <line x1={0} y1={0} x2={0} y2={-30} stroke="#222" strokeWidth={6} strokeLinecap="round" transform={`rotate(${7 * 30 + min * 0.5})`} />
        <line x1={0} y1={0} x2={0} y2={-46} stroke="#222" strokeWidth={4} strokeLinecap="round" transform={`rotate(${min * 6})`} />
        <line x1={0} y1={8} x2={0} y2={-50} stroke="#D93A3A" strokeWidth={2} transform={`rotate(${(f % 3600) / 10})`} />
        <circle r={5} fill="#D93A3A" />
      </g>
      {/* холодильник */}
      <rect x={1500} y={190} width={270} height={660} rx={22} fill="#F3F5F7" />
      <rect x={1500} y={190} width={270} height={250} rx={22} fill="#EBEEF1" />
      <line x1={1500} y1={440} x2={1770} y2={440} stroke="#C9CED4" strokeWidth={5} />
      <rect x={1520} y={300} width={12} height={90} rx={6} fill="#B6BCC4" />
      <rect x={1520} y={470} width={12} height={120} rx={6} fill="#B6BCC4" />
      <rect x={1590} y={260} width={70} height={56} fill="#FFFFFF" stroke="#DDD" strokeWidth={2} transform="rotate(4 1625 288)" />
      <path d="M1600 305 q15 -30 30 0 q12 -22 22 0" stroke="#3B82F6" strokeWidth={4} fill="none" transform="rotate(4 1625 288)" />
      <circle cx={1610} cy={274} r={8} fill="#F5C542" transform="rotate(4 1625 288)" />
      <circle cx={1700} cy={240} r={13} fill="#E25B4A" />
      <rect x={1680} y={330} width={30} height={22} rx={4} fill="#4BB3A0" />
      <circle cx={1730} cy={520} r={11} fill="#F5C542" />
      {/* полка с банками */}
      <rect x={160} y={400} width={360} height={12} rx={3} fill="#9B6A45" />
      {[0, 1, 2, 3].map((i) => (
        <g key={i}>
          <rect x={180 + i * 82} y={340} width={56} height={60} rx={8} fill="#F4F1E8" />
          <rect x={180 + i * 82} y={330} width={56} height={16} rx={4} fill={['#D9534F', '#4F8ED9', '#E6B34A', '#5FB37A'][i]} />
        </g>
      ))}
      {/* стулья */}
      <rect x={580} y={688} width={240} height={26} rx={12} fill="#9B6A45" />
      <rect x={1110} y={644} width={240} height={26} rx={12} fill="#9B6A45" />
      <rect x={1120} y={664} width={20} height={80} fill="#8A5B3A" />
      <rect x={1320} y={664} width={20} height={80} fill="#8A5B3A" />
      <g style={{mixBlendMode: 'screen'}} opacity={0.55 + warm * 0.35}>
        <polygon points="708,150 1092,150 1500,1080 300,1080" fill="url(#kt-ray)" />
      </g>
      <Dust f={f} n={36} x={500} y={200} w={900} h={700} />
    </g>
  );
};

/** Стол (передний план, поверх персонажей) */
export const KitchenTable: React.FC<{f: number; phoneGlow?: number}> = ({f, phoneGlow = 0}) => (
  <g>
    <defs>
      <pattern id="kt-cloth" width="60" height="60" patternUnits="userSpaceOnUse">
        <rect width="60" height="60" fill="#F4F1EA" />
        <rect width="30" height="30" fill="#D95B5B" opacity="0.55" />
        <rect x="30" y="30" width="30" height="30" fill="#D95B5B" opacity="0.55" />
      </pattern>
    </defs>
    <path d="M300 720 L1620 720 L1680 790 L240 790 Z" fill="url(#kt-cloth)" />
    <rect x={240} y={788} width={1440} height={330} fill="url(#kt-cloth)" />
    <rect x={240} y={788} width={1440} height={330} fill="#000" opacity={0.18} />
    <path d="M240 790 L1680 790" stroke="#B94A4A" strokeWidth={4} />
    {/* чайник, хлеб, сахарница */}
    <g transform="translate(930 650)">
      <ellipse cx={0} cy={70} rx={70} ry={12} fill="#000" opacity={0.15} />
      <path d="M-55 70 Q-62 10 0 0 Q62 10 55 70 Z" fill="#F2F2F2" />
      <path d="M-55 40 Q0 52 55 40" stroke="#4F8ED9" strokeWidth={8} fill="none" />
      <path d="M55 30 Q95 20 100 -10" stroke="#F2F2F2" strokeWidth={12} fill="none" strokeLinecap="round" />
      <ellipse cx={0} cy={0} rx={30} ry={8} fill="#E1E1E1" />
      <circle cx={0} cy={-10} r={9} fill="#4F8ED9" />
      {Array.from({length: 3}).map((_, i) => (
        <path key={i} d={`M${105 + i * 6} ${-20 - ((f * 0.6 + i * 20) % 60)} q 10 -10 0 -20`} stroke="#FFFFFF" strokeWidth={4} fill="none" opacity={0.5 * (1 - ((f * 0.6 + i * 20) % 60) / 60)} />
      ))}
    </g>
    <g transform="translate(560 720)">
      <ellipse cx={0} cy={0} rx={80} ry={18} fill="#FFFFFF" />
      <rect x={-50} y={-20} width={70} height={18} rx={5} fill="#E8B36A" />
      <rect x={-46} y={-26} width={62} height={8} rx={3} fill="#FFE59A" />
    </g>
    {/* телефон-слайдер Лены */}
    <g transform="translate(1390 712) rotate(-8)">
      <rect x={-34} y={-12} width={68} height={22} rx={5} fill="#E35D9A" />
      <rect x={-28} y={-9} width={40} height={14} rx={2} fill={phoneGlow > 0 ? '#BFE8FF' : '#2B2F3D'} />
    </g>
  </g>
);
