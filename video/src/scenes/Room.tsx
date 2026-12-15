import React from 'react';
import {L, M, W, mouthOpen} from '../tl';
import {back, blinkAt, clamp, easeOut, ramp, rnd, whip} from '../anim';
import {Svg} from '../components/Cam';
import {LOOKS, Person, walkPose} from '../components/Person';
import {KidRoom} from '../sets/KidRoom';
import {CamView, headOf, toScreen, useCam} from './common';
import {Tag} from '../components/UI';
import {Scanlines} from '../components/Overlays';

const TEMA_SEAT = {x: 1180, y: 652};

/* ============================== 3. ЛЕНА ============================== */
export const LenaScene: React.FC<{f: number}> = ({f}) => {
  const open = M('lena.door_open');
  const cu = M('lena.lena_cu');
  const low = M('lena.tema_low');
  const react = M('lena.lena_react');
  const exit = M('lena.lena_exit');
  const obj = M('lena.obj');
  const l3 = L('l3'), l4 = L('l4'), l6 = L('l6');
  const door = f < exit + 36 ? ramp(f, open, open + 9, easeOut) : 1 - ramp(f, exit + 36, exit + 48);
  const leave = ramp(f, exit, exit + 40);
  const lenaX = 380 + ramp(f, open, open + 30, easeOut) * 50 - leave * 140;
  const point = f > W('l6', 5) ? ramp(f, W('l6', 5), W('l6', 5) + 10, back) : 0;

  const cam = useCam(
    f,
    {x: 1180, y: 540, z: 2.45},
    [
      {t: open, d: 16, e: whip, v: {x: 520, y: 560, z: 1.45}},
      {t: cu, d: 70, v: {x: 450, y: 430, z: 2.5}},
      {t: l4.s, d: 80, v: {x: 820, y: 560, z: 1.15}},
      {t: low, d: 14, e: whip, v: {x: 1180, y: 560, z: 2.3}},
      {t: react, d: 14, e: whip, v: {x: 470, y: 500, z: 1.9}},
      {t: exit, d: 40, v: {x: 900, y: 560, z: 1.15}},
      {t: obj, d: 150, v: {x: 1180, y: 540, z: 1.75}},
    ],
    [{t: open, amp: 16, d: 18}],
    5,
    'lena',
  );
  const lenaHead = headOf('teenF', lenaX, 852);
  const fringe = toScreen(cam, lenaHead.x + 6, lenaHead.y - 18);
  const temaMouth = mouthOpen(['TEMA'], f);
  const lenaMouth = mouthOpen(['LENA'], f);
  const angry = f > react;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <CamView c={cam}>
        <Svg>
          <KidRoom f={f} door={door} />
          {leave < 1 ? (
            <Person id="lena" kind="teenF" look={LOOKS.lena} x={lenaX} y={852} breathe={f} opacity={1 - ramp(f, exit + 22, exit + 38)}
              pony={Math.sin(f * 0.08) * 4 + (f < open + 20 ? (1 - ramp(f, open, open + 20)) * 14 : 0)}
              pose={
                leave > 0
                  ? walkPose(f * 0.22, 16)
                  : point > 0
                    ? {armL: -92 * point - 6 * (1 - point), elbowL: 0, armR: 36, elbowR: -112}
                    : {armL: -6, elbowL: 4, armR: 36, elbowR: -112}
              }
              face={{
                turn: leave > 0 ? -0.8 : 0.45, lookX: angry ? 0.7 : 0.8, lookY: 0.1, mouth: lenaMouth,
                browKnit: angry ? -0.9 : 0, browUp: angry ? 0.2 : 0.3, smile: angry ? -0.35 : 0.15, blink: blinkAt(f, 7, 210),
              }} />
          ) : null}
          <Person id="tema" kind="kid" look={LOOKS.tema} x={TEMA_SEAT.x} y={TEMA_SEAT.y} sit breathe={f}
            pose={{armL: -14, elbowL: 8, armR: 14, elbowR: -8, legL: Math.sin(f * 0.07) * 10, legR: -Math.sin(f * 0.07) * 10, headTilt: f > l3.s && f < low ? -6 : 0}}
            face={{
              lookX: f < exit + 20 ? -0.9 : 0, lookY: f > obj ? 0.3 : 0, mouth: temaMouth, eyeWide: f < l3.s ? 1 : 0,
              smile: f > l3.s && f < react ? 0.6 : f > obj ? -0.3 : 0, browUp: f > l3.s && f < react ? 0.6 : 0.4,
              browKnit: f > obj ? 0.7 : 0, blink: blinkAt(f, 2, 180),
            }} />
        </Svg>
      </CamView>
      <Tag f={f} from={l3.s + 8} to={l3.e + 30} x={fringe.x} y={fringe.y} variant="info" title="ЧЁЛКА · ВЕРСИЯ 2011" sub="будет ненавидеть" side="R" />
    </div>
  );
};

/* ============================== 4. ЗАДАНИЕ ============================== */
export const Mission: React.FC<{f: number}> = ({f}) => {
  const alarm = M('mission.alarm');
  const pOut = M('mission.panel_out');
  const cIn = M('mission.counter_in');
  const m4 = L('m4'), m6 = L('m6'), m7 = L('m7');
  const notMe = W('m7', 4);
  const red = ramp(f, alarm, alarm + 10);
  const pulse = 0.5 + 0.5 * Math.sin((f - alarm) * 0.16);
  const stand = f >= cIn + 14;
  const jump = stand ? Math.sin(clamp((f - cIn - 14) / 18) * Math.PI) * -46 : 0;
  const smug = f >= m4.s && f < cIn;
  const cam = useCam(
    f,
    {x: 1180, y: 540, z: 1.75},
    [
      {t: alarm, d: 40, v: {z: 1.5, y: 520}},
      {t: M('mission.panel'), d: 30, v: {x: 766, z: 1.45, y: 520}},
      {t: pOut, d: 50, v: {x: 1180, y: 540, z: 2.0}},
      {t: cIn, d: 26, v: {x: 1180, y: 470, z: 1.35}},
      {t: M('mission.glitch2'), d: 16, v: {x: 935}},
      {t: m7.s, d: 120, v: {x: 1180, z: 1.55, y: 470}},
      {t: M('mission.rules'), d: 30, v: {x: 860, z: 1.5, y: 480}},
    ],
    [{t: alarm, amp: 12, d: 20}, {t: cIn, amp: 30, d: 30}, {t: M('mission.glitch2'), amp: 10, d: 14}],
    5,
    'mis',
  );
  const purple = f >= notMe && f < notMe + 14 && rnd(f, 31) > 0.3;
  const temaMouth = mouthOpen(['TEMA'], f);
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <CamView c={cam} style={{filter: `saturate(${1 - red * 0.7}) brightness(${1 - red * 0.25})`}}>
        <Svg>
          <KidRoom f={f} warm={1 - red} />
          {stand ? (
            <Person id="tema" kind="kid" look={LOOKS.tema} x={TEMA_SEAT.x} y={TEMA_SEAT.y + jump} breathe={f}
              pose={f < m6.e + 10 ? {armL: -150, elbowL: -10, armR: 150, elbowR: 10, legL: -8, legR: 8} : {armL: -10, elbowL: 6, armR: 10, elbowR: -6}}
              face={{mouth: temaMouth, eyeWide: 1, browUp: 1, browKnit: f > m7.s ? 0.8 : 0.3, smile: -0.4, lookX: f > m7.s ? 0.6 : 0, blink: blinkAt(f, 2, 160)}} />
          ) : (
            <Person id="tema" kind="kid" look={LOOKS.tema} x={TEMA_SEAT.x} y={TEMA_SEAT.y} sit breathe={f}
              pose={smug ? {armL: -158, elbowL: -102, armR: 158, elbowR: 102, legL: 14, legR: -6, tilt: -3} : {armL: -14, elbowL: 8, armR: 14, elbowR: -8, legL: 4, legR: -4}}
              face={{
                lookX: 0, lookY: smug ? 0 : -0.3, eyeWide: smug ? 0 : 1, smile: smug ? 0.9 : -0.2, browUp: smug ? 0.4 : 0.8,
                browKnit: smug ? 0 : 0.5, blink: smug ? 0.35 : blinkAt(f, 2, 170), mouth: temaMouth,
              }} />
          )}
        </Svg>
      </CamView>
      <div style={{position: 'absolute', inset: 0, background: `radial-gradient(ellipse at 50% 50%, rgba(255,20,50,${0.08 + 0.12 * pulse}) 0%, rgba(120,0,20,${0.35 + 0.15 * pulse}) 100%)`, opacity: red, mixBlendMode: 'multiply'}} />
      <div style={{position: 'absolute', inset: 0, background: `rgba(255,40,60,${0.08 * pulse})`, opacity: red}} />
      <Scanlines f={f} o={0.22 * red} />
      {purple ? <div style={{position: 'absolute', inset: 0, background: 'rgba(170,90,255,0.28)', mixBlendMode: 'screen'}} /> : null}
    </div>
  );
};
