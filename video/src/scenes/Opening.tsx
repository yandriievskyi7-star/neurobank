import React from 'react';
import {L, M, W, mouthOpen} from '../tl';
import {blinkAt, clamp, easeIn, easeOut, ramp, whip, win} from '../anim';
import {Svg} from '../components/Cam';
import {LOOKS, Person} from '../components/Person';
import {Apartment, Hallway} from '../sets/Night';
import {KidRoom} from '../sets/KidRoom';
import {CamView, useCam} from './common';
import {DISPLAY, MONO} from '../fonts';

/* ============================== 1. ХУК ============================== */
export const Hook: React.FC<{f: number}> = ({f}) => {
  const doorIn = M('hook.door_in');
  const slam = M('hook.slam');
  const wake = M('hook.wake');
  const h1 = L('h1');
  const bodyWord = W('h3', 4); // «в теле»

  if (f < wake) {
    // ---- воспоминание: дверь, силуэт Лены, хлопок
    const memory = f < slam;
    const open = memory ? 1 - ramp(f, slam - 14, slam, easeIn) : 0;
    const leave = ramp(f, h1.e - 26, slam - 12);
    const cam = useCam(
      f,
      {x: 960, y: 560, z: 1.0},
      [
        {t: doorIn, d: slam - doorIn, e: (x) => x, v: {z: 1.14}},
        {t: slam, d: 0, v: {x: 960, y: 600, z: 1.08}},
        {t: slam + 1, d: wake - slam, e: (x) => x, v: {z: 1.2, y: 560}},
      ],
      [{t: slam, amp: 34, d: 26}],
      4,
      'hook',
    );
    const fadeIn = ramp(f, doorIn - 8, doorIn + 18);
    return (
      <div style={{position: 'absolute', inset: 0, opacity: memory ? fadeIn : 1}}>
        <CamView c={cam} style={memory ? {filter: 'saturate(0.45) contrast(1.08) brightness(0.95)'} : undefined}>
          <Svg>
            <Hallway f={f} open={open} afterSlam={!memory} />
            {memory ? (
              <Person id="lena32" kind="adultF" look={LOOKS.lena32} x={960} y={900 - leave * 40} s={1.15 - leave * 0.25} sil="#0A0E17" back opacity={1 - leave} pose={{armR: 4, armL: -4}} />
            ) : (
              <Person id="max32b" kind="adultM" look={LOOKS.max32} x={980} y={1040} s={1.4} back sil="#05070C" pose={{armR: 165, elbowR: 12, armL: -6, headTilt: 10, tilt: 3}} />
            )}
          </Svg>
        </CamView>
        {memory ? <div style={{position: 'absolute', inset: 0, background: 'rgba(60,90,160,0.18)', mixBlendMode: 'screen'}} /> : null}
        {!memory ? (
          <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 50% 85%, rgba(160,190,255,0.12), rgba(0,0,0,0.6) 70%)'}} />
        ) : null}
      </div>
    );
  }

  // ---- пробуждение: веки открываются, детская, Тёма смотрит на свои руки
  const pov = f < bodyWord;
  if (pov) {
    const t = f - wake;
    const lid = t < 22 ? ramp(t, 0, 22, easeOut) * 0.55 : t < 30 ? 0.55 - ramp(t, 22, 30) * 0.45 : 0.1 + ramp(t, 30, 52, easeOut) * 0.9;
    const blur = (1 - ramp(t, 10, 70)) * 14;
    const cam = useCam(f, {x: 1250, y: 380, z: 1.35}, [{t: wake, d: 90, v: {x: 1200, y: 420, z: 1.25}}], [], 10, 'pov');
    return (
      <div style={{position: 'absolute', inset: 0}}>
        <CamView c={cam} style={{filter: `blur(${blur.toFixed(1)}px) brightness(${0.8 + 0.3 * lid})`}}>
          <Svg>
            <KidRoom f={f} />
          </Svg>
        </CamView>
        <div style={{position: 'absolute', left: -200, right: -200, top: 0, height: 540 * (1 - lid) + 40, background: '#000', borderBottomLeftRadius: '50% 100%', borderBottomRightRadius: '50% 100%'}} />
        <div style={{position: 'absolute', left: -200, right: -200, bottom: 0, height: 540 * (1 - lid) + 40, background: '#000', borderTopLeftRadius: '50% 100%', borderTopRightRadius: '50% 100%'}} />
      </div>
    );
  }
  const rb = M('hook.rebirth');
  const cam = useCam(f, {x: 1180, y: 560, z: 2.1}, [{t: bodyWord, d: 160, e: (x) => x, v: {z: 2.3, y: 550}}, {t: rb, d: 50, v: {x: 905, z: 1.7, y: 520}}], [{t: bodyWord, amp: 10, d: 14}], 5, 'tema1');
  return (
    <CamView c={cam}>
      <Svg>
        <KidRoom f={f} />
        <Person id="tema" kind="kid" look={LOOKS.tema} x={1180} y={652} sit breathe={f}
          pose={{armL: 22, elbowL: 128, armR: -22, elbowR: -128, legL: 6, legR: -4}}
          face={{lookY: 0.85, browUp: 1, mouth: 0.22, eyeWide: 1, blink: blinkAt(f, 3, 170)}} />
      </Svg>
    </CamView>
  );
};

/* ============================== 2. БЫЛО / СТАЛО ============================== */
const Chips: React.FC<{f: number; from: number; items: string[]; color: string; align: 'left' | 'right'}> = ({f, from, items, color, align}) => (
  <div style={{display: 'flex', gap: 12, justifyContent: align === 'left' ? 'flex-start' : 'flex-end', marginTop: 14}}>
    {items.map((it, i) => {
      const p = ramp(f, from + i * 9, from + i * 9 + 14, easeOut);
      return (
        <div key={i} style={{fontFamily: MONO, fontWeight: 800, fontSize: 26, color: '#fff', background: 'rgba(5,8,16,0.75)', border: `2px solid ${color}`, borderRadius: 8, padding: '6px 14px', opacity: p, transform: `translateY(${(1 - p) * 16}px) scale(${0.9 + 0.1 * p})`, boxShadow: `0 0 16px ${color}66`}}>
          {it}
        </div>
      );
    })}
  </div>
);

export const Split: React.FC<{f: number}> = ({f}) => {
  const sIn = M('split.split_in');
  const plate = M('split.byl_plate');
  const stalo = M('split.stalo');
  const cu = M('split.tema_cu');
  const s8 = L('s8');
  const inP = ramp(f, sIn, sIn + 20, easeOut);
  const focusR = ramp(f, stalo, stalo + 18);
  const full = ramp(f, cu, cu + 22, whip);

  const camL = useCam(f, {x: 920, y: 600, z: 1.22}, [{t: sIn, d: stalo - sIn, e: (x) => x, v: {x: 1000, z: 1.32}}], [], 4, 'L');
  const punch = f >= s8.s ? Math.sin(clamp((f - s8.s) / 14) * Math.PI) * 0.28 : 0;
  const camR = useCam(
    f,
    {x: 1150, y: 600, z: 1.05},
    [
      {t: stalo, d: 70, v: {z: 1.2, y: 580}},
      {t: cu, d: 22, e: whip, v: {x: 1180, y: 540, z: 2.45}},
    ],
    [{t: s8.s, amp: 9, d: 16}, {t: cu, amp: 6, d: 12}],
    4,
    'R',
  );
  camR.z += punch;
  // экранная точка правой половины смещается к центру при переходе в полный кадр
  camR.sx += 480 * (1 - full);
  camL.sx -= 480;

  const divTop = 1000 - 1100 * full;
  const divBot = 920 - 1100 * full;
  const temaSpeaking = mouthOpen(['TEMA'], f);
  const afterS7 = f > L('s7').s && f < s8.s;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      {/* левая половина — БЫЛО */}
      <div style={{position: 'absolute', inset: 0, clipPath: `polygon(0 0, ${divTop}px 0, ${divBot}px 1080px, 0 1080px)`, transform: `translateX(${-(1 - inP) * 900}px)`}}>
        <CamView c={camL}>
          <Svg>
            <Apartment f={f} />
            <Person id="max32" kind="adultM" look={LOOKS.max32} x={960} y={712} sit breathe={f} hold="phone"
              pose={{armL: 24, elbowL: 120, armR: -26, elbowR: -118, legL: 8, legR: -8, headTilt: 6}}
              face={{lookY: 0.9, smile: -0.25, browKnit: 0.5, blink: blinkAt(f, 1, 240)}} />
          </Svg>
          <div style={{position: 'absolute', left: 820, top: 360, width: 280, height: 260, borderRadius: '50%', background: 'radial-gradient(circle, rgba(140,200,255,0.35), rgba(140,200,255,0) 70%)', mixBlendMode: 'screen'}} />
        </CamView>
        <div style={{position: 'absolute', inset: 0, background: '#000', opacity: 0.55 * focusR}} />
        <div style={{position: 'absolute', left: 60, top: 54, opacity: inP}}>
          <div style={{fontFamily: DISPLAY, fontWeight: 900, fontSize: 74, color: '#fff', textShadow: '0 0 24px rgba(73,150,255,0.8)', letterSpacing: 4}}>БЫЛО</div>
          {f >= plate ? <Chips f={f} from={plate} items={['32 года', 'ипотека', '0 близких']} color="#4C9BFF" align="left" /> : null}
        </div>
      </div>
      {/* правая половина — СТАЛО */}
      <div style={{position: 'absolute', inset: 0, clipPath: `polygon(${divTop + 8}px 0, 1920px 0, 1920px 1080px, ${divBot + 8}px 1080px)`, transform: `translateX(${(1 - inP) * 900}px)`}}>
        <CamView c={camR}>
          <Svg>
            <KidRoom f={f} />
            <Person id="tema" kind="kid" look={LOOKS.tema} x={1180} y={652} sit breathe={f}
              pose={
                afterS7
                  ? {armL: -16, elbowL: 10, armR: 150, elbowR: 142, legL: Math.sin(f * 0.09) * 14, legR: -Math.sin(f * 0.09) * 14}
                  : {armL: -14, elbowL: 8, armR: 14, elbowR: -8, legL: Math.sin(f * 0.09) * 14, legR: -Math.sin(f * 0.09) * 14}
              }
              face={{
                mouth: temaSpeaking, lookX: afterS7 ? 0 : -0.2, lookY: afterS7 ? 0 : 0.6,
                browUp: f > s8.s ? 1 : 0.3, browKnit: f > s8.s ? 0.8 : 0, eyeWide: f > s8.s ? 1 : 0,
                smile: f > s8.s ? -0.4 : 0.1, blink: blinkAt(f, 4, 190),
              }} />
          </Svg>
        </CamView>
        <div style={{position: 'absolute', inset: 0, background: '#000', opacity: 0.55 * (1 - focusR)}} />
        <div style={{position: 'absolute', right: 60, top: 54, textAlign: 'right', opacity: inP * (1 - full)}}>
          <div style={{fontFamily: DISPLAY, fontWeight: 900, fontSize: 74, color: '#fff', textShadow: '0 0 24px rgba(255,150,60,0.85)', letterSpacing: 4}}>СТАЛО</div>
          {f >= stalo ? <Chips f={f} from={stalo + 16} items={['10 лет', 'рюкзак', '1 сестра']} color="#FF9A3C" align="right" /> : null}
        </div>
      </div>
      {/* разделитель */}
      <svg width={1920} height={1080} style={{position: 'absolute', left: 0, top: 0, opacity: inP * (1 - full)}}>
        <line x1={divTop + 4} y1={0} x2={divBot + 4} y2={1080} stroke="#FFFFFF" strokeWidth={6} />
        <line x1={divTop + 4} y1={0} x2={divBot + 4} y2={1080} stroke="#9FD8FF" strokeWidth={18} opacity={0.35} />
      </svg>
      {win(f, s8.s, s8.e + 20, 4, 10) > 0 ? null : null}
    </div>
  );
};
