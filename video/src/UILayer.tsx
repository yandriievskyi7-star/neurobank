import React from 'react';
import {L, M, scene, TL, sec} from './tl';
import {clamp, ease, easeIn, easeOut, lerp, ramp, rnd, track, back} from './anim';
import {COL, SysPanel, Toast} from './components/UI';
import {DISPLAY, MONO} from './fonts';

/* ---------------- Счётчик «ДО ВСТРЕЧИ» ---------------- */
const H = 3600;
const counterValue = (f: number) => {
  const cIn = M('mission.counter_in');
  const lie = M('lie.lie');
  const mi = M('montage.map_in');
  const t1 = M('montage.t1'), t2 = M('montage.t2'), t3 = M('montage.t3'), t4 = M('montage.t4');
  const ein = M('emb.emb_in');
  const grab = M('emb.grab');
  const rt = (a: number, b: number) => (b - a) / 60; // реальное время в секундах
  let v = 72 * H - rt(cIn, Math.min(f, lie));
  if (f >= lie) v -= 12 * H * ramp(f, lie + 20, lie + 60, easeOut);
  if (f >= lie) v -= rt(lie, Math.min(f, mi));
  if (f >= mi) {
    const v0 = v;
    const ks: [number, number][] = [
      [mi, v0], [t1, 47 * H + 12 * 60], [t2, 33 * H + 40 * 60], [t3, 33 * H + 2 * 60], [t3 + 40, 27 * H + 2 * 60],
      [t4, 18 * H], [ein - 30, 61], [ein, 60],
    ];
    for (let i = 0; i < ks.length - 1; i++) {
      const [a, va] = ks[i];
      const [b, vb] = ks[i + 1];
      if (f >= a && f < b) v = lerp(va, vb, i === 3 ? easeOut(clamp((f - a) / (b - a))) : clamp((f - a) / (b - a)));
    }
    if (f >= ein) v = 60;
  }
  if (f >= ein) v = lerp(60, 3, Math.pow(clamp((f - ein) / (grab - ein)), 0.85));
  if (f >= grab) v = 3;
  return Math.max(0, v);
};

const fmt = (v: number) => {
  const s = Math.floor(v);
  const h = Math.floor(s / H), m = Math.floor((s % H) / 60), ss = s % 60;
  return [h, m, ss].map((x) => String(x).padStart(2, '0')).join(':');
};

const Counter: React.FC<{f: number}> = ({f}) => {
  const cIn = M('mission.counter_in');
  if (f < cIn) return null;
  const lie = M('lie.lie');
  const t3 = M('montage.t3');
  const grab = M('emb.grab');
  const fl = M('player2.final_line');
  const end = M('player2.end_card');
  const v = counterValue(f);
  const danger = v < H;
  const frozen = f >= grab;
  const fly = ramp(f, cIn + 34, cIn + 62, ease);
  const pos = track(f, {x: 960, y: 470, s: 2.3}, [
    {t: cIn + 34, d: 28, v: {x: 1660, y: 110, s: 1}},
    {t: M('emb.emb_in'), d: 40, v: {s: 1.18, y: 122, x: 1630}},
    {t: fl, d: 40, v: {x: 960, y: 150, s: 1.15}},
    {t: end, d: 30, v: {x: 960, y: 800, s: 1.35}},
  ]);
  const slam = f < cIn + 10 ? 1 + (1 - ramp(f, cIn, cIn + 10, easeOut)) * 0.9 : 1;
  const col = danger || frozen ? COL.alert : COL.info;
  const blink = frozen ? (Math.floor((f - grab) / 18) % 2 === 0 ? 1 : 0.35) : 1;
  const tick = (Math.floor(v) % 2) * 0.04;
  const penalty = (at: number, txt: string) =>
    f >= at && f < at + 90 ? (
      <div style={{position: 'absolute', left: 0, right: 0, top: 150 + ramp(f, at, at + 90) * 40, textAlign: 'center', fontFamily: MONO, fontWeight: 800, fontSize: 40, color: '#FF3B4E', opacity: 1 - ramp(f, at + 50, at + 90), textShadow: '0 0 16px rgba(255,59,78,0.8)'}}>
        {txt}
      </div>
    ) : null;
  const shake = (f >= lie && f < lie + 30) || (f >= t3 && f < t3 + 20) ? (rnd(f, 3) - 0.5) * 14 : 0;
  return (
    <div style={{position: 'absolute', left: pos.x - 210 + shake, top: pos.y - 70, width: 420, transform: `scale(${pos.s * slam})`, transformOrigin: '50% 50%', opacity: ramp(f, cIn, cIn + 4)}}>
      <div style={{background: col.bg, border: `2px solid ${col.c}`, borderRadius: 12, padding: '12px 20px 14px', textAlign: 'center', boxShadow: `0 0 ${30 + tick * 200}px ${col.glow}`}}>
        <div style={{fontFamily: MONO, fontWeight: 700, fontSize: 22, letterSpacing: 6, color: col.c}}>ДО ВСТРЕЧИ</div>
        <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 66, color: '#FFFFFF', letterSpacing: 2, lineHeight: 1.05, opacity: blink, textShadow: `0 0 20px ${col.glow}`}}>{fmt(v)}</div>
      </div>
      {penalty(lie + 18, '−12:00:00')}
      {penalty(t3, '−06:00:00')}
      {fly < 0 ? null : null}
    </div>
  );
};

/* ---------------- Панели и тосты ---------------- */
type P = {from: number; to: number; el: (f: number) => React.ReactNode; dim?: number};

const panels = (): P[] => {
  const hookEnd = scene('hook').e;
  const mis = scene('mission');
  return [
    {
      from: M('hook.rebirth'), to: hookEnd + 4, dim: 0.5,
      el: (f) => (
        <SysPanel f={f} from={M('hook.rebirth')} to={hookEnd + 4} variant="info" title="ПЕРЕРОЖДЕНИЕ ЗАВЕРШЕНО" x={590} y={190} w={900}
          rows={[{k: 'Год:', v: '2011'}, {k: 'Носитель:', v: 'Артём Соколов, 10 лет'}, {k: 'Сознание:', v: 'Максим Орлов, 32 года', hl: 'gold'}]} />
      ),
    },
    {
      from: M('mission.panel'), to: M('mission.panel_out') + 12, dim: 0.55,
      el: (f) => (
        <SysPanel f={f} from={M('mission.panel')} to={M('mission.panel_out') + 12} variant="alert" title="ЗАДАНИЕ №1" x={700} y={110} w={1100}
          rows={[
            {k: 'Основание:', v: 'желание Елены Соколовой'},
            {v: '«Лучше бы мы никогда не встречались»', quote: true, hl: 'info'},
            {k: 'Цель:', v: 'не допустить встречи Елены Соколовой и Максима Орлова'},
            {k: 'Провал:', v: 'СТИРАНИЕ ЛИЧНОСТИ', hl: 'alert', big: true},
          ]} />
      ),
    },
    {
      from: M('mission.glitch2'), to: M('mission.counter_in') + 4, dim: 0.35,
      el: (f) => (
        <SysPanel f={f} from={M('mission.glitch2')} to={M('mission.counter_in') + 4} variant="alert" title="УТОЧНЕНИЕ" x={560} y={200} w={760}
          rows={[{v: 'Временная линия изменена.', hl: 'alert'}, {k: 'Встреча:', v: 'перенесена'}]} />
      ),
    },
    {
      from: M('mission.rules'), to: mis.e + 6, dim: 0.45,
      el: (f) => (
        <SysPanel f={f} from={M('mission.rules')} to={mis.e + 6} variant="info" title="ПРАВИЛА МИРА" x={600} y={240} w={860}
          rows={[{k: 'ЛОЖЬ   →', v: 'минус время', hl: 'alert', big: true}, {k: 'ПРАВДА →', v: 'новые навыки', hl: 'gold', big: true}]} />
      ),
    },
    {
      from: M('lie.lie'), to: L('k5').s + 70, dim: 0.25,
      el: (f) => (
        <SysPanel f={f} from={M('lie.lie')} to={L('k5').s + 70} variant="alert" title="ЛОЖЬ ОБНАРУЖЕНА" y={150} w={760}
          rows={[{k: 'Штраф:', v: '−12 ЧАСОВ', hl: 'alert', big: true}]} />
      ),
    },
    {
      from: M('truth.skill'), to: L('t4').s + 30, dim: 0.35,
      el: (f) => (
        <SysPanel f={f} from={M('truth.skill')} to={L('t4').s + 30} variant="gold" title="ПРАВДА ЗАСЧИТАНА" x={620} y={170} w={900}
          rows={[{k: 'Новый навык:', v: 'ВЗГЛЯД ВЗРОСЛОГО', hl: 'gold', big: true}, {v: 'Видишь, когда тебе врут.'}]} />
      ),
    },
    {
      from: M('player2.p2_panel'), to: M('player2.final_line') + 12, dim: 0.2,
      el: (f) => (
        <SysPanel f={f} from={M('player2.p2_panel')} to={M('player2.final_line') + 12} variant="purple" title="ОБНАРУЖЕН ИГРОК №2" y={120} w={1180} header="СИСТЕМА · ВНИМАНИЕ"
          rows={[
            {k: 'Игрок:', v: 'Елена Соколова', hl: 'purple'},
            {k: 'Основание:', v: 'желание Максима Орлова'},
            {v: '«Я бы всё отдал, чтобы начать сначала»', quote: true, hl: 'purple'},
            {k: 'Задание:', v: 'обеспечить встречу'},
            {k: 'Цена провала:', v: 'ВСЁ', hl: 'alert', big: true},
          ]} />
      ),
    },
  ];
};

type T = {from: number; dur: number; variant: 'info' | 'alert' | 'gold' | 'purple'; title: string; text: string; icon: string};
const toasts = (): T[] => [
  {from: M('split.status'), dur: 200, variant: 'gold', title: 'ПОЛУЧЕН СТАТУС', text: 'МЛАДШИЙ БРАТ · голос: писклявый', icon: '↑'},
  {from: M('lena.obj'), dur: sec(4.6), variant: 'info', title: 'ОБНАРУЖЕН ОБЪЕКТ', text: 'Елена Соколова · связь: сестра (временно)', icon: '◎'},
  {from: M('montage.t1'), dur: 150, variant: 'info', title: '+10 ВЛИЯНИЕ', text: 'Телефон спрятан', icon: '+'},
  {from: M('montage.t2'), dur: 150, variant: 'info', title: '+5 ВЛИЯНИЕ', text: 'Планы сорваны', icon: '+'},
  {from: M('montage.t3'), dur: 150, variant: 'alert', title: 'ЛОЖЬ: −6 ЧАСОВ', text: '«у меня температура»', icon: '!'},
  {from: M('montage.t4'), dur: 150, variant: 'gold', title: 'НАВЫК УЛУЧШЕН', text: 'Актёрское мастерство · ур. 2', icon: '★'},
];

/** Жадное распределение слотов тостов: занятый слот не переиспользуется, пока тост виден */
let SLOTS = new Map<number, number>();
const assignSlots = (ts: T[]) => {
  const m = new Map<number, number>();
  const sorted = [...ts].sort((a, b) => a.from - b.from);
  sorted.forEach((t) => {
    const busy = sorted.filter((o) => m.has(o.from) && o.from < t.from && o.from + o.dur > t.from).map((o) => m.get(o.from));
    let s = 0;
    while (busy.includes(s)) s++;
    m.set(t.from, s);
  });
  return m;
};

export const UILayer: React.FC<{f: number}> = ({f}) => {
  const ps = panels();
  if (SLOTS.size === 0) SLOTS = assignSlots(toasts());
  const dim = ps.reduce((a, p) => Math.max(a, (p.dim ?? 0) * Math.min(ramp(f, p.from, p.from + 12), 1 - ramp(f, p.to - 12, p.to))), 0);
  const ts = toasts();
  const active = ts.filter((t) => f >= t.from && f <= t.from + t.dur);
  return (
    <div style={{position: 'absolute', inset: 0}}>
      {dim > 0 ? <div style={{position: 'absolute', inset: 0, background: '#02040A', opacity: dim}} /> : null}
      {ps.map((p, i) => (f >= p.from && f <= p.to ? <React.Fragment key={i}>{p.el(f)}</React.Fragment> : null))}
      {active.map((t) => {
        const slot = SLOTS.get(t.from) ?? 0;
        return <Toast key={t.from} f={f} from={t.from} dur={t.dur} variant={t.variant} title={t.title} text={t.text} icon={t.icon} slot={slot} />;
      })}
      <Counter f={f} />
    </div>
  );
};

export const _unused = {TL, easeIn, back, DISPLAY};
