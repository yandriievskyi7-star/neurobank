import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {EPISODES, EpCard, EpEnd, TeaserTag} from './Episode';
import {PartFrame} from './Part';
import {Subtitles} from './components/Subtitles';
import {CrookedSun} from './components/Text';
import {ramp} from './anim';
import {setTL} from './tl';
import {HAND, MONO, RUBIK} from './fonts';
import {V0, VERT, VS} from './vert';

/** Вертикальная серия для Shorts (1080×1920): шапка, увеличенный кадр 16:9, крупные субтитры. */
const PY = 318;
const PH = Math.round(1080 * VS);
const SUB_Y = PY + PH + 34;

const Back: React.FC<{f: number}> = ({f}) => (
  <AbsoluteFill style={{background: 'linear-gradient(180deg, #24160C 0%, #120C0A 38%, #0B0809 70%, #1A100A 100%)'}}>
    <svg width={1080} height={1920} style={{position: 'absolute', inset: 0, opacity: 0.12}}>
      {Array.from({length: 14}).map((_, i) => {
        const ang = (i / 14) * Math.PI * 2 + f * 0.003;
        return <path key={i} d={`M 540 180 L ${540 + Math.cos(ang - 0.07) * 2200} ${180 + Math.sin(ang - 0.07) * 2200} L ${540 + Math.cos(ang + 0.07) * 2200} ${180 + Math.sin(ang + 0.07) * 2200} Z`} fill="#E0882A" />;
      })}
    </svg>
  </AbsoluteFill>
);

const Head: React.FC<{f: number; n: number; title: string}> = ({f, n, title}) => (
  <div style={{position: 'absolute', left: 0, right: 0, top: 104, display: 'flex', flexDirection: 'column', alignItems: 'center'}}>
    <div style={{display: 'flex', alignItems: 'center', gap: 14}}>
      <svg width={64} height={64}>
        <CrookedSun x={32} y={32} r={19} spin={Math.sin(f * 0.05) * 6} />
      </svg>
      <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 34, letterSpacing: 8, color: '#FFD43B'}}>ЧУЖОЙ ЛИМОНАД</div>
    </div>
    <div style={{marginTop: 6, fontFamily: RUBIK, fontWeight: 900, fontSize: 64, color: '#FFFFFF', textShadow: '0 6px 0 #E0882A', lineHeight: 1.05}}>ЧАСТЬ {n}</div>
    <div style={{marginTop: 2, fontFamily: HAND, fontWeight: 700, fontSize: 46, color: '#FFE9A8'}}>{title}</div>
  </div>
);

/** Окно с кадром 1920×1080, увеличенным в VS раз и обрезанным по центру */
const Picture: React.FC<{children: React.ReactNode}> = ({children}) => (
  <div style={{position: 'absolute', left: 0, top: PY, width: 1080, height: PH, overflow: 'hidden', background: '#000'}}>
    <div style={{position: 'absolute', left: 0, top: 0, width: 1920, height: 1080, transform: `translateX(${-V0 * VS}px) scale(${VS})`, transformOrigin: '0 0'}}>{children}</div>
    <div style={{position: 'absolute', left: 0, right: 0, top: 0, height: 40, background: 'linear-gradient(180deg, rgba(18,12,10,0.9), rgba(18,12,10,0))'}} />
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 0, height: 40, background: 'linear-gradient(0deg, rgba(11,8,9,0.9), rgba(11,8,9,0))'}} />
  </div>
);

export const ShortFrame: React.FC<{n: number; f: number}> = ({n, f}) => {
  VERT.on = true;
  const ep = EPISODES[n - 1];
  const pc = [...ep.pieces].reverse().find((p) => f >= p.at) ?? ep.pieces[0];
  const lf = f - pc.at;
  if (pc.kind === 'card') return <EpCard f={lf} n={ep.n} title={ep.title} len={pc.len} w={1080} h={1920} />;
  const prog = f / ep.frames;
  let pic: React.ReactNode;
  let subs: React.ReactNode = null;
  if (pc.kind === 'end') {
    pic = <EpEnd f={lf} part={pc.part!} frame={pc.frame!} next={ep.n + 1} />;
  } else {
    const pf = pc.from! + lf;
    pic = <PartFrame part={pc.part!} f={pf} subs={false} />;
    setTL(pc.part!);
    subs = <Subtitles f={pf} vert />;
  }
  return (
    <AbsoluteFill>
      <Back f={f} />
      <Head f={f} n={ep.n} title={ep.title} />
      <Picture>{pic}</Picture>
      {pc.role === 'teaser' ? (
        <div style={{position: 'absolute', left: 0, top: PY + 22, transform: 'scale(1.15)', transformOrigin: '0 0'}}>
          <div style={{position: 'relative', width: 400, height: 80, left: -36, top: -40}}>
            <TeaserTag f={lf} />
          </div>
        </div>
      ) : null}
      <div style={{position: 'absolute', left: 0, top: PY + PH - 8, height: 8, width: 1080 * prog, background: '#FFD43B', opacity: 0.85}} />
      <div style={{position: 'absolute', left: 30, right: 30, top: SUB_Y, height: 330}}>{subs}</div>
      <div style={{position: 'absolute', inset: 0, background: '#000', opacity: 1 - ramp(f, 0, 6), pointerEvents: 'none'}} />
    </AbsoluteFill>
  );
};

export const Short: React.FC<{n: number}> = ({n}) => <ShortFrame n={n} f={useCurrentFrame()} />;
