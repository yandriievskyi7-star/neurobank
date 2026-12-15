import React from 'react';
import {L, M, mouthOpen} from '../tl';
import {blinkAt, clamp, easeOut, ramp, rnd, whip} from '../anim';
import {Svg} from '../components/Cam';
import {LOOKS, Person} from '../components/Person';
import {KitchenBack, KitchenTable} from '../sets/Kitchen';
import {CamView, headOf, toScreen, useCam} from './common';
import {Reticle, Tag} from '../components/UI';

const TEMA = {x: 700, y: 800};
const LENA = {x: 1230, y: 800};

/* ============================== 5–6. КУХНЯ: ЛОЖЬ и ПРАВДА ============================== */
export const KitchenScene: React.FC<{f: number}> = ({f}) => {
  const kin = M('lie.kitchen_in');
  const lenaShot = M('lie.lena_shot');
  const temaShot = M('lie.tema_shot');
  const laugh = M('lie.lena_laugh');
  const lie = M('lie.lie');
  const k1 = L('k1'), k5 = L('k5');
  const t1 = L('t1');
  const temaTruth = M('truth.tema_truth');
  const freeze = M('truth.lena_freeze');
  const skill = M('truth.skill');
  const scan = M('truth.scan');
  const secret = M('truth.secret');
  const t3 = L('t3'), t6 = L('t6');

  const cam = useCam(
    f,
    {x: 960, y: 560, z: 1.0},
    [
      {t: kin, d: 50, v: {z: 1.08}},
      {t: k1.s - 10, d: 40, v: {x: 700, y: 620, z: 1.95}},
      {t: lenaShot, d: 12, e: whip, v: {x: 1230, y: 590, z: 2.0}},
      {t: temaShot, d: 12, e: whip, v: {x: 700, y: 620, z: 2.1}},
      {t: laugh, d: 12, e: whip, v: {x: 1230, y: 590, z: 2.05}},
      {t: lie, d: 10, e: easeOut, v: {x: 960, y: 600, z: 1.3}},
      {t: k5.s, d: 140, v: {x: 700, y: 630, z: 1.8}},
      {t: t1.s, d: 60, v: {x: 960, y: 610, z: 1.3}},
      {t: t1.s + 70, d: 140, e: (x) => x, v: {z: 1.42}},
      {t: temaTruth, d: 14, e: whip, v: {x: 700, y: 620, z: 2.15}},
      {t: freeze, d: 14, e: whip, v: {x: 1230, y: 600, z: 2.25}},
      {t: skill, d: 30, v: {x: 1060, y: 600, z: 1.7}},
      {t: scan, d: 40, v: {x: 1230, y: 600, z: 2.1}},
      {t: t6.s, d: t6.e - t6.s + 40, e: (x) => x, v: {x: 1230, y: 610, z: 2.9}},
    ],
    [{t: lie, amp: 30, d: 26}, {t: skill, amp: 8, d: 14}],
    5,
    'kit',
  );

  const temaMouth = mouthOpen(['TEMA'], f);
  const lenaMouth = mouthOpen(['LENA'], f);
  const laughing = f >= laugh && f < lie + 30;
  const frozen = f >= freeze && f < skill + 60;
  const sip = !frozen && !laughing && f > kin + 40 ? clamp(Math.sin((f - kin) * 0.012) * 1.6 - 0.6) : 0;
  const warm = ramp(f, t1.s, freeze + 60);
  const redFlash = f >= lie ? Math.max(0, 1 - (f - lie) / 50) : 0;
  const desat = f >= lie && f < k5.s + 30 ? 1 - ramp(f, k5.s - 10, k5.s + 30) : 0;
  const lenaHead = headOf('teenF', LENA.x, LENA.y, 1, true);
  const hs = toScreen(cam, lenaHead.x, lenaHead.y);
  const glint = f > t6.e - 26 && f < t6.e + 4 && rnd(f, 17) > 0.35 ? 0.35 : 0;
  const scanY = ramp(f, scan, scan + 46) * 1200 - 60;

  return (
    <div style={{position: 'absolute', inset: 0}}>
      <CamView c={cam} style={{filter: desat > 0 ? `saturate(${1 - desat * 0.75})` : undefined}}>
        <Svg>
          <KitchenBack f={f} warm={warm} />
          <Person id="tema" kind="kid" look={LOOKS.tema} x={TEMA.x} y={TEMA.y} sit breathe={f}
            pose={{armL: 24, elbowL: 112, armR: -24, elbowR: -112, headTilt: f >= temaTruth && f < freeze ? -5 : 0}}
            face={{
              mouth: temaMouth, lookX: f >= temaShot && f < laugh ? -0.7 : 0.75, lookY: f >= lie && f < t1.s ? 0.6 : 0,
              browKnit: f >= lie ? 0.8 : 0.4, browUp: f >= temaTruth ? 0.7 : 0.3, smile: f >= temaShot && f < laugh ? 0.3 : -0.25,
              eyeWide: f >= lie && f < lie + 90 ? 1 : 0, blink: blinkAt(f, 5, 170),
            }} />
          <Person id="lena" kind="teenF" look={LOOKS.lena} x={LENA.x} y={LENA.y} sit breathe={frozen ? 0 : f} hold="mug" holdSide="R"
            pony={Math.sin(f * 0.05) * 3}
            pose={{
              armL: -12, elbowL: 136 - sip * 40, armR: 12, elbowR: -136 - sip * 40,
              bob: laughing ? Math.abs(Math.sin(f * 0.45)) * -5 : 0, headTilt: laughing ? -6 : frozen ? 4 : 0,
            }}
            face={{
              turn: -0.35, lookX: frozen ? 0.5 : -0.7, lookY: frozen ? 0.55 : f >= t3.s && f < skill ? 0.35 : 0,
              mouth: laughing ? Math.max(lenaMouth, 0.45 + 0.25 * Math.abs(Math.sin(f * 0.5))) : lenaMouth,
              smile: laughing ? 1 : frozen || f >= t3.s ? -0.15 : 0.25, happyEyes: laughing ? 1 : 0,
              browKnit: f >= t3.s && f < scan ? 0.6 : 0, browUp: f < lenaShot ? 0 : 0.3,
              blink: frozen ? 0 : blinkAt(f, 8, 220), glow: glint,
            }} />
          <KitchenTable f={f} phoneGlow={f > t6.s ? 1 : 0} />
        </Svg>
      </CamView>
      <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 60% 30%, rgba(255,190,110,0.25), rgba(255,140,60,0) 70%)', opacity: warm, mixBlendMode: 'screen'}} />
      {redFlash > 0 ? <div style={{position: 'absolute', inset: 0, background: 'rgba(255,30,50,0.55)', opacity: redFlash * redFlash, mixBlendMode: 'screen'}} /> : null}
      {f >= scan && f < scan + 50 ? (
        <div style={{position: 'absolute', left: 0, right: 0, top: scanY, height: 90, background: 'linear-gradient(180deg, rgba(255,194,75,0) 0%, rgba(255,194,75,0.4) 80%, rgba(255,230,160,0.95) 100%)'}} />
      ) : null}
      <Reticle f={f} from={scan + 18} to={t6.e + 30} x={hs.x} y={hs.y + 10} w={lenaHead.r * 3 * cam.z} h={lenaHead.r * 3.2 * cam.z} variant="gold" />
      <Tag f={f} from={secret} to={t6.e + 30} x={hs.x + lenaHead.r * 1.5 * cam.z} y={hs.y - lenaHead.r * 0.4 * cam.z} variant="gold" title="СКРЫВАЕТ: 1 ТАЙНУ" sub="УГРОЗА: ???" />
    </div>
  );
};
