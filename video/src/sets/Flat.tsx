import React from 'react';
import {rnd} from '../anim';
import {Person} from '../components/Person';
import {LOOKS} from '../cast';

/** Квартира Сони и Дениса. Мир ~2300×1080, пол y=900, сиденье дивана y≈705. Шкаф x 1760–2060. */
export type FlatMode = 'night' | 'evening' | 'day';
export const FLAT = {floor: 900, sofaY: 705, closetX: 1910};

const Skyline: React.FC<{mode: FlatMode; f: number}> = ({mode, f}) => {
  const lit = mode !== 'day';
  return (
    <g>
      {Array.from({length: 24}).map((_, i) => {
        const bx = 250 + i * 62 + (rnd(i, 1) - 0.5) * 20;
        const bh = 160 + rnd(i, 2) * 320;
        const col = mode === 'day' ? (i % 3 ? '#A9BED6' : '#93AAC6') : mode === 'evening' ? (i % 3 ? '#3B3657' : '#332E4D') : i % 3 ? '#101932' : '#0C142A';
        return (
          <g key={i}>
            <rect x={bx} y={720 - bh} width={56 + rnd(i, 3) * 20} height={bh} fill={col} />
            {lit
              ? Array.from({length: 14}).map((_, j) => {
                  const on = rnd(i * 31 + j, 4) > (mode === 'evening' ? 0.5 : 0.62);
                  return on ? <rect key={j} x={bx + 8 + (j % 3) * 16} y={720 - bh + 14 + Math.floor(j / 3) * 26} width={9} height={12} fill="#F6C66B" opacity={0.5 + 0.4 * rnd(j, i)} /> : null;
                })
              : null}
          </g>
        );
      })}
      {mode === 'night'
        ? Array.from({length: 20}).map((_, i) => <circle key={'c' + i} cx={280 + ((rnd(i, 7) * 1360 + f * 0.6) % 1360)} cy={690 + rnd(i, 8) * 20} r={3} fill={i % 2 ? '#F6C66B' : '#FF6B6B'} opacity={0.6} />)
        : null}
    </g>
  );
};

export const FlatBack: React.FC<{f: number; mode?: FlatMode; closet?: number; lamp?: number; tv?: React.ReactNode; photoCrack?: number}> = ({f, mode = 'night', closet = 0, lamp = 0, tv, photoCrack = 0}) => {
  const wall = mode === 'night' ? '#1B2336' : mode === 'evening' ? '#5B4A48' : '#E9E2D6';
  const floor = mode === 'night' ? '#121826' : mode === 'evening' ? '#5A4032' : '#C9A27E';
  const sky = mode === 'night' ? ['#070B1C', '#1E2A52'] : mode === 'evening' ? ['#3A2E5C', '#E07A5F'] : ['#8EC5F0', '#DDEFFC'];
  const sofa = mode === 'night' ? '#2A3550' : mode === 'evening' ? '#7A4E3E' : '#C9786A';
  const F = FLAT.floor;
  return (
    <g>
      <defs>
        <linearGradient id={`fl-sky-${mode}`} x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor={sky[0]} />
          <stop offset="1" stopColor={sky[1]} />
        </linearGradient>
        <radialGradient id="fl-lamp">
          <stop offset="0" stopColor="#FFD9A0" stopOpacity="0.9" />
          <stop offset="1" stopColor="#FFD9A0" stopOpacity="0" />
        </radialGradient>
      </defs>
      <rect x={-300} y={-200} width={2900} height={1400} fill={wall} />
      {/* окно */}
      <rect x={240} y={90} width={1440} height={650} fill="#0A101C" />
      <rect x={260} y={110} width={1400} height={610} fill={`url(#fl-sky-${mode})`} />
      <Skyline mode={mode} f={f} />
      {[256, 720, 1190, 1652].map((x) => <rect key={x} x={x} y={110} width={10} height={610} fill={mode === 'day' ? '#F4F1EA' : '#1A2538'} />)}
      <rect x={240} y={730} width={1440} height={16} fill={mode === 'day' ? '#F4F1EA' : '#232E44'} />
      {/* шторы */}
      <path d={`M 200 70 L 300 70 Q 280 420 320 760 L 190 760 Z`} fill={mode === 'night' ? '#26304A' : mode === 'evening' ? '#9C5B4A' : '#E8B8A8'} />
      <path d={`M 1720 70 L 1620 70 Q 1640 420 1600 760 L 1730 760 Z`} fill={mode === 'night' ? '#26304A' : mode === 'evening' ? '#9C5B4A' : '#E8B8A8'} />
      {/* пол */}
      <rect x={-300} y={F - 60} width={2900} height={600} fill={floor} />
      {Array.from({length: 18}).map((_, i) => <line key={i} x1={-300 + i * 170} y1={F - 60} x2={-400 + i * 190} y2={1300} stroke="#000" strokeOpacity={0.08} strokeWidth={3} />)}
      <ellipse cx={960} cy={F + 40} rx={620} ry={70} fill={mode === 'night' ? '#20283D' : '#E9D8C2'} opacity={0.8} />
      {/* фото на стене (помолвка) */}
      <g transform="translate(1745 250)">
        <rect x={-10} y={-10} width={200} height={160} fill="#C9A86A" />
        <rect x={0} y={0} width={180} height={140} fill="#F3E9DA" />
        <svg x={0} y={0} width={180} height={140} viewBox="0 0 180 140">
          <rect width={180} height={140} fill="#FFD7A8" />
          <Person id="ph-s" kind="adultF" look={LOOKS.sonya24} x={66} y={300} s={0.62} face={{smile: 0.9, happyEyes: 1}} />
          <Person id="ph-d" kind="adultM" look={LOOKS.den24} x={118} y={300} s={0.62} face={{smile: 0.9}} />
        </svg>
        {photoCrack > 0 ? (
          <g stroke="#FFFFFF" strokeWidth={2.5} fill="none" opacity={photoCrack}>
            <path d="M 120 30 L 96 62 L 112 80 L 84 118 M 96 62 L 60 54 M 112 80 L 150 96" />
          </g>
        ) : null}
        <rect x={0} y={0} width={180} height={140} fill="#FFFFFF" opacity={0.08} />
      </g>
      {/* телевизор */}
      {tv !== undefined ? (
        <g transform="translate(-40 230)">
          <rect x={-10} y={-10} width={300} height={190} rx={8} fill="#0B0D12" />
          <svg x={0} y={0} width={280} height={170} viewBox="0 0 1920 1080" preserveAspectRatio="xMidYMid slice">
            {tv}
          </svg>
        </g>
      ) : null}
      {/* диван */}
      <rect x={560} y={560} width={800} height={150} rx={26} fill={sofa} />
      <rect x={520} y={640} width={90} height={200} rx={22} fill={sofa} opacity={0.92} />
      <rect x={1310} y={640} width={90} height={200} rx={22} fill={sofa} opacity={0.92} />
      <rect x={580} y={690} width={760} height={110} rx={18} fill={sofa} />
      <rect x={580} y={690} width={760} height={18} rx={9} fill="#FFFFFF" opacity={0.1} />
      <rect x={580} y={790} width={760} height={50} rx={10} fill="#000" opacity={0.25} />
      <rect x={640} y={600} width={120} height={90} rx={20} fill="#F2C14E" opacity={0.9} />
      {/* торшер */}
      <g transform="translate(1480 840)">
        <rect x={-4} y={-380} width={8} height={380} fill="#2B2B33" />
        <path d="M -60 -380 L 60 -380 L 40 -450 L -40 -450 Z" fill="#F4E3C3" />
        <ellipse cx={0} cy={-360} rx={120 + lamp * 200} ry={120 + lamp * 200} fill="url(#fl-lamp)" opacity={0.3 + lamp * 0.6} />
      </g>
      {/* шкаф */}
      <g transform={`translate(${FLAT.closetX} 0)`}>
        <rect x={-150} y={200} width={300} height={F - 200} fill={mode === 'night' ? '#2A2F3F' : '#8A6A52'} />
        <rect x={-140} y={210} width={280} height={F - 220} fill={mode === 'night' ? '#151A26' : '#3F3128'} />
        {/* внутри: вешалки и коробка */}
        <line x1={-130} y1={250} x2={130} y2={250} stroke="#888" strokeWidth={5} />
        {[-90, -40, 20, 70].map((x, i) => <path key={i} d={`M ${x} 250 L ${x - 30} 290 L ${x + 30} 290 Z`} fill={['#4C6EF5', '#E8590C', '#868E96', '#F4F6FA'][i]} transform={`translate(0 ${30})`} />)}
        <g transform={`translate(0 ${F - 150})`}>
          <rect x={-80} y={0} width={160} height={90} fill="#D9C3A0" />
          <rect x={-86} y={-12} width={172} height={20} fill="#C8AE86" />
          <text x={0} y={60} textAnchor="middle" fontFamily="Caveat" fontWeight={700} fontSize={44} fill="#5B4636">2015</text>
        </g>
        {/* дверцы */}
        <rect x={-150} y={200} width={150 * (1 - closet * 0.85)} height={F - 200} fill={mode === 'night' ? '#343A4D' : '#A07C60'} stroke="#000" strokeOpacity={0.2} />
        <rect x={150 - 150 * (1 - closet * 0.85)} y={200} width={150 * (1 - closet * 0.85)} height={F - 200} fill={mode === 'night' ? '#343A4D' : '#A07C60'} stroke="#000" strokeOpacity={0.2} />
      </g>
      {/* свадебное платье в чехле */}
      <g transform="translate(2180 180)">
        <line x1={0} y1={-60} x2={0} y2={0} stroke="#9AA" strokeWidth={4} />
        <path d="M -60 10 Q 0 -10 60 10 L 110 640 Q 0 680 -110 640 Z" fill="#F7F3EC" opacity={mode === 'night' ? 0.55 : 0.95} />
        <path d="M -60 10 Q 0 -10 60 10 L 110 640 Q 0 680 -110 640 Z" fill="none" stroke="#DDD3C3" strokeWidth={3} opacity={0.8} />
      </g>
      {/* растение */}
      <g transform="translate(140 900)">
        <rect x={-40} y={-80} width={80} height={80} rx={8} fill="#B5651D" />
        {[[-30, -190], [0, -230], [30, -180], [-10, -150], [20, -140]].map(([x, y], i) => <ellipse key={i} cx={x} cy={y} rx={26} ry={58} fill={mode === 'night' ? '#1F3B2C' : '#3E8E5E'} transform={`rotate(${(i - 2) * 18} ${x} ${y + 50})`} />)}
      </g>
    </g>
  );
};
