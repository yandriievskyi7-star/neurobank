import React from 'react';
import {L, M, W, mouthOpen, TOTAL_FRAMES} from '../tl';
import {blinkAt, clamp, ease, easeIn, easeOut, ramp, rnd} from '../anim';
import {Svg} from '../components/Cam';
import {LOOKS, Person, walkPose} from '../components/Person';
import {EmbFront, EmbRiver, EmbSky} from '../sets/Outdoor';
import {Apartment} from '../sets/Night';
import {CamView, headOf, toScreen, useCam} from './common';
import {Tag} from '../components/UI';
import {DISPLAY, MONO} from '../fonts';

const GROUND = 962;

/* ============================== 8. НАБЕРЕЖНАЯ ============================== */
export const Emb: React.FC<{f: number}> = ({f}) => {
  const ein = M('emb.emb_in');
  const maxTag = M('emb.max_tag');
  const walk = M('emb.lena_walk');
  const run = M('emb.run');
  const grab = M('emb.grab');
  const closeup = M('emb.closeup');
  if (f >= closeup) return <CloseUp f={f} />;

  const frozen = f >= grab ? ramp(f, grab, grab + 12) : 0;
  const ft = f >= grab ? grab + (f - grab) * 0.0 : f; // время мира останавливается
  const lenaP = ramp(f, walk, grab + 6, (x) => x);
  const lenaX = 1000 + lenaP * 650;
  const temaP = ramp(f, run, grab, (x) => x * (0.6 + 0.4 * x));
  const temaX = 250 + temaP * 1215;
  const walking = f >= walk && f < grab;
  const running = f >= run && f < grab;
  const midX = f < run ? lenaX : (lenaX + temaX) / 2;

  const cam = useCam(
    f,
    {x: 900, y: 600, z: 1.08},
    [
      {t: ein, d: maxTag - ein, e: (x) => x, v: {x: 1350, z: 1.12}},
      {t: maxTag, d: 60, v: {x: 1800, y: 640, z: 1.4}},
      {t: walk, d: 50, v: {x: 1400, y: 640, z: 1.05}},
      {t: run, d: 30, v: {x: Math.min(midX, 1500), y: 660, z: 1.15}},
      {t: grab, d: 10, e: easeOut, v: {x: 1600, y: 700, z: 1.65}},
      {t: grab + 12, d: 80, e: (x) => x, v: {z: 1.8}},
    ],
    [{t: grab, amp: 34, d: 24}],
    f >= run && f < grab ? 14 : 5,
    'emb',
  );
  const maxHead = headOf('teenM', 2000, GROUND);
  const tagPos = toScreen(cam, maxHead.x - 10, maxHead.y - 50);
  const temaMouth = mouthOpen(['TEMA'], f);
  const bg = frozen > 0 ? {filter: `saturate(${1 - frozen * 0.85}) brightness(${1 - frozen * 0.35}) hue-rotate(${-frozen * 20}deg)`} : undefined;
  return (
    <div style={{position: 'absolute', inset: 0, background: '#1C1342'}}>
      <CamView c={cam} w={2800} par={0.35} cx0={1400} style={bg}>
        <Svg w={2800}>
          <EmbSky f={ft} frozen={frozen} />
        </Svg>
      </CamView>
      <CamView c={cam} w={2800} par={0.65} cx0={1400} style={bg}>
        <Svg w={2800}>
          <EmbRiver f={ft} frozen={frozen} />
        </Svg>
      </CamView>
      <CamView c={cam} w={2800} style={bg}>
        <Svg w={2800}>
          <EmbFront f={ft} />
        </Svg>
      </CamView>
      <CamView c={cam} w={2800}>
        <Svg w={2800}>
          <Person id="max17" kind="teenM" look={LOOKS.max17} x={2000} y={GROUND} breathe={ft}
            pose={{armL: 10, elbowL: -22, armR: -10, elbowR: 22, legL: -4, legR: 4, headTilt: -3}}
            face={{turn: -0.35, lookX: -0.4, lookY: 0.2, smile: 0.35, blink: frozen ? 0 : blinkAt(f, 12, 230)}} />
          {f >= walk - 2 ? (
            <Person id="lena" kind="teenF" look={LOOKS.lena} x={lenaX} y={GROUND} breathe={ft}
              pony={walking ? Math.sin(f * 0.25) * 8 + 6 : 0}
              pose={walking ? walkPose(f * 0.2, 18) : f >= grab ? {armL: -26, elbowL: 10, armR: 8, elbowR: -6} : {}}
              face={{turn: f >= grab ? -0.75 : 0.55, lookX: f >= grab ? -0.6 : 0.6, lookY: f >= grab ? 0.8 : 0, smile: f >= grab ? -0.1 : 0.3, blink: frozen ? 0 : blinkAt(f, 13, 200)}} />
          ) : null}
          {f >= run ? (
            <Person id="tema" kind="kid" look={LOOKS.tema} x={temaX} y={GROUND} breathe={ft}
              pose={running ? {...walkPose(f * 0.42, 22, true), elbowL: 75, elbowR: 75} : {armR: 128, elbowR: -20, armL: -12, elbowL: 8, tilt: 6}}
              face={{turn: 0.6, lookX: 0.8, lookY: f >= grab ? -0.7 : -0.3, mouth: temaMouth, eyeWide: 1, browUp: 1, browKnit: 0.6, blink: 0}} />
          ) : null}
        </Svg>
      </CamView>
      {frozen > 0 ? <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 55% 55%, rgba(120,170,255,0) 30%, rgba(40,70,140,0.45) 100%)', opacity: frozen}} /> : null}
      <Tag f={f} from={maxTag + 6} to={walk + 60} x={tagPos.x} y={tagPos.y} variant="alert" title="МАКСИМ ОРЛОВ, 17" sub="настоящий я · версия 2011" side="L" />
    </div>
  );
};

/* Крупный план Лены: «Я знаю, что это ты» */
export const CloseUp: React.FC<{f: number; dissolve?: number}> = ({f, dissolve = 0}) => {
  const cu = M('emb.closeup');
  const boom = M('emb.boom');
  const know = W('e4', 1);
  const z = 1 + ramp(f, cu, boom + 80, (x) => x) * 0.14;
  const glow = f < know ? 0 : f < boom ? ramp(f, know, boom) * 0.45 : 0.6 + 0.4 * Math.max(0, 1 - (f - boom) / 40) + 0.08 * Math.sin(f * 0.3);
  const mouth = mouthOpen(['LENA_ADULT'], f);
  const S = 4.6;
  const headY = 470;
  // teenF: центр головы относительно земли = -(92+92) -148 -13 -34.4 = -379.4
  const py = headY + 379.4 * S;
  return (
    <div style={{position: 'absolute', inset: 0, overflow: 'hidden', background: '#2A1440'}}>
      <div style={{position: 'absolute', inset: 0, transform: `scale(${z})`, transformOrigin: '50% 45%'}}>
        <div style={{position: 'absolute', inset: 0, background: 'linear-gradient(180deg, #2B1650 0%, #8E3A6E 45%, #F08A5A 80%, #FFC27A 100%)'}} />
        {Array.from({length: 16}).map((_, i) => (
          <div key={i} style={{position: 'absolute', left: `${rnd(i, 3) * 100}%`, top: `${30 + rnd(i, 4) * 60}%`, width: 60 + rnd(i, 5) * 160, height: 60 + rnd(i, 5) * 160, borderRadius: '50%', transform: 'translate(-50%,-50%)',
            background: `radial-gradient(circle, ${i % 3 ? 'rgba(255,210,140,0.45)' : 'rgba(255,140,170,0.4)'} 0%, rgba(255,200,140,0) 70%)`}} />
        ))}
        <div style={{position: 'absolute', left: 960 - 520, top: headY - 520, width: 1040, height: 1040, borderRadius: '50%', background: 'radial-gradient(circle, rgba(255,200,140,0.6) 0%, rgba(255,160,110,0) 65%)'}} />
        <Svg>
          <Person id="lenaCU" kind="teenF" look={LOOKS.lena} x={960} y={py} s={S} breathe={f} rim="#FFB07A"
            pony={Math.sin(f * 0.04) * 3}
            face={{lookX: 0, lookY: 0.05, mouth, smile: f > know ? 0.05 : -0.05, browKnit: 0.45, browUp: 0.1, blink: f < know - 20 ? blinkAt(f, 21, 150) : 0, glow}} />
        </Svg>
        {f >= boom ? (
          <div style={{position: 'absolute', left: 960, top: headY + 20, width: 0, height: 0}}>
            {[0, 1].map((i) => {
              const p = clamp((f - boom - i * 8) / 50);
              return <div key={i} style={{position: 'absolute', left: -1400 * p, top: -1400 * p, width: 2800 * p, height: 2800 * p, borderRadius: '50%', border: `${10 * (1 - p)}px solid rgba(190,130,255,${0.9 * (1 - p)})`}} />;
            })}
          </div>
        ) : null}
      </div>
      {f >= boom ? <div style={{position: 'absolute', inset: 0, background: 'rgba(150,80,255,0.25)', opacity: Math.max(0, 1 - (f - boom) / 60), mixBlendMode: 'screen'}} /> : null}
      {dissolve > 0 ? (
        <svg width={1920} height={1080} style={{position: 'absolute', left: 0, top: 0}}>
          {Array.from({length: 24 * 14}).map((_, i) => {
            const cx = i % 24, cy = Math.floor(i / 24);
            const th = rnd(i, 41) * 0.8 + (cy / 14) * 0.2;
            return dissolve > th ? <rect key={i} x={cx * 80} y={cy * 77.2} width={81} height={78} fill="#07040F" /> : null;
          })}
        </svg>
      ) : null}
    </div>
  );
};

/* ============================== 9. ИГРОК №2 ============================== */
const Void: React.FC<{f: number}> = ({f}) => (
  <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 50% 40%, #241040 0%, #0B0518 55%, #030208 100%)'}}>
    <svg width={1920} height={1080} style={{position: 'absolute', left: 0, top: 0}}>
      {Array.from({length: 14}).map((_, i) => {
        const y = 760 + Math.pow(i / 14, 1.8) * 330 + ((f * 0.6) % 24) * (i / 14);
        return <line key={i} x1={0} x2={1920} y1={y} y2={y} stroke="#8A4DFF" strokeOpacity={0.12 + i * 0.012} strokeWidth={2} />;
      })}
      {Array.from({length: 21}).map((_, i) => (
        <line key={'v' + i} x1={960} y1={720} x2={960 + (i - 10) * 260} y2={1080} stroke="#8A4DFF" strokeOpacity={0.14} strokeWidth={2} />
      ))}
      {Array.from({length: 60}).map((_, i) => {
        const x = rnd(i, 61) * 1920;
        const y = 1080 - ((rnd(i, 62) * 1200 + f * (0.4 + rnd(i, 63) * 0.8)) % 1200);
        return <circle key={'p' + i} cx={x} cy={y} r={1.5 + rnd(i, 64) * 3} fill={i % 4 ? '#B67CFF' : '#49D2FF'} opacity={0.5} />;
      })}
    </svg>
  </div>
);

export const Player2: React.FC<{f: number}> = ({f}) => {
  const pin = M('player2.p2_in');
  const panel = M('player2.p2_panel');
  const fl = M('player2.final_line');
  const end = M('player2.end_card');
  const p2 = L('p2');
  const diss = ramp(f, pin, pin + 36, easeIn);
  const ghost = f >= p2.s - 10 && f < fl + 20 ? Math.min(ramp(f, p2.s - 10, p2.s + 30), 1 - ramp(f, fl, fl + 20)) : 0;
  const duel = f >= fl ? ramp(f, fl, fl + 30, easeOut) * (1 - ramp(f, end, end + 20)) : 0;
  const endP = ramp(f, end, end + 26, easeOut);
  const out = ramp(f, TOTAL_FRAMES - 40, TOTAL_FRAMES - 4);
  const glitchTitle = f - end < 16 && rnd(f, 77) > 0.5;
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <Void f={f} />
      {diss < 1 ? <CloseUp f={f} dissolve={diss} /> : null}
      {ghost > 0 ? (
        <div style={{position: 'absolute', inset: 0, opacity: ghost * 0.28, filter: 'grayscale(1) brightness(1.3)', mixBlendMode: 'screen', transform: `scale(${1.05 + (f - p2.s) * 0.0004})`}}>
          <Svg>
            <Apartment f={f} />
            <Person id="maxGhost" kind="adultM" look={LOOKS.max32} x={960} y={712} sit hold="phone"
              pose={{armL: 24, elbowL: 120, armR: -26, elbowR: -118, legL: 8, legR: -8, headTilt: 8}} face={{lookY: 0.9, browKnit: 0.6, smile: -0.3}} />
          </Svg>
        </div>
      ) : null}
      {duel > 0 ? (
        <div style={{position: 'absolute', inset: 0, opacity: duel}}>
          <div style={{position: 'absolute', left: 952, top: 120, width: 16, height: 840, background: 'linear-gradient(180deg, rgba(255,255,255,0), #FFFFFF 50%, rgba(255,255,255,0))', boxShadow: '0 0 40px #B67CFF, 0 0 80px #49D2FF', opacity: 0.7 + 0.3 * Math.sin(f * 0.4)}} />
          <div style={{position: 'absolute', left: 280, top: 330, width: 520, height: 700, background: 'radial-gradient(ellipse at 50% 60%, rgba(73,210,255,0.35), rgba(73,210,255,0) 65%)'}} />
          <div style={{position: 'absolute', left: 1120, top: 300, width: 520, height: 720, background: 'radial-gradient(ellipse at 50% 60%, rgba(182,124,255,0.4), rgba(182,124,255,0) 65%)'}} />
          <Svg>
            <Person id="temaDuel" kind="kid" look={LOOKS.tema} x={560 - (1 - duel) * 80} y={1000} s={1.6} sil="#06101A" face={{turn: 0.5}} pose={{armL: -8, armR: 8}} />
            <Person id="lenaDuel" kind="teenF" look={LOOKS.lena} x={1380 + (1 - duel) * 80} y={1000} s={1.25} sil="#120818" face={{turn: -0.5}} pose={{armL: -8, armR: 8}} />
            <circle cx={1380 - 14} cy={1000 - 379 * 1.25 + 4} r={5} fill="#D9B8FF" />
            <circle cx={1380 + 12} cy={1000 - 379 * 1.25 + 4} r={5} fill="#D9B8FF" />
          </Svg>
          <PlayerCard x={170} y={250} c="#49D2FF" who="ИГРОК №1 · МАКС" goal="НЕ ДОПУСТИТЬ ВСТРЕЧИ" p={ramp(f, fl + 10, fl + 30, easeOut)} />
          <PlayerCard x={1210} y={250} c="#B67CFF" who="ИГРОК №2 · ЛЕНА" goal="ОБЕСПЕЧИТЬ ВСТРЕЧУ" p={ramp(f, fl + 30, fl + 50, easeOut)} />
        </div>
      ) : null}
      {endP > 0 ? (
        <div style={{position: 'absolute', inset: 0, background: `rgba(3,2,8,${0.75 * endP})`}}>
          <div style={{position: 'absolute', left: 0, right: 0, top: 300, textAlign: 'center', opacity: endP, transform: `scale(${1.15 - 0.15 * endP}) translateX(${glitchTitle ? (rnd(f, 3) - 0.5) * 30 : 0}px)`}}>
            <div style={{fontFamily: MONO, fontWeight: 700, fontSize: 30, color: '#B67CFF', letterSpacing: 14}}>ЧАСТЬ 1</div>
            <div style={{fontFamily: DISPLAY, fontWeight: 900, fontSize: 150, color: '#FFFFFF', letterSpacing: 6, marginTop: 10, textShadow: glitchTitle ? '8px 0 #FF2D6F, -8px 0 #2DF0FF' : '0 0 40px rgba(182,124,255,0.7)'}}>ВТОРОЙ ШАНС</div>
            <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 40, color: '#E9F3FF', letterSpacing: 8, marginTop: 26, opacity: ramp(f, end + 30, end + 50)}}>
              ПРОДОЛЖЕНИЕ СЛЕДУЕТ{Math.floor(f / 20) % 2 ? '▌' : ' '}
            </div>
          </div>
        </div>
      ) : null}
      <div style={{position: 'absolute', inset: 0, background: '#000', opacity: out}} />
      {f >= panel ? null : null}
    </div>
  );
};

const PlayerCard: React.FC<{x: number; y: number; c: string; who: string; goal: string; p: number}> = ({x, y, c, who, goal, p}) => (
  <div style={{position: 'absolute', left: x, top: y, width: 540, opacity: p, transform: `translateY(${(1 - p) * 20}px)`}}>
    <div style={{background: 'rgba(5,6,16,0.8)', border: `2px solid ${c}`, borderRadius: 10, padding: '14px 22px', boxShadow: `0 0 30px ${c}88`, textAlign: 'center'}}>
      <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 26, color: c, letterSpacing: 2}}>{who}</div>
      <div style={{fontFamily: MONO, fontWeight: 500, fontSize: 20, color: '#BFC8DA', marginTop: 6}}>ЗАДАНИЕ:</div>
      <div style={{fontFamily: DISPLAY, fontWeight: 900, fontSize: 30, color: '#FFFFFF', marginTop: 2}}>{goal}</div>
    </div>
  </div>
);
