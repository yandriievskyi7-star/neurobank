import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import EPS from './episodes.json';
import {PartFrame} from './Part';
import {ramp, easeOut, back, clamp} from './anim';
import {EndCard, CrookedSun} from './components/Text';
import {Grain, Vignette} from './components/Overlays';
import {RUBIK, MONO, HAND} from './fonts';
import {VERT} from './vert';

type Piece = {kind: 'clip' | 'card' | 'end'; at: number; role?: string; part?: number; from?: number; to?: number; len?: number; frame?: number};
export type Ep = {n: number; title: string; frames: number; pieces: Piece[]};
export const EPISODES = EPS as Ep[];

/** Карточка «ЧАСТЬ N» между тизером и серией (1 секунда) */
export const EpCard: React.FC<{f: number; n: number; title: string; len?: number; w?: number; h?: number}> = ({f, n, title, len = 60, w = 1920, h = 1080}) => {
  const cx = w / 2;
  const cy = h * 0.435;
  const a = ramp(f, 0, 10, easeOut);
  const out = 1 - ramp(f, len - 10, len);
  const sc = 0.8 + 0.2 * back(clamp(f / 16));
  return (
    <AbsoluteFill style={{background: 'radial-gradient(ellipse at 50% 45%, #2A1A10 0%, #0A0708 75%)', alignItems: 'center', justifyContent: 'center', opacity: out}}>
      <svg width={w} height={h} style={{position: 'absolute', inset: 0, opacity: 0.35 * a}}>
        {Array.from({length: 16}).map((_, i) => {
          const ang = (i / 16) * Math.PI * 2 + f * 0.01;
          const R = Math.hypot(w, h);
          return <path key={i} d={`M ${cx} ${cy} L ${cx + Math.cos(ang - 0.08) * R} ${cy + Math.sin(ang - 0.08) * R} L ${cx + Math.cos(ang + 0.08) * R} ${cy + Math.sin(ang + 0.08) * R} Z`} fill="#E0882A" />;
        })}
      </svg>
      <svg width={200} height={200} style={{opacity: a, transform: `scale(${sc})`}}>
        <CrookedSun x={100} y={100} r={58} spin={Math.sin(f * 0.1) * 8} />
      </svg>
      <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 30, letterSpacing: 12, color: '#FFD43B', opacity: a, marginTop: 6}}>ЧУЖОЙ ЛИМОНАД</div>
      <div style={{fontFamily: RUBIK, fontWeight: 900, fontSize: 150, color: '#FFFFFF', transform: `scale(${sc})`, textShadow: '0 10px 0 #E0882A, 0 18px 40px rgba(0,0,0,0.6)', lineHeight: 1.05}}>ЧАСТЬ {n}</div>
      <div style={{fontFamily: HAND, fontWeight: 700, fontSize: 64, color: '#FFE9A8', opacity: ramp(f, 8, 20), marginTop: 8}}>{title}</div>
    </AbsoluteFill>
  );
};

/** Стоп-кадр последнего плана + «ПРОДОЛЖЕНИЕ · ЧАСТЬ N+1» */
export const EpEnd: React.FC<{f: number; part: number; frame: number; next: number}> = ({f, part, frame, next}) => (
  <AbsoluteFill>
    <PartFrame part={part} f={frame} subs={false} />
    <AbsoluteFill style={{background: '#000', opacity: 0.15 * ramp(f, 0, 20)}} />
    <EndCard f={f} from={0} next={next} />
  </AbsoluteFill>
);

/** Метка тизера: «В ЭТОЙ ЧАСТИ» в углу */
export const TeaserTag: React.FC<{f: number}> = ({f}) => (
  <div style={{position: 'absolute', left: 60, top: 50, fontFamily: MONO, fontWeight: 800, fontSize: 30, letterSpacing: 4, color: '#0A0A0E', background: '#FFD43B', padding: '8px 18px', borderRadius: 10, opacity: ramp(f, 0, 8)}}>
    ▶ В ЭТОЙ ЧАСТИ
  </div>
);

export const EpisodeFrame: React.FC<{ep: Ep; f: number; only?: 'card' | 'end'}> = ({ep, f}) => {
  const pc = [...ep.pieces].reverse().find((p) => f >= p.at) ?? ep.pieces[0];
  const lf = f - pc.at;
  if (pc.kind === 'card') return <EpCard f={lf} n={ep.n} title={ep.title} len={pc.len} />;
  if (pc.kind === 'end') return <EpEnd f={lf} part={pc.part!} frame={pc.frame!} next={ep.n + 1} />;
  return (
    <AbsoluteFill>
      <PartFrame part={pc.part!} f={pc.from! + lf} />
      {pc.role === 'teaser' ? <TeaserTag f={lf} /> : null}
    </AbsoluteFill>
  );
};

export const Episode: React.FC<{n: number}> = ({n}) => {
  VERT.on = false;
  return <EpisodeFrame ep={EPISODES[n - 1]} f={useCurrentFrame()} />;
};

