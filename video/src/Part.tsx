import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {scene, setTL, TL} from './tl';
import {ramp} from './anim';
import {VERT} from './vert';
import {Subtitles} from './components/Subtitles';
import {Grain, Vignette} from './components/Overlays';
import {P1} from './scenes/p1';
import {P2} from './scenes/p2';
import {P3} from './scenes/p3';

export type SceneMap = Record<string, React.FC<{f: number}>>;
const PARTS: Record<number, SceneMap> = {1: P1, 2: P2, 3: P3};

export const Part: React.FC<{part: number}> = ({part}) => {
  VERT.on = false;
  return <PartFrame part={part} f={useCurrentFrame()} />;
};

/** Кадр f большой части part — для склейки серий из кусков. */
export const PartFrame: React.FC<{part: number; f: number; subs?: boolean}> = ({part, f, subs = true}) => {
  setTL(part);
  const map = PARTS[part];
  const cur = TL.scenes.find((s) => {
    const r = scene(s.id);
    return f >= r.s && f < r.e;
  }) ?? TL.scenes[TL.scenes.length - 1];
  const C = map[cur.id];
  const total = Math.round(TL.duration * 60);
  const fadeIn = 1 - ramp(f, 0, 10);
  const fadeOut = ramp(f, total - 30, total - 2);
  return (
    <AbsoluteFill style={{background: '#000', overflow: 'hidden'}}>
      {C ? <C f={f} /> : null}
      <Vignette k={0.42} />
      <Grain f={f} o={0.05} />
      {subs ? <Subtitles f={f} /> : null}
      <div style={{position: 'absolute', inset: 0, background: '#000', opacity: Math.max(fadeIn, fadeOut), pointerEvents: 'none'}} />
    </AbsoluteFill>
  );
};
