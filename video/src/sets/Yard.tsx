import React from 'react';
import {rnd} from '../anim';
import {shade} from '../components/Person';

/**
 * Двор хрущёвки. Мир 2600×1080, земля y≈900. Подъезд по центру x=1300.
 * Ступеньки: верхняя площадка y=828, сидеть удобно на y≈862 (вторая ступень).
 */
export type YardMode = 'summer' | 'winter' | 'evening' | 'dawn';
export const YARD = {w: 2600, ground: 900, door: 1300, seatY: 866, stepTop: 828};

const SKY: Record<YardMode, [string, string, string]> = {
  summer: ['#5EB8F2', '#A8DCFA', '#FFE9B8'],
  winter: ['#9FB2C6', '#C9D4DF', '#E8ECEF'],
  evening: ['#5B4A8C', '#E98A6B', '#FFC78A'],
  dawn: ['#9CB7D8', '#E9C9C0', '#FBE3C8'],
};

const Tree: React.FC<{x: number; y: number; s: number; mode: YardMode; f: number; seed: number}> = ({x, y, s, mode, f, seed}) => {
  const sway = Math.sin(f * 0.02 + seed) * 2;
  const leaf = mode === 'evening' ? '#4E7A3C' : mode === 'dawn' ? '#5C8A4A' : '#4F9A45';
  return (
    <g transform={`translate(${x} ${y}) scale(${s})`}>
      <path d="M -18 0 L -10 -230 L 10 -230 L 18 0 Z" fill="#6B4A32" />
      <path d="M -6 -150 L -70 -250 M 6 -180 L 70 -280 M 0 -220 L -20 -320" stroke="#6B4A32" strokeWidth={12} strokeLinecap="round" />
      {mode === 'winter' ? (
        <path d="M -70 -250 L -80 -275 M 70 -280 L 86 -300 M -20 -320 L -14 -350" stroke="#6B4A32" strokeWidth={6} strokeLinecap="round" />
      ) : (
        <g transform={`rotate(${sway} 0 -230)`}>
          {[[-90, -300, 95], [0, -360, 110], [90, -300, 95], [-40, -230, 85], [60, -230, 80], [0, -280, 100]].map(([cx, cy, r], i) => (
            <circle key={i} cx={cx} cy={cy} r={r} fill={i % 2 ? leaf : shade(leaf, 0.12)} />
          ))}
          {[[-50, -340], [40, -380], [100, -320], [-100, -280]].map(([cx, cy], i) => (
            <circle key={'h' + i} cx={cx} cy={cy} r={26} fill="#FFFFFF" opacity={0.12} />
          ))}
        </g>
      )}
    </g>
  );
};

const Windows: React.FC<{x0: number; x1: number; top: number; bottom: number; mode: YardMode; seed: number; f: number}> = ({x0, x1, top, bottom, mode, seed, f}) => {
  const out: React.ReactNode[] = [];
  const glass = mode === 'evening' ? '#FFD58A' : mode === 'winter' ? '#B9CCDD' : '#9FD4F5';
  let k = 0;
  for (let y = top; y < bottom - 80; y += 150) {
    for (let x = x0; x < x1 - 90; x += 175) {
      k++;
      const lit = mode === 'evening' && rnd(k, seed) > 0.45;
      const curtain = rnd(k, seed + 1) > 0.6;
      out.push(
        <g key={k}>
          <rect x={x} y={y} width={96} height={100} fill="#F5F0E6" />
          <rect x={x + 6} y={y + 6} width={84} height={88} fill={lit ? '#FFD27A' : glass} />
          {!lit ? <path d={`M ${x + 10} ${y + 70} L ${x + 50} ${y + 10} L ${x + 62} ${y + 10} L ${x + 22} ${y + 80} Z`} fill="#FFFFFF" opacity={0.35} /> : null}
          <rect x={x + 46} y={y + 6} width={5} height={88} fill="#F5F0E6" />
          {curtain ? <path d={`M ${x + 6} ${y + 6} Q ${x + 24} ${y + 50} ${x + 10} ${y + 94} L ${x + 6} ${y + 94} Z`} fill={rnd(k, seed + 2) > 0.5 ? '#E7A4A4' : '#B7D6A8'} opacity={0.9} /> : null}
          {rnd(k, seed + 3) > 0.82 ? <rect x={x + 12} y={y + 78} width={22} height={16} rx={3} fill="#C9683E" /> : null}
          {rnd(k, seed + 3) > 0.82 ? <circle cx={x + 23} cy={y + 72} r={10} fill="#4F9A45" /> : null}
          {mode === 'winter' ? <rect x={x - 4} y={y + 100} width={104} height={8} rx={4} fill="#FFFFFF" /> : null}
          {/* кот на окне */}
          {k === 7 && mode !== 'winter' ? (
            <g transform={`translate(${x + 62} ${y + 92})`}>
              <ellipse cx={0} cy={-14} rx={16} ry={14} fill="#3A3A40" />
              <circle cx={0} cy={-32} r={10} fill="#3A3A40" />
              <path d="M -8 -38 L -6 -48 L -1 -40 M 8 -38 L 6 -48 L 1 -40" fill="#3A3A40" />
              <path d={`M 14 -8 q 14 -6 ${10 + Math.sin(f * 0.08) * 4} -22`} stroke="#3A3A40" strokeWidth={4} fill="none" />
            </g>
          ) : null}
        </g>,
      );
    }
  }
  return <>{out}</>;
};

export const YardBack: React.FC<{f: number; mode?: YardMode}> = ({f, mode = 'summer'}) => {
  const [a, b, c] = SKY[mode];
  const G = YARD.ground;
  const wall = mode === 'evening' ? '#E9C2A6' : mode === 'winter' ? '#D9D6D0' : '#EFDCC4';
  const wallD = shade(wall, -0.12);
  const snow = mode === 'winter';
  return (
    <g>
      <defs>
        <linearGradient id={`ysky-${mode}`} x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor={a} />
          <stop offset="0.55" stopColor={b} />
          <stop offset="1" stopColor={c} />
        </linearGradient>
        <radialGradient id={`ysun-${mode}`}>
          <stop offset="0" stopColor="#FFF8D6" stopOpacity="1" />
          <stop offset="0.25" stopColor="#FFE7A0" stopOpacity="0.7" />
          <stop offset="1" stopColor="#FFE7A0" stopOpacity="0" />
        </radialGradient>
      </defs>
      <rect x={-400} y={-300} width={YARD.w + 800} height={G + 300} fill={`url(#ysky-${mode})`} />
      {mode !== 'winter' ? <circle cx={mode === 'evening' ? 600 : 2150} cy={mode === 'evening' ? 560 : 80} r={mode === 'evening' ? 420 : 360} fill={`url(#ysun-${mode})`} /> : null}
      {/* облака */}
      {[0, 1, 2, 3].map((i) => {
        const cx = ((rnd(i, 4) * 3000 + f * (0.15 + i * 0.05)) % 3200) - 300;
        const cy = 40 + rnd(i, 5) * 200;
        const col = mode === 'evening' ? '#FFD1B5' : mode === 'winter' ? '#E9EEF2' : '#FFFFFF';
        return (
          <g key={i} opacity={0.85}>
            <ellipse cx={cx} cy={cy} rx={120} ry={34} fill={col} />
            <ellipse cx={cx + 60} cy={cy - 22} rx={70} ry={40} fill={col} />
            <ellipse cx={cx - 50} cy={cy - 14} rx={60} ry={30} fill={col} />
          </g>
        );
      })}
      {/* дальние дома и деревья */}
      <g opacity={0.9}>
        <rect x={-300} y={300} width={520} height={G - 300} fill={shade(c, -0.18)} />
        <rect x={2350} y={260} width={620} height={G - 260} fill={shade(c, -0.22)} />
        {Array.from({length: 18}).map((_, i) => (
          <circle key={i} cx={-200 + i * 170} cy={G - 120 - rnd(i, 6) * 60} r={90 + rnd(i, 7) * 40} fill={snow ? '#C9D2D8' : mode === 'evening' ? '#5E6E46' : '#6FA65A'} opacity={0.85} />
        ))}
      </g>
      {/* дом */}
      <rect x={250} y={-260} width={2100} height={G - 60 + 260} fill={wall} />
      {Array.from({length: 13}).map((_, i) => (
        <line key={i} x1={250 + i * 175 - 40} y1={-260} x2={250 + i * 175 - 40} y2={G - 60} stroke={wallD} strokeWidth={3} opacity={0.5} />
      ))}
      {[-110, 40, 190, 340, 490, 640].map((yy) => <line key={yy} x1={250} x2={2350} y1={yy} y2={yy} stroke={wallD} strokeWidth={3} opacity={0.45} />)}
      <Windows x0={320} x1={1150} top={-230} bottom={G - 60} mode={mode} seed={11} f={f} />
      <Windows x0={1470} x1={2330} top={-230} bottom={G - 60} mode={mode} seed={23} f={f} />
      {/* окна над подъездом (лестница) */}
      {[-200, -50, 100, 250].map((yy) => (
        <g key={yy}>
          <rect x={1250} y={yy} width={100} height={70} fill="#F5F0E6" />
          <rect x={1256} y={yy + 6} width={88} height={58} fill={mode === 'evening' ? '#FFE3A8' : '#BFD9EA'} />
        </g>
      ))}
      {/* цоколь */}
      <rect x={250} y={G - 110} width={2100} height={50} fill={shade(wall, -0.25)} />
      {/* подъезд */}
      <rect x={1170} y={540} width={260} height={290} fill={shade(wall, -0.3)} />
      <rect x={1215} y={575} width={170} height={255} rx={4} fill="#5A3A2E" />
      <rect x={1225} y={585} width={150} height={235} rx={3} fill="#6E4636" />
      <rect x={1355} y={690} width={10} height={36} rx={3} fill="#C9A15A" />
      <rect x={1235} y={600} width={38} height={46} rx={4} fill="#3A3E48" />
      {[0, 1, 2].map((i) => [0, 1].map((j) => <circle key={`${i}${j}`} cx={1245 + j * 18} cy={610 + i * 13} r={3.5} fill="#9AA3B2" />))}
      <rect x={1288} y={548} width={24} height={20} rx={3} fill="#2F5DA8" />
      <text x={1300} y={564} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={16} fill="#FFFFFF">2</text>
      {/* козырёк */}
      <rect x={1120} y={505} width={360} height={30} fill={shade(wall, -0.18)} />
      <rect x={1120} y={530} width={360} height={10} fill={shade(wall, -0.35)} />
      {snow ? <path d="M 1112 507 Q 1300 470 1488 507 Z" fill="#FFFFFF" /> : null}
      <circle cx={1300} cy={548} r={0} />
      <rect x={1290} y={540} width={20} height={12} fill="#2B2B30" />
      <circle cx={1300} cy={556} r={9} fill={mode === 'evening' ? '#FFE9A0' : '#EDE9DC'} />
      {/* ступеньки */}
      <rect x={1130} y={828} width={340} height={24} fill="#B9B4AA" />
      <rect x={1110} y={852} width={380} height={24} fill="#C6C1B7" />
      <rect x={1090} y={876} width={420} height={26} fill="#D2CDC3" />
      <rect x={1130} y={828} width={340} height={4} fill="#FFFFFF" opacity={0.3} />
      {snow ? <path d="M 1090 878 Q 1300 866 1510 878 L 1510 884 L 1090 884 Z" fill="#FFFFFF" /> : null}
      {/* земля */}
      <rect x={-400} y={G} width={YARD.w + 800} height={400} fill={snow ? '#F3F7FB' : mode === 'evening' ? '#8E8378' : '#A7A39C'} />
      <rect x={-400} y={G + 70} width={YARD.w + 800} height={330} fill={snow ? '#FFFFFF' : mode === 'evening' ? '#6F8A4C' : '#7DB65A'} />
      <rect x={-400} y={G + 62} width={YARD.w + 800} height={12} fill={snow ? '#E4ECF3' : '#CFCBC2'} />
      {!snow
        ? Array.from({length: 40}).map((_, i) => <path key={i} d={`M ${-300 + i * 80} ${G + 100 + rnd(i, 8) * 40} l 6 -14 l 6 14`} stroke="#5E9A44" strokeWidth={3} fill="none" />)
        : null}
      {/* клумба из покрышек */}
      <g transform="translate(1780 912)">
        {[-70, 0, 70].map((dx, i) => (
          <g key={i}>
            <ellipse cx={dx} cy={0} rx={38} ry={18} fill={['#E85D75', '#FFD43B', '#4DABF7'][i]} />
            <ellipse cx={dx} cy={-4} rx={24} ry={9} fill={snow ? '#FFFFFF' : '#6B4A32'} />
            {!snow ? <circle cx={dx - 6} cy={-14} r={8} fill={['#FF8787', '#FFFFFF', '#FFD43B'][i]} /> : null}
            {!snow ? <circle cx={dx + 8} cy={-18} r={7} fill={['#FFFFFF', '#FF8787', '#FF8787'][i]} /> : null}
          </g>
        ))}
      </g>
      {/* лавочки */}
      {[880, 1720].map((bx, i) => (
        <g key={i} transform={`translate(${bx} ${G})`}>
          <rect x={-110} y={-62} width={220} height={14} rx={4} fill="#8E5A3A" />
          <rect x={-110} y={-96} width={220} height={12} rx={4} fill="#9C6644" />
          <rect x={-110} y={-120} width={220} height={12} rx={4} fill="#9C6644" />
          <rect x={-96} y={-50} width={10} height={50} fill="#3D3D44" />
          <rect x={86} y={-50} width={10} height={50} fill="#3D3D44" />
          {snow ? <rect x={-112} y={-70} width={224} height={10} rx={5} fill="#FFFFFF" /> : null}
        </g>
      ))}
      <Tree x={420} y={G + 20} s={1.15} mode={mode} f={f} seed={1} />
      <Tree x={2250} y={G + 10} s={1.0} mode={mode} f={f} seed={2} />
      {/* сугроб */}
      {snow ? <path d={`M 1880 ${G + 40} Q 1960 ${G - 120} 2080 ${G - 80} Q 2200 ${G - 130} 2280 ${G + 40} Z`} fill="#FFFFFF" stroke="#DDE8F2" strokeWidth={4} /> : null}
      {/* турник/качели на фоне справа */}
      {!snow ? (
        <g transform={`translate(2050 ${G})`} opacity={0.95}>
          <path d="M -80 0 L -40 -180 L 40 -180 L 80 0" stroke="#D9480F" strokeWidth={10} fill="none" />
          <line x1={-20} y1={-180} x2={-20} y2={-60} stroke="#555" strokeWidth={3} />
          <line x1={20} y1={-180} x2={20} y2={-60} stroke="#555" strokeWidth={3} />
          <rect x={-30} y={-62} width={60} height={10} rx={3} fill="#2F9E44" />
        </g>
      ) : null}
    </g>
  );
};

/** Блики солнца в кадре (поверх, экранные координаты) */
export const SunHaze: React.FC<{k?: number; color?: string}> = ({k = 0.35, color = '255,226,150'}) => (
  <div style={{position: 'absolute', inset: 0, pointerEvents: 'none', background: `linear-gradient(200deg, rgba(${color},${k}) 0%, rgba(${color},0) 45%)`, mixBlendMode: 'screen'}} />
);
