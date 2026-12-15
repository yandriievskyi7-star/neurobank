import React from 'react';

/**
 * Векторный персонаж (SVG <g>). Начало координат — точка на земле между ступнями
 * (или точка сиденья при sit=true). Все размеры фиксированы, поэтому лицо и фигура
 * стабильны от кадра к кадру — никакого «плывущего» лица.
 */
export type Kind = 'kid' | 'teenF' | 'teenM' | 'adultM' | 'adultF';

const BODY = {
  kid: {r: 50, neck: 7, torso: 104, sw: 82, hw: 68, ua: 46, fa: 42, th: 50, sh: 52, lw: 22, aw: 17},
  teenF: {r: 40, neck: 13, torso: 148, sw: 90, hw: 82, ua: 70, fa: 64, th: 92, sh: 92, lw: 24, aw: 16},
  teenM: {r: 41, neck: 14, torso: 160, sw: 108, hw: 86, ua: 76, fa: 70, th: 98, sh: 98, lw: 28, aw: 21},
  adultM: {r: 42, neck: 15, torso: 168, sw: 116, hw: 90, ua: 78, fa: 72, th: 100, sh: 100, lw: 29, aw: 22},
  adultF: {r: 40, neck: 15, torso: 156, sw: 94, hw: 88, ua: 72, fa: 66, th: 98, sh: 98, lw: 25, aw: 17},
};

export type Look = {
  skin: string;
  hair: string;
  hairStyle: 'messy' | 'bangsPony' | 'spiky' | 'short' | 'long';
  top: string;
  top2: string;
  topStyle: 'stripes' | 'jacket' | 'hoodie' | 'shirt' | 'coat';
  sleeves: 'short' | 'long' | 'rolled';
  pants: string;
  legs: 'shorts' | 'jeans';
  shoes: string;
  iris: string;
  blush?: boolean;
  headphones?: boolean;
  backpack?: boolean;
  stubble?: boolean;
  lashes?: boolean;
};

export const LOOKS: Record<string, Look> = {
  tema: {
    skin: '#F3C7A2', hair: '#5A3420', hairStyle: 'messy', top: '#F08A2C', top2: '#22407A', topStyle: 'stripes',
    sleeves: 'short', pants: '#2B3B55', legs: 'shorts', shoes: '#EDEDED', iris: '#5B8DB8', blush: true,
  },
  lena: {
    skin: '#F6D0B4', hair: '#3B2216', hairStyle: 'bangsPony', top: '#5FC9AE', top2: '#F7F4EE', topStyle: 'jacket',
    sleeves: 'long', pants: '#33476B', legs: 'jeans', shoes: '#F2F2F2', iris: '#6B4A2E', blush: true, backpack: true, lashes: true,
  },
  max17: {
    skin: '#EBBE9A', hair: '#1B1715', hairStyle: 'spiky', top: '#D62839', top2: '#A81C2B', topStyle: 'hoodie',
    sleeves: 'long', pants: '#262A3D', legs: 'jeans', shoes: '#ECECEC', iris: '#4E3A2A', headphones: true,
  },
  max32: {
    skin: '#E2B591', hair: '#2A2220', hairStyle: 'short', top: '#56697F', top2: '#45566A', topStyle: 'shirt',
    sleeves: 'rolled', pants: '#252A35', legs: 'jeans', shoes: '#1C1C1F', iris: '#4E3A2A', stubble: true,
  },
  lena32: {
    skin: '#F0C9AE', hair: '#2E1A12', hairStyle: 'long', top: '#3A3F55', top2: '#2C3043', topStyle: 'coat',
    sleeves: 'long', pants: '#22242E', legs: 'jeans', shoes: '#1A1A1E', iris: '#6B4A2E', lashes: true,
  },
};

export type Pose = {
  armL: number; armR: number; elbowL: number; elbowR: number;
  legL: number; legR: number; kneeL: number; kneeR: number;
  tilt: number; headTilt: number; bob: number;
};
export const POSE0: Pose = {armL: -7, armR: 7, elbowL: 4, elbowR: -4, legL: -2, legR: 2, kneeL: 0, kneeR: 0, tilt: 0, headTilt: 0, bob: 0};

export type Face = {
  lookX: number; lookY: number; blink: number; mouth: number; smile: number;
  browUp: number; browKnit: number; turn: number; happyEyes?: number; glow?: number; eyeWide?: number;
};
export const FACE0: Face = {lookX: 0, lookY: 0, blink: 0, mouth: 0, smile: 0.2, browUp: 0, browKnit: 0, turn: 0};

type Props = {
  id: string;
  kind: Kind;
  look: Look;
  x: number;
  y: number;
  s?: number;
  pose?: Partial<Pose>;
  face?: Partial<Face>;
  sit?: boolean;
  back?: boolean;
  sil?: string;
  rim?: string;
  breathe?: number; // кадр для дыхания
  hold?: 'phone' | 'mug' | null;
  holdSide?: 'L' | 'R';
  pony?: number; // покачивание хвоста, градусы
  opacity?: number;
};

const D2R = Math.PI / 180;
const dir = (a: number) => ({x: Math.sin(a * D2R), y: Math.cos(a * D2R)});

const shade = (hex: string, k: number) => {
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
};

export const Person: React.FC<Props> = ({
  id, kind, look, x, y, s = 1, pose: pp = {}, face: ff = {}, sit, back, sil, rim, breathe = 0, hold = null, holdSide = 'R', pony = 0, opacity = 1,
}) => {
  const B = BODY[kind];
  const p = {...POSE0, ...pp};
  const fc = {...FACE0, ...ff};
  const S = (c: string) => (sil ? sil : c);
  const br = Math.sin(breathe * 0.07) * 0.012;

  // Ноги
  const thLen = sit ? B.th * 0.26 : B.th;
  const hipY = (sit ? 0 : -(B.th + B.sh)) + p.bob;
  const hipX = B.hw * 0.26;
  const legs = (['L', 'R'] as const).map((side) => {
    const sx = side === 'L' ? -hipX : hipX;
    const a = side === 'L' ? p.legL : p.legR;
    const k = side === 'L' ? p.kneeL : p.kneeR;
    const k1 = sit ? {x: sx, y: hipY + thLen} : {x: sx + dir(a).x * B.th, y: hipY + dir(a).y * B.th};
    const sa = sit ? a : a - k;
    const foot = {x: k1.x + dir(sa).x * B.sh, y: k1.y + dir(sa).y * B.sh};
    return {side, sx, k1, foot};
  });

  // Корпус
  const sy = hipY - B.torso * (1 + br);
  const hemY = hipY + (look.topStyle === 'coat' ? 70 : look.topStyle === 'hoodie' ? 12 : 8);
  const rr = B.sw * 0.2;
  const torsoPath = `M ${-B.hw / 2 - 2} ${hemY} L ${-B.sw / 2} ${sy + rr} Q ${-B.sw / 2} ${sy} ${-B.sw / 2 + rr} ${sy} L ${B.sw / 2 - rr} ${sy} Q ${B.sw / 2} ${sy} ${B.sw / 2} ${sy + rr} L ${B.hw / 2 + 2} ${hemY} Q 0 ${hemY + 6} ${-B.hw / 2 - 2} ${hemY} Z`;
  const ny = sy - B.neck;
  const hr = B.r;
  const hy = ny - hr * 0.86;

  // Руки
  const arms = (['L', 'R'] as const).map((side) => {
    const sgn = side === 'L' ? -1 : 1;
    const sh = {x: sgn * (B.sw / 2 - B.aw * 0.45), y: sy + B.aw * 0.6};
    const a = side === 'L' ? p.armL : p.armR;
    const e = side === 'L' ? p.elbowL : p.elbowR;
    const el = {x: sh.x + dir(a).x * B.ua, y: sh.y + dir(a).y * B.ua};
    const wr = {x: el.x + dir(a + e).x * B.fa, y: el.y + dir(a + e).y * B.fa};
    return {side, sh, el, wr};
  });

  const pantsDark = shade(look.pants, -0.25);
  const gid = `g-${id}`;
  const ox = fc.turn * hr * 0.22;
  const kidEye = kind === 'kid';
  const er = {rx: hr * (kidEye ? 0.19 : 0.165), ry: hr * (kidEye ? 0.22 : 0.19) * (1 + (fc.eyeWide ?? 0) * 0.25)};
  const eyeY = hy + hr * 0.1;
  const glow = fc.glow ?? 0;
  const irisCol = glow > 0.05 ? '#B67CFF' : look.iris;

  const hairBack = () => {
    if (look.hairStyle === 'bangsPony') {
      const pa = pony;
      return (
        <g>
          <g transform={`rotate(${pa} ${hr * 0.55} ${hy - hr * 0.75})`}>
            <path
              d={`M ${hr * 0.45} ${hy - hr * 0.95} C ${hr * 1.5} ${hy - hr * 1.1} ${hr * 1.75} ${hy - hr * 0.2} ${hr * 1.45} ${hy + hr * 0.9} C ${hr * 1.38} ${hy + hr * 1.25} ${hr * 1.15} ${hy + hr * 1.45} ${hr * 1.05} ${hy + hr * 1.2} C ${hr * 1.25} ${hy + hr * 0.4} ${hr * 1.05} ${hy - hr * 0.35} ${hr * 0.5} ${hy - hr * 0.45} Z`}
              fill={S(look.hair)}
            />
            <circle cx={hr * 0.62} cy={hy - hr * 0.78} r={hr * 0.11} fill={S('#E04E7A')} />
          </g>
          <path d={scalePath('M -1.06,0.62 C -1.18,-0.4 -0.7,-1.12 0,-1.1 C 0.7,-1.12 1.18,-0.4 1.06,0.62 L 0.78,0.6 L 0.8,0 L -0.8,0 L -0.78,0.6 Z', hr, 0, hy)} fill={S(look.hair)} />
        </g>
      );
    }
    if (look.hairStyle === 'long') {
      return <path d={scalePath('M -1.1,1.9 C -1.32,0.2 -1.05,-1.16 0,-1.13 C 1.05,-1.16 1.32,0.2 1.1,1.9 C 0.6,2.05 -0.6,2.05 -1.1,1.9 Z', hr, 0, hy)} fill={S(look.hair)} />;
    }
    if (look.hairStyle === 'messy' || look.hairStyle === 'spiky' || look.hairStyle === 'short') {
      return <ellipse cx={0} cy={hy - hr * 0.12} rx={hr * 1.0} ry={hr * 0.92} fill={S(look.hair)} />;
    }
    return null;
  };

  const limb = (a: {x: number; y: number}, b: {x: number; y: number}, w: number, c: string) => (
    <line x1={a.x} y1={a.y} x2={b.x} y2={b.y} stroke={c} strokeWidth={w} strokeLinecap="round" />
  );

  const sleeveCol = S(look.top);
  const foreCol = S(look.sleeves === 'long' ? look.top : look.skin);
  const upperCol = S(look.top);

  const holdPos = arms.find((a) => a.side === holdSide)!.wr;

  return (
    <g transform={`translate(${x} ${y}) scale(${s})`} opacity={opacity}>
      <defs>
        <linearGradient id={`${gid}-t`} x1="0" x2="1" y1="0" y2="0">
          <stop offset="0" stopColor={S(shade(look.top, -0.22))} />
          <stop offset="0.45" stopColor={S(look.top)} />
          <stop offset="1" stopColor={S(shade(look.top, 0.1))} />
        </linearGradient>
        <clipPath id={`${gid}-c`}>
          <path d={torsoPath} />
        </clipPath>
        <radialGradient id={`${gid}-glow`}>
          <stop offset="0" stopColor="#D9B8FF" stopOpacity="1" />
          <stop offset="0.35" stopColor="#A35CFF" stopOpacity="0.55" />
          <stop offset="1" stopColor="#7A2CFF" stopOpacity="0" />
        </radialGradient>
      </defs>

      {/* корпус с наклоном */}
      <g transform={`rotate(${p.tilt} 0 ${hipY})`}>
        {look.backpack && !back ? (
          <rect x={-B.sw / 2 - 16} y={sy + 18} width={B.sw * 0.42} height={B.torso * 0.62} rx={16} fill={S('#2E3550')} />
        ) : null}
        {hairBack()}
      </g>

      {/* ноги */}
      {legs.map((l) => (
        <g key={l.side}>
          {limb({x: l.sx, y: hipY}, l.k1, B.lw, S(look.pants))}
          {limb(l.k1, l.foot, B.lw * (look.legs === 'shorts' ? 0.78 : 1), S(look.legs === 'shorts' ? look.skin : look.pants))}
          {look.legs === 'shorts' ? (
            <line x1={l.foot.x} y1={l.foot.y - 10} x2={l.foot.x} y2={l.foot.y - 2} stroke={S('#FFFFFF')} strokeWidth={B.lw * 0.8} strokeLinecap="round" />
          ) : null}
          <ellipse cx={l.foot.x + (l.side === 'L' ? -3 : 3)} cy={l.foot.y + B.lw * 0.25} rx={B.lw * 0.78} ry={B.lw * 0.42} fill={S(look.shoes)} />
        </g>
      ))}
      {look.legs === 'jeans' || look.legs === 'shorts' ? (
        <path d={`M ${-B.hw / 2} ${hipY - 4} L ${B.hw / 2} ${hipY - 4} L ${hipX + B.lw * 0.5} ${hipY + 26} L ${-hipX - B.lw * 0.5} ${hipY + 26} Z`} fill={S(look.pants)} />
      ) : null}

      <g transform={`rotate(${p.tilt} 0 ${hipY})`}>
        {/* капюшон за шеей */}
        {look.topStyle === 'hoodie' ? (
          <path d={`M ${-B.sw * 0.36} ${sy + 6} C ${-B.sw * 0.4} ${sy - 30} ${B.sw * 0.4} ${sy - 30} ${B.sw * 0.36} ${sy + 6} Z`} fill={S(look.top2)} />
        ) : null}
        {/* шея */}
        <rect x={-hr * 0.24} y={ny - 4} width={hr * 0.48} height={B.neck + 14} rx={6} fill={S(shade(look.skin, -0.12))} />
        {/* торс */}
        <path d={torsoPath} fill={sil ? sil : `url(#${gid}-t)`} />
        {!sil ? (
          <g clipPath={`url(#${gid}-c)`}>
            {look.topStyle === 'stripes'
              ? Array.from({length: 7}).map((_, i) => (
                  <rect key={i} x={-B.sw} y={sy + 14 + i * 20} width={B.sw * 2} height={8} fill={look.top2} opacity={0.9} />
                ))
              : null}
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
            {look.topStyle === 'shirt' ? (
              <>
                <path d={`M ${-hr * 0.4} ${sy} L 0 ${sy + 28} L ${hr * 0.4} ${sy} Z`} fill={shade(look.skin, -0.1)} />
                <path d={`M ${-hr * 0.5} ${sy - 2} L -4 ${sy + 30} L ${-hr * 0.15} ${sy + 34} Z`} fill={look.top2} />
                <path d={`M ${hr * 0.5} ${sy - 2} L 4 ${sy + 30} L ${hr * 0.15} ${sy + 34} Z`} fill={look.top2} />
                <line x1={0} y1={sy + 30} x2={0} y2={hemY} stroke={look.top2} strokeWidth={2.5} />
              </>
            ) : null}
            {look.topStyle === 'coat' ? (
              <>
                <line x1={-4} y1={sy + 20} x2={-4} y2={hemY} stroke={look.top2} strokeWidth={4} />
                <path d={`M ${-hr * 0.55} ${sy - 4} L 0 ${sy + 46} L ${hr * 0.55} ${sy - 4} Z`} fill={look.top2} />
              </>
            ) : null}
            {/* светотень */}
            <rect x={B.sw * 0.18} y={sy} width={B.sw} height={B.torso + 80} fill="#FFFFFF" opacity={0.06} />
          </g>
        ) : null}
        {look.backpack && !sil ? (
          <path d={`M ${-B.sw * 0.34} ${sy - 1} L ${-B.sw * 0.22} ${sy - 1} L ${-B.sw * 0.26} ${hipY - 20} L ${-B.sw * 0.38} ${hipY - 20} Z`} fill="#2E3550" />
        ) : null}

        {/* руки */}
        {arms.map((a) => (
          <g key={a.side}>
            {limb(a.sh, a.el, B.aw * (look.sleeves === 'short' ? 1.2 : 1), upperCol)}
            {look.sleeves === 'short' ? limb(a.el, a.el, B.aw, S(look.skin)) : null}
            {limb(a.el, a.wr, B.aw * 0.92, foreCol)}
            {look.sleeves === 'rolled' ? (
              <line x1={a.el.x} y1={a.el.y} x2={a.el.x + (a.wr.x - a.el.x) * 0.18} y2={a.el.y + (a.wr.y - a.el.y) * 0.18} stroke={S(look.top2)} strokeWidth={B.aw * 1.05} strokeLinecap="round" />
            ) : null}
            {look.sleeves === 'short' ? (
              <line x1={a.sh.x} y1={a.sh.y} x2={a.sh.x + (a.el.x - a.sh.x) * 0.5} y2={a.sh.y + (a.el.y - a.sh.y) * 0.5} stroke={sleeveCol} strokeWidth={B.aw * 1.35} strokeLinecap="round" />
            ) : null}
            <circle cx={a.wr.x} cy={a.wr.y} r={B.aw * 0.62} fill={S(look.skin)} />
          </g>
        ))}

        {/* наушники на шее */}
        {look.headphones ? (
          <g>
            <path d={`M ${-hr * 0.78} ${ny + 10} C ${-hr * 0.7} ${ny + 44} ${hr * 0.7} ${ny + 44} ${hr * 0.78} ${ny + 10}`} stroke={S('#1D1E26')} strokeWidth={7} fill="none" />
            <rect x={-hr * 0.98} y={ny - 4} width={hr * 0.38} height={hr * 0.5} rx={8} fill={S('#1D1E26')} />
            <rect x={hr * 0.6} y={ny - 4} width={hr * 0.38} height={hr * 0.5} rx={8} fill={S('#1D1E26')} />
            {!sil ? <rect x={hr * 0.66} y={ny + 2} width={hr * 0.26} height={hr * 0.38} rx={5} fill="none" stroke="#3FE0FF" strokeWidth={2} /> : null}
            {!sil ? <rect x={-hr * 0.92} y={ny + 2} width={hr * 0.26} height={hr * 0.38} rx={5} fill="none" stroke="#3FE0FF" strokeWidth={2} /> : null}
          </g>
        ) : null}

        {/* предмет в руке */}
        {hold === 'phone' ? (
          <g>
            <rect x={holdPos.x - 13} y={holdPos.y - 30} width={26} height={44} rx={5} fill="#15161C" />
            <rect x={holdPos.x - 10} y={holdPos.y - 27} width={20} height={36} rx={3} fill="#9FD8FF" />
          </g>
        ) : null}
        {hold === 'mug' ? (
          <g>
            <rect x={holdPos.x - 20} y={holdPos.y - 34} width={40} height={44} rx={7} fill={S('#E9E2F0')} />
            <rect x={holdPos.x - 20} y={holdPos.y - 20} width={40} height={10} fill={S('#E05A7A')} />
            <path d={`M ${holdPos.x + 20} ${holdPos.y - 24} q 16 4 0 22`} stroke={S('#E9E2F0')} strokeWidth={6} fill="none" />
          </g>
        ) : null}

        {/* голова */}
        <g transform={`rotate(${p.headTilt} 0 ${ny})`}>
          {look.hairStyle !== 'bangsPony' && look.hairStyle !== 'long' ? (
            <>
              <ellipse cx={-hr * 0.93} cy={hy + hr * 0.12} rx={hr * 0.16} ry={hr * 0.22} fill={S(shade(look.skin, -0.08))} />
              <ellipse cx={hr * 0.93} cy={hy + hr * 0.12} rx={hr * 0.16} ry={hr * 0.22} fill={S(shade(look.skin, -0.08))} />
            </>
          ) : null}
          {rim ? <ellipse cx={hr * 0.07} cy={hy - 2} rx={hr * 0.96} ry={hr * 1.01} fill={rim} /> : null}
          <ellipse cx={0} cy={hy} rx={hr * 0.93} ry={hr} fill={S(look.skin)} />
          {!sil && !back ? (
            <g>
              {/* тень по краю лица */}
              <path d={`M ${-hr * 0.93} ${hy} A ${hr * 0.93} ${hr} 0 0 0 ${hr * 0.2} ${hy + hr * 0.98} A ${hr * 0.9} ${hr} 0 0 1 ${-hr * 0.93} ${hy} Z`} fill={shade(look.skin, -0.3)} opacity={0.18} />
              {look.blush ? (
                <>
                  <ellipse cx={-hr * 0.55 + ox * 0.8} cy={hy + hr * 0.38} rx={hr * 0.17} ry={hr * 0.09} fill="#FF7E86" opacity={0.3} />
                  <ellipse cx={hr * 0.55 + ox * 0.8} cy={hy + hr * 0.38} rx={hr * 0.17} ry={hr * 0.09} fill="#FF7E86" opacity={0.3} />
                </>
              ) : null}
              {look.stubble ? (
                <path d={`M ${-hr * 0.8} ${hy + hr * 0.3} Q 0 ${hy + hr * 1.25} ${hr * 0.8} ${hy + hr * 0.3} Q 0 ${hy + hr * 0.75} ${-hr * 0.8} ${hy + hr * 0.3} Z`} fill="#3A2A22" opacity={0.2} />
              ) : null}
              {/* глаза */}
              {[-1, 1].map((sg) => {
                const ex = sg * hr * 0.36 + ox;
                const ry = er.ry * (1 - fc.blink);
                const happy = fc.happyEyes ?? 0;
                if (happy > 0.5) {
                  return (
                    <path key={sg} d={`M ${ex - er.rx} ${eyeY + 2} Q ${ex} ${eyeY - er.ry * 1.1} ${ex + er.rx} ${eyeY + 2}`} stroke="#2A1A16" strokeWidth={hr * 0.06} fill="none" strokeLinecap="round" />
                  );
                }
                if (ry < er.ry * 0.25) {
                  return (
                    <path key={sg} d={`M ${ex - er.rx} ${eyeY} Q ${ex} ${eyeY + er.ry * 0.5} ${ex + er.rx} ${eyeY}`} stroke="#2A1A16" strokeWidth={hr * 0.05} fill="none" strokeLinecap="round" />
                  );
                }
                const ix = ex + fc.lookX * er.rx * 0.38;
                const iy = eyeY + fc.lookY * ry * 0.3;
                const ir = Math.min(er.rx * 0.72, ry * 0.9);
                return (
                  <g key={sg}>
                    {glow > 0.02 ? <circle cx={ex} cy={eyeY} r={hr * (0.5 + glow * 0.9)} fill={`url(#${gid}-glow)`} opacity={glow} /> : null}
                    <ellipse cx={ex} cy={eyeY} rx={er.rx} ry={ry} fill="#FFFDF8" />
                    <circle cx={ix} cy={iy} r={ir} fill={irisCol} />
                    <circle cx={ix} cy={iy} r={ir * 0.5} fill={glow > 0.05 ? '#F2E4FF' : '#14100E'} />
                    <circle cx={ix - ir * 0.35} cy={iy - ir * 0.38} r={ir * 0.28} fill="#FFFFFF" />
                    <path d={`M ${ex - er.rx * 1.05} ${eyeY - ry * 0.2} Q ${ex} ${eyeY - ry * 1.35} ${ex + er.rx * 1.05} ${eyeY - ry * 0.2}`} stroke="#2A1A16" strokeWidth={hr * 0.055} fill="none" strokeLinecap="round" />
                    {look.lashes ? (
                      <line x1={ex + sg * er.rx * 0.95} y1={eyeY - ry * 0.45} x2={ex + sg * er.rx * 1.35} y2={eyeY - ry * 0.8} stroke="#2A1A16" strokeWidth={hr * 0.045} strokeLinecap="round" />
                    ) : null}
                  </g>
                );
              })}
              {/* брови */}
              {[-1, 1].map((sg) => {
                const by = eyeY - hr * 0.3 - fc.browUp * hr * 0.09;
                const inner = {x: sg * hr * 0.17 + ox, y: by - fc.browKnit * hr * 0.08};
                const outer = {x: sg * hr * 0.52 + ox, y: by + fc.browKnit * hr * 0.03 + hr * 0.02};
                return <path key={sg} d={`M ${inner.x} ${inner.y} Q ${(inner.x + outer.x) / 2} ${Math.min(inner.y, outer.y) - hr * 0.05} ${outer.x} ${outer.y}`} stroke={look.hair} strokeWidth={hr * 0.075} fill="none" strokeLinecap="round" />;
              })}
              {/* нос */}
              <path d={`M ${ox * 1.3 - hr * 0.02} ${hy + hr * 0.26} Q ${ox * 1.3 + hr * 0.08} ${hy + hr * 0.38} ${ox * 1.3 - hr * 0.05} ${hy + hr * 0.4}`} stroke={shade(look.skin, -0.32)} strokeWidth={hr * 0.045} fill="none" strokeLinecap="round" />
              {/* рот */}
              {(() => {
                const mx = ox * 1.15;
                const my = hy + hr * 0.6;
                const mw = hr * 0.36;
                const sm = fc.smile * hr * 0.12;
                if (fc.mouth < 0.06) {
                  return <path d={`M ${mx - mw / 2} ${my - sm * 0.3} Q ${mx} ${my + sm} ${mx + mw / 2} ${my - sm * 0.3}`} stroke="#6A2E2E" strokeWidth={hr * 0.055} fill="none" strokeLinecap="round" />;
                }
                const h = fc.mouth * hr * 0.3;
                const w2 = mw * (0.78 + fc.mouth * 0.2) / 2;
                return (
                  <g>
                    <path d={`M ${mx - w2} ${my - sm * 0.3} Q ${mx} ${my - h * 0.35} ${mx + w2} ${my - sm * 0.3} Q ${mx} ${my + h + sm * 0.5} ${mx - w2} ${my - sm * 0.3} Z`} fill="#5A1E2A" />
                    <ellipse cx={mx} cy={my + h * 0.62} rx={w2 * 0.5} ry={h * 0.28} fill="#E46A7A" opacity={0.9} />
                  </g>
                );
              })()}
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
          {!sil && !back ? (
            <path d={scalePath('M -0.5,-0.86 Q 0,-1.02 0.45,-0.9', hr, ox * 0.35, hy)} stroke="#FFFFFF" strokeOpacity={0.14} strokeWidth={hr * 0.1} fill="none" strokeLinecap="round" />
          ) : null}
        </g>
      </g>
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
