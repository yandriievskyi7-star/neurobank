import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {M, scene, TOTAL_FRAMES} from './tl';
import {easeIn, easeOut, ramp} from './anim';
import {Hook, Split} from './scenes/Opening';
import {LenaScene, Mission} from './scenes/Room';
import {KitchenScene} from './scenes/KitchenScene';
import {Montage} from './scenes/Montage';
import {Emb, Player2} from './scenes/Finale';
import {UILayer} from './UILayer';
import {Subtitles} from './components/Subtitles';
import {Flash, Glitch, Grain, Vignette} from './components/Overlays';

const SCENES: {id: string; C: React.FC<{f: number}>}[] = [
  {id: 'hook', C: Hook},
  {id: 'split', C: Split},
  {id: 'lena', C: LenaScene},
  {id: 'mission', C: Mission},
  {id: 'lie', C: KitchenScene},
  {id: 'truth', C: KitchenScene},
  {id: 'montage', C: Montage},
  {id: 'emb', C: Emb},
  {id: 'player2', C: Player2},
];

/** Активная сцена (кухня lie+truth — одна непрерывная сцена) */
const Scenes: React.FC<{f: number}> = ({f}) => {
  const s = SCENES.find((x) => {
    const r = scene(x.id);
    return f >= r.s && f < r.e;
  }) ?? SCENES[SCENES.length - 1];
  const C = s.C;
  // «вжух» между заданием и кухней
  const kin = M('lie.kitchen_in');
  let tx = 0;
  if (f >= kin - 10 && f < kin) tx = -ramp(f, kin - 10, kin, easeIn) * 700;
  if (f >= kin && f < kin + 12) tx = (1 - ramp(f, kin, kin + 12, easeOut)) * 700;
  return (
    <div style={{position: 'absolute', inset: 0, transform: tx ? `translateX(${tx}px)` : undefined}}>
      <C f={f} />
    </div>
  );
};

const Streaks: React.FC<{f: number; at: number}> = ({f, at}) => {
  if (f < at - 10 || f > at + 12) return null;
  const k = 1 - Math.abs(f - at) / 12;
  return (
    <div style={{position: 'absolute', inset: 0, opacity: k}}>
      {Array.from({length: 14}).map((_, i) => (
        <div key={i} style={{position: 'absolute', left: 0, right: 0, top: `${(i * 7.3 + f * 1.7) % 100}%`, height: 3 + (i % 4) * 5, background: 'linear-gradient(90deg, rgba(255,255,255,0), rgba(255,255,255,0.7), rgba(255,255,255,0))'}} />
      ))}
    </div>
  );
};

export const Main: React.FC = () => {
  const f = useCurrentFrame();
  const glitches = [
    {at: M('hook.wake'), d: 22, amp: 1.2},
    {at: M('split.split_in') - 4, d: 12, amp: 0.7},
    {at: M('mission.alarm'), d: 18, amp: 1},
    {at: M('mission.glitch2'), d: 16, amp: 1},
    {at: scene('montage').s - 6, d: 18, amp: 1},
    {at: M('player2.p2_in'), d: 16, amp: 1.1},
    {at: M('player2.end_card'), d: 12, amp: 0.8},
  ];
  const g = glitches.find((x) => f >= x.at && f <= x.at + x.d);
  const content = <Scenes f={f} />;
  return (
    <AbsoluteFill style={{background: '#000', overflow: 'hidden'}}>
      {g ? (
        <Glitch f={f} at={g.at} d={g.d} amp={g.amp}>
          {content}
        </Glitch>
      ) : (
        content
      )}
      <Streaks f={f} at={M('lie.kitchen_in')} />
      <Vignette k={0.5} />
      <Flash f={f} at={M('hook.slam')} d={8} />
      <Flash f={f} at={M('emb.emb_in')} d={16} peak={0.9} />
      <Flash f={f} at={M('emb.grab')} d={10} peak={0.45} />
      <Flash f={f} at={M('emb.boom')} d={22} color="#C9A2FF" peak={0.8} />
      <UILayer f={f} />
      <Grain f={f} o={0.06} />
      <Subtitles f={f} />
      <div style={{position: 'absolute', inset: 0, background: '#000', opacity: ramp(f, TOTAL_FRAMES - 40, TOTAL_FRAMES - 4)}} />
    </AbsoluteFill>
  );
};
