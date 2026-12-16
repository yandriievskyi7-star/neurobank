import React from 'react';
import {VERT, V1} from '../vert';
import {back, clamp, easeOut, ramp, rnd, whip} from '../anim';
import {Flash} from '../components/Overlays';
import {Bokeh, FocusLines, Grade, Hearts, LightLeak, Rewind, Snow, Sparkles} from '../components/Fx';
import {BigBottle, Caption, Cat, FlavorPop, Panel} from '../components/Inserts';
import {Backdrop, Burst, DriftGlasses, MiniBottle, TearDrop, ThrowArc} from '../components/Props';
import {CrookedSun, EndCard, Punch, Stamp, TitleCard} from '../components/Text';
import {walkPose} from '../components/Person';
import {LOOKS} from '../cast';
import {HAND, RUBIK, SANS} from '../fonts';
import {YardBack, SunHaze, YARD} from '../sets/Yard';
import {CAFE, CafeBack, CafeCounter, Glass} from '../sets/Cafe';
import {BillboardStreet, EventHall, Flashes, Headline} from '../sets/City';
import {Crowd} from '../sets/Town';
import {L, M, TL, WT} from '../tl';
import {Full, Shot, Stage, useCam} from './common';
import {Blink, Dip, MiniSvg, P, head, jolt} from './kit';

const CS = CAFE.s;
const IX = 1700;
const SX = 1180;
const SY = 990;
const DX = 760;
const G = YARD.ground;

/** Трещины по экрану (div) */
const Cracks: React.FC<{k: number}> = ({k}) => {
  if (k <= 0) return null;
  const rays = Array.from({length: 11}).map((_, i) => {
    const a = (i / 11) * Math.PI * 2 + rnd(i, 3) * 0.4;
    let d = `M 960 540`;
    let x = 960, y = 540;
    for (let j = 0; j < 5; j++) {
      const r = 140 + j * 160;
      x = 960 + Math.cos(a + (rnd(i * 7 + j, 4) - 0.5) * 0.3) * r;
      y = 540 + Math.sin(a + (rnd(i * 7 + j, 4) - 0.5) * 0.3) * r;
      d += ` L ${x.toFixed(0)} ${y.toFixed(0)}`;
    }
    return d;
  });
  return (
    <svg width={1920} height={1080} style={{position: 'absolute', inset: 0}}>
      {rays.map((d, i) => <path key={i} d={d} stroke="#FFFFFF" strokeWidth={4} fill="none" opacity={0.85} strokeDasharray={1200} strokeDashoffset={1200 * (1 - k)} />)}
      {[160, 330, 520].map((r) => <circle key={r} cx={960} cy={540} r={r} fill="none" stroke="#FFFFFF" strokeWidth={3} opacity={0.6 * k} strokeDasharray="40 30" />)}
    </svg>
  );
};

/** Кольцо (SVG) */
const Ring: React.FC<{x: number; y: number; s?: number}> = ({x, y, s = 1}) => (
  <g transform={`translate(${x} ${y}) scale(${s})`}>
    <ellipse cx={0} cy={0} rx={70} ry={26} fill="none" stroke="#E9C46A" strokeWidth={14} />
    <path d="M -20 -30 L 0 -60 L 20 -30 L 0 -18 Z" fill="#DFF3FF" stroke="#9BD3F5" strokeWidth={3} />
    <circle cx={-6} cy={-42} r={4} fill="#FFFFFF" />
  </g>
);

/* ============================== РЕКАП ============================== */
const Recap: React.FC<{f: number}> = ({f}) => {
  const tPuddle = WT('p3r1', 'А');
  const tTitle = M('recap.title');
  const cam = useCam(f, {x: CAFE.door, y: head('adultM', CAFE.door, CAFE.floor, CS).y + 90, z: 3.0}, [{t: 0, d: tPuddle, v: {z: 3.4}}], [], 3, 'r3');
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Shot f={f} a={0} b={tPuddle}>
        <Stage c={cam}>
          <CafeBack f={f} mode="morning" door={1} />
          <P id="r3-d" kind="adultM" look={LOOKS.den24} x={CAFE.door} y={CAFE.floor} s={CS} f={f} seed={7} face={{browKnit: 1, smile: -0.5, lookX: 0.8, turn: 0.3}} />
        </Stage>
        <div style={{position: 'absolute', inset: 0, background: 'rgba(20,10,30,0.25)'}} />
      </Shot>
      <Shot f={f} a={tPuddle}>
        <Full bg="#D9B48A">
          <rect x={0} y={0} width={1920} height={1080} fill="#D9B48A" />
          {Array.from({length: 20}).map((_, i) => <rect key={i} x={i * 100} y={0} width={4} height={1080} fill="#000" opacity={0.08} />)}
          <g transform={`translate(960 520) scale(${1 + ramp(f, tPuddle, tTitle + 60) * 0.25})`}>
            <path d="M -520 0 C -540 -200 -260 -300 0 -260 C 300 -320 560 -160 520 40 C 500 240 200 300 -40 260 C -320 300 -500 200 -520 0 Z" fill="#FFE36E" opacity={0.85} />
            {/* «десять лет» в отражении */}
            <g opacity={0.55}>
              <g transform="translate(-260 -40) rotate(-10)">
                <rect x={-110} y={-80} width={220} height={170} fill="#FFFFFF" />
                <CrookedSun x={0} y={0} r={50} />
              </g>
              <g transform="translate(40 60) rotate(8)">
                <rect x={-110} y={-80} width={220} height={170} fill="#FFFFFF" />
                <text x={0} y={20} textAnchor="middle" fontFamily={RUBIK} fontWeight={900} fontSize={50} fill="#E8590C">
                  СОНЯ
                </text>
              </g>
              <g transform="translate(300 -60) rotate(-4)">
                <rect x={-110} y={-80} width={220} height={170} fill="#FFFFFF" />
                <text x={0} y={20} textAnchor="middle" fontFamily={HAND} fontWeight={700} fontSize={60} fill="#2B3A67">
                  2015
                </text>
              </g>
            </g>
            {Array.from({length: 9}).map((_, i) => (
              <path key={i} d={`M ${-380 + i * 90} ${-120 + (i % 3) * 110} l ${40 + (i % 2) * 20} -30 l 16 ${50 + (i % 3) * 10} Z`} fill="#F0FAFF" opacity={0.9} />
            ))}
          </g>
        </Full>
        <TitleCard f={f} from={tTitle} to={M('confront.start') - 2} part={3} title={TL.title} />
      </Shot>
      <Blink f={f} at={tPuddle} />
    </div>
  );
};

/* ============================== ВСЁ ВСКРЫЛОСЬ ============================== */
const Confront: React.FC<{f: number}> = ({f}) => {
  const s0 = M('confront.start');
  const tS = L('p3c2').s;
  const tD = L('p3c3').s;
  const tI = M('confront.ilya');
  const tToldW = WT('p3c4', 'сказал');
  const tSil = M('confront.silence');
  const tAsk = M('confront.ask');
  const tBreak = M('confront.break');
  const tSoft = WT('p3c7', 'Ты');
  const tGive = WT('p3c7', 'Я');
  const tCol = M('confront.collapse');
  const tRuin = WT('p3c8', 'развалились');
  const hD = head('adultM', DX, CAFE.floor, CS);
  const hS = head('adultF', SX, SY, 0.98);
  const hI = head('adultM', IX, CAFE.floor, CS);
  const CU = (h: {x: number; y: number}, z = 4.2) => ({x: h.x, y: h.y + 40, z});
  const cam = useCam(
    f,
    CU(hD, 3.6),
    [
      {t: tS, d: 16, e: whip, v: CU(hS, 4.2)},
      {t: tD, d: 14, e: whip, v: CU(hD, 4.4)},
      {t: tI, d: 18, e: whip, v: CU(hI, 4.2)},
      {t: tSil, d: 0, v: {x: 1230, y: 600, z: 1.2}},
      {t: tSil + 1, d: 200, v: {z: 1.35}},
      {t: tAsk, d: 0, v: CU(hS, 4.6)},
      {t: tBreak, d: 14, e: whip, v: CU(hD, 4.6)},
      {t: tSoft, d: 60, v: CU(hD, 5.2)},
      {t: tCol, d: 0, v: {x: SX + 160, y: CAFE.counterTop - 20, z: 5.5}},
    ],
    [{t: tD, amp: 14, d: 18}, {t: tBreak, amp: 18, d: 20}],
    3,
    'cn',
  );
  const ring = f > tCol + 30;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Stage c={cam}>
        <CafeBack f={f} mode="morning" />
        <P id="cn-i" kind="adultM" look={LOOKS.ilya24} x={IX} y={CAFE.floor} s={CS} f={f} spk={['ILYA']} seed={5}
          face={{lookX: -0.8, turn: -0.3, sad: f > tI ? 0.6 : 0.3, smile: -0.1, browKnit: f > tI && f < tSil ? 0.4 : 0, lookY: f > tSil ? 0.4 : 0}} />
        <CafeCounter f={f} items={ring ? <Ring x={SX + 160} y={CAFE.counterTop - 30} s={0.45} /> : null} />
        <P id="cn-d" kind="adultM" look={LOOKS.den24} x={DX} y={CAFE.floor} s={CS} f={f} spk={['DEN']} seed={7}
          pose={f > tD && f < tI ? {armR: 130, elbowR: 20} : f > tBreak && f < tSoft ? {armR: 150, elbowR: 30, armL: -150, elbowL: -30} : {armL: -20, armR: 20}}
          face={{
            lookX: f > tI && f < tSil ? 0.9 : 0.8, turn: 0.3, browKnit: f < tSoft ? 1 : 0.2, smile: f < tSoft ? -0.6 : -0.2,
            sad: f > tSoft ? 0.8 : 0, lookY: f > tGive ? 0.7 : 0, eyeWide: f > tI && f < tSil ? 0.7 : 0,
          }} />
        <P id="cn-s" kind="adultF" look={LOOKS.sonya24} x={SX} y={SY} s={0.98} f={f} spk={['SONYA_D']} seed={2}
          pose={ring ? {armR: 40, elbowR: -60} : f > tCol ? {armR: 60, elbowR: -10} : {armL: -20, armR: 20}}
          face={{
            lookX: f > tI && f < tAsk ? 0.8 : -0.8, turn: f > tI && f < tAsk ? 0.3 : -0.3, tears: 0.8, browKnit: f > tS && f < tI ? 0.8 : 0,
            smile: -0.4, eyeWide: f > tAsk && f < tBreak ? 0.7 : 0, sad: f > tCol ? 1 : 0.3, browUp: f > tAsk ? 0.8 : 0.3,
          }} />
      </Stage>
      {f > tToldW && f < tSil ? (
        <Panel f={f} at={tToldW} out={tSil} x={1160} y={110} w={640} h={440} rot={3}>
          <Grade sepia={0.6} sat={0.8}>
            <MiniSvg vb={`${500} ${G - 300} 420 300`}>
              <YardBack f={f} mode="evening" />
              <P id="cn-fd" kind="teenM" look={LOOKS.den14} x={620} y={G} s={0.48} f={f} seed={7} pose={{armR: 120, elbowR: 40}} face={{smile: 0.8, happyEyes: 1, mouth: 0.6, lookX: 0.8, turn: 0.3}} />
              <P id="cn-fi" kind="teenM" look={LOOKS.ilya14} x={780} y={G} s={0.48} f={f} seed={5} face={{sad: 1, tears: 0.8, lookY: 0.9, smile: -0.3}} />
            </MiniSvg>
          </Grade>
        </Panel>
      ) : null}
      {f > tI + 30 && f < tSil ? <Caption f={f} at={WT('p3c4', 'И')} text="она посмеялась" x={1240} y={560} size={50} /> : null}
      {f > tSoft + 50 && f < tGive ? (
        <Panel f={f} at={tSoft + 50} out={tGive} x={1180} y={120} w={600} h={420} rot={-3}>
          <Grade sepia={0.45}>
            <MiniSvg vb="980 620 260 190">
              <YardBack f={f} mode="summer" />
              <P id="cn-fs" kind="teenF" look={LOOKS.sonya14} x={1090} y={G} s={0.48} f={f} seed={2} face={{heartEyes: 1, smile: 0.9, blushK: 1, lookX: -0.8, turn: -0.4}} />
            </MiniSvg>
          </Grade>
        </Panel>
      ) : null}
      <Cracks k={ramp(f, tRuin, tRuin + 30)} />
      {f > tRuin ? <div style={{position: 'absolute', inset: 0, background: '#000', opacity: ramp(f, tRuin + 30, M('threat.start')) * 0.4}} /> : null}
      <Flash f={f} at={tBreak} d={10} peak={0.3} color="#FF4040" />
      <Blink f={f} at={tSil} />
    </div>
  );
};

/* ============================== УГРОЗА ============================== */
const Threat: React.FC<{f: number}> = ({f}) => {
  const s0 = M('threat.start');
  const tPres = WT('p3t1', 'Послезавтра');
  const tTruth = WT('p3t1', 'Скажешь');
  const tHalf = WT('p3t1', 'А');
  const tLeave = M('threat.leave');
  const tMoney = WT('p3t2', 'Я');
  const hD = head('adultM', SX - 150, CAFE.floor, CS);
  const hS = head('adultF', SX, SY, 0.98);
  const cam = useCam(
    f,
    {x: (hD.x + hS.x) / 2, y: hD.y + 80, z: 3.2},
    [
      {t: tTruth, d: 16, e: whip, v: {x: hD.x - 10, y: hD.y + 60, z: 4.8}},
      {t: tLeave, d: 0, v: {x: hS.x, y: hS.y + 40, z: 4.4}},
    ],
    [{t: tLeave + 30, amp: 12, d: 18}],
    3,
    'th',
  );
  const gone = f > tLeave;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Stage c={cam}>
        <CafeBack f={f} mode="morning" door={f > tLeave && f < tLeave + 40 ? 1 - ramp(f, tLeave + 20, tLeave + 32) : 0} />
        <CafeCounter f={f} />
        {!gone ? (
          <P id="th-d" kind="adultM" look={LOOKS.den24} x={SX - 150} y={CAFE.floor} s={CS} f={f} spk={['DEN']} seed={7}
            pose={{tilt: 8, armR: 40, elbowR: -100}} face={{lookX: 0.8, turn: 0.4, browKnit: 0.6, smile: 0.25, lookY: 0.3}} />
        ) : null}
        <P id="th-s" kind="adultF" look={LOOKS.sonya24} x={SX} y={SY} s={0.98} f={f} seed={2}
          face={{lookX: gone ? 0.2 : -0.7, turn: -0.2, tears: 0.6, browKnit: gone ? 0.6 : 0.2, smile: -0.4, lookY: gone ? 0.5 : -0.2}} />
      </Stage>
      <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 40% 40%, rgba(0,0,0,0) 30%, rgba(120,0,0,0.45) 100%)', opacity: gone ? 0.3 : 1}} />
      <Panel f={f} at={tPres} out={tTruth} x={1200} y={110} w={600} h={380} rot={3}>
        <div style={{width: '100%', height: '100%', background: '#1B1530', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center'}}>
          <div style={{fontFamily: RUBIK, fontWeight: 900, fontSize: 56, color: '#FFD43B'}}>ПРЕЗЕНТАЦИЯ</div>
          <div style={{fontFamily: SANS, fontWeight: 800, fontSize: 36, color: '#FFFFFF', marginTop: 10}}>«Соня» · через 2 дня</div>
          <div style={{fontFamily: SANS, fontWeight: 700, fontSize: 28, color: '#BBB', marginTop: 10}}>пресса · ТВ · 500 гостей</div>
        </div>
      </Panel>
      <Panel f={f} at={tHalf} out={tLeave} x={1240} y={120} w={520} h={420} rot={-3}>
        <svg width="100%" height="100%" viewBox="0 0 520 420" style={{background: '#FFFFFF'}}>
          <text x={260} y={70} textAnchor="middle" fontFamily={RUBIK} fontWeight={900} fontSize={40} fill="#222">
            ДОЛЯ В КОМПАНИИ
          </text>
          <circle cx={260} cy={240} r={130} fill="#E9ECEF" />
          <path d="M 260 240 L 260 110 A 130 130 0 0 1 260 370 Z" fill="#E8590C" />
          <text x={330} y={255} textAnchor="middle" fontFamily={RUBIK} fontWeight={900} fontSize={50} fill="#FFFFFF">
            50%
          </text>
        </svg>
      </Panel>
      {f > tMoney ? (
        <>
          <Panel f={f} at={tMoney + 20} x={1260} y={140} w={520} h={360} rot={3}>
            <div style={{width: '100%', height: '100%', background: '#FFF4D6', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center'}}>
              <div style={{fontFamily: RUBIK, fontWeight: 900, fontSize: 120, color: '#E8590C'}}>10 ЛЕТ</div>
              <div style={{fontFamily: HAND, fontWeight: 700, fontSize: 54, color: '#2B3A67'}}>и все сбережения</div>
            </div>
          </Panel>
        </>
      ) : null}
      {f > tLeave && f < tLeave + 90 ? <Punch f={f} from={tLeave + 26} to={tLeave + 90} text="ДЗЫНЬ" x={500} y={250} size={80} color="#FFD43B" font="Caveat" /> : null}
    </div>
  );
};

/* ============================== СЕКРЕТ: соль ============================== */
const Secret: React.FC<{f: number}> = ({f}) => {
  const s0 = M('secret.start');
  const tClose = WT('p3s1', 'закрыл');
  const tStand = WT('p3s1', 'встал');
  const tLemons = WT('p3s1', 'Лимоны');
  const tMint = WT('p3s1', 'мята');
  const tHoney = WT('p3s1', 'мёд');
  const tAs = WT('p3s1', 'всё');
  const tSalt = WT('p3s1', 'щепотку');
  const tQ = M('secret.salt');
  const tTears = WT('p3s3', 'Как');
  const tFlash = WT('p3s3', 'Я');
  const tPlace = WT('p3s3', 'Чтобы');
  const tNoAsk = M('secret.noask');
  const tDoubt = M('secret.doubt');
  const tHonest = WT('p3s5', 'Честно');
  const tAlmost = WT('p3s5', 'Я');
  const hI = head('adultM', IX, CAFE.floor, CS);
  const hS = head('adultF', SX + 120, SY, 0.98);
  const camN = useCam(
    f,
    {x: 1150, y: 560, z: 1.0},
    [
      {t: s0, d: Math.max(1, tStand - s0 - 10), v: {x: 1250, y: 590, z: 1.3}},
      {t: tStand, d: 40, v: {x: (hI.x + hS.x) / 2, y: hI.y + 120, z: 2.4}},
      {t: tQ, d: 16, e: whip, v: {x: hS.x, y: hS.y + 40, z: 4.4}},
      {t: L('p3s3').s, d: 16, e: whip, v: {x: hI.x, y: hI.y + 40, z: 4.4}},
      {t: tNoAsk, d: 0, v: {x: hI.x - 40, y: hI.y + 50, z: 4.6}},
      {t: tNoAsk + 1, d: 240, v: {x: (hI.x + hS.x) / 2, y: hI.y + 100, z: 2.8}},
    ],
    [],
    3,
    'sc',
  );
  const ingredients = f >= tLemons && f < tQ;
  const flash = f >= tFlash && f < tPlace + 110;
  const tPlaceEnd = tPlace + 110;
  const sipping = f >= tPlaceEnd && f < tNoAsk;
  const walk = f >= tDoubt;
  // флешбэк: Илья прячется за деревом, потом ставит бутылку
  const yardSeat = {x: 1255, y: 830};
  const iWalk = ramp(f, tPlace - 10, tPlace + 50, (x) => x);
  const iBack = ramp(f, tPlace + 62, tPlace + 100, (x) => x);
  const ilyaX = f < tPlace - 10 ? 1060 : f < tPlace + 60 ? 1060 + iWalk * 260 : 1320 - iBack * 300;
  const camF = useCam(f, {x: 1150, y: 740, z: 2.6}, [{t: tPlace - 10, d: 60, v: {x: 1260, y: 760, z: 3.0}}], [], 3, 'scf');
  const camW = useCam(f, {x: 1250, y: 600, z: 1.2}, [{t: tHonest, d: 30, v: {x: 1250, y: 720, z: 2.6}}], [], 3, 'scw');
  const hSw = head('adultF', 1250, 940, 0.62);
  return (
    <div style={{position: 'absolute', inset: 0}}>
      {!ingredients && !flash && !walk ? (
        <Stage c={camN}>
          <CafeBack f={f} mode="night" closed={f > tClose} />
          <P id="sc-i" kind="adultM" look={LOOKS.ilya24} x={IX} y={CAFE.floor} s={CS} f={f} spk={['ILYA']} seed={5}
            pose={f < tStand ? {armL: -10, armR: 10} : {armR: 60, elbowR: -70, armL: -40, elbowL: 60}}
            face={{lookX: -0.8, turn: -0.3, smile: f > L('p3s3').s ? 0.5 : 0.2, sad: f > tNoAsk ? 0.2 : 0, blushK: f > tNoAsk ? 0.4 : 0}} />
          <CafeCounter f={f} mode="night" items={f > tStand ? <Glass x={SX + 260} y={CAFE.counterTop - 20} s={0.8} level={sipping ? 0.5 : 0.9} /> : null} />
          <P id="sc-s" kind="adultF" look={LOOKS.sonya24} x={SX + 120} y={SY} s={0.98} f={f} spk={['SONYA_D']} seed={2}
            hold={sipping ? 'glass' : null} pose={sipping ? {armR: 30, elbowR: 150} : {armL: -20, armR: 20}}
            face={{
              lookX: 0.8, turn: 0.3, eyeWide: f > tQ && f < L('p3s3').s ? 0.8 : 0, browUp: 0.6, o: f > tQ && f < tQ + 40 ? 0.5 : 0,
              tears: sipping ? 1 : 0.3, smile: sipping ? 0.6 : 0.1, blink: sipping && f < tPlaceEnd + 60 ? 1 : undefined,
            }} />
          <rect x={-300} y={-200} width={3000} height={1400} fill="#1A1440" opacity={0.15} />
        </Stage>
      ) : null}
      {ingredients ? (
        <>
          <Full bg="#3A2416">
            <Backdrop a="#6B4A32" b="#1E120A" />
            <rect x={0} y={640} width={1920} height={440} fill="#5A3A26" />
            <Glass x={960} y={760} s={3.2} level={0.25 + ramp(f, tLemons, tSalt) * 0.6} />
            {f > tSalt ? (
              <g>
                <g transform={`translate(1180 ${260 + Math.sin(f * 0.1) * 6})`}>
                  <ellipse cx={0} cy={0} rx={60} ry={36} fill="#F8DCC6" />
                  <ellipse cx={-30} cy={20} rx={30} ry={18} fill="#F8DCC6" />
                </g>
                {Array.from({length: 18}).map((_, i) => {
                  const t = ((f - tSalt) * 4 + i * 23) % 260;
                  return <rect key={i} x={1160 + rnd(i, 4) * 40 - t * 0.3} y={300 + t} width={6} height={6} fill="#FFFFFF" transform={`rotate(45 ${1163 + rnd(i, 4) * 40} ${303 + t})`} />;
                })}
                <Sparkles f={f} x={1050} y={260} w={260} h={300} n={14} />
              </g>
            ) : null}
          </Full>
          <FlavorPop f={f} at={tLemons} x={330} y={260} kind="lemon" label="ЛИМОНЫ" />
          <FlavorPop f={f} at={tMint} x={330} y={620} kind="mint" label="МЯТА" />
          <FlavorPop f={f} at={tHoney} x={1590} y={620} kind="honey" label="МЁД" />
          <FlavorPop f={f} at={tSalt + 20} x={1590} y={250} kind="salt" label="СОЛЬ?!" />
          {f > tAs && f < tSalt ? <Caption f={f} at={tAs} text="всё как в письме" x={760} y={120} size={56} /> : null}
        </>
      ) : null}
      {flash ? (
        <>
          <Grade sepia={0.3} sat={1.15}>
            <Stage c={camF}>
              <YardBack f={f} mode="summer" />
              <P id="scf-s" kind="teenF" look={LOOKS.sonya14} x={yardSeat.x} y={yardSeat.y} s={0.48} f={f} sit seed={2}
                pose={{armL: 22, elbowL: 150, armR: -22, elbowR: -150, headTilt: 9}} face={{lookY: 0.9, sad: 1, tears: 1, smile: -0.5, blink: 0.4}} />
              {f > tPlace + 40 ? <MiniBottle x={yardSeat.x + 70} y={828} s={0.32} /> : null}
              <P id="scf-i" kind="teenM" look={LOOKS.ilya14} x={ilyaX} y={G} s={0.48} f={f} seed={5} sticky flip={f > tPlace + 60}
                hold={f < tPlace + 40 ? 'bottle' : null}
                pose={f > tPlace - 10 && f < tPlace + 40 ? {...walkPose(f * 0.18, 10), tilt: 10} : f > tPlace + 60 ? walkPose(f * 0.32, 22, true) : {armR: 20, elbowR: -90}}
                face={{lookX: 0.9, turn: 0.4, sad: 0.6, smile: f > tPlace + 60 ? 0.5 : 0.1, blushK: 0.6}} />
              {f < tPlace - 10 ? (
                <g>
                  {/* дерево-укрытие */}
                  <rect x={1000} y={600} width={60} height={300} fill="#8A5A3A" />
                  <circle cx={1030} cy={560} r={130} fill="#6FA65A" />
                  <circle cx={960} cy={620} r={90} fill="#5E9A4C" />
                </g>
              ) : null}
            </Stage>
          </Grade>
          <LightLeak f={f} k={0.5} />
          <Stamp f={f} from={tFlash + 4} to={tPlace + 60} text="ЛЕТО, 2015" sub="тот самый день" />
          {f > tPlace + 40 ? <Caption f={f} at={tPlace + 40} text="так вот кто…" x={1260} y={200} size={56} /> : null}
          <Rewind f={f} from={tFlash - 12} d={24} />
        </>
      ) : null}
      {walk ? (
        <>
          <Stage c={camW}>
            <BillboardStreet f={f} mode="evening" />
            <P id="scw-s" kind="adultF" look={LOOKS.sonya24} x={1250} y={940} s={0.62} f={f} seed={2}
              pose={f < tHonest ? walkPose(f * 0.18, 12) : {}} face={{lookX: f > tHonest && f < tAlmost ? 0 : -0.2, lookY: f < tHonest ? -0.7 : f > tAlmost ? 0.7 : 0, sad: 0.5, smile: f > tAlmost ? 0.1 : -0.1}} />
          </Stage>
          {f > tHonest ? <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 50% 45%, rgba(0,0,0,0) 30%, rgba(0,0,0,0.6) 100%)'}} /> : null}
          {f > tHonest ? <Punch f={f} from={tHonest} to={tAlmost + 60} text="честно?" x={1450} y={250} size={90} color="#FFFFFF" font="Caveat" /> : null}
          {hSw && null}
        </>
      ) : null}
      <Blink f={f} at={tLemons} />
      <Blink f={f} at={tQ} />
      <Dip f={f} at={tFlash} d={10} color="#FFF4DE" />
      <Dip f={f} at={tPlaceEnd} d={10} color="#FFF4DE" />
      <Dip f={f} at={tDoubt} d={10} />
      {f > tTears && f < tFlash ? (
        <Full>
          <TearDrop f={f} at={tTears} x={1240} y0={200} y1={760} d={34} s={1.4} />
        </Full>
      ) : null}
    </div>
  );
};

/* ============================== ПРЕЗЕНТАЦИЯ ============================== */
const Event: React.FC<{f: number}> = ({f}) => {
  const s0 = M('event.start');
  const tPress = WT('p3e1', 'Сцена');
  const tScreen = WT('p3e1', 'огромный');
  const tDen = L('p3e2').s;
  const tLove = WT('p3e2', 'Любимая');
  const tMic = M('event.mic');
  const tSmile = WT('p3e3', 'улыбнулся');
  const tSpeak = M('event.speak');
  const tNot = WT('p3e4', 'Только');
  const tNotD = WT('p3e4', 'Денис');
  const tGasp = M('event.gasp');
  const tFlashes = WT('p3e5', 'А');
  const tCall = M('event.call');
  const tWho = WT('p3e6', 'Вот');
  const tSalt = WT('p3e6', 'соль');
  const tNever = WT('p3e6', 'Денис');
  const tAfter = M('event.after');
  const tRecipe = WT('p3e7', 'рецепт');
  const tName = WT('p3e7', 'название');
  const tBoss = WT('p3e7', 'директора');
  const ES = 0.55;
  const DXe = 1050;
  const SXe = 1350;
  const hD = head('adultM', DXe, 760, ES);
  const hS = head('adultF', SXe, 760, ES);
  const iWalk = ramp(f, tWho - 20, tWho + 90, easeOut);
  const ilyaX = 2300 - iWalk * 650;
  const ilyaY = 760;
  const hI = head('adultM', ilyaX, ilyaY, ES);
  const cam = useCam(
    f,
    {x: 1200, y: 520, z: 0.85},
    [
      {t: tPress, d: 60, v: {x: 1200, y: 620, z: 1.0}},
      {t: tScreen, d: 60, v: {x: 1200, y: 360, z: 1.4}},
      {t: tDen, d: 0, v: {x: hD.x, y: hD.y + 60, z: 3.4}},
      {t: tLove, d: 40, v: {x: (hD.x + hS.x) / 2, y: hD.y + 90, z: 2.6}},
      {t: tSmile, d: 16, e: whip, v: {x: hD.x, y: hD.y + 30, z: 4.8}},
      {t: tSpeak, d: 0, v: {x: hS.x, y: hS.y + 50, z: 4.0}},
      {t: tNotD, d: 14, e: whip, v: {x: hD.x, y: hD.y + 30, z: 5.2}},
      {t: tGasp, d: 0, v: {x: 1200, y: 560, z: 1.05}},
      {t: tCall, d: 0, v: {x: hS.x, y: hS.y + 50, z: 3.8}},
      {t: tCall + 50, d: 30, e: whip, v: {x: 2200, y: hI.y + 70, z: 3.0}},
      {t: tWho, d: 100, v: {x: 1600, y: hS.y + 70, z: 2.4}},
      {t: tNever, d: 18, e: whip, v: {x: hD.x, y: hD.y + 30, z: 5.0}},
    ],
    [{t: tNotD + 10, amp: 16, d: 20}],
    4,
    'ev',
  );
  const camH = useCam(f, {x: 1300, y: 520, z: 1.15}, [{t: tAfter, d: 420, v: {x: 1380, y: 560, z: 1.4}}], [], 2, 'evh');
  const spotX = f < tCall + 40 ? (f < tSpeak ? DXe : SXe) : f < tWho - 20 ? 2200 : ilyaX;
  const frozen = f > tNotD;
  const mic = f < tMic + 20 ? 'D' : 'S';
  const headlines = f >= tAfter;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      {!headlines ? (
        <>
          <Stage c={cam}>
            <EventHall f={f} screen={f > tNotD + 20 ? 'truth' : 'photo'} spotX={spotX} dim={Math.min(0.72, Math.max(0, (cam.z - 1.6) / 1.6))} />
            <P id="ev-d" kind="adultM" look={LOOKS.den24} x={DXe} y={760} s={ES} f={f} spk={['DEN']} seed={7}
              hold={mic === 'D' ? 'mic' : null} pose={mic === 'D' ? (f > tLove ? {armR: 70, elbowR: 10} : {armR: 30, elbowR: 150}) : {armL: -10, armR: 10}}
              face={{
                lookX: f > tLove ? 0.8 : 0, turn: f > tLove ? 0.3 : 0, smile: frozen ? (f > tNever ? -0.5 : 0.5) : 0.9, happyEyes: f > tSmile && f < tSpeak ? 0.4 : 0,
                eyeWide: frozen && f < tCall ? 1 : 0, lookY: f > tNever ? 0.8 : 0, sad: f > tNever ? 0.6 : 0, browUp: frozen ? 0.9 : 0.3,
              }} />
            <P id="ev-s" kind="adultF" look={LOOKS.sonyaEvent} x={SXe} y={760} s={ES} f={f} spk={['SONYA_D']} seed={2}
              hold={mic === 'S' ? 'mic' : null} holdSide="L" pose={mic === 'S' ? {armL: -30, elbowL: -150} : {armL: -10, armR: 10}}
              face={{lookX: f > tCall + 40 ? 0.9 : f > tSpeak ? 0 : -0.8, turn: f > tCall + 40 ? 0.3 : f > tSpeak ? 0 : -0.3, smile: f > tWho ? 0.6 : 0.2, tears: 0.4, browUp: 0.5}} />
            {f > tCall + 20 ? (
              <P id="ev-i" kind="adultM" look={LOOKS.ilya24} x={ilyaX} y={ilyaY} s={ES} f={f} seed={5} flip
                hold="bottle" pose={iWalk > 0 && iWalk < 1 ? walkPose(f * 0.2, 14) : {armR: 30, elbowR: -100}}
                face={{lookX: 0.8, turn: 0.3, smile: 0.4, blushK: 0.5}} />
            ) : null}
            <Crowd f={f} y={1000} n={20} x0={-100} dx={140} s={1.3} clap={f > tNot ? 0 : 0.3} phones={f > tFlashes ? 0.7 : 0.3} seed={11} color="#1A1530" />
          </Stage>
          <Flashes f={f} from={tFlashes} k={f > tCall ? 0.4 : 1} />
          {f > tPress && f < tDen ? <Flashes f={f} from={tPress} k={0.5} /> : null}
          {f > tSmile && f < tSpeak ? (
            <Panel f={f} at={tSmile + 10} out={tSpeak} x={1220} y={120} w={560} h={400} rot={3}>
              <Grade sepia={0.45}>
                <MiniSvg vb="760 620 220 170">
                  <YardBack f={f} mode="summer" />
                  <P id="ev-fd" kind="teenM" look={LOOKS.den14} x={850} y={G - 62} s={0.48} f={f} sit seed={7} pose={{armL: -40, elbowL: 30, armR: 40, elbowR: -30}} face={{smile: 0.85, browUp: 0.4, lookX: 0.6, turn: 0.3}} />
                </MiniSvg>
              </Grade>
            </Panel>
          ) : null}
          {f > tNotD ? <FocusLines f={f} k={0.5 * (1 - ramp(f, tGasp - 20, tGasp))} /> : null}
          {f > tSalt && f < tNever ? <Punch f={f} from={tSalt} to={tNever} text="СОЛЬ" x={1400} y={260} size={130} color="#FFFFFF" /> : null}
          {f > tSalt && f < tNever ? <Sparkles f={f} x={1150} y={120} w={500} h={300} n={14} /> : null}
          <Stamp f={f} from={s0 + 6} to={tScreen + 60} text="ПРЕЗЕНТАЦИЯ" sub="два дня спустя" />
          {f > tGasp && f < tFlashes ? <div style={{position: 'absolute', inset: 0, background: '#000', opacity: 0.25}} /> : null}
        </>
      ) : (
        <>
          <div style={{position: 'absolute', inset: 0, filter: 'blur(6px) brightness(0.5) saturate(0.8)'}}>
            <Stage c={camH}>
              <EventHall f={f} screen="black" spotX={SXe} />
              <P id="evh-d" kind="adultM" look={LOOKS.den24} x={DXe - 120} y={760} s={ES} f={f} seed={7} pose={{armL: -10, armR: 10}} face={{lookY: 0.8, sad: 0.6, smile: -0.3}} />
              <P id="evh-s" kind="adultF" look={LOOKS.sonyaEvent} x={SXe} y={760} s={ES} f={f} seed={2} hold="mic" holdSide="L" pose={{armL: -30, elbowL: -150}} face={{lookX: 0.8, turn: 0.3, smile: 0.7}} />
              <P id="evh-i" kind="adultM" look={LOOKS.ilya24} x={SXe + 210} y={760} s={ES} f={f} seed={5} flip hold="bottle" pose={{armR: 30, elbowR: -100}} face={{lookX: 0.8, turn: 0.3, smile: 0.5, blushK: 0.5}} />
              <Crowd f={f} y={1000} n={20} x0={-100} dx={140} s={1.3} clap={0.6} phones={0.8} seed={11} color="#1A1530" />
            </Stage>
          </div>
          <Flashes f={f} from={tAfter} k={0.35} />
          <Headline f={f} at={tAfter} x={110} y={VERT.on ? 40 : 90} text="«СОНЯ»: ПРАВДА О ЛЕГЕНДАРНОМ ЛИМОНАДЕ" src="НОВОСТИ · 1 ДЕНЬ НАЗАД" rot={-3} />
          <Headline f={f} at={tRecipe} x={1030} y={VERT.on ? 260 : 150} text="НОВЫЙ РЕЦЕПТ: ЩЕПОТКА СОЛИ" src="БИЗНЕС · 3 НЕДЕЛИ" rot={2} />
          <Headline f={f} at={tName} x={180} y={VERT.on ? 480 : 430} text="ТЕПЕРЬ ЭТО «КРИВОЕ СОЛНЦЕ»" src="РИТЕЙЛ · 1 МЕСЯЦ" rot={2} />
          <Headline f={f} at={tBoss} x={1000} y={VERT.on ? 700 : 480} text="ГРОМОВ ПОКИДАЕТ ПОСТ ДИРЕКТОРА" src="ЭКСКЛЮЗИВ" rot={-2} />
          {f > tName ? (
            <Full>
              <g transform={`translate(960 ${1140 - ramp(f, tName, tName + 20, back) * 200}) rotate(-6)`}>
                <MiniBottle x={0} y={0} s={2.2} />
              </g>
            </Full>
          ) : null}
        </>
      )}
      <Blink f={f} at={tDen} />
      <Blink f={f} at={tSpeak} />
      <Flash f={f} at={tNotD} d={12} peak={0.6} color="#FFFFFF" />
      <Dip f={f} at={tAfter} d={10} />
    </div>
  );
};

/* ============================== ФИНАЛ ============================== */
const Final: React.FC<{f: number}> = ({f}) => {
  const s0 = M('final.start');
  const tNotAlone = WT('p3f1', 'Только');
  const tBottle = M('final.bottle');
  const tAlready = L('p3f3').s;
  const tLast = M('final.last');
  const tSnow = M('final.snow');
  const tSnowball = WT('p3f5', 'тот');
  const tMine = WT('p3f5', 'тоже');
  const tDrift = WT('p3f5', 'Я');
  const tWhat = M('final.what');
  const tEnd = M('final.end');
  const AS = 0.5;
  const SXf = 1205;
  const IXf = 1310;
  const hS = head('adultF', SXf, 830, AS, true);
  const hI = head('adultM', IXf, 830, AS, true);
  const cam = useCam(
    f,
    {x: SXf, y: hS.y + 30, z: 4.4},
    [
      {t: tNotAlone, d: 60, v: {x: (SXf + IXf) / 2, y: hS.y + 60, z: 3.4}},
      {t: tLast, d: 260, v: {x: 1300, y: 560, z: 1.1}},
      {t: tSnow, d: 0, v: {x: hI.x, y: hI.y + 30, z: 4.6}},
      {t: tWhat, d: 0, v: {x: hS.x, y: hS.y + 15, z: 6.0}},
    ],
    [{t: tWhat, amp: 16, d: 20}],
    3,
    'fn',
  );
  const bottleCU = f >= tBottle && f < tAlready;
  const winter = f >= tSnowball && f < tWhat;
  const leaning = f > tAlready + 20;
  const catX = f > tLast + 60 ? Math.max(1450, 1900 - (f - tLast - 60) * 2.5) : 2100;
  const camW = useCam(f, {x: 1450, y: 760, z: 2.2}, [{t: tMine, d: 30, v: {x: 1560, y: 800, z: 3.2}}], [{t: tDrift, amp: 10, d: 16}], 3, 'fnw');
  const pk = {x: 1380, y: G};
  const hP = head('kid', pk.x, pk.y, 0.53);
  const throwAt = tMine + 10;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      {!bottleCU && !winter ? (
        <Stage c={cam}>
          <YardBack f={f} mode="evening" />
          <P id="fn-i" kind="adultM" look={LOOKS.ilya24} x={IXf} y={830} s={AS} f={f} sit spk={['ILYA']} seed={5}
            hold={f < tAlready ? 'bottle' : null} pose={f > tBottle - 30 && f < tAlready ? {armL: -70, elbowL: -10, armR: -4, elbowR: 6} : {armL: 4, elbowL: -6, armR: -4, elbowR: 6}}
            face={{lookX: f > tLast && f < tSnow ? 0 : -0.8, turn: -0.3, smile: f > tSnow ? 0.7 : 0.6, blushK: 0.5, happyEyes: f > tLast && f < tSnow ? 0.6 : 0, browUp: f > tSnow ? 0.6 : 0}} />
          <P id="fn-s" kind="adultF" look={LOOKS.sonya24} x={SXf} y={830} s={AS} f={f} sit spk={['SONYA_D']} seed={2}
            hold={f > tAlready ? 'bottle' : null} pose={{armL: 4, elbowL: -6, armR: -4, elbowR: 6, tilt: leaning && f < tSnow ? 8 : 0, headTilt: leaning && f < tSnow ? 10 : 0}}
            face={{
              lookX: 0.8, turn: 0.3, smile: f > tWhat ? 0 : 0.85, happyEyes: leaning && f < tSnow ? 0.8 : 0, blushK: 0.6,
              eyeWide: f > tWhat ? 1 : 0, o: f > tWhat ? 1 : 0, browUp: f > tWhat ? 1 : 0.3,
            }} />
          <Cat f={f} x={catX} y={f > tLast + 60 && catX > 1480 ? G : 830} s={0.36} walk={catX > 1450 && catX < 2100 ? 1 : 0} flip={catX > 1450} />
          {leaning && f < tSnow ? <Hearts f={f} from={tAlready + 20} x={(hS.x + hI.x) / 2} y={hS.y - 30} n={6} spread={60} dur={120} /> : null}
          <SunHaze k={0.45} color="255,170,120" />
        </Stage>
      ) : null}
      {bottleCU ? (
        <Full bg="#FFB37A">
          <Backdrop a="#FFE3B8" b="#E07A5F" rays={0.6} f={f} cx={960} cy={380} />
          <BigBottle f={f} x={960} y={1010} s={1.15} rot={-3} />
          <Sparkles f={f} x={500} y={100} w={920} h={700} n={16} />
        </Full>
      ) : null}
      {winter ? (
        <>
          <Grade sat={0.8} hue={-8}>
            <Stage c={camW}>
              <YardBack f={f} mode="winter" />
              <DriftGlasses f={f} x={1590} y={G + 6} s={0.45} peek={Math.min(ramp(f, tSnowball, tSnowball + 20), 1 - ramp(f, tDrift + 40, tDrift + 60))} />
              {f > throwAt - 20 && f < throwAt + 20 ? (
                <g transform={`translate(1590 ${G - 60})`}>
                  <path d={`M 0 0 L ${-30 - ramp(f, throwAt - 20, throwAt) * 30} ${-60 + ramp(f, throwAt - 20, throwAt) * 20}`} stroke="#4DABF7" strokeWidth={18} strokeLinecap="round" />
                </g>
              ) : null}
              <P id="fnw-p" kind="kid" look={LOOKS.pashka} x={pk.x} y={pk.y} s={0.53} f={f} seed={6}
                pose={f > throwAt + 22 ? {tilt: -70 * ramp(f, throwAt + 22, throwAt + 34), armL: -120, armR: 120} : {armL: -170, elbowL: 0, armR: 10}}
                hold={f > throwAt + 22 ? null : 'hatPink'} holdSide="L"
                face={f > throwAt + 22 ? {blink: 1, o: 1} : {smile: 0.7, lookX: -0.8, turn: -0.3}} />
              <ThrowArc f={f} at={throwAt} d={22} x0={1570} y0={830} x1={hP.x + 10} y1={hP.y} h={50} r={10} />
              <Burst f={f} at={throwAt + 22} x={hP.x + 10} y={hP.y} />
            </Stage>
            <Snow f={f} o={0.8} />
          </Grade>
          <div style={{position: 'absolute', inset: 0, border: '14px solid rgba(255,255,255,0.15)'}}>
            <div style={{position: 'absolute', right: VERT.on ? 1920 - V1 + 40 : 60, top: 50, fontFamily: 'JBMono', fontWeight: 800, fontSize: VERT.on ? 38 : 46, color: '#FFFFFF'}}>● ПОВТОР · другой ракурс</div>
          </div>
          <Rewind f={f} from={tSnowball - 12} d={24} />
          {f > tDrift ? <Caption f={f} at={tDrift} text="очки из сугроба!" x={1180} y={560} size={56} /> : null}
        </>
      ) : null}
      {f > tWhat ? <FocusLines f={f} k={0.8} /> : null}
      {f > tWhat ? <Punch f={f} from={tWhat} to={tEnd + 6} text="ЧТО?!" x={560} y={220} size={150} color="#FFD43B" rot={-8} /> : null}
      <Stamp f={f} from={s0 + 6} to={tNotAlone + 30} text="ЛЕТО, 2026" sub="те самые ступеньки" />
      <Blink f={f} at={tBottle} />
      <Blink f={f} at={tAlready} />
      <Blink f={f} at={tWhat} />
      <EndCard f={f} from={tEnd + 20} final />
    </div>
  );
};

export const P3: Record<string, React.FC<{f: number}>> = {
  recap: Recap,
  confront: Confront,
  threat: Threat,
  secret: Secret,
  event: Event,
  final: Final,
};
void clamp; void jolt; void Bokeh; void SANS;
