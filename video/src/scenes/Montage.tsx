import React from 'react';
import {L, M} from '../tl';
import {back, ramp, rnd, whip} from '../anim';
import {Svg} from '../components/Cam';
import {CityMap} from '../sets/Outdoor';
import {CamView, useCam} from './common';
import {DISPLAY, MONO} from '../fonts';

const Pin: React.FC<{x: number; y: number; c: string; label: string; sub?: string; p: number; icon?: 'home' | 'pin' | 'star'; f: number}> = ({x, y, c, label, sub, p, icon = 'pin', f}) => (
  <g transform={`translate(${x} ${y}) scale(${p})`} opacity={Math.min(1, p * 1.5)}>
    <circle r={46 + 10 * Math.sin(f * 0.12)} fill={c} opacity={0.18} />
    {icon === 'home' ? (
      <g>
        <path d="M-30 4 L0 -26 L30 4 L30 32 L-30 32 Z" fill="#0A1324" stroke={c} strokeWidth={5} />
        <rect x={-8} y={12} width={16} height={20} fill={c} />
      </g>
    ) : icon === 'star' ? (
      <path d="M0 -34 l10 22 l24 3 l-18 16 l5 24 l-21 -12 l-21 12 l5 -24 l-18 -16 l24 -3 z" fill={c} />
    ) : (
      <g>
        <path d="M0 34 C-30 -4 -26 -34 0 -34 C26 -34 30 -4 0 34 Z" fill={c} />
        <circle cy={-12} r={10} fill="#0A1324" />
      </g>
    )}
    <text x={0} y={70} textAnchor="middle" fontFamily={MONO} fontWeight={800} fontSize={26} fill="#FFFFFF" stroke="#0A1324" strokeWidth={6} paintOrder="stroke">{label}</text>
    {sub ? <text x={0} y={100} textAnchor="middle" fontFamily={MONO} fontWeight={500} fontSize={20} fill={c} stroke="#0A1324" strokeWidth={5} paintOrder="stroke">{sub}</text> : null}
  </g>
);

const Badge: React.FC<{x: number; y: number; p: number; c: string; kind: 'phone' | 'x' | 'temp' | 'mask'}> = ({x, y, p, c, kind}) => (
  <g transform={`translate(${x} ${y}) scale(${p})`} opacity={Math.min(1, p * 2)}>
    <circle r={38} fill="#0A1324" stroke={c} strokeWidth={5} />
    {kind === 'phone' ? (
      <g>
        <rect x={-12} y={-20} width={24} height={40} rx={4} fill={c} />
        <line x1={-24} y1={-24} x2={24} y2={24} stroke="#FF3B4E" strokeWidth={6} strokeLinecap="round" />
      </g>
    ) : kind === 'x' ? (
      <g stroke={c} strokeWidth={8} strokeLinecap="round">
        <line x1={-16} y1={-16} x2={16} y2={16} />
        <line x1={16} y1={-16} x2={-16} y2={16} />
      </g>
    ) : kind === 'temp' ? (
      <g>
        <rect x={-6} y={-24} width={12} height={34} rx={6} fill="none" stroke={c} strokeWidth={4} />
        <circle cy={16} r={10} fill={c} />
        <rect x={-2} y={-6} width={4} height={20} fill={c} />
      </g>
    ) : (
      <g fill={c}>
        <path d="M-24 -14 Q-12 -22 0 -14 Q-2 10 -12 14 Q-22 10 -24 -14 Z" />
        <path d="M0 -6 Q12 -14 24 -6 Q22 18 12 22 Q2 18 0 -6 Z" opacity={0.7} />
      </g>
    )}
  </g>
);

export const Montage: React.FC<{f: number}> = ({f}) => {
  const mi = M('montage.map_in');
  const t1 = M('montage.t1'), t2 = M('montage.t2'), t3 = M('montage.t3'), t4 = M('montage.t4');
  const drain = M('montage.drain');
  const x6 = L('x6');
  const playing = M('montage.drain') + (x6.s - M('montage.drain'));
  const cam = useCam(
    f,
    {x: 960, y: 560, z: 1.25},
    [
      {t: mi, d: 40, v: {z: 1.05}},
      {t: t1 - 6, d: 18, e: whip, v: {x: 600, y: 600, z: 1.75}},
      {t: t2 - 6, d: 18, e: whip, v: {x: 1080, y: 700, z: 1.6}},
      {t: t3 - 6, d: 18, e: whip, v: {x: 600, y: 590, z: 1.9}},
      {t: t4 - 6, d: 18, e: whip, v: {x: 820, y: 620, z: 1.45}},
      {t: drain, d: 60, v: {x: 1000, y: 600, z: 1.05}},
      {t: x6.s, d: x6.e - x6.s + 40, e: (x) => x, v: {x: 1300, y: 740, z: 1.55}},
    ],
    [{t: t3, amp: 14, d: 16}],
    4,
    'map',
  );
  const pin = (t: number) => ramp(f, t, t + 16, back);
  const purple = ramp(f, x6.s + 40, x6.s + 70);
  const dark = ramp(f, drain, drain + 40) * 0.25;
  // календарь
  const day = f < t1 ? 0 : f < t3 ? 1 : 2;
  const flipAt = day === 1 ? t1 : day === 2 ? t3 : -100;
  const flip = ramp(f, flipAt, flipAt + 14);
  const days = [
    ['ЧТ', '15'],
    ['ПТ', '16'],
    ['СБ', '17'],
  ];
  return (
    <div style={{position: 'absolute', inset: 0}}>
      <CamView c={cam}>
        <Svg>
          <CityMap f={f} drawRoute={ramp(f, mi + 10, mi + 40)} purple={purple} />
          <Pin f={f} x={560} y={560} c="#49D2FF" label="ДОМ СОКОЛОВЫХ" sub="Лена + «Тёма»" icon="home" p={pin(mi + 6)} />
          <Pin f={f} x={1130} y={300} c="#FF5A6E" label="МАКС, 17" sub="через 3 улицы" p={pin(mi + 16)} />
          <Pin f={f} x={1500} y={820} c="#FFC24B" label="НАБЕРЕЖНАЯ" sub="СБ · 18:00 · ВСТРЕЧА" icon="star" p={pin(mi + 26)} />
          <Badge x={470} y={460} p={pin(t1)} c="#49D2FF" kind="phone" />
          <Badge x={1130} y={600} p={pin(t2)} c="#49D2FF" kind="x" />
          <Badge x={660} y={450} p={pin(t3)} c="#FF3B4E" kind="temp" />
          <Badge x={420} y={600} p={pin(t4)} c="#FFC24B" kind="mask" />
          {purple > 0 ? (
            <g opacity={purple * (rnd(Math.floor(f / 3), 5) > 0.2 ? 1 : 0.4)}>
              <Pin f={f} x={760} y={420} c="#B67CFF" label="ИГРОК ?" sub="источник: неизвестен" p={purple} />
            </g>
          ) : null}
        </Svg>
      </CamView>
      <div style={{position: 'absolute', inset: 0, background: '#000', opacity: dark}} />
      <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at 70% 75%, rgba(182,124,255,0.25), rgba(0,0,0,0) 60%)', opacity: purple}} />
      {/* отрывной календарь */}
      <div style={{position: 'absolute', right: 60, top: 300, width: 230, opacity: ramp(f, mi, mi + 12)}}>
        <div style={{background: '#F4EFE6', borderRadius: 10, overflow: 'hidden', boxShadow: '0 12px 30px rgba(0,0,0,0.5)', perspective: 600}}>
          <div style={{background: '#D93A3A', color: '#fff', fontFamily: MONO, fontWeight: 800, fontSize: 22, textAlign: 'center', padding: '8px 0', letterSpacing: 3}}>СЕНТЯБРЬ 2011</div>
          <div style={{position: 'relative', height: 180}}>
            <div style={{position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center'}}>
              <div style={{fontFamily: DISPLAY, fontWeight: 900, fontSize: 96, color: day === 2 ? '#D93A3A' : '#1E2433', lineHeight: 1}}>{days[day][1]}</div>
              <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 30, color: '#555', marginTop: 6}}>{days[day][0]}</div>
            </div>
            {flip < 1 && day > 0 ? (
              <div style={{position: 'absolute', inset: 0, background: '#F4EFE6', transformOrigin: '50% 0%', transform: `rotateX(${flip * 110}deg)`, opacity: 1 - flip * 0.6, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', borderBottom: '2px solid #ccc'}}>
                <div style={{fontFamily: DISPLAY, fontWeight: 900, fontSize: 96, color: '#1E2433', lineHeight: 1}}>{days[day - 1][1]}</div>
                <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 30, color: '#555', marginTop: 6}}>{days[day - 1][0]}</div>
              </div>
            ) : null}
          </div>
        </div>
      </div>
      {f > playing ? null : null}
    </div>
  );
};
