import React from 'react';

/**
 * Векторный персонаж (SVG <g>). Начало координат — точка на земле между ступнями
 * (или точка сиденья при sit=true). Геометрия фиксирована, поэтому лицо и фигура
 * стабильны от кадра к кадру.
 */
export type Kind = 'kid' | 'teenF' | 'teenM' | 'adultM' | 'adultF';

export const BODY = {
  kid: {r: 50, neck: 7, torso: 104, sw: 82, hw: 68, ua: 46, fa: 42, th: 50, sh: 52, lw: 22, aw: 17},
  teenF: {r: 40, neck: 13, torso: 148, sw: 90, hw: 82, ua: 70, fa: 64, th: 92, sh: 92, lw: 24, aw: 16},
  teenM: {r: 41, neck: 14, torso: 160, sw: 108, hw: 86, ua: 76, fa: 70, th: 98, sh: 98, lw: 28, aw: 21},
  adultM: {r: 42, neck: 15, torso: 168, sw: 116, hw: 90, ua: 78, fa: 72, th: 100, sh: 100, lw: 29, aw: 22},
  adultF: {r: 40, neck: 15, torso: 156, sw: 94, hw: 88, ua: 72, fa: 66, th: 98, sh: 98, lw: 25, aw: 17},
};

export type Look = {
  skin: string;
  hair: string;
  hairStyle: 'messy' | 'bangsPony' | 'spiky' | 'short' | 'long' | 'quiff' | 'bob';
  top: string;
  top2: string;
  topStyle: 'stripes' | 'jacket' | 'hoodie' | 'shirt' | 'coat' | 'tee' | 'dress' | 'suit' | 'apron' | 'puffer' | 'sweater';
  sleeves: 'short' | 'long' | 'rolled' | 'none';
  pants: string;
  legs: 'shorts' | 'jeans' | 'skirt' | 'gown';
  shoes: string;
  iris: string;
  blush?: boolean;
  backpack?: boolean;
  stubble?: boolean;
  lashes?: boolean;
  glasses?: boolean;
  hat?: string; // цвет шапки-бини
  tie?: string;
  print?: 'lemon' | 'num' | 'star';
  freckles?: boolean;
  scrunchie?: string;
  earring?: boolean;
};

export type Pose = {
  armL: number; armR: number; elbowL: number; elbowR: number;
  legL: number; legR: number; kneeL: number; kneeR: number;
  tilt: number; headTilt: number; bob: number;
};
export const POSE0: Pose = {armL: -7, armR: 7, elbowL: 4, elbowR: -4, legL: -2, legR: 2, kneeL: 0, kneeR: 0, tilt: 0, headTilt: 0, bob: 0};

export type Face = {
  lookX: number; lookY: number; blink: number; mouth: number; smile: number;
  browUp: number; browKnit: number; turn: number;
  happyEyes?: number; eyeWide?: number; tears?: number; blushK?: number; heartEyes?: number; sad?: number; o?: number;
};
export const FACE0: Face = {lookX: 0, lookY: 0, blink: 0, mouth: 0, smile: 0.2, browUp: 0, browKnit: 0, turn: 0};

export type Hold = 'phone' | 'mug' | 'bottle' | 'letter' | 'mic' | 'glass' | 'trophy' | 'envelope' | 'snowball' | 'hatPink' | 'bag' | 'lemon' | null;

type Props = {
  id: string;
  kind: Kind;
  look: Look;
  x: number;
  y: number;
  s?: number;
  flip?: boolean;
  pose?: Partial<Pose>;
  face?: Partial<Face>;
  sit?: boolean;
  back?: boolean;
  sil?: string;
  rim?: string;
  hold?: Hold;
  holdSide?: 'L' | 'R';
  hold2?: Hold;
  pony?: number;
  opacity?: number;
  sticky?: boolean; // липкие пятна на руках (Илья)
};

const D2R = Math.PI / 180;
const dir = (a: number) => ({x: Math.sin(a * D2R), y: Math.cos(a * D2R)});

export const shade = (hex: string, k: number) => {
  const n = parseInt(hex.slice(1), 16);
  let r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255;
  if (k < 0) { r *= 1 + k; g *= 1 + k; b *= 1 + k; } else { r += (255 - r) * k; g += (255 - g) * k; b += (255 - b) * k; }
  const h = (v: number) => Math.round(Math.max(0, Math.min(255, v))).toString(16).padStart(2, '0');
  return `#${h(r)}${h(g)}${h(b)}`;
};

const scalePath = (d: string, r: number, cx: number, cy: number) =>
  d.replace(/(-?\d*\.?\d+),(-?\d*\.?\d+)/g, (_, a, b) => `${(cx + parseFloat(a) * r).toFixed(1)},${(cy + parseFloat(b) * r).toFixed(1)}`);

const HAIR_FRONT: Record<Look['hairStyle'], string> = {
  messy:
    'M -1.0,-0.05 C -1.06,-0.92 -0.42,-1.2 0.08,-1.12 C 0.72,-1.06 1.07,-0.7 1.0,-0.05 L 0.86,-0.32 L 0.72,-0.14 L 0.56,-0.44 L 0.36,-0.24 L 0.2,-0.5 L 0.02,-0.28 L -0.16,-0.52 L -0.33,-0.26 L -0.5,-0.48 L -0.66,-0.2 L -0.82,-0.38 Z M 0.02,-1.1 L 0.22,-1.42 L 0.34,-1.06 Z M -0.38,-1.04 L -0.52,-1.3 L -0.16,-1.1 Z',
  bangsPony:
    'M -0.96,-0.1 C -1.02,-0.86 -0.5,-1.14 0,-1.12 C 0.5,-1.14 1.02,-0.86 0.96,-0.1 L 0.82,-0.2 L 0.66,-0.27 L 0.48,-0.22 L 0.3,-0.29 L 0.12,-0.23 L -0.06,-0.3 L -0.24,-0.23 L -0.42,-0.29 L -0.6,-0.22 L -0.78,-0.27 Z',
  spiky:
    'M -0.98,-0.05 C -1.04,-0.72 -0.62,-1.04 -0.22,-1.08 L -0.4,-1.4 L 0.0,-1.14 L 0.14,-1.48 L 0.32,-1.12 L 0.62,-1.36 L 0.62,-1.0 C 0.96,-0.86 1.04,-0.5 0.98,-0.05 L 0.8,-0.36 L 0.56,-0.3 L 0.44,-0.52 L 0.12,-0.38 L -0.2,-0.52 L -0.44,-0.34 L -0.7,-0.46 Z',
  short:
    'M -0.98,-0.12 C -1.02,-0.88 -0.46,-1.14 0.04,-1.12 C 0.6,-1.12 1.03,-0.82 0.98,-0.12 L 0.9,-0.42 C 0.62,-0.6 0.22,-0.66 -0.3,-0.58 C -0.6,-0.54 -0.84,-0.46 -0.9,-0.42 Z',
  long:
    'M -0.98,0.1 C -1.06,-0.86 -0.5,-1.16 0.02,-1.13 C 0.6,-1.12 1.06,-0.8 0.98,0.1 L 0.86,-0.36 C 0.5,-0.58 0.1,-0.5 -0.2,-0.66 C -0.5,-0.46 -0.8,-0.4 -0.88,-0.3 Z',
  quiff:
    'M -0.98,-0.1 C -1.04,-0.8 -0.7,-1.08 -0.3,-1.16 C -0.1,-1.42 0.5,-1.5 0.86,-1.2 C 1.08,-0.96 1.06,-0.5 0.98,-0.1 L 0.9,-0.46 C 0.7,-0.62 0.42,-0.7 0.1,-0.66 C -0.3,-0.62 -0.7,-0.52 -0.9,-0.42 Z',
  bob:
    'M -1.02,0.55 C -1.12,-0.8 -0.5,-1.16 0.02,-1.13 C 0.6,-1.13 1.12,-0.8 1.02,0.55 L 0.84,0.5 L 0.86,-0.3 C 0.5,-0.5 0.2,-0.4 -0.1,-0.56 C -0.4,-0.4 -0.7,-0.36 -0.86,-0.3 L -0.84,0.5 Z',
};

const Item: React.FC<{k: Hold; x: number; y: number; sil?: string}> = ({k, x, y, sil}) => {
  const S = (c: string) => (sil ? sil : c);
  switch (k) {
    case 'phone':
      return (
        <g>
          <rect x={x - 13} y={y - 30} width={26} height={44} rx={5} fill={S('#15161C')} />
          <rect x={x - 10} y={y - 27} width={20} height={36} rx={3} fill={S('#9FD8FF')} />
        </g>
      );
    case 'mug':
      return (
        <g>
          <rect x={x - 20} y={y - 34} width={40} height={44} rx={7} fill={S('#E9E2F0')} />
          <rect x={x - 20} y={y - 20} width={40} height={10} fill={S('#E05A7A')} />
          <path d={`M ${x + 20} ${y - 24} q 16 4 0 22`} stroke={S('#E9E2F0')} strokeWidth={6} fill="none" />
        </g>
      );
    case 'bottle':
      return (
        <g transform={`translate(${x} ${y - 10})`}>
          <path d="M -13 30 L -13 -18 Q -13 -30 -6 -36 L -6 -52 L 6 -52 L 6 -36 Q 13 -30 13 -18 L 13 30 Q 13 36 7 36 L -7 36 Q -13 36 -13 30 Z" fill={S('#FFE98A')} opacity={sil ? 1 : 0.92} />
          {!sil ? (
            <>
              <rect x={-13} y={-6} width={26} height={22} fill="#FFFDF3" />
              <circle cx={0} cy={5} r={6} fill="#FFC21A" />
              <path d="M -6 -56 L 6 -56 L 6 -50 L -6 -50 Z" fill="#3BA55C" />
              <path d="M -8 -16 L -8 24" stroke="#FFFFFF" strokeWidth={3} opacity={0.6} strokeLinecap="round" />
            </>
          ) : null}
        </g>
      );
    case 'glass':
      return (
        <g transform={`translate(${x} ${y - 8})`}>
          <path d="M -15 -26 L 15 -26 L 12 24 L -12 24 Z" fill={S('#E8F6FF')} opacity={sil ? 1 : 0.55} />
          {!sil ? <path d="M -13 -12 L 13 -12 L 11 22 L -11 22 Z" fill="#FFE36E" opacity={0.85} /> : null}
          {!sil ? <circle cx={6} cy={-18} r={5} fill="#7BD389" /> : null}
        </g>
      );
    case 'letter':
      return (
        <g transform={`translate(${x} ${y - 30}) rotate(-6)`}>
          <rect x={-32} y={-44} width={64} height={86} rx={3} fill={S('#FBF6EA')} />
          {!sil ? [0, 1, 2, 3, 4, 5, 6].map((i) => <line key={i} x1={-24} x2={i % 3 === 2 ? 8 : 22} y1={-32 + i * 11} y2={-32 + i * 11} stroke="#5B6C9A" strokeWidth={2} />) : null}
        </g>
      );
    case 'envelope':
      return (
        <g transform={`translate(${x} ${y - 16}) rotate(-8)`}>
          <rect x={-40} y={-26} width={80} height={52} rx={3} fill={S('#F3E7CC')} />
          {!sil ? <path d="M -40 -26 L 0 4 L 40 -26" stroke="#C9B48A" strokeWidth={2.5} fill="none" /> : null}
          {!sil ? <circle cx={26} cy={12} r={7} fill="#FFC21A" /> : null}
        </g>
      );
    case 'mic':
      return (
        <g transform={`translate(${x} ${y}) rotate(-20)`}>
          <rect x={-5} y={-20} width={10} height={44} rx={4} fill={S('#22242C')} />
          <circle cx={0} cy={-28} r={12} fill={S('#5A5F70')} />
          {!sil ? <circle cx={-4} cy={-32} r={4} fill="#9BA3B8" /> : null}
        </g>
      );
    case 'trophy':
      return (
        <g transform={`translate(${x} ${y - 30})`}>
          <path d="M -24 -30 L 24 -30 Q 22 6 0 12 Q -22 6 -24 -30 Z" fill={S('#FFC93C')} />
          <path d="M -24 -24 Q -40 -22 -34 -6 Q -30 2 -18 0" stroke={S('#FFC93C')} strokeWidth={6} fill="none" />
          <path d="M 24 -24 Q 40 -22 34 -6 Q 30 2 18 0" stroke={S('#FFC93C')} strokeWidth={6} fill="none" />
          <rect x={-6} y={10} width={12} height={16} fill={S('#E0A82A')} />
          <rect x={-20} y={24} width={40} height={10} rx={3} fill={S('#8A5A2B')} />
          {!sil ? <path d="M -12 -24 Q -12 -6 -4 2" stroke="#FFF2B8" strokeWidth={4} fill="none" strokeLinecap="round" /> : null}
        </g>
      );
    case 'snowball':
      return <circle cx={x} cy={y - 6} r={14} fill={S('#F6FBFF')} stroke={S('#CFE2F2')} strokeWidth={3} />;
    case 'hatPink':
      return (
        <g transform={`translate(${x} ${y - 10})`}>
          <path d="M -26 10 Q -28 -26 0 -28 Q 28 -26 26 10 Z" fill={S('#FF7FAE')} />
          <rect x={-28} y={4} width={56} height={12} rx={5} fill={S('#E0578C')} />
          <circle cx={0} cy={-32} r={10} fill={S('#FFE1EE')} />
        </g>
      );
    case 'bag':
      return (
        <g transform={`translate(${x} ${y + 30})`}>
          <path d="M -26 -26 L 26 -26 L 30 30 L -30 30 Z" fill={S('#F2EFE6')} />
          <path d="M -12 -26 Q -12 -46 0 -46 Q 12 -46 12 -26" stroke={S('#D8D2C2')} strokeWidth={4} fill="none" />
          {!sil ? <circle cx={-8} cy={-30} r={9} fill="#7BC74D" /> : null}
          {!sil ? <circle cx={8} cy={-32} r={8} fill="#FFD43B" /> : null}
        </g>
      );
    case 'lemon':
      return <ellipse cx={x} cy={y - 8} rx={18} ry={13} fill={S('#FFE14D')} stroke={S('#E8C21C')} strokeWidth={2} />;
    default:
      return null;
  }
};

export const Person: React.FC<Props> = ({
  id, kind, look, x, y, s = 1, flip, pose: pp = {}, face: ff = {}, sit, back, sil, rim, hold = null, holdSide = 'R', hold2 = null, pony = 0, opacity = 1, sticky,
}) => {
  const B = BODY[kind];
  const p = {...POSE0, ...pp};
  const fc = {...FACE0, ...ff};
  const S = (c: string) => (sil ? sil : c);

  const gown = look.legs === 'gown';
  const skirt = look.legs === 'skirt';
  // Ноги
  const hipY = (sit ? 0 : -(B.th + B.sh)) + p.bob;
  const hipX = B.hw * 0.26;
  const legs = (['L', 'R'] as const).map((side) => {
    const sx = side === 'L' ? -hipX : hipX;
    const a = side === 'L' ? p.legL : p.legR;
    const k = side === 'L' ? p.kneeL : p.kneeR;
    const k1 = sit ? {x: sx * 1.55, y: hipY + B.lw * (skirt ? 0.55 : 0.2)} : {x: sx + dir(a).x * B.th, y: hipY + dir(a).y * B.th};
    const sa = sit ? a : a - k;
    const foot = {x: k1.x + dir(sa).x * B.sh, y: k1.y + dir(sa).y * B.sh};
    return {side, sx, k1, foot};
  });

  // Корпус
  const sy = hipY - B.torso;
  const longHem = look.topStyle === 'coat' || look.topStyle === 'apron';
  const hemY = hipY + (longHem ? 70 : look.topStyle === 'hoodie' || look.topStyle === 'puffer' ? 16 : look.topStyle === 'suit' ? 22 : 8);
  const rr = B.sw * 0.2;
  const puff = look.topStyle === 'puffer' ? 1.14 : 1;
  const sw = B.sw * puff;
  const torsoPath = `M ${-B.hw / 2 - 2} ${hemY} L ${-sw / 2} ${sy + rr} Q ${-sw / 2} ${sy} ${-sw / 2 + rr} ${sy} L ${sw / 2 - rr} ${sy} Q ${sw / 2} ${sy} ${sw / 2} ${sy + rr} L ${B.hw / 2 + 2} ${hemY} Q 0 ${hemY + 6} ${-B.hw / 2 - 2} ${hemY} Z`;
  const ny = sy - B.neck;
  const hr = B.r;
  const hy = ny - hr * 0.86;

  // Руки
  const arms = (['L', 'R'] as const).map((side) => {
    const sgn = side === 'L' ? -1 : 1;
    const sh = {x: sgn * (sw / 2 - B.aw * 0.45), y: sy + B.aw * 0.6};
    const a = side === 'L' ? p.armL : p.armR;
    const e = side === 'L' ? p.elbowL : p.elbowR;
    const el = {x: sh.x + dir(a).x * B.ua, y: sh.y + dir(a).y * B.ua};
    const wr = {x: el.x + dir(a + e).x * B.fa, y: el.y + dir(a + e).y * B.fa};
    return {side, sh, el, wr};
  });

  const gid = `g-${id}`;
  const ox = fc.turn * hr * 0.22;
  const kidEye = kind === 'kid';
  const eyeK = 1.12;
  const er = {rx: hr * (kidEye ? 0.2 : 0.175) * eyeK, ry: hr * (kidEye ? 0.23 : 0.2) * eyeK * (1 + (fc.eyeWide ?? 0) * 0.22)};
  const eyeY = hy + hr * 0.1;

  const hairBack = () => {
    if (look.hairStyle === 'bangsPony') {
      return (
        <g>
          <g transform={`rotate(${pony} ${hr * 0.55} ${hy - hr * 0.75})`}>
            <path
              d={`M ${hr * 0.45} ${hy - hr * 0.95} C ${hr * 1.5} ${hy - hr * 1.1} ${hr * 1.75} ${hy - hr * 0.2} ${hr * 1.45} ${hy + hr * 0.9} C ${hr * 1.38} ${hy + hr * 1.25} ${hr * 1.15} ${hy + hr * 1.45} ${hr * 1.05} ${hy + hr * 1.2} C ${hr * 1.25} ${hy + hr * 0.4} ${hr * 1.05} ${hy - hr * 0.35} ${hr * 0.5} ${hy - hr * 0.45} Z`}
              fill={S(look.hair)}
            />
            <circle cx={hr * 0.62} cy={hy - hr * 0.78} r={hr * 0.12} fill={S(look.scrunchie ?? '#E04E7A')} />
          </g>
          <path d={scalePath('M -1.06,0.62 C -1.18,-0.4 -0.7,-1.12 0,-1.1 C 0.7,-1.12 1.18,-0.4 1.06,0.62 L 0.78,0.6 L 0.8,0 L -0.8,0 L -0.78,0.6 Z', hr, 0, hy)} fill={S(look.hair)} />
        </g>
      );
    }
    if (look.hairStyle === 'long') {
      return <path d={scalePath('M -1.12,1.95 C -1.36,0.2 -1.05,-1.16 0,-1.13 C 1.05,-1.16 1.36,0.2 1.12,1.95 C 0.95,2.1 0.75,1.9 0.6,2.08 C 0.2,2.15 -0.2,2.15 -0.6,2.08 C -0.75,1.9 -0.95,2.1 -1.12,1.95 Z', hr, 0, hy)} fill={S(look.hair)} />;
    }
    if (look.hairStyle === 'bob') {
      return <path d={scalePath('M -1.1,0.75 C -1.3,-0.3 -1.0,-1.16 0,-1.13 C 1.0,-1.16 1.3,-0.3 1.1,0.75 C 0.6,0.9 -0.6,0.9 -1.1,0.75 Z', hr, 0, hy)} fill={S(look.hair)} />;
    }
    return <ellipse cx={0} cy={hy - hr * 0.12} rx={hr * 1.0} ry={hr * 0.92} fill={S(look.hair)} />;
  };

  const limb = (a: {x: number; y: number}, b: {x: number; y: number}, w: number, c: string) => (
    <line x1={a.x} y1={a.y} x2={b.x} y2={b.y} stroke={c} strokeWidth={w} strokeLinecap="round" />
  );

  const bareArms = look.sleeves === 'none';
  const upperCol = S(bareArms ? look.skin : look.top);
  const foreCol = S(look.sleeves === 'long' ? look.top : look.skin);
  const holdPos = (side: 'L' | 'R') => arms.find((a) => a.side === side)!.wr;

  const skirtLen = gown ? B.th + B.sh + 6 : sit ? B.lw * 1.45 : B.th * 0.62;
  const skirtW = gown ? B.hw * 1.7 : sit ? B.hw * 1.5 : B.hw * 1.22;

  const body = (
    <>
      <defs>
        <linearGradient id={`${gid}-t`} x1="0" x2="1" y1="0" y2="0">
          <stop offset="0" stopColor={S(shade(look.top, -0.22))} />
          <stop offset="0.45" stopColor={S(look.top)} />
          <stop offset="1" stopColor={S(shade(look.top, 0.1))} />
        </linearGradient>
        <clipPath id={`${gid}-c`}>
          <path d={torsoPath} />
        </clipPath>
      </defs>

      <g transform={`rotate(${p.tilt} 0 ${hipY})`}>
        {look.backpack && !back ? <rect x={-B.sw / 2 - 16} y={sy + 18} width={B.sw * 0.42} height={B.torso * 0.62} rx={16} fill={S('#2E3550')} /> : null}
        {hairBack()}
      </g>

      {/* ноги */}
      {!gown
        ? legs.map((l) => (
            <g key={l.side}>
              {limb({x: l.sx, y: hipY}, l.k1, B.lw, S(skirt ? look.skin : look.pants))}
              {limb(l.k1, l.foot, B.lw * (look.legs === 'shorts' || skirt ? 0.8 : 1), S(look.legs === 'shorts' || skirt ? look.skin : look.pants))}
              <ellipse cx={l.foot.x + (l.side === 'L' ? -3 : 3)} cy={l.foot.y + B.lw * 0.25} rx={B.lw * 0.8} ry={B.lw * 0.42} fill={S(look.shoes)} />
            </g>
          ))
        : null}
      {look.legs === 'jeans' || look.legs === 'shorts' ? (
        <path d={`M ${-B.hw / 2} ${hipY - 4} L ${B.hw / 2} ${hipY - 4} L ${hipX + B.lw * 0.5} ${hipY + (look.legs === 'shorts' ? 40 : 26)} L ${-hipX - B.lw * 0.5} ${hipY + (look.legs === 'shorts' ? 40 : 26)} Z`} fill={S(look.pants)} />
      ) : null}
      {skirt || gown ? (
        <path
          d={`M ${-B.hw / 2} ${hipY - 10} L ${B.hw / 2} ${hipY - 10} Q ${skirtW * 0.5} ${hipY + skirtLen * 0.5} ${skirtW / 2} ${hipY + skirtLen} Q 0 ${hipY + skirtLen + 12} ${-skirtW / 2} ${hipY + skirtLen} Q ${-skirtW * 0.5} ${hipY + skirtLen * 0.5} ${-B.hw / 2} ${hipY - 10} Z`}
          fill={S(look.pants)}
        />
      ) : null}
      {gown && !sil ? (
        <path d={`M ${-skirtW * 0.2} ${hipY + 20} Q ${-skirtW * 0.3} ${hipY + skirtLen * 0.6} ${-skirtW * 0.34} ${hipY + skirtLen}`} stroke={shade(look.pants, -0.08)} strokeWidth={5} fill="none" />
      ) : null}

      <g transform={`rotate(${p.tilt} 0 ${hipY})`}>
        {look.topStyle === 'hoodie' ? <path d={`M ${-B.sw * 0.36} ${sy + 6} C ${-B.sw * 0.4} ${sy - 30} ${B.sw * 0.4} ${sy - 30} ${B.sw * 0.36} ${sy + 6} Z`} fill={S(look.top2)} /> : null}
        {/* шея */}
        <rect x={-hr * 0.24} y={ny - 4} width={hr * 0.48} height={B.neck + 14} rx={6} fill={S(shade(look.skin, -0.12))} />
        {/* торс */}
        <path d={torsoPath} fill={sil ? sil : `url(#${gid}-t)`} />
        {!sil ? (
          <g clipPath={`url(#${gid}-c)`}>
            {look.topStyle === 'stripes' ? Array.from({length: 7}).map((_, i) => <rect key={i} x={-B.sw} y={sy + 14 + i * 20} width={B.sw * 2} height={8} fill={look.top2} opacity={0.9} />) : null}
            {look.topStyle === 'tee' ? (
              <>
                <path d={`M ${-hr * 0.42} ${sy - 1} Q 0 ${sy + 20} ${hr * 0.42} ${sy - 1}`} stroke={look.top2} strokeWidth={6} fill="none" />
                {look.print === 'lemon' ? (
                  <g transform={`translate(0 ${sy + B.torso * 0.42})`}>
                    <ellipse cx={0} cy={0} rx={B.sw * 0.17} ry={B.sw * 0.12} fill="#FFE14D" />
                    <path d={`M ${B.sw * 0.05} ${-B.sw * 0.1} q 10 -14 22 -6`} stroke="#4CAF50" strokeWidth={5} fill="none" />
                  </g>
                ) : null}
                {look.print === 'num' ? (
                  <text x={0} y={sy + B.torso * 0.58} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={B.torso * 0.34} fill={look.top2}>
                    7
                  </text>
                ) : null}
                {look.print === 'star' ? (
                  <path d={`M 0 ${sy + 40} l 9 18 l 20 3 l -15 14 l 4 20 l -18 -10 l -18 10 l 4 -20 l -15 -14 l 20 -3 Z`} fill={look.top2} />
                ) : null}
              </>
            ) : null}
            {look.topStyle === 'sweater' ? (
              <>
                <path d={`M ${-hr * 0.5} ${sy - 1} Q 0 ${sy + 22} ${hr * 0.5} ${sy - 1}`} stroke={look.top2} strokeWidth={9} fill="none" />
                <rect x={-B.sw} y={hemY - 16} width={B.sw * 2} height={16} fill={look.top2} opacity={0.7} />
              </>
            ) : null}
            {look.topStyle === 'dress' ? (
              <>
                <path d={`M ${-hr * 0.55} ${sy - 1} Q 0 ${sy + 28} ${hr * 0.55} ${sy - 1}`} fill={shade(look.skin, -0.06)} />
                <rect x={-B.sw} y={hipY - 18} width={B.sw * 2} height={10} fill={look.top2} />
              </>
            ) : null}
            {look.topStyle === 'jacket' ? (
              <>
                <path d={`M ${-B.sw * 0.14} ${sy} L ${B.sw * 0.14} ${sy} L ${B.sw * 0.1} ${hemY} L ${-B.sw * 0.1} ${hemY} Z`} fill={look.top2} />
                <line x1={B.sw * 0.12} y1={sy + 10} x2={B.sw * 0.1} y2={hemY} stroke={shade(look.top, -0.35)} strokeWidth={3} />
                <line x1={-B.sw * 0.12} y1={sy + 10} x2={-B.sw * 0.1} y2={hemY} stroke={shade(look.top, -0.35)} strokeWidth={3} />
              </>
            ) : null}
            {look.topStyle === 'hoodie' ? (
              <>
                <rect x={-B.sw * 0.3} y={hipY - B.torso * 0.36} width={B.sw * 0.6} height={B.torso * 0.28} rx={14} fill={look.top2} opacity={0.85} />
                <line x1={-10} y1={sy + 6} x2={-12} y2={sy + 52} stroke="#F4F1EC" strokeWidth={3.5} strokeLinecap="round" />
                <line x1={10} y1={sy + 6} x2={12} y2={sy + 52} stroke="#F4F1EC" strokeWidth={3.5} strokeLinecap="round" />
              </>
            ) : null}
            {look.topStyle === 'puffer' ? (
              <>
                {[0, 1, 2, 3].map((i) => <line key={i} x1={-B.sw} x2={B.sw} y1={sy + 30 + i * 34} y2={sy + 30 + i * 34} stroke={shade(look.top, -0.2)} strokeWidth={4} />)}
                <line x1={0} y1={sy} x2={0} y2={hemY} stroke={look.top2} strokeWidth={4} />
                <rect x={-hr * 0.7} y={sy - 6} width={hr * 1.4} height={22} rx={10} fill={look.top2} />
              </>
            ) : null}
            {look.topStyle === 'shirt' || look.topStyle === 'apron' ? (
              <>
                <path d={`M ${-hr * 0.4} ${sy} L 0 ${sy + 28} L ${hr * 0.4} ${sy} Z`} fill={shade(look.skin, -0.1)} />
                <path d={`M ${-hr * 0.5} ${sy - 2} L -4 ${sy + 30} L ${-hr * 0.15} ${sy + 34} Z`} fill={look.topStyle === 'apron' ? '#FFFFFF' : look.top2} />
                <path d={`M ${hr * 0.5} ${sy - 2} L 4 ${sy + 30} L ${hr * 0.15} ${sy + 34} Z`} fill={look.topStyle === 'apron' ? '#FFFFFF' : look.top2} />
              </>
            ) : null}
            {look.topStyle === 'apron' ? (
              <>
                <path d={`M ${-B.sw * 0.3} ${sy + 46} L ${B.sw * 0.3} ${sy + 46} L ${B.sw * 0.36} ${hemY} L ${-B.sw * 0.36} ${hemY} Z`} fill={look.top2} />
                <line x1={-B.sw * 0.3} y1={sy + 46} x2={-hr * 0.42} y2={sy - 2} stroke={look.top2} strokeWidth={5} />
                <line x1={B.sw * 0.3} y1={sy + 46} x2={hr * 0.42} y2={sy - 2} stroke={look.top2} strokeWidth={5} />
                <circle cx={-B.sw * 0.18} cy={sy + 80} r={9} fill="#FFC21A" />
                <rect x={B.sw * 0.04} y={sy + 70} width={B.sw * 0.2} height={B.sw * 0.16} rx={4} fill={shade(look.top2, -0.2)} />
              </>
            ) : null}
            {look.topStyle === 'suit' ? (
              <>
                <path d={`M ${-hr * 0.34} ${sy} L 0 ${sy + 56} L ${hr * 0.34} ${sy} Z`} fill="#F4F6FA" />
                <path d={`M -4 ${sy + 6} L 4 ${sy + 6} L 7 ${sy + 64} L 0 ${sy + 74} L -7 ${sy + 64} Z`} fill={look.tie ?? '#B5203A'} />
                <path d={`M ${-hr * 0.55} ${sy - 2} L -6 ${sy + 64} L ${-hr * 0.5} ${sy + 70} L ${-hr * 0.7} ${sy + 20} Z`} fill={shade(look.top, -0.18)} />
                <path d={`M ${hr * 0.55} ${sy - 2} L 6 ${sy + 64} L ${hr * 0.5} ${sy + 70} L ${hr * 0.7} ${sy + 20} Z`} fill={shade(look.top, -0.18)} />
                <circle cx={0} cy={sy + 96} r={4} fill={shade(look.top, -0.4)} />
              </>
            ) : null}
            {look.topStyle === 'coat' ? (
              <>
                <line x1={-4} y1={sy + 20} x2={-4} y2={hemY} stroke={look.top2} strokeWidth={4} />
                <path d={`M ${-hr * 0.55} ${sy - 4} L 0 ${sy + 46} L ${hr * 0.55} ${sy - 4} Z`} fill={look.top2} />
              </>
            ) : null}
            <rect x={B.sw * 0.18} y={sy} width={B.sw} height={B.torso + 80} fill="#FFFFFF" opacity={0.06} />
          </g>
        ) : null}

        {/* колени и бёдра к зрителю поверх корпуса: так поза читается как сидячая */}
        {sit && !gown ? (
          <g>
            <rect x={legs[0].k1.x - B.lw * 0.75} y={hipY - B.lw * 0.55} width={legs[1].k1.x - legs[0].k1.x + B.lw * 1.5} height={B.lw * (skirt ? 0.75 : 0.9)} rx={B.lw * 0.45}
              fill={S(look.pants)} />
            {legs.map((l) => (
              <g key={'kn' + l.side}>
                {!sil ? <ellipse cx={l.k1.x} cy={l.k1.y + B.lw * 0.75} rx={B.lw * 0.55} ry={B.lw * 0.22} fill="#000" opacity={0.18} /> : null}
                <ellipse cx={l.k1.x} cy={l.k1.y} rx={B.lw * 0.74} ry={B.lw * 0.6} fill={S(skirt ? look.skin : look.pants)} />
                {!sil ? <ellipse cx={l.k1.x - B.lw * 0.18} cy={l.k1.y - B.lw * 0.2} rx={B.lw * 0.34} ry={B.lw * 0.2} fill="#FFFFFF" opacity={0.2} /> : null}
              </g>
            ))}
            {skirt && !sil ? <path d={`M ${legs[0].k1.x - B.lw * 0.7} ${hipY + B.lw * 0.2} Q 0 ${hipY + B.lw * 0.45} ${legs[1].k1.x + B.lw * 0.7} ${hipY + B.lw * 0.2}`} stroke="#000" strokeOpacity={0.15} strokeWidth={3} fill="none" /> : null}
            {!skirt && !sil ? <line x1={0} y1={hipY - B.lw * 0.4} x2={0} y2={hipY + B.lw * 0.3} stroke="#000" strokeOpacity={0.18} strokeWidth={3} /> : null}
          </g>
        ) : null}

        {/* руки */}
        {arms.map((a) => (
          <g key={a.side}>
            {limb(a.sh, a.el, B.aw * (look.sleeves === 'short' ? 1.2 : 1) * puff, upperCol)}
            {limb(a.el, a.wr, B.aw * 0.92 * puff, foreCol)}
            {look.sleeves === 'rolled' ? (
              <line x1={a.el.x} y1={a.el.y} x2={a.el.x + (a.wr.x - a.el.x) * 0.18} y2={a.el.y + (a.wr.y - a.el.y) * 0.18} stroke={S(look.top2)} strokeWidth={B.aw * 1.05} strokeLinecap="round" />
            ) : null}
            {look.sleeves === 'short' ? (
              <line x1={a.sh.x} y1={a.sh.y} x2={a.sh.x + (a.el.x - a.sh.x) * 0.5} y2={a.sh.y + (a.el.y - a.sh.y) * 0.5} stroke={S(look.top)} strokeWidth={B.aw * 1.35} strokeLinecap="round" />
            ) : null}
            <circle cx={a.wr.x} cy={a.wr.y} r={B.aw * 0.64} fill={S(look.skin)} />
            {sticky && !sil ? <circle cx={a.wr.x + 3} cy={a.wr.y + 3} r={B.aw * 0.26} fill="#FFD43B" opacity={0.85} /> : null}
          </g>
        ))}

        {hold ? <Item k={hold} x={holdPos(holdSide).x} y={holdPos(holdSide).y} sil={sil} /> : null}
        {hold2 ? <Item k={hold2} x={holdPos(holdSide === 'R' ? 'L' : 'R').x} y={holdPos(holdSide === 'R' ? 'L' : 'R').y} sil={sil} /> : null}

        {/* голова */}
        <g transform={`rotate(${p.headTilt} 0 ${ny})`}>
          {look.hairStyle !== 'bangsPony' && look.hairStyle !== 'long' && look.hairStyle !== 'bob' ? (
            <>
              <ellipse cx={-hr * 0.93} cy={hy + hr * 0.12} rx={hr * 0.16} ry={hr * 0.22} fill={S(shade(look.skin, -0.08))} />
              <ellipse cx={hr * 0.93} cy={hy + hr * 0.12} rx={hr * 0.16} ry={hr * 0.22} fill={S(shade(look.skin, -0.08))} />
            </>
          ) : null}
          {rim ? <ellipse cx={hr * 0.07} cy={hy - 2} rx={hr * 0.96} ry={hr * 1.01} fill={rim} /> : null}
          <ellipse cx={0} cy={hy} rx={hr * 0.93} ry={hr} fill={S(look.skin)} />
          {!sil && !back ? (
            <g>
              <path d={`M ${-hr * 0.93} ${hy} A ${hr * 0.93} ${hr} 0 0 0 ${hr * 0.2} ${hy + hr * 0.98} A ${hr * 0.9} ${hr} 0 0 1 ${-hr * 0.93} ${hy} Z`} fill={shade(look.skin, -0.3)} opacity={0.16} />
              {/* румянец */}
              {(() => {
                const bk = Math.max(look.blush ? 0.3 : 0, (fc.blushK ?? 0) * 0.75);
                if (bk <= 0) return null;
                return (
                  <>
                    <ellipse cx={-hr * 0.55 + ox * 0.8} cy={hy + hr * 0.4} rx={hr * (0.18 + (fc.blushK ?? 0) * 0.06)} ry={hr * 0.1} fill="#FF6F86" opacity={bk} />
                    <ellipse cx={hr * 0.55 + ox * 0.8} cy={hy + hr * 0.4} rx={hr * (0.18 + (fc.blushK ?? 0) * 0.06)} ry={hr * 0.1} fill="#FF6F86" opacity={bk} />
                    {(fc.blushK ?? 0) > 0.5
                      ? [-1, 1].map((sg) => [0, 1, 2].map((j) => <line key={`${sg}${j}`} x1={sg * hr * (0.45 + j * 0.09) + ox} y1={hy + hr * 0.34} x2={sg * hr * (0.42 + j * 0.09) + ox} y2={hy + hr * 0.46} stroke="#E0506A" strokeWidth={hr * 0.03} opacity={0.6} />))
                      : null}
                  </>
                );
              })()}
              {look.freckles ? [-1, 1].map((sg) => [0, 1, 2].map((j) => <circle key={`f${sg}${j}`} cx={sg * hr * (0.42 + j * 0.1) + ox} cy={hy + hr * (0.3 + (j % 2) * 0.06)} r={hr * 0.025} fill="#B8744A" opacity={0.6} />)) : null}
              {look.stubble ? <path d={`M ${-hr * 0.8} ${hy + hr * 0.3} Q 0 ${hy + hr * 1.25} ${hr * 0.8} ${hy + hr * 0.3} Q 0 ${hy + hr * 0.75} ${-hr * 0.8} ${hy + hr * 0.3} Z`} fill="#3A2A22" opacity={0.18} /> : null}
              {/* глаза */}
              {[-1, 1].map((sg) => {
                const ex = sg * hr * 0.36 + ox;
                const ry = er.ry * (1 - fc.blink);
                const happy = fc.happyEyes ?? 0;
                const heart = fc.heartEyes ?? 0;
                if (heart > 0.5) {
                  const k = hr * 0.22 * (0.9 + 0.1 * heart);
                  return (
                    <path key={sg} d={`M ${ex} ${eyeY + k * 0.9} C ${ex - k * 1.6} ${eyeY - k * 0.2} ${ex - k * 0.7} ${eyeY - k * 1.4} ${ex} ${eyeY - k * 0.45} C ${ex + k * 0.7} ${eyeY - k * 1.4} ${ex + k * 1.6} ${eyeY - k * 0.2} ${ex} ${eyeY + k * 0.9} Z`} fill="#FF3D6E" stroke="#C81E4A" strokeWidth={2} />
                  );
                }
                if (happy > 0.5) {
                  return <path key={sg} d={`M ${ex - er.rx} ${eyeY + 2} Q ${ex} ${eyeY - er.ry * 1.1} ${ex + er.rx} ${eyeY + 2}`} stroke="#2A1A16" strokeWidth={hr * 0.06} fill="none" strokeLinecap="round" />;
                }
                if (ry < er.ry * 0.25) {
                  return <path key={sg} d={`M ${ex - er.rx} ${eyeY} Q ${ex} ${eyeY + er.ry * 0.5} ${ex + er.rx} ${eyeY}`} stroke="#2A1A16" strokeWidth={hr * 0.05} fill="none" strokeLinecap="round" />;
                }
                const ix = ex + fc.lookX * er.rx * 0.38;
                const iy = eyeY + fc.lookY * ry * 0.3;
                const ir = Math.min(er.rx * 0.74, ry * 0.9);
                const sad = fc.sad ?? 0;
                return (
                  <g key={sg}>
                    <ellipse cx={ex} cy={eyeY} rx={er.rx} ry={ry} fill="#FFFDF8" />
                    <circle cx={ix} cy={iy} r={ir} fill={look.iris} />
                    <circle cx={ix} cy={iy} r={ir * 0.52} fill="#14100E" />
                    <circle cx={ix - ir * 0.35} cy={iy - ir * 0.38} r={ir * 0.3} fill="#FFFFFF" />
                    <circle cx={ix + ir * 0.35} cy={iy + ir * 0.35} r={ir * 0.13} fill="#FFFFFF" opacity={0.85} />
                    {(fc.tears ?? 0) > 0.05 ? <ellipse cx={ex} cy={eyeY + ry * 0.55} rx={er.rx * 0.9} ry={ry * 0.32} fill="#BFE6FF" opacity={0.7 * (fc.tears ?? 0)} /> : null}
                    {/* верхнее веко */}
                    <path d={`M ${ex - er.rx * 1.08} ${eyeY - ry * 0.15 - sg * sad * ry * 0.3} Q ${ex} ${eyeY - ry * 1.38} ${ex + er.rx * 1.08} ${eyeY - ry * 0.15 + sg * sad * ry * 0.3}`} stroke="#2A1A16" strokeWidth={hr * 0.06} fill="none" strokeLinecap="round" />
                    {look.lashes ? <line x1={ex + sg * er.rx * 0.95} y1={eyeY - ry * 0.45} x2={ex + sg * er.rx * 1.38} y2={eyeY - ry * 0.85} stroke="#2A1A16" strokeWidth={hr * 0.05} strokeLinecap="round" /> : null}
                  </g>
                );
              })}
              {/* слёзы */}
              {(fc.tears ?? 0) > 0.15
                ? [-1, 1].map((sg) => {
                    const ex = sg * hr * 0.36 + ox;
                    const k = fc.tears ?? 0;
                    return (
                      <g key={'t' + sg} opacity={Math.min(1, k * 1.3)}>
                        <path d={`M ${ex + sg * er.rx * 0.4} ${eyeY + er.ry * 0.7} q ${sg * 3} ${hr * 0.4 * k} ${sg * 1} ${hr * 0.75 * k}`} stroke="#8FD3FF" strokeWidth={hr * 0.07} fill="none" strokeLinecap="round" />
                        <circle cx={ex + sg * er.rx * 0.45} cy={eyeY + er.ry * 0.7 + hr * 0.78 * k} r={hr * 0.06} fill="#8FD3FF" />
                      </g>
                    );
                  })
                : null}
              {/* очки */}
              {look.glasses ? (
                <g>
                  {[-1, 1].map((sg) => (
                    <g key={'g' + sg}>
                      <circle cx={sg * hr * 0.37 + ox} cy={eyeY} r={hr * 0.3} fill="#DFF3FF" fillOpacity={0.18} stroke="#2B2F3A" strokeWidth={hr * 0.055} />
                      <path d={`M ${sg * hr * 0.37 + ox - hr * 0.16} ${eyeY - hr * 0.12} l ${hr * 0.12} ${-hr * 0.08}`} stroke="#FFFFFF" strokeWidth={hr * 0.04} opacity={0.7} strokeLinecap="round" />
                    </g>
                  ))}
                  <path d={`M ${-hr * 0.08 + ox} ${eyeY - hr * 0.02} Q ${ox} ${eyeY - hr * 0.08} ${hr * 0.08 + ox} ${eyeY - hr * 0.02}`} stroke="#2B2F3A" strokeWidth={hr * 0.05} fill="none" />
                  <line x1={-hr * 0.67 + ox} y1={eyeY - hr * 0.04} x2={-hr * 0.92} y2={eyeY - hr * 0.08} stroke="#2B2F3A" strokeWidth={hr * 0.05} />
                  <line x1={hr * 0.67 + ox} y1={eyeY - hr * 0.04} x2={hr * 0.92} y2={eyeY - hr * 0.08} stroke="#2B2F3A" strokeWidth={hr * 0.05} />
                </g>
              ) : null}
              {/* брови */}
              {[-1, 1].map((sg) => {
                const by = eyeY - hr * 0.33 - fc.browUp * hr * 0.09 - (look.glasses ? hr * 0.03 : 0);
                const sad = fc.sad ?? 0;
                const inner = {x: sg * hr * 0.17 + ox, y: by - fc.browKnit * hr * 0.08 - sad * hr * 0.1};
                const outer = {x: sg * hr * 0.52 + ox, y: by + fc.browKnit * hr * 0.03 + hr * 0.02 + sad * hr * 0.06};
                return <path key={sg} d={`M ${inner.x} ${inner.y} Q ${(inner.x + outer.x) / 2} ${Math.min(inner.y, outer.y) - hr * 0.05} ${outer.x} ${outer.y}`} stroke={shade(look.hair, -0.25)} strokeWidth={hr * 0.08} fill="none" strokeLinecap="round" />;
              })}
              {/* нос */}
              <path d={`M ${ox * 1.3 - hr * 0.02} ${hy + hr * 0.28} Q ${ox * 1.3 + hr * 0.08} ${hy + hr * 0.4} ${ox * 1.3 - hr * 0.05} ${hy + hr * 0.42}`} stroke={shade(look.skin, -0.32)} strokeWidth={hr * 0.045} fill="none" strokeLinecap="round" />
              {/* рот */}
              {(() => {
                const mx = ox * 1.15;
                const my = hy + hr * 0.62;
                const mw = hr * 0.36;
                const sm = fc.smile * hr * 0.12;
                if ((fc.o ?? 0) > 0.3 && fc.mouth < 0.06) {
                  return <ellipse cx={mx} cy={my + hr * 0.03} rx={hr * 0.09 * (fc.o ?? 0)} ry={hr * 0.12 * (fc.o ?? 0)} fill="#5A1E2A" />;
                }
                if (fc.mouth < 0.06) {
                  return <path d={`M ${mx - mw / 2} ${my - sm * 0.3} Q ${mx} ${my + sm} ${mx + mw / 2} ${my - sm * 0.3}`} stroke="#6A2E2E" strokeWidth={hr * 0.055} fill="none" strokeLinecap="round" />;
                }
                const h = fc.mouth * hr * 0.3;
                const w2 = (mw * (0.78 + fc.mouth * 0.2)) / 2;
                return (
                  <g>
                    <path d={`M ${mx - w2} ${my - sm * 0.3} Q ${mx} ${my - h * 0.35} ${mx + w2} ${my - sm * 0.3} Q ${mx} ${my + h + sm * 0.5} ${mx - w2} ${my - sm * 0.3} Z`} fill="#5A1E2A" />
                    <ellipse cx={mx} cy={my + h * 0.62} rx={w2 * 0.5} ry={h * 0.28} fill="#E46A7A" opacity={0.9} />
                  </g>
                );
              })()}
              {look.earring ? <circle cx={-hr * 0.9} cy={hy + hr * 0.42} r={hr * 0.06} fill="#FFD66B" /> : null}
            </g>
          ) : null}
          {/* передние волосы */}
          {back ? (
            <ellipse cx={0} cy={hy - hr * 0.05} rx={hr * 0.98} ry={hr * 1.04} fill={S(look.hair)} />
          ) : (
            <path d={scalePath(HAIR_FRONT[look.hairStyle], hr, ox * 0.35, hy)} fill={S(look.hair)} />
          )}
          {look.hairStyle === 'bangsPony' && !back ? (
            <>
              <path d={scalePath('M -0.98,-0.2 C -1.04,0.2 -0.98,0.5 -0.84,0.72 L -0.78,0.1 Z', hr, ox * 0.3, hy)} fill={S(look.hair)} />
              <path d={scalePath('M 0.98,-0.2 C 1.04,0.2 0.98,0.5 0.84,0.72 L 0.78,0.1 Z', hr, ox * 0.3, hy)} fill={S(look.hair)} />
            </>
          ) : null}
          {(look.hairStyle === 'long' || look.hairStyle === 'bob') && !back ? (
            <>
              <path d={scalePath('M -0.98,-0.3 C -1.1,0.3 -1.04,0.9 -0.9,1.3 L -0.8,0.0 Z', hr, ox * 0.3, hy)} fill={S(look.hair)} />
              <path d={scalePath('M 0.98,-0.3 C 1.1,0.3 1.04,0.9 0.9,1.3 L 0.8,0.0 Z', hr, ox * 0.3, hy)} fill={S(look.hair)} />
            </>
          ) : null}
          {look.hat ? (
            <g>
              <path d={scalePath('M -1.04,-0.3 C -1.1,-1.2 1.1,-1.2 1.04,-0.3 Z', hr, ox * 0.3, hy)} fill={S(look.hat)} />
              <rect x={-hr * 1.06 + ox * 0.3} y={hy - hr * 0.42} width={hr * 2.12} height={hr * 0.26} rx={hr * 0.1} fill={S(shade(look.hat, -0.2))} />
              <circle cx={ox * 0.3} cy={hy - hr * 1.14} r={hr * 0.2} fill={S('#FFFFFF')} />
            </g>
          ) : null}
          {!sil && !back ? <path d={scalePath('M -0.5,-0.86 Q 0,-1.02 0.45,-0.9', hr, ox * 0.35, hy)} stroke="#FFFFFF" strokeOpacity={0.16} strokeWidth={hr * 0.1} fill="none" strokeLinecap="round" /> : null}
        </g>
      </g>
    </>
  );

  return (
    <g transform={`translate(${x} ${y}) scale(${flip ? -s : s} ${s})`} opacity={opacity}>
      {body}
    </g>
  );
};

/** Цикл шага/бега: фаза в радианах */
export const walkPose = (ph: number, amp = 22, run = false): Partial<Pose> => {
  const s = Math.sin(ph);
  const a = run ? amp * 1.6 : amp;
  return {
    legL: s * a,
    legR: -s * a,
    kneeL: Math.max(0, Math.cos(ph)) * (run ? 70 : 30),
    kneeR: Math.max(0, -Math.cos(ph)) * (run ? 70 : 30),
    armL: -s * a * (run ? 1.4 : 0.9) - 6,
    armR: s * a * (run ? 1.4 : 0.9) + 6,
    elbowL: run ? -70 : -14,
    elbowR: run ? 70 : 14,
    bob: -Math.abs(Math.cos(ph)) * (run ? 10 : 5),
    tilt: run ? 9 : 2,
  };
};

/** Голова персонажа (центр и радиус) в локальных координатах — для наведения камеры и подписей */
export const headOf = (kind: Kind, x: number, y: number, s = 1, sit = false) => {
  const b = BODY[kind];
  const hip = sit ? 0 : -(b.th + b.sh);
  return {x, y: y + s * (hip - b.torso - b.neck - b.r * 0.86), r: b.r * s};
};
