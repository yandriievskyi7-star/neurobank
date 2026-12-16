import React from 'react';
import {VERT, V1} from '../vert';
import {back, clamp, easeOut, ramp, whip} from '../anim';
import {Svg} from '../components/Cam';
import {Vignette, Flash} from '../components/Overlays';
import {Bokeh, FocusLines, Grade, Hearts, LightLeak, Rain, Rewind, Snow, Sparkles} from '../components/Fx';
import {BigBottle, BigEnvelope, Caption, Cat, FlavorPop, Panel} from '../components/Inserts';
import {ArguingWindow, Backdrop, Bike, Box2015, Burst, DoorCU, DriftGlasses, LetterCU, MiniBottle, RainCloud, TearDrop, ThrowArc, lightning} from '../components/Props';
import {Callout, CrookedSun, EndCard, NameCard, Punch, Stamp, TitleCard} from '../components/Text';
import {walkPose} from '../components/Person';
import {LOOKS} from '../cast';
import {FlatBack, FLAT} from '../sets/Flat';
import {BusStop, Confetti, Crowd, FairBack} from '../sets/Town';
import {SunHaze, YardBack, YARD} from '../sets/Yard';
import {L, M, sec, TL, W, WT} from '../tl';
import {Full, Shot, Stage, useCam} from './common';
import {Blink, ClipAbove, Dip, MiniSvg, P, head, jolt, mix} from './kit';

const YS = 0.48; // масштаб людей во дворе
const G = YARD.ground;
const SEAT = {x: 1255, y: 830}; // Соня на ступеньках
const BENCH_L = 880;
const BENCH_R = 1720;
const BSEAT = G - 62;

/* ============================== ПРОЛОГ: ночь, свадебное платье ============================== */
const Hook: React.FC<{f: number}> = ({f}) => {
  const tLetter = sec(1.7);
  const tFace = WT('p1h1', 'И');
  const tPhoto = WT('p1h1', 'жених');
  const tLie = WT('p1h1', 'врал');
  const tTitle = M('hook.title');
  const tBottle = L('p1h2').s - 6;
  const tRew = M('hook.rewind');
  const flash = Math.max(lightning(f, 6), lightning(f, tFace + 10), lightning(f, tLie));
  const sx = 1640;
  const sonya = (
    <ClipAbove id="hk-floor" y={FLAT.floor - 6}>
      <P id="hk-s" kind="adultF" look={LOOKS.sonyaBride} x={sx} y={FLAT.floor - 12} s={1.05} f={f} sit seed={3}
        pose={{armL: 18, elbowL: -100, armR: -18, elbowR: 100, headTilt: 8, legL: -40, legR: 40}}
        hold="letter" holdSide="L"
        face={{lookY: 0.9, lookX: -0.1, sad: 1, tears: 1, smile: -0.4, browUp: 0.5, turn: -0.1}} />
    </ClipAbove>
  );
  const camA = useCam(f, {x: 1600, y: 700, z: 1.6}, [{t: 0, d: tLetter, v: {x: 1630, y: 730, z: 2.0}}], [], 4, 'hkA');
  const hB = head('adultF', sx, FLAT.floor - 12, 1.05, true);
  const camC = useCam(f, {x: sx, y: hB.y + 30, z: 3.6}, [{t: tFace, d: 60, v: {x: sx, y: hB.y + 20, z: 4.1}}], [], 3, 'hkC');
  const camD = useCam(f, {x: 1835, y: 320, z: 2.2}, [{t: tPhoto, d: 50, v: {z: 3.1}}, {t: tTitle, d: 120, v: {z: 3.5}}], [{t: tLie, amp: 26, d: 24}], 3, 'hkD');
  const crack = ramp(f, tLie, tLie + 10, easeOut);
  return (
    <div style={{position: 'absolute', inset: 0, background: '#05070D'}}>
      <Shot f={f} a={0} b={tLetter}>
        <Stage c={camA}>
          <FlatBack f={f} mode="night" closet={1} photoCrack={0} />
          <Box2015 x={1840} y={FLAT.floor + 10} s={0.55} lid={1} />
          {sonya}
          <ellipse cx={sx} cy={FLAT.floor + 10} rx={230} ry={46} fill="#F4F1FA" />
          <MiniBottle x={1460} y={FLAT.floor + 18} s={0.75} tint="#EDE4B8" />
        </Stage>
        <Rain f={f} o={0.25} />
        <Stamp f={f} from={8} to={tLetter + 30} text="3 ДНЯ ДО СВАДЬБЫ" />
      </Shot>
      <Shot f={f} a={tLetter} b={tFace}>
        <Full bg="#0B0F1A">
          <Backdrop a="#26324F" b="#070A12" />
          <g transform={`translate(960 540) scale(${1 + ramp(f, tLetter, tFace) * 0.18}) translate(-960 -540)`}>
            <LetterCU f={f} lines={['Соня.']} scribble={9} x={900} y={560} s={0.95} rot={-5} tear={f > tLetter + 70 ? ramp(f, tLetter + 70, tLetter + 110) : -1} dim={0.25} />
            <TearDrop f={f} at={tLetter + 50} x={780} y0={-40} y1={620} d={20} s={1.6} />
          </g>
        </Full>
        <Rain f={f} o={0.18} />
      </Shot>
      <Shot f={f} a={tFace} b={tPhoto}>
        <Stage c={camC}>
          <FlatBack f={f} mode="night" closet={1} />
          {sonya}
        </Stage>
        <Rain f={f} o={0.2} />
      </Shot>
      <Shot f={f} a={tPhoto} b={tBottle}>
        <Stage c={camD}>
          <FlatBack f={f} mode="night" closet={1} photoCrack={crack} />
        </Stage>
        <Flash f={f} at={tLie} d={10} peak={0.7} />
        <div style={{position: 'absolute', inset: 0, background: '#000', opacity: ramp(f, tTitle - 10, tTitle + 10) * 0.4}} />
      </Shot>
      <Shot f={f} a={tBottle}>
        <Full bg="#070A12">
          <Backdrop a="#2C3A5E" b="#05070D" />
          <ellipse cx={960} cy={980} rx={700} ry={90} fill="#000" opacity={0.4} />
          <BigBottle f={f} x={960 + ramp(f, tBottle, tRew) * -20} y={1000} s={1.08 + ramp(f, tBottle, tRew + 50) * 0.22} tint="#D8DCC8" level={0} rot={-4} />
          <circle cx={1300} cy={180} r={260} fill="#BFD4FF" opacity={0.08} />
        </Full>
        <Rain f={f} o={0.15} />
        <Rewind f={f} from={tRew} d={sec(0.95)} label="2015" />
        <div style={{position: 'absolute', inset: 0, background: '#FFE9A8', opacity: ramp(f, tRew + 30, tRew + 54)}} />
      </Shot>
      <div style={{position: 'absolute', inset: 0, background: '#DDE8FF', opacity: flash * 0.35, mixBlendMode: 'screen'}} />
      <TitleCard f={f} from={tTitle} to={L('p1h2').s - 4} part={1} title={TL.title} />
    </div>
  );
};

/* ============================== СТУПЕНЬКИ: худший день ============================== */
const Steps: React.FC<{f: number}> = ({f}) => {
  const s0 = M('steps.start');
  const tArgue = WT('p1s1', 'утром');
  const tCry = M('steps.cry');
  const tCat = WT('p1s2', 'соседская');
  const tGo = WT('p1s2', 'ушла');
  const h = head('teenF', SEAT.x, SEAT.y, YS, true);
  const cam = useCam(
    f,
    {x: 1300, y: 330, z: 0.78},
    [
      {t: s0, d: 170, v: {x: 1270, y: 740, z: 2.3}},
      {t: tCry, d: 0, v: {x: h.x, y: h.y + 30, z: 4.6}},
      {t: tCry + 1, d: 200, v: {z: 5.0}},
      {t: tCat - 8, d: 26, e: whip, v: {x: 1340, y: 790, z: 3.2}},
      {t: tGo + 10, d: 60, v: {x: 1450, y: 800, z: 2.6}},
    ],
    [],
    4,
    'st',
  );
  const catWalk = f > tGo ? (f - tGo) * 3.2 : 0;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Stage c={cam}>
        <YardBack f={f} mode="summer" />
        <P id="st-s" kind="teenF" look={LOOKS.sonya14} x={SEAT.x} y={SEAT.y} s={YS} f={f} sit seed={2}
          pose={{armL: 22, elbowL: 150, armR: -22, elbowR: -150, headTilt: 9, legL: -6, legR: 6}}
          face={{lookY: 0.9, sad: 1, tears: 1, smile: -0.5, browUp: 0.6, blink: 0.4, mouth: 0.25 + Math.abs(Math.sin(f * 0.2)) * 0.25}} />
        {f > tCat - 40 ? <Cat f={f} x={1420 + catWalk} y={830 + ramp(1420 + catWalk, 1500, 1560) * 70} s={0.36} walk={f > tGo ? 1 : 0} look={f > tCat ? -1 : 0} flip={false} /> : null}
        <SunHaze k={0.3} />
      </Stage>
      <Panel f={f} at={tArgue} out={tCry} x={1240} y={70} w={560} h={400} rot={3}>
        <ArguingWindow f={f} />
      </Panel>
      {f >= tArgue && f < tCry ? <Caption f={f} at={WT('p1s1', 'разводятся')} text="развод" x={1330} y={420} rot={-4} size={56} /> : null}
      <Stamp f={f} from={s0 + 30} to={WT('p1s1', 'Лето') + 150} text="ЛЕТО, 2015" sub="мне 14" />
    </div>
  );
};

/* ============================== БУТЫЛКА ============================== */
const Bottle: React.FC<{f: number}> = ({f}) => {
  const s0 = M('bottle.start');
  const tCU = WT('p1b1', 'Холодную');
  const tLabel = WT('p1b1', 'На');
  const tSun = WT('p1b1', 'кривое');
  const tWrite = WT('p1b1', 'Пей');
  const tRem = M('bottle.remember');
  const tSip = M('bottle.sip');
  const tForget = WT('p1b3', 'забыла');
  const tLemon = WT('p1b3', 'Лимон');
  const tMint = WT('p1b3', 'мята');
  const tHoney = WT('p1b3', 'мёд');
  const tWhat = WT('p1b3', 'что-то');
  const tBest = WT('p1b3', 'Это');
  const h = head('teenF', SEAT.x, SEAT.y, YS, true);
  const camA = useCam(f, {x: SEAT.x + 30, y: h.y + 50, z: 3.6}, [{t: s0 + 20, d: 120, v: {x: SEAT.x + 45, z: 4.0}}], [{t: s0, amp: 6, d: 14}], 3, 'btA');
  const zoom = ramp(f, tLabel, tLabel + 50, easeOut);
  const bs = 1.05 + zoom * 1.15;
  const by = 920 + zoom * (540 + 215 * 2.2 - 920);
  const sunScreenY = by - 250 * bs;
  const camS = useCam(f, {x: h.x, y: h.y + 30, z: 4.4}, [{t: tSip, d: 200, v: {z: 4.9}}], [], 3, 'btS');
  const drinking = f < tForget + 30;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Shot f={f} a={s0} b={tCU}>
        <Stage c={camA}>
          <YardBack f={f} mode="summer" />
          <P id="bt-s" kind="teenF" look={LOOKS.sonya14} x={SEAT.x} y={SEAT.y} s={YS} f={f} sit seed={2}
            pose={{armL: -14, elbowL: 30, armR: 14, elbowR: -30, headTilt: 3}}
            face={{lookX: 0.9, lookY: 0.5, tears: 0.7, sad: 0.4, smile: -0.1, eyeWide: 0.5, browUp: 0.6, turn: 0.4}} />
          <MiniBottle x={SEAT.x + 70} y={828} s={0.32} />
          <Sparkles f={f} x={SEAT.x + 40} y={760} w={70} h={70} n={8} size={0.4} k={ramp(f, s0, s0 + 10)} />
          <SunHaze k={0.3} />
        </Stage>
      </Shot>
      <Shot f={f} a={tCU} b={tSip}>
        <Full bg="#FFE7A0">
          <Backdrop a="#FFF4C8" b="#F7B955" rays={0.8} f={f} cx={960} cy={420} />
          <BigBottle f={f} x={960} y={by} s={bs} write={ramp(f, tWrite, tWrite + 80, (x) => x)} sun={ramp(f, tSun, tSun + 20, back)} rot={-2 + Math.sin(f * 0.02) * 1.5} />
          {f > tRem ? <circle cx={960} cy={sunScreenY} r={200} fill="#FFFFFF" opacity={0.12 + 0.06 * Math.sin(f * 0.2)} /> : null}
        </Full>
        <Callout f={f} from={tRem} to={tSip} x={960} y={sunScreenY} r={150} text="ЗАПОМНИТЕ ЕГО!" tx={1210} ty={170} />
      </Shot>
      <Shot f={f} a={tSip} b={tLemon}>
        <Stage c={camS}>
          <YardBack f={f} mode="summer" />
          <P id="bt-s2" kind="teenF" look={LOOKS.sonya14} x={SEAT.x} y={SEAT.y} s={YS} f={f} sit seed={2}
            pose={drinking ? {armR: 30, elbowR: 150, armL: -14, elbowL: 30, headTilt: -10} : {armR: 14, elbowR: -50, armL: -14, elbowL: 30}}
            hold="bottle"
            face={drinking ? {blink: 1, smile: 0, tears: 0.6} : {eyeWide: 1, smile: 0.2, browUp: 1, tears: 0.3 * (1 - ramp(f, tForget + 30, tForget + 60)), o: 0.6}} />
          <SunHaze k={0.35} />
        </Stage>
      </Shot>
      <Shot f={f} a={tLemon} b={M('boys.start')}>
        <Full bg="#FFE7A0">
          <Backdrop a="#FFFBE0" b="#FFB347" rays={1} f={f} cx={960} cy={480} />
          <P id="bt-cu" kind="teenF" look={LOOKS.sonya14} x={960} y={1330} s={2.25} f={f} seed={2}
            pose={{armL: -10, armR: 10}}
            face={{happyEyes: f > tWhat ? 0 : 1, smile: 0.9, blushK: 1, eyeWide: f > tWhat && f < tBest ? 0.7 : 0, browUp: f > tWhat && f < tBest ? 0.8 : 0.2, lookX: f > tWhat && f < tBest ? 0.6 : 0, lookY: f > tWhat && f < tBest ? -0.6 : 0}} />
          <Sparkles f={f} x={200} y={80} w={1520} h={700} n={26} k={ramp(f, tBest, tBest + 20)} />
        </Full>
        <FlavorPop f={f} at={tLemon} x={360} y={260} kind="lemon" label="ЛИМОН" />
        <FlavorPop f={f} at={tMint} x={1560} y={260} kind="mint" label="МЯТА" />
        <FlavorPop f={f} at={tHoney} x={330} y={620} kind="honey" label="МЁД" />
        <FlavorPop f={f} at={tWhat} x={1590} y={620} kind="mystery" label="???" />
        <LightLeak f={f} k={0.35 + ramp(f, tBest, tBest + 30) * 0.3} />
        <Blink f={f} at={tLemon} d={8} />
      </Shot>
    </div>
  );
};

/* ============================== ДВОЕ ПАРНЕЙ + СНЕЖОК ============================== */
const DEN_SEAT = {x: BENCH_L - 30, y: BSEAT};
const ILYA_POS = {x: 650, y: G};

const Boys: React.FC<{f: number}> = ({f}) => {
  const s0 = M('boys.start');
  const tDen = WT('p1d1', 'Денис');
  const tGirls = WT('p1d1', 'по');
  const tFlash = WT('p1d1', 'Это');
  const tThrow = WT('p1d1', 'залепил');
  const tHit = WT('p1d1', 'снежком');
  const tHat = WT('p1d1', 'который');
  const tBrag = WT('p1d1', 'Ну');
  const tMiss = WT('p1d1', 'Хотя');
  const tMazal = WT('p1d1', 'мазал');
  const tIlya = M('boys.ilya_intro');
  const tGlasses = WT('p1d2', 'в');
  const tSticky = WT('p1d2', 'липкими');
  const tAsk = M('boys.ask');
  const tDenLook = WT('p1d4', 'посмотрел');
  const tIlyaLook = WT('p1d4', 'потом');
  const tGround = WT('p1d4', 'А');
  const tMe = L('p1d5').s;
  const tLove = M('boys.love');
  const tDeath = WT('p1d6', 'чтобы');
  const hD = head('teenM', DEN_SEAT.x, DEN_SEAT.y, YS, true);
  const hI = head('teenM', ILYA_POS.x, ILYA_POS.y, YS);
  const SX = 1090;
  const hS = head('teenF', SX, G, YS);

  // Летний двор: камера
  const cam = useCam(
    f,
    {x: 1250, y: 650, z: 1.3},
    [
      {t: s0, d: 90, v: {x: 830, y: 680, z: 1.55}},
      {t: tDen, d: 22, e: whip, v: {x: hD.x + 60, y: hD.y + 40, z: 4.3}},
      {t: tGirls, d: 30, e: whip, v: {x: 1200, y: 480, z: 0.95}},
      {t: tIlya, d: 0, v: {x: hI.x - 40, y: hI.y + 70, z: 3.8}},
      {t: tSticky - 10, d: 20, e: whip, v: {x: hI.x + 10, y: hI.y + 150, z: 5.0}},
      {t: tAsk, d: 0, v: {x: 870, y: 740, z: 2.3}},
      {t: tDenLook, d: 18, e: whip, v: {x: hD.x, y: hD.y + 25, z: 4.6}},
      {t: tIlyaLook + 20, d: 18, e: whip, v: {x: hI.x, y: hI.y + 25, z: 4.6}},
      {t: tMe, d: 16, e: whip, v: {x: hD.x, y: hD.y + 15, z: 5.2}},
      {t: tLove, d: 0, v: {x: hS.x, y: hS.y + 15, z: 5.2}},
      {t: tDeath, d: 60, v: {x: 870, y: 740, z: 2.3}},
    ],
    [],
    4,
    'by',
  );
  // Зимний флешбэк
  const pk = {x: 1380, y: G};
  const hP = head('kid', pk.x, pk.y, 0.53);
  const camW = useCam(
    f,
    {x: 1100, y: 720, z: 1.85},
    [
      {t: tThrow - 10, d: 30, v: {x: 1120, y: 730, z: 1.75}},
      {t: tHat, d: 30, v: {x: 1300, y: 760, z: 2.6}},
      {t: tBrag, d: 26, e: whip, v: {x: 800, y: 760, z: 3.2}},
      {t: tMiss, d: 0, v: {x: 900, y: 680, z: 1.8}},
      {t: tMiss + 30, d: 90, v: {x: 1350, y: 460, z: 1.3}},
    ],
    [{t: tHit + 8, amp: 14, d: 16}],
    3,
    'byW',
  );
  const winter = f >= tFlash && f < tIlya;
  const replay = f >= tMiss;
  const throwT = replay ? tMiss + 20 : tThrow;
  const throwK = ramp(f, throwT - 14, throwT, easeOut);
  const pashkaHit = !replay && f > tHit + 8;
  const lookAt = f < tDenLook ? 0 : f < tIlyaLook ? 1 : 2;
  const loveK = ramp(f, tLove, tLove + 20);
  const sonyaWalk = ramp(f, tAsk - 20, tAsk + 30, easeOut);
  return (
    <div style={{position: 'absolute', inset: 0}}>
      {!winter ? (
        <>
          <Stage c={cam}>
            <YardBack f={f} mode="summer" />
            <Bike x={500} y={G} s={0.42} />
            <P id="by-i" kind="teenM" look={LOOKS.ilya14} x={ILYA_POS.x} y={ILYA_POS.y} s={YS} f={f} spk={['ILYA']} seed={5} sticky
              pose={f > tSticky && f < tAsk ? {armL: -20, elbowL: -70, armR: 20, elbowR: 70, headTilt: 8} : {armL: -8, armR: 8}}
              face={{
                lookX: lookAt === 2 || f > tGround ? 0 : 0.5, lookY: f > tGround || (f > tSticky && f < tAsk) ? 0.9 : 0, sad: f > tGround ? 0.8 : 0, smile: f > tGround ? -0.2 : 0.3,
                blushK: f > tSticky && f < tAsk ? 1 : 0, turn: 0.2,
              }} />
            {f > tGlasses && f < tSticky ? <Sparkles f={f} x={hI.x - 30} y={hI.y - 20} w={60} h={30} n={5} size={0.35} /> : null}
            <P id="by-d" kind="teenM" look={LOOKS.den14} x={DEN_SEAT.x} y={DEN_SEAT.y} s={YS} f={f} sit spk={['DEN']} seed={7}
              pose={f > tDen && f < tGirls + 60 ? {armR: 150, elbowR: 60, armL: -30, elbowL: 20, legL: -20, legR: 30} : {armL: -40, elbowL: 30, armR: 40, elbowR: -30, legL: -20, legR: 30}}
              face={{
                smile: f > tMe ? 0.85 : 0.6, browUp: f > tMe ? 0.4 : 0.1, turn: lookAt === 2 ? -0.5 : 0.3,
                lookX: lookAt === 0 ? 0.6 : lookAt === 1 ? 0.8 : -0.9, lookY: lookAt === 1 ? 0.6 : 0, happyEyes: f > tDen && f < tGirls ? 0.4 : 0,
              }} />
            {f > tDen && f < tGirls + 60 ? <Sparkles f={f} x={hD.x - 60} y={hD.y - 70} w={120} h={80} n={10} size={0.5} /> : null}
            {f > tAsk - 20 ? (
              <P id="by-s" kind="teenF" look={LOOKS.sonya14} x={SX + (1 - sonyaWalk) * 160} y={G} s={YS} f={f} spk={['SONYA_D']} seed={2}
                pose={sonyaWalk < 1 ? walkPose(f * 0.22, 14) : {armL: -40, elbowL: -60, armR: 10}}
                hold="bottle" holdSide="L"
                face={{lookX: -0.8, turn: -0.4, smile: f > tLove ? 0.9 : 0.3, heartEyes: loveK, blushK: loveK, browUp: 0.3}} />
            ) : null}
            {f > tGirls && f < tIlya ? (
              <>
                {[[560, 250], [1010, 120], [1640, 380], [2050, 240], [760, 470]].map(([x, y], i) => (
                  <Hearts key={i} f={f} from={tGirls + i * 8} x={x} y={y} n={5} spread={60} dur={110} />
                ))}
              </>
            ) : null}
            {f > tLove ? <Hearts f={f} from={tLove} x={hS.x} y={hS.y - 20} n={9} spread={90} dur={120} /> : null}
            <RainCloud f={f} x={hI.x} y={hI.y - 70} s={0.45} k={ramp(f, tDeath, tDeath + 20)} />
            <SunHaze k={0.3} />
          </Stage>
          {f > tLove && f < tDeath + 20 ? (
            <>
              <Bokeh f={f} n={18} color="255,140,190" o={0.55 * loveK} />
              <FocusLines f={f} k={0.6 * loveK} color="#FFD1E3" />
              <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 50% 45%, rgba(255,150,200,0) 40%, rgba(255,120,180,0.45) 100%)', opacity: loveK}} />
            </>
          ) : null}
          {f > tDeath ? <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 62% 50%, rgba(255,150,200,0.25) 0%, rgba(0,0,0,0) 45%)', pointerEvents: 'none'}} /> : null}
          <NameCard f={f} from={tDen + 6} to={tGirls + 20} name="ДЕНИС" sub="самый красивый парень на районе" x={90} y={130} />
          <NameCard f={f} from={tIlya + 10} to={tAsk - 4} name="ИЛЬЯ" sub="лучший друг. Вечно с липкими руками" x={1180} y={130} color="#2F7DD1" side="R" />
          {f > tSticky + 30 && f < tAsk ? <Caption f={f} at={tSticky + 30} text="липкие… от чего бы?" x={1180} y={640} size={50} /> : null}
          <Punch f={f} from={tMe + 30} to={L('p1d5').e + 10} text="«допустим»" x={1400} y={300} size={70} color="#FFD43B" font="Caveat" />
        </>
      ) : (
        <>
          <Grade sat={0.75} hue={-8} bri={1.02}>
            <Stage c={camW}>
              <YardBack f={f} mode="winter" />
              <DriftGlasses f={f} x={1590} y={G + 6} s={0.45} peek={!replay ? Math.min(ramp(f, tHit - 30, tHit - 20), 1 - ramp(f, tHit + 30, tHit + 44)) : 0} />
              <P id="bw-d" kind="kid" look={LOOKS.denKid} x={760} y={G} s={0.53} f={f} seed={9}
                pose={f > tBrag && !replay ? {armL: -40, elbowL: 95, armR: 40, elbowR: -95} : {armR: 150 - throwK * 70, elbowR: -40 + throwK * 40, armL: -30}}
                hold={f < throwT ? 'snowball' : null}
                face={{smile: f > tBrag ? 0.9 : 0.3, browKnit: f < throwT ? 0.6 : 0, lookX: 0.8, turn: 0.4, happyEyes: f > tBrag && !replay ? 0.6 : 0}} />
              <P id="bw-sk" kind="kid" look={LOOKS.sonyaKid} x={1250} y={G} s={0.5} f={f} seed={4}
                pose={f > tHat + 20 ? {armL: -20, elbowL: -100, armR: 20, elbowR: 100} : {armR: 150, elbowR: 10, armL: -10}}
                hold={f > tHat + 20 ? 'hatPink' : null}
                face={{tears: f < tHat ? 1 : 0.3, sad: f < tHat ? 1 : 0, smile: f > tHat + 20 ? 0.7 : -0.3, lookX: f > tBrag ? -0.9 : 0.6, turn: f > tBrag ? -0.3 : 0.3, heartEyes: f > tBrag && !replay ? 0.7 : 0}} />
              <P id="bw-p" kind="kid" look={LOOKS.pashka} x={pk.x} y={pk.y} s={0.53} f={f} seed={6}
                pose={pashkaHit ? {tilt: -70 * ramp(f, tHit + 8, tHit + 20), armL: -120, armR: 120, legL: -30, legR: 30} : {armL: -170, elbowL: 0, armR: 10}}
                hold={pashkaHit ? null : 'hatPink'} holdSide="L"
                face={pashkaHit ? {blink: 1, o: 1, smile: -0.5} : {smile: 0.7, lookX: -0.8, turn: -0.3}} />
              {!replay ? (
                <>
                  <ThrowArc f={f} at={tThrow} d={34} x0={790} y0={700} x1={1550} y1={260} h={160} r={9} />
                  <ThrowArc f={f} at={tHit - 14} d={22} x0={1600} y0={850} x1={hP.x + 10} y1={hP.y} h={50} r={10} />
                  <Burst f={f} at={tHit + 8} x={hP.x + 10} y={hP.y} />
                  {f > tHat && f < tHat + 30 ? <ThrowArc f={f} at={tHat} d={30} x0={pk.x - 60} y0={hP.y - 40} x1={1260} y1={720} h={80} r={0} /> : null}
                </>
              ) : (
                <>
                  <ThrowArc f={f} at={tMiss + 20} d={70} x0={790} y0={700} x1={1900} y1={60} h={260} r={10} />
                </>
              )}
            </Stage>
            <Snow f={f} o={0.8} />
          </Grade>
          {replay ? (
            <div style={{position: 'absolute', inset: 0, border: '14px solid rgba(255,255,255,0.15)'}}>
              <div style={{position: 'absolute', right: VERT.on ? 1920 - V1 + 40 : 60, top: 50, fontFamily: 'JBMono', fontWeight: 800, fontSize: 46, color: '#FFFFFF', opacity: Math.sin(f * 0.2) > -0.3 ? 1 : 0.2}}>● ПОВТОР</div>
            </div>
          ) : null}
          <Punch f={f} from={tMazal} to={tIlya} text="МИМО!" x={1250} y={330} size={150} color="#FF4D4D" rot={-8} />
          <Stamp f={f} from={tFlash + 6} to={tBrag} text="3 КЛАСС" sub="зима" />
          <Rewind f={f} from={tFlash - 10} d={24} />
        </>
      )}
      <Blink f={f} at={tFlash} />
      <Blink f={f} at={tIlya} />
    </div>
  );
};

/* ============================== ЛЕТО: бутылки, Илья, шутка ============================== */
const Summer: React.FC<{f: number}> = ({f}) => {
  const s0 = M('summer.start');
  const doorCuts = [s0, WT('p1m1', 'субботу'), WT('p1m1', 'двери'), WT('p1m1', 'новая')];
  const tRow = WT('p1m1', 'Клубника');
  const tMelon = WT('p1m1', 'арбуз');
  const tCuc = WT('p1m1', 'огурец');
  const tOdd = WT('p1m1', 'звучит');
  const tTaste = WT('p1m1', 'а');
  const tSun = WT('p1m1', 'И');
  const tHelp = M('summer.ilya_help');
  const tIlya = WT('p1m2', 'А');
  const tBike = WT('p1m2', 'чинил');
  const tBags = WT('p1m2', 'таскал');
  const tJoke = WT('p1m2', 'шутил');
  const tJ = M('summer.joke');
  const tSour = WT('p1m3', 'кислый');
  const tAwful = L('p1m4').s;
  const tSmile = L('p1m5').s;
  const tQ = M('summer.secret_q');
  const tAngry = WT('p1m6', 'Он');
  const tLeave = WT('p1m6', 'ушёл');
  const tSilent = WT('p1m6', 'А');
  const tints = ['#FFE36E', '#FF8A8A', '#FFB3C7', '#B7E66B'];
  const dates = ['6 июня', '13 июня', '20 июня', '27 июня'];
  const ci = doorCuts.filter((t) => f >= t).length - 1;
  // скамейка
  const hI = head('teenM', BENCH_R + 60, BSEAT, YS, true);
  const hS = head('teenF', BENCH_R - 60, BSEAT, YS, true);
  const camJ = useCam(
    f,
    {x: BENCH_R, y: hI.y + 50, z: 3.8},
    [
      {t: tSour + 10, d: 14, e: whip, v: {x: hS.x, y: hS.y + 25, z: 4.8}},
      {t: tSmile, d: 20, e: whip, v: {x: hI.x, y: hI.y + 25, z: 4.8}},
      {t: L('p1m5').e, d: 40, v: {x: BENCH_R, y: hI.y + 50, z: 3.6}},
    ],
    [],
    3,
    'sj',
  );
  const hD = head('teenM', BENCH_L, BSEAT, YS, true);
  const leaveK = f > tLeave ? (f - tLeave) * 3 : 0;
  const camQ = useCam(
    f,
    {x: 990, y: 740, z: 2.6},
    [
      {t: tAngry, d: 14, e: whip, v: {x: hD.x, y: hD.y + 25, z: 4.6}},
      {t: tLeave, d: 40, v: {x: 900, y: 740, z: 2.2}},
      {t: tSilent, d: 0, v: {x: BENCH_R + 40, y: hI.y + 35, z: 4.4}},
      {t: tSilent + 1, d: 300, v: {z: 5.0}},
    ],
    [],
    3,
    'sq',
  );
  const ilyaQ = f > tSilent;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Shot f={f} a={s0} b={tRow}>
        <Full>
          <DoorCU f={f} open={ci % 2 === 1 ? ramp(f, doorCuts[ci], doorCuts[ci] + 14) * 0.5 : 0} />
          <MiniBottle x={960} y={1010} s={2.1} tint={tints[Math.max(0, ci)]} />
          <Sparkles f={f} x={880} y={720} w={160} h={260} n={8} size={0.8} />
        </Full>
        {doorCuts.map((t) => <Blink key={t} f={f} at={t} d={6} />)}
        <Stamp f={f} from={s0} to={tRow} text={`СУББОТА · ${dates[Math.max(0, ci)]}`} />
      </Shot>
      <Shot f={f} a={tRow} b={tHelp}>
        <Full bg="#BDE6FF">
          <Backdrop a="#FFF6D8" b="#9ED8F5" rays={0.6} f={f} cx={960} cy={300} />
          {[
            {t: tRow, x: 480, tint: '#FF6B6B'},
            {t: tMelon, x: 960, tint: '#FF9EB5'},
            {t: tCuc, x: 1440, tint: '#9BE15D'},
          ].map((b, i) => {
            const a = ramp(f, b.t, b.t + 16, back);
            if (f < b.t) return null;
            return (
              <g key={i} transform={`translate(0 ${(1 - a) * 500})`}>
                <BigBottle f={f} x={b.x} y={900} s={0.62 + (f > tSun ? ramp(f, tSun, tSun + 40) * 0.12 : 0)} tint={b.tint} rot={(i - 1) * 4} />
                {f > tSun ? <circle cx={b.x} cy={900 - 250 * 0.74} r={60 + 10 * Math.sin(f * 0.2 + i)} fill="none" stroke="#FF3B5C" strokeWidth={7} opacity={ramp(f, tSun + i * 10, tSun + i * 10 + 12)} /> : null}
              </g>
            );
          })}
          <Sparkles f={f} x={200} y={150} w={1520} h={600} n={20} k={ramp(f, tTaste, tTaste + 20)} />
        </Full>
        <FlavorPop f={f} at={tRow + 10} x={330} y={190} kind="berry" label="КЛУБНИКА + БАЗИЛИК" />
        <FlavorPop f={f} at={tMelon + 10} x={810} y={130} kind="melon" label="АРБУЗ + ЛАЙМ" />
        <FlavorPop f={f} at={tCuc + 10} x={1590} y={190} kind="cucumber" label="ОГУРЕЦ + МЯТА" />
        {f > tOdd && f < tTaste + 30 ? <Caption f={f} at={tOdd} text="звучит странно…" x={1220} y={560} size={52} /> : null}
        <LightLeak f={f} k={ramp(f, tTaste, tTaste + 30) * 0.5} />
      </Shot>
      <Shot f={f} a={tHelp} b={tJ}>
        <div style={{position: 'absolute', inset: 0, filter: 'blur(10px) brightness(0.8)'}}>
          <Svg w={1920} h={1080}>
            <g transform="translate(-300 -200) scale(1.0)">
              <YardBack f={f} mode="summer" />
            </g>
          </Svg>
        </div>
        <Panel f={f} at={tHelp} x={70} y={70} w={560} h={430} rot={-3} vk={0.68}>
          <MiniSvg vb={`${BENCH_L - 160} ${BSEAT - 260} 320 245`}>
            <YardBack f={f} mode="summer" />
            <P id="sp-d" kind="teenM" look={LOOKS.den14} x={BENCH_L} y={BSEAT} s={YS} f={f} sit seed={7} pose={{armL: -40, elbowL: 30, armR: 40, elbowR: -30}}
              face={{smile: 0.7, blink: Math.sin(f * 0.08) > 0.85 ? 1 : 0, lookX: 0.5, turn: 0.3, browUp: 0.3}} />
          </MiniSvg>
        </Panel>
        <Caption f={f} at={tHelp + 20} text="загадочно улыбался" x={120} y={470} size={42} />
        <Panel f={f} at={tBike} x={680} y={60} w={560} h={430} rot={2} vk={0.68}>
          <MiniSvg vb="440 690 300 225">
            <YardBack f={f} mode="summer" />
            <Bike x={500} y={G} s={0.42} spin={f * 4} />
            <P id="sp-i1" kind="teenM" look={LOOKS.ilya14} x={630} y={G} s={YS} f={f} seed={5} pose={{armL: -60, elbowL: -40, armR: -50, elbowR: -30, tilt: -14, kneeL: 60, kneeR: 40, bob: 20}}
              face={{lookX: -0.8, lookY: 0.6, turn: -0.4, smile: 0.4}} />
          </MiniSvg>
        </Panel>
        <Caption f={f} at={tBike + 20} text="чинил велик" x={760} y={460} size={42} />
        <Panel f={f} at={tBags} x={1290} y={80} w={560} h={430} rot={-2} vk={0.68}>
          <MiniSvg vb="1180 650 360 300">
            <YardBack f={f} mode="summer" />
            <P id="sp-i2" kind="teenM" look={LOOKS.ilya14} x={1320} y={G} s={YS} f={f} seed={5} pose={{...walkPose(f * 0.25, 12), armL: -6, armR: 6, elbowL: 0, elbowR: 0}} hold="bag" hold2="bag"
              face={{smile: 0.5, browUp: 0.6, lookX: 0.3}} />
            <P id="sp-s2" kind="teenF" look={LOOKS.sonya14} x={1420} y={G} s={YS} f={f} seed={2} pose={walkPose(f * 0.25, 12)} face={{smile: 0.6, lookX: -0.6, turn: -0.3}} />
          </MiniSvg>
        </Panel>
        <Caption f={f} at={tBags + 20} text="таскал пакеты" x={1380} y={480} size={42} />
        <Panel f={f} at={tJoke} x={560} y={500} w={800} h={360} rot={1}>
          <MiniSvg vb="980 650 520 260">
            <YardBack f={f} mode="summer" />
            <P id="sp-i3" kind="teenM" look={LOOKS.ilya14} x={1150} y={G} s={YS} f={f} seed={5} hold="lemon" pose={{armR: 120, elbowR: 30}} face={{smile: 0.9, mouth: 0.6 + Math.sin(f * 0.4) * 0.3, lookX: 0.6, turn: 0.3}} />
            <P id="sp-s3" kind="teenF" look={LOOKS.sonya14} x={1330} y={G} s={YS} f={f} seed={2} face={{smile: 0.6, happyEyes: 0.8, lookX: -0.6, turn: -0.3, browKnit: 0.4, mouth: 0.4}} />
          </MiniSvg>
        </Panel>
        <Caption f={f} at={tJoke + 30} text="смеялась из жалости" x={1180} y={800} size={40} />
      </Shot>
      <Shot f={f} a={tJ} b={tQ}>
        <Stage c={camJ}>
          <YardBack f={f} mode="evening" />
          <P id="sj-s" kind="teenF" look={LOOKS.sonya14} x={BENCH_R - 60} y={BSEAT} s={YS} f={f} sit spk={['SONYA_D']} seed={2}
            pose={{armL: -20, elbowL: 40, armR: 20, elbowR: -40}}
            face={{lookX: 0.8, turn: 0.3, smile: f > tSmile + 20 ? 0.8 : f > tAwful ? -0.3 : 0.1, browKnit: f > tAwful && f < tSmile + 20 ? 0.5 : 0, blushK: f > tSmile + 20 ? 0.8 : 0, happyEyes: f > tSmile + 40 ? 0.6 : 0}} />
          <P id="sj-i" kind="teenM" look={LOOKS.ilya14} x={BENCH_R + 60} y={BSEAT} s={YS} f={f} sit spk={['ILYA']} seed={5}
            hold={f < tAwful ? 'lemon' : null} pose={f < tAwful ? {armR: 120, elbowR: 30, armL: -20, elbowL: 40} : {armL: -20, elbowL: 40, armR: 20, elbowR: -40}}
            face={{lookX: -0.8, turn: -0.3, smile: f > tSour ? 0.9 : 0.5, blushK: f > tSmile ? 1 : 0.2, happyEyes: f > tSour && f < tAwful ? 0.8 : 0}} />
          <SunHaze k={0.3} color="255,190,140" />
        </Stage>
        <Punch f={f} from={tSour + 18} to={tAwful + 10} text="БА-ДУМ-ТСС!" x={1300} y={250} size={90} color="#FFD43B" rot={-6} />
      </Shot>
      <Shot f={f} a={tQ}>
        <Stage c={camQ}>
          <YardBack f={f} mode="evening" />
          {leaveK < 1600 ? (
            <P id="sq-d" kind="teenM" look={LOOKS.den14} x={BENCH_L - leaveK} y={f > tLeave ? G : BSEAT} s={YS} f={f} sit={f <= tLeave} seed={7} flip={f > tLeave}
              pose={f > tLeave ? walkPose(f * 0.3, 18) : {armL: -40, elbowL: 30, armR: 40, elbowR: -30}}
              face={{lookX: f > tAngry ? -0.6 : 0.6, browKnit: f > tAngry ? 1 : 0, smile: f > tAngry ? -0.5 : 0.4, turn: f > tAngry ? -0.3 : 0.3}} />
          ) : null}
          <P id="sq-s" kind="teenF" look={LOOKS.sonya14} x={BENCH_L + 150} y={G} s={YS} f={f} seed={2}
            pose={{armL: -40, elbowL: -60}} hold="bottle" holdSide="L"
            face={{lookX: ilyaQ ? 0.9 : -0.7, turn: ilyaQ ? 0.4 : -0.3, smile: f > tAngry ? -0.1 : 0.5, browUp: f > tAngry ? 0.8 : 0.2, eyeWide: f > tAngry && f < tSilent ? 0.6 : 0}} />
          <P id="sq-i" kind="teenM" look={LOOKS.ilya14} x={BENCH_R + 60} y={BSEAT} s={YS} f={f} sit seed={5}
            pose={{armL: -20, elbowL: 40, armR: 20, elbowR: -40, headTilt: 6}}
            face={{lookY: 0.9, lookX: 0.4, sad: 0.8, smile: -0.2}} />
          <SunHaze k={0.25} color="255,170,120" />
        </Stage>
        {f < tAngry ? <Caption f={f} at={WT('p1m6', 'секретный')} text="секретный ингредиент?" x={1140} y={260} size={56} /> : null}
      </Shot>
      <Blink f={f} at={tRow} />
      <Blink f={f} at={tHelp} />
      <Dip f={f} at={tJ} d={8} />
      <Dip f={f} at={tQ} d={8} />
    </div>
  );
};

/* ============================== ЯРМАРКА ============================== */
const Fair: React.FC<{f: number}> = ({f}) => {
  const s0 = M('fair.start');
  const tContest = WT('p1f1', 'конкурс');
  const tWon = WT('p1f1', 'Денис');
  const tMine = WT('p1f1', 'С');
  const tName = WT('p1f1', 'Он');
  const tWin = M('fair.winner');
  const tGromov = WT('p1f2', 'Денис');
  const tClap = L('p1f3').s;
  const tIlya = WT('p1f3', 'И');
  const tThink = WT('p1f3', 'Я');
  const tFriend = WT('p1f3', 'какой');
  const ST = 700; // пол сцены
  const FS = 0.42;
  const hDen = head('teenM', 1060, ST, FS);
  const cam = useCam(
    f,
    {x: 960, y: 540, z: 0.92},
    [
      {t: s0 + 10, d: 200, v: {x: 960, y: 500, z: 1.0}},
      {t: tContest, d: 40, v: {x: 960, y: 330, z: 1.55}},
      {t: tWon, d: 18, e: whip, v: {x: 1060, y: 590, z: 3.2}},
      {t: tWin, d: 0, v: {x: 930, y: 590, z: 2.3}},
      {t: tGromov, d: 14, e: whip, v: {x: hDen.x, y: hDen.y + 60, z: 3.6}},
      {t: tClap, d: 30, v: {x: 960, y: 560, z: 1.05}},
    ],
    [{t: tGromov, amp: 10, d: 20}],
    4,
    'fr',
  );
  const crowdShot = (f >= tMine && f < tName) || f >= tIlya;
  const bottleShot = f >= tName && f < tWin;
  const camC = useCam(
    f,
    {x: 1010, y: 830, z: 1.9},
    [
      {t: tIlya, d: 0, v: {x: 1160, y: 810, z: 3.0}},
      {t: tThink, d: 20, e: whip, v: {x: 860, y: 810, z: 3.0}},
      {t: tFriend + 40, d: 40, e: whip, v: {x: 1160, y: 800, z: 3.4}},
    ],
    [],
    4,
    'frC',
  );
  const clap = f > tGromov ? 1 : 0;
  const lookAtIlya = f > tThink;
  const ilyaFade = f > tFriend + 50;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      {!crowdShot && !bottleShot ? (
        <>
          <Stage c={cam} w={2400}>
            <FairBack f={f} spot={f > tWin ? 1 : f > tWon ? 0.6 : 0} />
            <P id="fr-h" kind="adultM" look={LOOKS.host} x={800} y={ST} s={FS} f={f} spk={['HOST']} seed={11} hold={f > tWin - 20 ? 'mic' : null} pose={f > tWin - 20 ? {armR: 150, elbowR: 30} : {}}
              face={{smile: 0.8, lookX: 0.7, turn: 0.3, browUp: f > tGromov ? 0.8 : 0.3}} />
            <P id="fr-d" kind="teenM" look={LOOKS.den14} x={1060} y={ST} s={FS} f={f} seed={7}
              hold={f > tGromov ? 'trophy' : 'bottle'} pose={f > tWon ? {armR: 170 - (f > tGromov ? 0 : 20), elbowR: 0, armL: -30} : {}}
              face={{smile: 0.9, happyEyes: f > tGromov ? 1 : 0, lookX: -0.2, browUp: 0.4}} />
            <Crowd f={f} y={980} n={18} x0={-160} dx={150} s={1.25} clap={clap} phones={f > tWin ? 0.3 : 0.1} seed={3} />
          </Stage>
          {f > tWon ? <FocusLines f={f} k={f > tGromov ? 0.5 * (1 - ramp(f, tGromov + 60, tGromov + 120)) : 0} cx={960} cy={420} color="#FFF1C1" /> : null}
          <Confetti f={f} from={tGromov + 10} dur={360} n={110} />
          <Flash f={f} at={tGromov + 4} d={12} peak={0.5} />
          <Stamp f={f} from={s0 + 10} to={tContest + 60} text="КОНЕЦ АВГУСТА" sub="городской праздник" />
          {f > tWin && f < tGromov ? <Punch f={f} from={tWin + 10} to={tGromov} text="🥁" x={1500} y={300} size={100} /> : null}
        </>
      ) : null}
      {bottleShot ? (
        <>
          <Full bg="#2A1838">
            <Backdrop a="#FFB55E" b="#3B1E54" rays={0.7} f={f} cx={960} cy={380} />
            <BigBottle f={f} x={960} y={1000 + (1 - ramp(f, tName, tName + 20, back)) * 600} s={1.05} name="СОНЯ" rot={-3} />
            <Sparkles f={f} x={500} y={100} w={920} h={700} n={20} />
          </Full>
          <Punch f={f} from={WT('p1f1', 'Соня')} to={tWin} text="«СОНЯ»" x={1480} y={240} size={110} color="#FFD43B" rot={6} />
        </>
      ) : null}
      {crowdShot ? (
        <>
          <Stage c={camC} w={2400}>
            <FairBack f={f} spot={1} />
            <Crowd f={f} y={830} n={20} x0={-160} dx={130} s={0.9} clap={f > tClap ? 1 : 0} seed={7} skip={[7, 9]} />
            <P id="fc-s" kind="teenF" look={LOOKS.sonya14} x={860} y={1010} s={0.6} f={f} seed={2}
              pose={f > tClap ? {armL: -150 + Math.sin(f * 0.6) * 10, elbowL: -40, armR: 150 - Math.sin(f * 0.6) * 10, elbowR: 40} : {armL: -20, armR: 20}}
              face={{lookY: lookAtIlya ? 0 : -0.7, lookX: lookAtIlya ? 0.9 : 0.1, turn: lookAtIlya ? 0.4 : 0, smile: 0.8, happyEyes: f > tMine && f < tName ? 0.8 : 0, blushK: 0.6}} />
            <P id="fc-i" kind="teenM" look={LOOKS.ilya14} x={1160} y={1010} s={0.6} f={f} seed={5}
              pose={f > tClap ? {armL: -150 + Math.sin(f * 0.8) * 16, elbowL: -40, armR: 150 - Math.sin(f * 0.8) * 16, elbowR: 40} : {armL: -10, armR: 10}}
              face={{lookY: -0.6, smile: ilyaFade ? -0.2 : 0.8, sad: ilyaFade ? 0.9 : 0.3, tears: f > tIlya ? 0.35 : 0, happyEyes: f > tIlya && !ilyaFade ? 0.6 : 0}} />
          </Stage>
          <Confetti f={f} from={tGromov + 10} dur={500} n={80} />
        </>
      ) : null}
      <Blink f={f} at={tMine} />
      <Blink f={f} at={tName} />
      <Blink f={f} at={tWin} />
    </div>
  );
};

/* ============================== АВТОБУС И ПИСЬМО ============================== */
const Bus: React.FC<{f: number}> = ({f}) => {
  const s0 = M('bus.start');
  const tForever = WT('p1e1', 'Насовсем');
  const tGive = M('bus.give');
  const tPromise = L('p1e3').s;
  const tGo = M('bus.bus_go');
  const tHide = WT('p1e4', 'И');
  const tBoxClose = WT('p1e4', 'так');
  const tYears = WT('p1e4', 'только');
  const tReveal = M('bus.reveal');
  const tInside = WT('p1e5', 'Внутри');
  const tRecipe = WT('p1e5', 'рецепт');
  const tEnd = M('bus.end');
  const BS = 0.5;
  const IX = 820;
  const DX = 1040;
  const hI = head('teenM', IX, 880, BS);
  const hD = head('teenM', DX, 880, BS);
  const busX = f < tPromise - 40 ? 3300 : f < tGo ? 3300 - ramp(f, tPromise - 40, tGo - 6, easeOut) * 2200 : 1100 - Math.pow(Math.max(0, f - tGo - 30) / 60, 2) * 900;
  const ilyaIn = f > tGo + 10;
  const cam = useCam(
    f,
    {x: 860, y: 700, z: 1.7},
    [
      {t: tForever, d: 30, v: {x: hI.x, y: hI.y + 30, z: 4.2}},
      {t: tGive, d: 0, v: {x: 930, y: 720, z: 2.6}},
      {t: tPromise, d: 16, e: whip, v: {x: hD.x, y: hD.y + 30, z: 4.2}},
      {t: tGo, d: 40, v: {x: 900, y: 620, z: 1.2}},
      {t: tGo + 60, d: 120, v: {x: 700, y: 620, z: 1.25}},
    ],
    [],
    4,
    'bs',
  );
  const handoff = f > tPromise + 10;
  const camN = useCam(f, {x: FLAT.closetX - 40, y: 640, z: 1.7}, [{t: tHide + 1, d: 300, v: {x: FLAT.closetX, y: 620, z: 1.9}}], [], 3, 'bsN');
  const lid = ramp(f, tBoxClose - 20, tBoxClose);
  const closet = 1 - ramp(f, tYears - 20, tYears + 10);
  const year = Math.min(2025, 2015 + Math.floor(ramp(f, tYears, tReveal - 4, (x) => x) * 10.99));
  const face = (
    <g>
      <defs>
        <clipPath id="bus-win">
          <rect x={-49} y={-59} width={98} height={118} rx={8} />
        </clipPath>
      </defs>
      <g clipPath="url(#bus-win)">
        <rect x={-49} y={-59} width={98} height={118} fill="#9CC0DD" />
        <P id="bs-face" kind="teenM" look={LOOKS.ilya14} x={0} y={135} s={0.34} f={f} seed={5} face={{lookX: 0.9, turn: 0.5, sad: 1, smile: -0.2, tears: 0.6}} />
      </g>
    </g>
  );
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Shot f={f} a={s0} b={tHide}>
        <Stage c={cam}>
          <BusStop f={f} busX={busX} busOn={f > tPromise - 40} face={ilyaIn ? face : undefined} />
          {!ilyaIn ? (
            <P id="bs-i" kind="teenM" look={{...LOOKS.ilya14, backpack: true}} x={IX} y={880} s={BS} f={f} spk={['ILYA']} seed={5}
              hold={!handoff && f > tGive - 30 ? 'envelope' : null} pose={!handoff && f > tGive - 30 ? {armR: 70, elbowR: 20} : {armL: -8, armR: 8}}
              face={{lookX: f > tGive ? 0.8 : -0.6, turn: f > tGive ? 0.4 : -0.3, sad: 0.8, smile: -0.1, lookY: f < tGive && f > tForever ? 0.6 : 0}} />
          ) : null}
          {f > tGive - 60 ? (
            <P id="bs-d" kind="teenM" look={LOOKS.den14} x={DX} y={880} s={BS} f={f} spk={['DEN']} seed={7}
              hold={handoff ? 'envelope' : null} holdSide="L"
              pose={f > tGo + 40 ? {armR: 150 + Math.sin(f * 0.3) * 20, elbowR: 20, armL: -40, elbowL: -60} : handoff ? {armL: -50, elbowL: -60} : {armL: -10, armR: 10}}
              face={{lookX: f > tGo ? -0.9 : -0.6, turn: -0.3, smile: f > tGo + 40 ? 0.4 : 0.1, browUp: 0.3}} />
          ) : null}
        </Stage>
        <Stamp f={f} from={s0 + 10} to={tForever + 30} text="НА СЛЕДУЮЩЕЕ УТРО" />
      </Shot>
      <Shot f={f} a={tHide} b={tReveal}>
        <Stage c={camN}>
          <FlatBack f={f} mode="night" closet={closet} lamp={0.6} />
          <Box2015 x={FLAT.closetX - 10} y={FLAT.floor - 40} s={0.6} lid={1 - lid} />
          {f < tBoxClose + 10 ? <BigEnvelopeSmall f={f} x={FLAT.closetX - 10} y={FLAT.floor - 120 + ramp(f, tHide + 20, tBoxClose - 20) * 60} /> : null}
          <P id="bs-dn" kind="teenM" look={LOOKS.den14} x={FLAT.closetX - 260} y={FLAT.floor} s={1.0} f={f} seed={7}
            pose={{armR: 110 - lid * 40, elbowR: -30, armL: -20, tilt: 10}} face={{lookX: 0.8, lookY: 0.6, turn: 0.4, smile: -0.2, browKnit: 0.6}} />
        </Stage>
        {f > tYears ? (
          <div style={{position: 'absolute', left: 0, right: 0, top: 380, textAlign: 'center', fontFamily: 'Rubik', fontWeight: 900, fontSize: 200, color: '#FFFFFF', textShadow: '0 10px 0 #E0882A', opacity: ramp(f, tYears, tYears + 10)}}>
            {year}
          </div>
        ) : null}
      </Shot>
      <Shot f={f} a={tReveal}>
        <Full bg="#120C08">
          <Backdrop a="#5A3A1A" b="#0A0604" rays={ramp(f, tRecipe, tRecipe + 20)} f={f} cx={960} cy={520} />
          <g transform={`translate(${jolt(f, tRecipe, 10).x} ${jolt(f, tRecipe, 10).y})`}>
            <BigEnvelope f={f} x={960} y={520} s={1.25 + ramp(f, tReveal, tEnd) * 0.15} glow={Math.max(ramp(f, tInside - 60, tInside, (x) => x) * 0.35, ramp(f, tRecipe - 10, tRecipe + 10))} />
          </g>
          <Sparkles f={f} x={400} y={200} w={1120} h={600} n={20} k={ramp(f, tRecipe, tRecipe + 20)} />
        </Full>
        <EndCard f={f} from={tEnd} next={2} />
      </Shot>
      <Blink f={f} at={tHide} />
      <Dip f={f} at={tReveal} d={10} />
    </div>
  );
};

/** Маленький конверт в сцене */
const BigEnvelopeSmall: React.FC<{f: number; x: number; y: number}> = ({f, x, y}) => <BigEnvelope f={f} x={x} y={y} s={0.18} rot={-8} />;

export const P1: Record<string, React.FC<{f: number}>> = {
  hook: Hook,
  steps: Steps,
  bottle: Bottle,
  boys: Boys,
  summer: Summer,
  fair: Fair,
  bus: Bus,
};

// подавить «неиспользуемые» для служебных импортов
void Vignette; void CrookedSun; void clamp; void mix; void W;
