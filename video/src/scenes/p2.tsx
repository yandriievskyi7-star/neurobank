import React from 'react';
import {V, VERT} from '../vert';
import {back, clamp, easeOut, ramp, whip} from '../anim';
import {Svg} from '../components/Cam';
import {Flash} from '../components/Overlays';
import {Bokeh, FocusLines, Grade, Hearts, LightLeak, Sparkles} from '../components/Fx';
import {BigBottle, BigEnvelope, Caption, Panel} from '../components/Inserts';
import {Backdrop, Box2015, Burst, LetterCU, MiniBottle} from '../components/Props';
import {Callout, CrookedSun, EndCard, Punch, Stamp, TitleCard} from '../components/Text';
import {walkPose} from '../components/Person';
import {LOOKS} from '../cast';
import {HAND, RUBIK, SANS} from '../fonts';
import {FlatBack, FLAT} from '../sets/Flat';
import {BusStop} from '../sets/Town';
import {YardBack, YARD} from '../sets/Yard';
import {CAFE, CafeBack, CafeCounter, Glass} from '../sets/Cafe';
import {BillboardStreet, Lab, PhoneCU, PhoneScreen, Shelf, TVStudio} from '../sets/City';
import {L, M, mouthOpen, sec, TL, WT} from '../tl';
import {Full, Shot, Stage, useCam} from './common';
import {Blink, Dip, MiniSvg, P, head, jolt} from './kit';

const AS = 1.08; // масштаб взрослых в квартире
const F = FLAT.floor;

/** Полароид-врезка для рекапа */
const Polaroid: React.FC<{f: number; at: number; out: number; rot: number; children: React.ReactNode; label: string}> = ({f, at, out, rot, children, label}) => {
  if (f < at || f > out) return null;
  const a = ramp(f, at, at + 14, back);
  const o = 1 - ramp(f, out - 8, out);
  return (
    <V x={440} w={1040} k={0.84}>
    <div style={{position: 'absolute', left: 960 - 520, top: 70, width: 1040, height: 760, transform: `rotate(${rot}deg) scale(${0.7 + 0.3 * a})`, opacity: Math.min(1, a * 2) * o, background: '#FFFFFF', padding: '26px 26px 110px', boxShadow: '0 30px 60px rgba(0,0,0,0.5)'}}>
      <div style={{width: '100%', height: '100%', overflow: 'hidden', filter: 'sepia(0.35) saturate(0.9)'}}>{children}</div>
      <div style={{position: 'absolute', left: 0, right: 0, bottom: 22, textAlign: 'center', fontFamily: HAND, fontWeight: 700, fontSize: 60, color: '#2B3A67'}}>{label}</div>
    </div>
    </V>
  );
};

/* ============================== РЕКАП + 10 ЛЕТ СПУСТЯ ============================== */
const Recap: React.FC<{f: number}> = ({f}) => {
  const tDen = WT('p2r1', 'Денис');
  const tIlya = WT('p2r1', 'И');
  const tJump = M('recap.jump');
  const tWed = WT('p2r2', 'Я');
  const tCo = WT('p2r2', 'А');
  const tTitle = M('recap.title');
  const year = Math.min(2025, 2015 + Math.floor(ramp(f, tJump, tJump + 50, (x) => x) * 10.99));
  const hS = head('adultF', 900, F, AS);
  const camW = useCam(f, {x: 960, y: hS.y + 120, z: 2.0}, [{t: tWed, d: 150, v: {z: 2.3}}], [], 3, 'rw');
  return (
    <div style={{position: 'absolute', inset: 0, background: '#2A1F1A'}}>
      <Shot f={f} a={0} b={tJump}>
        <div style={{position: 'absolute', inset: 0, background: 'repeating-linear-gradient(45deg, #5A4636 0 30px, #523F31 30px 60px)'}} />
        <Polaroid f={f} at={0} out={tDen} rot={-4} label="кривое солнышко">
          <MiniSvg vb="0 0 1920 1080" bg="#FFE7A0">
            <Backdrop a="#FFF4C8" b="#F7B955" />
            <BigBottle f={f} x={960} y={1060} s={1.3} />
          </MiniSvg>
        </Polaroid>
        <Polaroid f={f} at={tDen} out={tIlya} rot={3} label="«это я»">
          <MiniSvg vb="700 610 360 260">
            <YardBack f={f} mode="summer" />
            <P id="rc-d" kind="teenM" look={LOOKS.den14} x={850} y={YARD.ground - 62} s={0.48} f={f} sit seed={7} pose={{armL: -40, elbowL: 30, armR: 40, elbowR: -30}} face={{smile: 0.85, browUp: 0.4, lookX: 0.6, turn: 0.3}} />
          </MiniSvg>
        </Polaroid>
        <Polaroid f={f} at={tIlya} out={tJump} rot={-2} label="уехал, не попрощавшись">
          <MiniSvg vb="560 520 720 420">
            <BusStop f={f} busX={980 - (f - tIlya) * 1.5} busOn face={
              <g>
                <rect x={-49} y={-59} width={98} height={118} fill="#9CC0DD" />
                <P id="rc-i" kind="teenM" look={LOOKS.ilya14} x={0} y={135} s={0.34} f={f} seed={5} face={{lookX: 0.9, turn: 0.5, sad: 1, smile: -0.2}} />
              </g>
            } />
          </MiniSvg>
        </Polaroid>
      </Shot>
      <Shot f={f} a={tJump} b={tWed}>
        <div style={{position: 'absolute', inset: 0, background: '#0E0B14', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center'}}>
          <div style={{fontFamily: RUBIK, fontWeight: 900, fontSize: 260, color: '#FFFFFF', textShadow: '0 12px 0 #E0882A', transform: `scale(${1 + ramp(f, tJump, tWed) * 0.08})`}}>{year}</div>
          <div style={{fontFamily: HAND, fontWeight: 700, fontSize: 70, color: '#FFD43B', opacity: ramp(f, tJump + 30, tJump + 44)}}>десять лет спустя</div>
        </div>
      </Shot>
      <Shot f={f} a={tWed} b={tCo}>
        <Stage c={camW}>
          <FlatBack f={f} mode="day" />
          <P id="rw-d" kind="adultM" look={LOOKS.den24} x={1080} y={F} s={AS} f={f} seed={7} pose={{armL: -60, elbowL: 40}} face={{smile: 0.9, lookX: -0.6, turn: -0.3, happyEyes: 0.5}} />
          <P id="rw-s" kind="adultF" look={LOOKS.sonyaBride} x={880} y={F} s={AS} f={f} seed={2} pose={{armR: 30, elbowR: -110}} face={{smile: 0.9, happyEyes: 1, blushK: 0.8, lookX: 0.3}} />
          <Sparkles f={f} x={760} y={300} w={460} h={400} n={14} />
        </Stage>
        <Flash f={f} at={tWed + 40} d={14} peak={0.8} />
        <Stamp f={f} from={tWed + 4} to={tCo} text="2025" sub="я выхожу замуж" />
      </Shot>
      <Shot f={f} a={tCo}>
        <Full bg="#D8E6F0">
          <Backdrop a="#F4FAFF" b="#A9C6DD" />
          {/* конвейер */}
          <rect x={-100} y={700} width={2200} height={40} fill="#5A6475" />
          {Array.from({length: 20}).map((_, i) => <circle key={i} cx={((i * 120 - f * 4) % 2400 + 2400) % 2400 - 200} cy={760} r={22} fill="#3A4250" />)}
          {Array.from({length: 14}).map((_, i) => (
            <MiniBottle key={i} x={((i * 170 + f * 4) % 2400) - 200} y={700} s={1.7} label="СОНЯ" />
          ))}
          <g transform="translate(960 300)">
            <rect x={-420} y={-110} width={840} height={200} rx={20} fill="#FFFFFF" />
            <text x={-200} y={40} fontFamily={RUBIK} fontWeight={900} fontSize={120} fill="#E8590C">
              СОНЯ
            </text>
            <CrookedSun x={-300} y={-6} r={60} />
            <text x={200} y={20} fontFamily={SANS} fontWeight={800} fontSize={40} fill="#555">
              с 2015 года
            </text>
          </g>
        </Full>
        <TitleCard f={f} from={tTitle} to={M('brand.start') - 2} part={2} title={TL.title} />
      </Shot>
      <Blink f={f} at={tJump} />
      <Blink f={f} at={tCo} />
    </div>
  );
};

/* ============================== БРЕНД: полки, билборды, интервью ============================== */
const Brand: React.FC<{f: number}> = ({f}) => {
  const s0 = M('brand.start');
  const tBill = WT('p2b1', 'Наше');
  const tTV = WT('p2b1', 'Денис');
  const tLove = WT('p2b2', 'И');
  const tPretty = L('p2b3').s;
  const tCountry = WT('p2b3', 'Эту');
  const tBelieve = WT('p2b3', 'И');
  const hS = head('adultF', 900, FLAT.sofaY, AS, true);
  const camB = useCam(f, {x: 1250, y: 760, z: 1.3}, [{t: tBill, d: 120, v: {x: 1250, y: 380, z: 1.05}}], [], 3, 'bb');
  const camF = useCam(f, {x: 520, y: 520, z: 1.25}, [{t: tCountry, d: 0, v: {x: hS.x, y: hS.y + 40, z: 3.4}}, {t: tBelieve, d: 100, v: {z: 3.9}}], [], 3, 'bf');
  const tvMouth = mouthOpen(['DEN'], f);
  const studio = <TVStudio f={f} mouth={tvMouth} />;
  const comments = ['как мило 😭', 'вот это любовь', 'хочу так же', 'он идеальный', 'плачу второй раз'];
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Shot f={f} a={s0} b={tBill}>
        <Full>
          <g transform={`translate(${-ramp(f, s0, tBill, (x) => x) * 220} 0) scale(1.15)`}>
            <Shelf f={f} />
          </g>
        </Full>
        <Stamp f={f} from={s0 + 6} to={tBill} text="2025" sub="«Соня» в каждом магазине" />
      </Shot>
      <Shot f={f} a={tBill} b={tTV}>
        <Stage c={camB}>
          <BillboardStreet f={f} />
          {Array.from({length: 6}).map((_, i) => (
            <P key={i} id={`bb-p${i}`} kind={i % 2 ? 'adultF' : 'adultM'} look={i % 2 ? {...LOOKS.sonya24, hair: ['#2E2420', '#C9A15A', '#8A3B1E'][i % 3], top: ['#4C6EF5', '#E64980', '#12B886'][i % 3]} : {...LOOKS.denHome, hair: '#3A2A20', top: ['#495057', '#1C7ED6', '#F08C00'][i % 3]}}
              x={((i * 420 + (f - tBill) * (i % 2 ? 2 : -2)) % 2800 + 2800) % 2800 - 200} y={940} s={0.62} f={f} seed={i} flip={i % 2 === 0}
              pose={walkPose(f * 0.2 + i, 16)} face={{lookY: -0.6, smile: 0.3}} />
          ))}
        </Stage>
      </Shot>
      <Shot f={f} a={tTV} b={tPretty}>
        <Full bg="#1B2A6B">{studio}</Full>
        {f > tLove ? (
          <Full>
            <Hearts f={f} from={tLove} x={1500} y={700} n={10} spread={300} dur={140} />
          </Full>
        ) : null}
      </Shot>
      <Shot f={f} a={tPretty}>
        <Stage c={camF}>
          <FlatBack f={f} mode="evening" lamp={1} tv={studio} />
          <P id="bf-s" kind="adultF" look={LOOKS.sonya24} x={900} y={FLAT.sofaY} s={AS} f={f} sit seed={2}
            pose={{armL: 30, elbowL: -120, armR: -30, elbowR: 120}}
            face={{smile: 0.85, happyEyes: f > tBelieve ? 0.8 : 0, lookX: -0.8, turn: -0.3, blushK: 0.5}} />
        </Stage>
        {f > tCountry ? (
          <div style={{position: 'absolute', inset: 0}}>
            {comments.map((c, i) => {
              const at = tCountry + i * 12;
              if (f < at) return null;
              const a = ramp(f, at, at + 12, back);
              const x = [120, 1380, 160, 1340, 760][i];
              const y = [140, 180, 470, 520, 90][i];
              return (
                <V key={i} x={x} w={c.length * 19 + 80} k={0.85}>
                <div style={{position: 'absolute', left: x, top: VERT.on ? [60, 200, 520, 660, 340][i] : y, transform: `scale(${a})`, background: '#FFFFFF', borderRadius: 30, padding: '14px 26px', fontFamily: SANS, fontWeight: 800, fontSize: 34, color: '#222', boxShadow: '0 10px 24px rgba(0,0,0,0.3)'}}>
                  <span style={{color: '#E64980'}}>♥ </span>
                  {c}
                </div>
                </V>
              );
            })}
          </div>
        ) : null}
      </Shot>
      <Blink f={f} at={tBill} />
      <Blink f={f} at={tTV} />
    </div>
  );
};

/* ============================== ТРЕЩИНЫ: чай, лаборатория, крик, вкус ============================== */
const Cracks: React.FC<{f: number}> = ({f}) => {
  const s0 = M('cracks.start');
  const tTea = WT('p2c1', 'заваривал');
  const tSip = WT('p2c1', 'так');
  const tPour = WT('p2c1', 'вылить');
  const tLab = M('cracks.lab');
  const tMonths = WT('p2c2', 'Технологи');
  const tPhone = WT('p2c2', 'а');
  const tYell = M('cracks.yell');
  const tTaste = M('cracks.taste');
  const tSimilar = WT('p2c4', 'Похожим');
  const tGrew = WT('p2c4', 'Я');
  const SX = 520;
  const DX = 760;
  const hS = head('adultF', SX, F, AS);
  const hD = head('adultM', DX, F, AS);
  const cam = useCam(
    f,
    {x: hS.x, y: hS.y + 40, z: 3.6},
    [
      {t: WT('p2c1', 'За'), d: 30, v: {x: 640, y: 560, z: 1.8}},
      {t: tTea, d: 18, e: whip, v: {x: hD.x, y: hD.y + 60, z: 3.0}},
      {t: tSip, d: 18, e: whip, v: {x: hS.x, y: hS.y + 40, z: 3.8}},
      {t: tPour, d: 30, v: {x: 400, y: 600, z: 1.9}},
    ],
    [],
    3,
    'ct',
  );
  const denTurned = f > tPour - 10;
  const pourK = ramp(f, tPour, tPour + 30);
  const labN = 48 + Math.max(0, Math.floor((f - tMonths) / 5));
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Shot f={f} a={s0} b={tLab}>
        <Stage c={cam}>
          <FlatBack f={f} mode="day" />
          <P id="ct-d" kind="adultM" look={LOOKS.denHome} x={DX - (denTurned ? (f - tPour + 10) * 2 : 0)} y={F} s={AS} f={f} seed={7} flip={denTurned}
            hold={f < tSip ? 'mug' : null} pose={denTurned ? walkPose(f * 0.2, 14) : f < tSip ? {armL: -70, elbowL: -20} : {}}
            face={{smile: 0.9, happyEyes: f > tTea && f < tSip ? 0.8 : 0, lookX: -0.7, turn: -0.3, browUp: 0.4}} />
          <P id="ct-s" kind="adultF" look={LOOKS.sonya24} x={SX - pourK * 260} y={F} s={AS} f={f} seed={2}
            hold={f > tSip ? 'mug' : null} pose={f > tSip ? (f > tPour ? {armL: -80, elbowL: -20, tilt: -8} : {armR: 30, elbowR: 150}) : {}}
            face={{
              lookX: f > tPour ? -0.8 : 0.7, turn: f > tPour ? -0.3 : 0.3, smile: f > tSip + 20 ? -0.6 : 0.4, browKnit: f > tSip + 20 && f < tPour ? 1 : 0,
              o: f > tSip + 20 && f < tPour ? 0.5 : 0, browUp: f < WT('p2c1', 'За') ? 0.8 : 0.2,
            }} />
        </Stage>
        {f > tSip + 20 && f < tPour ? <Punch f={f} from={tSip + 20} to={tPour} text="фу…" x={1300} y={300} size={110} color="#8CE99A" font="Caveat" /> : null}
        {f > tPour ? <Caption f={f} at={tPour + 10} text="прости, фикус" x={180} y={180} size={54} /> : null}
      </Shot>
      <Shot f={f} a={tLab} b={tYell}>
        <Full>
          <Lab f={f} n={labN} grimace={f > tMonths ? (Math.floor((f - tMonths) / 40) % 2 ? 1 : 0.3) : 0} />
        </Full>
        <Stamp f={f} from={tLab + 6} to={tPhone} text="ЛАБОРАТОРИЯ «СОНЯ»" sub="новые вкусы" />
        {f > tPhone ? (
          <Panel f={f} at={tPhone} x={1180} y={120} w={640} h={460} rot={3}>
            <MiniSvg vb="0 0 1920 1080" bg="#5C1F1F">
              <Backdrop a="#E03131" b="#3A0D0D" />
              <P id="ct-dp" kind="adultM" look={LOOKS.den24} x={960} y={1700} s={2.4} f={f} seed={7} hold="phone" pose={{armR: 30, elbowR: 150}} face={{browKnit: 1, smile: -0.6, mouth: 0.4 + Math.abs(Math.sin(f * 0.3)) * 0.4, lookX: 0.3}} />
            </MiniSvg>
          </Panel>
        ) : null}
      </Shot>
      <Shot f={f} a={tYell} b={tTaste}>
        <div style={{position: 'absolute', inset: 0, transform: `translate(${jolt(f, tYell, 18, 30).x}px, ${jolt(f, tYell, 18, 30).y}px)`}}>
          <Full bg="#5C1F1F">
            <Backdrop a="#FF6B6B" b="#3A0D0D" rays={0.8} f={f * 4} cx={960} cy={420} />
            <P id="ct-dy" kind="adultM" look={LOOKS.den24} x={960} y={1760} s={2.7} f={f} spk={['DEN']} seed={7} hold="phone" pose={{armR: 30, elbowR: 150}} face={{browKnit: 1, smile: -0.7, lookX: 0.2, eyeWide: 0.4}} />
          </Full>
        </div>
        <FocusLines f={f} k={0.7} color="#FFE3E3" />
        <Punch f={f} from={WT('p2c3', 'Переделывайте')} to={tTaste} text="ПЕРЕДЕЛЫВАЙТЕ!" x={960} y={200} size={110} color="#FFFFFF" rot={-3} />
      </Shot>
      <Shot f={f} a={tTaste}>
        <Full bg="#1E2230">
          <Backdrop a="#3A4260" b="#141824" />
        </Full>
        <Panel f={f} at={tTaste} x={110} y={90} w={800} h={640} rot={-2} vk={0.6}>
          <MiniSvg vb="0 0 1920 1080" bg="#FFE7A0">
            <Backdrop a="#FFF4C8" b="#F7B955" rays={0.6} f={f} />
            <BigBottle f={f} x={960} y={1060} s={1.25} />
          </MiniSvg>
        </Panel>
        <Panel f={f} at={tTaste + 30} x={1010} y={90} w={800} h={640} rot={2} vk={0.6}>
          <MiniSvg vb="0 0 1920 1080" bg="#D7E3EE">
            <Backdrop a="#F4FAFF" b="#9DB4C8" />
            <BigBottle f={f} x={960} y={1060} s={1.25} name="СОНЯ" sun={0} tint="#F4E7A8" />
          </MiniSvg>
        </Panel>
        <Caption f={f} at={tTaste + 10} text="тогда" x={170} y={660} size={60} rot={-4} />
        <Caption f={f} at={tTaste + 40} text="сейчас" x={1080} y={660} size={60} rot={3} />
        {f > tSimilar ? <Punch f={f} from={tSimilar} to={tGrew + 200} text="≠" x={960} y={410} size={260} color="#FF6B6B" rot={0} /> : null}
      </Shot>
      <Blink f={f} at={tLab} />
      <Dip f={f} at={tYell} d={6} color="#FFFFFF" />
      <Dip f={f} at={tTaste} d={8} />
    </div>
  );
};

/* ============================== КОРОБКА 2015 ============================== */
const BoxCU: React.FC<{f: number; tPh: number; tMed: number; tEnv: number; envZoom: number}> = ({f, tPh, tMed, tEnv, envZoom}) => {
  const pop = (t: number) => ramp(f, t, t + 16, back);
  const z = 1 + envZoom * 0.9;
  return (
    <g transform={`translate(960 540) scale(${z}) translate(${-(960 + envZoom * 220)} ${-(540 + envZoom * 160)})`}>
      <rect x={0} y={0} width={1920} height={1080} fill="#2B1E16" />
      <rect x={260} y={90} width={1400} height={900} rx={12} fill="#C98A4B" />
      <rect x={300} y={130} width={1320} height={820} rx={8} fill="#8A5A2B" />
      {/* фотки */}
      <g transform={`translate(560 360) rotate(-8) scale(${pop(tPh)})`}>
        <rect x={-200} y={-170} width={400} height={360} fill="#FFFFFF" />
        <svg x={-180} y={-150} width={360} height={270} viewBox="300 300 1200 900" preserveAspectRatio="xMidYMid slice">
          <rect x={300} y={300} width={1200} height={900} fill="#7B4A8A" />
          <rect x={520} y={700} width={880} height={160} fill="#5C3D2E" />
          <P id="bx-d" kind="teenM" look={LOOKS.den14} x={1000} y={700} s={1.1} f={f} seed={7} hold="trophy" pose={{armR: 170, elbowR: 0}} face={{smile: 0.9, happyEyes: 1}} />
        </svg>
        <text x={0} y={170} textAnchor="middle" fontFamily={HAND} fontWeight={700} fontSize={36} fill="#333">
          ярмарка, 2015
        </text>
      </g>
      {/* медаль */}
      <g transform={`translate(1000 300) scale(${pop(tMed)})`}>
        <path d="M -40 -150 L 0 -40 L 40 -150" stroke="#C92A2A" strokeWidth={34} fill="none" />
        <circle cx={0} cy={20} r={90} fill="#FFC93C" stroke="#E0A82A" strokeWidth={12} />
        <text x={0} y={42} textAnchor="middle" fontFamily={RUBIK} fontWeight={900} fontSize={64} fill="#8A5A2B">
          1
        </text>
      </g>
      {/* конверт */}
      <g transform={`translate(${1180} ${700}) scale(${pop(tEnv)})`}>
        <BigEnvelope f={f} x={0} y={0} s={0.85} rot={6} crumple={1} />
      </g>
    </g>
  );
};

const Box: React.FC<{f: number}> = ({f}) => {
  const s0 = M('box.start');
  const tFound = WT('p2x1', 'И');
  const tLabel = WT('p2x1', '2015');
  const tOpen = M('box.open');
  const tMed = WT('p2x2', 'медаль');
  const tEnv = WT('p2x2', 'мятый');
  const tTo = WT('p2x2', 'На');
  const tHand = WT('p2x2', 'Почерк');
  const tSun = WT('p2x2', 'кривое');
  const tHeart = M('box.heart');
  const SX = FLAT.closetX - 210;
  const hS = head('adultF', SX, F, AS);
  const cam = useCam(
    f,
    {x: FLAT.closetX - 150, y: 560, z: 1.5},
    [
      {t: s0 + 10, d: 200, v: {x: FLAT.closetX - 120, y: 600, z: 1.8}},
      {t: tFound, d: 40, v: {x: FLAT.closetX, y: F - 120, z: 3.4}},
      {t: tLabel, d: 20, v: {x: FLAT.closetX, y: F - 110, z: 5.2}},
    ],
    [],
    3,
    'bx',
  );
  const camH = useCam(f, {x: hS.x + 20, y: hS.y + 30, z: 4.6}, [{t: tHeart, d: 120, v: {z: 5.6}}], [{t: tHeart + 20, amp: 10, d: 16}, {t: tHeart + 60, amp: 10, d: 16}], 3, 'bxh');
  const torch = (
    <g>
      <defs>
        <radialGradient id="torch">
          <stop offset="0" stopColor="#FFFFFF" stopOpacity="0.55" />
          <stop offset="1" stopColor="#FFFFFF" stopOpacity="0" />
        </radialGradient>
      </defs>
      <ellipse cx={FLAT.closetX - 20 + Math.sin(f * 0.03) * 40} cy={F - 130} rx={240} ry={170} fill="url(#torch)" />
    </g>
  );
  const sonya = (
    <P id="bx-s" kind="adultF" look={LOOKS.sonya24} x={SX} y={F} s={AS} f={f} seed={2} hold="phone"
      pose={{armR: 60, elbowR: -10, tilt: 6}}
      face={{lookX: 0.8, lookY: 0.5, turn: 0.3, eyeWide: f > tHeart ? 1 : 0.2, o: f > tHeart ? 0.6 : 0, browUp: f > tHeart ? 1 : 0.3, smile: f > tHeart ? -0.2 : 0.2}} />
  );
  const handCmp = f >= tHand && f < tSun;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Shot f={f} a={s0} b={tOpen}>
        <Stage c={cam}>
          <FlatBack f={f} mode="night" closet={ramp(f, s0, s0 + 40)} />
          {torch}
          {sonya}
        </Stage>
        <Stamp f={f} from={s0 + 6} to={tFound} text="3 ДНЯ ДО СВАДЬБЫ" sub="ночь" />
      </Shot>
      <Shot f={f} a={tOpen} b={tHeart}>
        <Full>
          <BoxCU f={f} tPh={tOpen} tMed={tMed} tEnv={tEnv} envZoom={ramp(f, tTo, tTo + 40) * (handCmp ? 0 : 1)} />
        </Full>
        {handCmp ? (
          <div style={{position: 'absolute', inset: 0, background: 'rgba(10,8,6,0.75)'}}>
            <div style={{position: 'absolute', inset: 0, transform: VERT.on ? 'scale(0.56)' : undefined, transformOrigin: '960px 400px'}}>
            <div style={{position: 'absolute', left: 160, top: 170, width: 700, height: 420, background: '#FFFFFF', transform: 'rotate(-3deg)', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', boxShadow: '0 20px 40px rgba(0,0,0,0.5)'}}>
              <div style={{fontFamily: SANS, fontWeight: 800, fontSize: 30, color: '#888'}}>открытка от Дениса</div>
              <div style={{fontFamily: 'Rubik', fontWeight: 900, fontSize: 70, color: '#1C3D8F', marginTop: 20, letterSpacing: 6}}>С ДР! Д.</div>
            </div>
            <div style={{position: 'absolute', left: 1060, top: 170, width: 700, height: 420, background: '#F3E7CC', transform: 'rotate(3deg)', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', boxShadow: '0 20px 40px rgba(0,0,0,0.5)'}}>
              <div style={{fontFamily: SANS, fontWeight: 800, fontSize: 30, color: '#888'}}>конверт</div>
              <div style={{fontFamily: HAND, fontWeight: 700, fontSize: 110, color: '#2B3A67', marginTop: 10}}>Соне</div>
            </div>
            <div style={{position: 'absolute', left: 0, right: 0, top: 330, textAlign: 'center', fontFamily: RUBIK, fontWeight: 900, fontSize: 150, color: '#FF6B6B', textShadow: '0 8px 0 rgba(0,0,0,0.5)', transform: `scale(${ramp(f, tHand + 20, tHand + 34, back)})`}}>≠</div>
            </div>
          </div>
        ) : null}
        <Callout f={f} from={tSun} to={tHeart} x={1395} y={500} r={110} text="ТО САМОЕ!" tx={1080} ty={140} />
      </Shot>
      <Shot f={f} a={tHeart}>
        <Stage c={camH}>
          <FlatBack f={f} mode="night" closet={1} />
          {torch}
          {sonya}
        </Stage>
        <FocusLines f={f} k={0.6} />
        <div style={{position: 'absolute', inset: 0, background: '#C92A2A', opacity: 0.12 * Math.max(0, Math.sin((f - tHeart) * 0.2))}} />
      </Shot>
      <Blink f={f} at={tOpen} />
      <Blink f={f} at={tHeart} />
    </div>
  );
};

/* ============================== ПИСЬМО ============================== */
const wrap = (text: string, n: number) => {
  const words = text.split(' ');
  const out: string[] = [];
  let cur = '';
  for (const w of words) {
    if ((cur + w).length > n && cur) {
      out.push(cur);
      cur = '';
    }
    cur += w + ' ';
  }
  if (cur) out.push(cur);
  return out;
};

/** Сколько символов абзаца «написано» к кадру f (по таймингам слов) */
const revealOf = (id: string, f: number) => {
  const ln = L(id).line;
  const t = f / 60;
  let pos = 0;
  let rev = 0;
  for (const w of ln.words) {
    const i = ln.text.indexOf(w.w, pos);
    if (i < 0) continue;
    pos = i + w.w.length;
    if (t >= w.e) rev = pos;
    else if (t >= w.s) rev = Math.floor(i + (pos - i) * clamp((t - w.s) / Math.max(0.05, w.e - w.s)));
  }
  if (t > ln.end) rev = ln.text.length + 1;
  return rev;
};

const page = (ids: string[], f: number, n = 44) => {
  const lines: string[] = [];
  let reveal = 0;
  let done = true;
  ids.forEach((id, k) => {
    const text = L(id).line.text + ' ';
    const ls = wrap(L(id).line.text, n);
    if (k > 0) lines.push('');
    lines.push(...ls);
    const r = Math.min(text.length, revealOf(id, f));
    if (done) reveal += r;
    if (r < text.length) done = false;
  });
  return {lines, reveal};
};

const Letter: React.FC<{f: number}> = ({f}) => {
  const s0 = M('letter.start');
  const tWho = WT('p2l1', 'Лимонад');
  const tWhoE = WT('p2l1', 'Каждую');
  const tDen = L('p2l2').s;
  const tAngry = WT('p2l2', 'Я');
  const tRecipe = M('letter.recipe');
  const tSecret = WT('p2l3', 'секретный');
  const tLove = M('letter.love');
  const tLoveCU = WT('p2l4', 'Я');
  const tFind = WT('p2l4', 'Если');
  const tFindMe = WT('p2l4', 'найди');
  const tWhy = M('letter.why');
  const tHad = WT('p2l5', 'У');
  const tMain = WT('p2l5', 'Но');
  const pageA = page(['p2l1', 'p2l2'], f, 36);
  const pageB = page(['p2l3', 'p2l4'], f, 34);
  const onB = f >= tRecipe;
  const pg = onB ? pageB : pageA;
  const sonyaCU = (f >= tWho && f < tWhoE) || (f >= tLoveCU && f < tFind) || (f >= tWhy && f < tHad);
  const SX = FLAT.closetX - 210;
  const hS = head('adultF', SX, F, AS);
  const camH = useCam(f, {x: hS.x + 20, y: hS.y + 30, z: 5.0}, [], [], 3, 'lth');
  const scrollY = 0;
  const recipeK = ramp(f, tRecipe + 20, tRecipe + 44, back);
  const lastLine = pageB.lines.length - 1;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      {!sonyaCU ? (
        <>
          <Full bg="#141018">
            <Backdrop a="#3A2E3A" b="#0C0A10" />
            <g transform={`translate(0 ${scrollY})`}>
              <LetterCU f={f} lines={pg.lines} reveal={f > tHad ? 1e9 : pg.reveal} x={onB ? 760 : 960} y={560} s={0.92} rot={onB ? 2 : -2} size={56}
                hl={onB && f > tFindMe ? [lastLine] : []} dim={f > tHad ? 0.4 : 0} />
            </g>
            {f >= tRecipe ? (
              <g transform={`translate(${1580 + (1 - recipeK) * 700} 470) rotate(6) scale(0.92)`}>
                <rect x={-300} y={-330} width={600} height={620} fill="#FFFDF3" stroke="#E9DFC8" strokeWidth={6} />
                <text x={0} y={-250} textAnchor="middle" fontFamily={RUBIK} fontWeight={900} fontSize={56} fill="#E8590C">
                  РЕЦЕПТ
                </text>
                {['лимоны — 4 шт.', 'мята — пучок', 'мёд — 3 ложки', 'вода — 1,5 л', '+ ???'].map((t, i) => (
                  <text key={i} x={-230} y={-160 + i * 80} fontFamily={HAND} fontWeight={700} fontSize={56} fill={i === 4 ? '#C92A2A' : '#24356B'}>
                    {t}
                  </text>
                ))}
                {f > tSecret ? <ellipse cx={-150} cy={162} rx={110} ry={56} fill="none" stroke="#FF3B5C" strokeWidth={8} opacity={ramp(f, tSecret, tSecret + 14)} transform="rotate(-8 -150 162)" /> : null}
                {f > tMain ? <circle cx={-150} cy={150} r={140 + Math.sin(f * 0.3) * 10} fill="#FF3B5C" opacity={0.18} /> : null}
              </g>
            ) : null}
          </Full>
          {f > tDen + 40 && f < tAngry + 20 ? (
            <Panel f={f} at={tDen + 40} out={tAngry + 20} x={1240} y={140} w={600} h={420} rot={4}>
              <Grade sepia={0.5}>
                <MiniSvg vb={`${880 - 200} ${YARD.ground - 300} 400 290`}>
                  <YardBack f={f} mode="summer" />
                  <P id="lt-d" kind="teenM" look={LOOKS.den14} x={850} y={YARD.ground - 62} s={0.48} f={f} sit seed={7} pose={{armL: -40, elbowL: 30, armR: 40, elbowR: -30}} face={{smile: 0.85, browUp: 0.4, lookX: 0.6, turn: 0.3}} />
                  <P id="lt-s" kind="teenF" look={LOOKS.sonya14} x={1000} y={YARD.ground} s={0.48} f={f} seed={2} hold="bottle" holdSide="L" pose={{armL: -40, elbowL: -60}} face={{heartEyes: 1, lookX: -0.8, turn: -0.4, smile: 0.8}} />
                </MiniSvg>
              </Grade>
            </Panel>
          ) : null}
          {f > tLove && f < tWhy ? <Bokeh f={f} n={14} color="255,150,190" o={0.35 * ramp(f, tLove, tLove + 30)} /> : null}
          <Stamp f={f} from={s0 + 4} to={s0 + 160} text="ПИСЬМО" sub="почерк Ильи" />
        </>
      ) : (
        <>
          <Stage c={camH}>
            <FlatBack f={f} mode="night" closet={1} />
            <P id="lt-sc" kind="adultF" look={LOOKS.sonya24} x={SX} y={F} s={AS} f={f} seed={2} hold="letter"
              pose={{armR: 50, elbowR: -60}}
              face={{
                lookX: 0.6, lookY: 0.5, turn: 0.2, eyeWide: f < tWhoE ? 1 : 0.3, o: f < tWhoE ? 0.7 : 0, tears: f > tLoveCU ? 1 : 0.4,
                smile: f > tLoveCU && f < tFind ? 0.3 : -0.2, sad: f > tWhy ? 0.3 : 0, browUp: 0.8,
              }} />
          </Stage>
          {f > tLoveCU && f < tFind ? (
            <>
              <Bokeh f={f} n={14} color="255,150,190" o={0.5} />
              <Full>
                <Hearts f={f} from={tLoveCU} x={960} y={420} n={6} spread={500} dur={120} color="#FF8FB1" />
              </Full>
            </>
          ) : null}
          {f >= tWhy && f < tHad ? <FocusLines f={f} k={0.4} /> : null}
          {f >= tWho && f < tWhoE ? <Punch f={f} from={tWho + 6} to={tWhoE} text="ВАРИЛ Я" x={1380} y={260} size={110} color="#FFD43B" font="Caveat" /> : null}
        </>
      )}
      <Blink f={f} at={tWho} />
      <Blink f={f} at={tWhoE} />
      <Blink f={f} at={tRecipe} />
    </div>
  );
};

/* ============================== ПЕРВАЯ ЛОЖЬ ============================== */
const Lie: React.FC<{f: number}> = ({f}) => {
  const s0 = M('lie.start');
  const tAns = L('p2y2').s;
  const tSmile = M('lie.smile');
  const tKnow = WT('p2y3', 'И');
  const tBest = WT('p2y3', 'Видимо');
  const SX = FLAT.closetX - 210;
  const DX = 560;
  const hS = head('adultF', SX, F, AS);
  const hD = head('adultM', DX, F, AS);
  const cam = useCam(
    f,
    {x: 1300, y: 560, z: 1.25},
    [
      {t: s0 + 20, d: 20, e: whip, v: {x: hD.x, y: hD.y + 80, z: 3.0}},
      {t: tAns, d: 20, e: whip, v: {x: hS.x, y: hS.y + 50, z: 3.4}},
      {t: tSmile, d: 0, v: {x: hS.x, y: hS.y + 30, z: 4.4}},
      {t: tKnow, d: 90, v: {z: 5.4}},
    ],
    [],
    3,
    'ly',
  );
  const denGone = f > tSmile - 20;
  const wink = f > tBest + 30 && f < tBest + 70;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Stage c={cam}>
        <FlatBack f={f} mode="night" closet={1} lamp={0.4} />
        <rect x={DX - 160} y={200} width={320} height={F - 200} fill="#FFE3A8" opacity={0.22} />
        {!denGone ? (
          <P id="ly-d" kind="adultM" look={LOOKS.denHome} x={DX} y={F} s={AS} f={f} spk={['DEN']} seed={7}
            pose={{armL: -20, elbowL: 30, armR: 30, elbowR: -100}} hold="mug"
            face={{lookX: 0.8, turn: 0.3, smile: f > tAns + 40 ? 0.7 : 0.3, browUp: 0.3}} />
        ) : null}
        <P id="ly-s" kind="adultF" look={LOOKS.sonya24} x={SX} y={F} s={AS} f={f} spk={['SONYA_D']} seed={2}
          pose={f < s0 + 20 ? {armR: 50, elbowR: -60} : {armR: -30, elbowR: -60, armL: 20, elbowL: -40}}
          hold={f < s0 + 20 ? 'letter' : null}
          face={{
            lookX: f > tSmile ? 0 : -0.8, turn: f > tSmile ? 0 : -0.3, eyeWide: f < tAns ? 1 : 0, smile: f > tAns ? 0.7 : 0,
            blink: wink ? 1 : undefined, happyEyes: f > tKnow && !wink ? 0.4 : 0, browUp: f > tKnow ? 0.6 : 0.4,
          }} />
      </Stage>
      {f < tAns ? <Punch f={f} from={s0 + 10} to={tAns} text="!" x={1500} y={260} size={180} color="#FF6B6B" rot={8} /> : null}
      {f > tBest + 40 ? <Punch f={f} from={tBest + 40} to={M('search.start')} text="😉" x={1450} y={300} size={120} /> : null}
    </div>
  );
};

/* ============================== ПОИСК ============================== */
const Search: React.FC<{f: number}> = ({f}) => {
  const s0 = M('search.start');
  const tNone = WT('p2s1', 'Соцсетей');
  const tCall = WT('p2s1', 'старый');
  const tMorning = WT('p2s1', 'И');
  const tCafe = WT('p2s1', 'Оно');
  const tFound = M('search.found');
  const mode = f < tNone ? 'search' : f < tCall ? 'none' : f < tMorning ? 'call' : f < tCafe ? 'map' : 'card';
  const tStart = mode === 'search' ? s0 : mode === 'none' ? tNone : mode === 'call' ? tCall : mode === 'map' ? tMorning : tCafe;
  const time = f < tMorning ? `0${2 + Math.floor((f - s0) / 120)}:${String(14 + ((f - s0) >> 3) % 40).padStart(2, '0')}` : '05:47';
  const dawn = ramp(f, tMorning, tMorning + 60);
  return (
    <div style={{position: 'absolute', inset: 0, background: `linear-gradient(${dawn > 0.5 ? '#3B4E7A' : '#0B0F1E'}, #05070D)`}}>
      <div style={{position: 'absolute', inset: 0, background: 'linear-gradient(#F4A261, #3B2F6B)', opacity: dawn * 0.6}} />
      <PhoneCU f={f} x={960} y={520} s={0.86} rot={-3 + Math.sin(f * 0.02) * 1.5} screen={<PhoneScreen f={f} mode={mode} t={f - tStart} time={time} />} />
      <Stamp f={f} from={s0 + 6} to={tNone} text="ВСЮ НОЧЬ" />
      {f > tCafe ? <Sparkles f={f} x={600} y={100} w={720} h={500} n={12} k={ramp(f, tCafe, tCafe + 20)} /> : null}
      {f > tFound ? <Punch f={f} from={tFound} to={M('cafe.start') + 10} text="НАШЛА." x={1500} y={300} size={100} color="#FFD43B" rot={-6} /> : null}
      {[tNone, tCall, tMorning, tCafe].map((t) => <Blink key={t} f={f} at={t} d={6} />)}
    </div>
  );
};

/* ============================== КАФЕ ============================== */
const Cafe: React.FC<{f: number}> = ({f}) => {
  const s0 = M('cafe.start');
  const tGlass = WT('p2k1', 'лимонад');
  const tBack = WT('p2k1', 'Бариста');
  const tSip = WT('p2k1', 'Я');
  const tSlip = WT('p2k1', 'и');
  const tDrop = M('cafe.drop');
  const tSummer = WT('p2k2', 'Вкус');
  const tTurn = M('cafe.turn');
  const tBell = M('cafe.bell');
  const tBellW = WT('p2k4', 'звякнул');
  const tDen = M('cafe.den');
  const tEnd = M('cafe.end');
  const CS = CAFE.s;
  const IX = 1700;
  const SX = 1320;
  const SY = 990;
  const hI = head('adultM', IX, CAFE.floor, CS);
  const hS = head('adultF', SX, SY, 0.98);
  const walk = ramp(f, s0, tGlass, easeOut);
  const sx = 520 + walk * (SX - 520);
  const cam = useCam(
    f,
    {x: 1150, y: 520, z: 0.82},
    [
      {t: s0 + 10, d: 220, v: {x: 1200, y: 560, z: 1.05}},
      {t: tBack, d: 30, v: {x: IX, y: hI.y + 120, z: 2.6}},
      {t: tSip, d: 16, e: whip, v: {x: hS.x, y: hS.y + 60, z: 3.4}},
      {t: tDrop + 50, d: 0, v: {x: hS.x, y: hS.y + 40, z: 4.4}},
      {t: tTurn, d: 18, e: whip, v: {x: hI.x, y: hI.y + 40, z: 4.0}},
      {t: tTurn + 100, d: 20, e: whip, v: {x: hS.x, y: hS.y + 40, z: 4.4}},
      {t: tBellW, d: 20, e: whip, v: {x: CAFE.door, y: 560, z: 1.9}},
      {t: tDen, d: 14, e: whip, v: {x: CAFE.door, y: head('adultM', CAFE.door, CAFE.floor, CS).y + 70, z: 3.6}},
    ],
    [{t: tDen, amp: 16, d: 20}],
    3,
    'cf',
  );
  const glassShot = f >= tSlip && f < tDrop + 50;
  const turned = f > tTurn - 6;
  const doorK = f > tBell ? ramp(f, tBell, tBell + 16) : 0;
  const memory = f >= tSummer && f < tTurn;
  const items = (
    <>{f > tGlass - 30 && f < tSlip ? <Glass x={SX + 150} y={CAFE.counterTop - 20} s={0.8} level={f > tSip + 20 ? 0.6 : 0.85} /> : null}</>
  );
  return (
    <div style={{position: 'absolute', inset: 0}}>
      {!glassShot && !memory ? (
        <Stage c={cam}>
          <CafeBack f={f} mode="morning" door={doorK} />
          <P id="cf-i" kind="adultM" look={LOOKS.ilya24} x={IX} y={CAFE.floor} s={CS} f={f} spk={['ILYA']} seed={5} back={!turned}
            pose={turned ? {armL: -10, armR: 10} : {armL: -150, elbowL: 20, armR: 150, elbowR: -20}}
            face={{smile: 0.6, lookX: -0.6, turn: -0.3, tears: f > tTurn + 20 ? 0.3 : 0, browUp: 0.4}} />
          <CafeCounter f={f} items={items} />
          <P id="cf-s" kind="adultF" look={LOOKS.sonya24} x={sx} y={SY} s={0.98} f={f} spk={['SONYA_D']} seed={2}
            pose={walk < 1 ? walkPose(f * 0.2, 14) : f > tSip && f < tSlip ? {armR: 30, elbowR: 150} : {armR: 20, elbowR: -20}}
            hold={f > tSip && f < tSlip ? 'glass' : null}
            face={{
              lookX: f > tBellW ? -0.9 : 0.8, turn: f > tBellW ? -0.4 : 0.3, eyeWide: f > tTurn ? 1 : f > tSlip ? 0.8 : 0,
              tears: f > tTurn ? 1 : f > tDrop ? 0.6 : 0, o: f > tTurn && f < tBell ? 0.5 : 0, smile: f > tDrop ? -0.1 : 0.2, browUp: f > tDrop ? 0.9 : 0.2,
            }} />
          {f > tDrop ? <ellipse cx={SX + 90} cy={SY + 12} rx={150} ry={22} fill="#FFE36E" opacity={0.75} /> : null}
          {f > tDrop
            ? [0, 1, 2, 3, 4].map((i) => <path key={i} d={`M ${SX + 30 + i * 30} ${SY + 6} l 14 -10 l 6 14 Z`} fill="#E8F6FF" opacity={0.8} />)
            : null}
          {f > tDen - 30 ? (
            <P id="cf-d" kind="adultM" look={LOOKS.den24} x={CAFE.door} y={CAFE.floor} s={CS} f={f} spk={['DEN']} seed={7}
              pose={{armL: -20, elbowL: 20, armR: 20, elbowR: -20}} face={{browKnit: 1, smile: -0.5, lookX: 0.8, turn: 0.3}} />
          ) : null}
        </Stage>
      ) : null}
      {glassShot ? (
        <Full bg="#F3E3C7">
          <Backdrop a="#FFF4DE" b="#C99A6A" />
          <rect x={0} y={900} width={1920} height={180} fill="#D9B48A" />
          {f < tDrop ? (
            <g>
              <Glass x={960 + ramp(f, tSlip, tDrop) * 60} y={160 + Math.pow(ramp(f, tSlip, tDrop, (x) => x), 2) * 760} s={2.4} tilt={ramp(f, tSlip, tDrop, (x) => x) * 70} />
              {Array.from({length: 6}).map((_, i) => (
                <circle key={i} cx={940 + i * 20} cy={140 + Math.pow(ramp(f, tSlip, tDrop, (x) => x), 2) * 700 - i * 30} r={10} fill="#FFE36E" opacity={0.7} />
              ))}
            </g>
          ) : (
            <g>
              <ellipse cx={1000} cy={950} rx={420 * ramp(f, tDrop, tDrop + 30, easeOut)} ry={60 * ramp(f, tDrop, tDrop + 30, easeOut)} fill="#FFE36E" opacity={0.85} />
              <Burst f={f} at={tDrop} x={1000} y={930} n={22} color="#E8F6FF" r={360} d={30} />
              {[0, 1, 2, 3, 4, 5].map((i) => <path key={i} d={`M ${820 + i * 70} ${940 + (i % 2) * 14} l 40 -30 l 14 40 Z`} fill="#E8F6FF" opacity={ramp(f, tDrop + 10, tDrop + 20)} />)}
            </g>
          )}
        </Full>
      ) : null}
      {memory ? (
        <>
          <Grade sepia={0.4} sat={1.2}>
            <Stage c={{x: 1255, y: 740, z: 3.0, sx: 960, sy: 540, r: 0}}>
              <YardBack f={f} mode="summer" />
              <P id="cf-m" kind="teenF" look={LOOKS.sonya14} x={1255} y={830} s={0.48} f={f} sit seed={2} hold="bottle" pose={{armR: 30, elbowR: 150}} face={{blink: 1, smile: 0.9, happyEyes: 1}} />
            </Stage>
          </Grade>
          <LightLeak f={f} k={0.7} />
          <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 50% 50%, rgba(0,0,0,0) 40%, rgba(255,240,200,0.8) 100%)'}} />
        </>
      ) : null}
      {f > tTurn && f < tBell ? <Sparkles f={f} x={600} y={120} w={700} h={300} n={10} k={0.6} /> : null}
      <Blink f={f} at={tSlip} />
      <Dip f={f} at={tSummer} d={10} color="#FFF4DE" />
      <Dip f={f} at={tTurn} d={8} color="#FFFFFF" />
      <Flash f={f} at={tDen} d={10} color="#FF3B3B" peak={0.35} />
      <EndCard f={f} from={tEnd} next={3} />
    </div>
  );
};

export const P2: Record<string, React.FC<{f: number}>> = {
  recap: Recap,
  brand: Brand,
  cracks: Cracks,
  box: Box,
  letter: Letter,
  lie: Lie,
  search: Search,
  cafe: Cafe,
};
void sec;
