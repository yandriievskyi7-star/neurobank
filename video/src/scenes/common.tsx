import React from 'react';
import {drift, shakeAt, Shake, track, K} from '../anim';
import {Cam} from '../components/Cam';
import {Kind} from '../components/Person';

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

/** Перевод координат сцены в экранные (для меток поверх кадра) */
export const toScreen = (c: CamState, x: number, y: number) => ({x: c.sx + (x - c.x) * c.z, y: c.sy + (y - c.y) * c.z});

const BODY_H: Record<Kind, {r: number; neck: number; torso: number; th: number; sh: number}> = {
  kid: {r: 50, neck: 7, torso: 104, th: 50, sh: 52},
  teenF: {r: 40, neck: 13, torso: 148, th: 92, sh: 92},
  teenM: {r: 41, neck: 14, torso: 160, th: 98, sh: 98},
  adultM: {r: 42, neck: 15, torso: 168, th: 100, sh: 100},
  adultF: {r: 40, neck: 15, torso: 156, th: 98, sh: 98},
};
/** Центр головы персонажа в координатах сцены */
export const headOf = (kind: Kind, x: number, y: number, s = 1, sit = false) => {
  const b = BODY_H[kind];
  const hip = sit ? 0 : -(b.th + b.sh);
  return {x, y: y + s * (hip - b.torso - b.neck - b.r * 0.86), r: b.r * s};
};
