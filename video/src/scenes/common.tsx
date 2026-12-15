import React from 'react';
import {drift, shakeAt, Shake, track, K} from '../anim';
import {Cam, Svg} from '../components/Cam';
export {headOf} from '../components/Person';

export type CamV = {x: number; y: number; z: number};

export const useCam = (f: number, init: CamV, keys: K<CamV>[], shakes: Shake[] = [], driftAmp = 5, seed = 'c') => {
  const c = track(f, init, keys);
  const sh = shakeAt(f, shakes, seed);
  const dr = drift(f, driftAmp, seed);
  return {x: c.x, y: c.y, z: c.z, sx: 960 + sh.x + dr.x, sy: 540 + sh.y + dr.y, r: sh.r + dr.r};
};
export type CamState = ReturnType<typeof useCam>;

export const CamView: React.FC<{c: CamState; w?: number; h?: number; style?: React.CSSProperties; children: React.ReactNode; par?: number; cx0?: number}> = ({c, w = 1920, h = 1080, style, children, par = 1, cx0 = 960}) => (
  <Cam x={cx0 + (c.x - cx0) * par} y={540 + (c.y - 540) * par} z={1 + (c.z - 1) * par} r={c.r} sx={c.sx} sy={c.sy} w={w} h={h} style={style}>
    {children}
  </Cam>
);

/** Сцена в SVG под камерой: ширина мира w */
export const Stage: React.FC<{c: CamState; w?: number; h?: number; children: React.ReactNode; style?: React.CSSProperties}> = ({c, w = 2600, h = 1200, children, style}) => (
  <CamView c={c} w={w} h={h} style={style}>
    <Svg w={w} h={h}>{children}</Svg>
  </CamView>
);

/** Перевод координат сцены в экранные (для меток поверх кадра) */
export const toScreen = (c: CamState, x: number, y: number) => ({x: c.sx + (x - c.x) * c.z, y: c.sy + (y - c.y) * c.z});

/** Полноэкранная вставка (крупный план) в SVG 1920×1080 */
export const Full: React.FC<{children: React.ReactNode; bg?: string; style?: React.CSSProperties}> = ({children, bg, style}) => (
  <div style={{position: 'absolute', inset: 0, background: bg, ...style}}>
    <Svg>{children}</Svg>
  </div>
);

/** Склейка: показывает детей только на [a,b) */
export const Shot: React.FC<{f: number; a: number; b?: number; children: React.ReactNode}> = ({f, a, b = 1e9, children}) => (f >= a && f < b ? <>{children}</> : null);
