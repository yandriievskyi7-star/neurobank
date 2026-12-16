import React from 'react';
import {V, V0, V1, VERT} from '../vert';
import {clamp, ramp, rnd} from '../anim';
import {Person, Look, shade} from '../components/Person';
import {CrookedSun} from '../components/Text';
import {MiniBottle} from '../components/Props';
import {LOOKS} from '../cast';
import {HAND, MONO, RUBIK, SANS} from '../fonts';

/** Фото пары (для билборда, экрана, рамки): viewBox 0 0 400 300 */
export const CouplePhoto: React.FC<{f: number; w: number; h: number; x?: number; y?: number; bg?: string; event?: boolean}> = ({f, w, h, x = 0, y = 0, bg = '#FFE7A0', event}) => (
  <svg x={x} y={y} width={w} height={h} viewBox="0 0 400 300" preserveAspectRatio="xMidYMid slice">
    <rect width={400} height={300} fill={bg} />
    <circle cx={330} cy={60} r={120} fill="#FFFFFF" opacity={0.35} />
    <Person id={`cp-s-${w}`} kind="adultF" look={event ? LOOKS.sonyaEvent : LOOKS.sonya24} x={170} y={560} s={0.95} face={{smile: 0.9, happyEyes: 1, turn: 0.3, lookX: 0.4}} />
    <Person id={`cp-d-${w}`} kind="adultM" look={LOOKS.den24} x={250} y={560} s={0.95} face={{smile: 0.9, turn: -0.3, lookX: -0.3}} pose={{armL: -40, elbowL: 60}} />
    {f >= 0 ? null : null}
  </svg>
);

/** Улица с билбордом (мир 2400×1200, тротуар y=900) */
export const BillboardStreet: React.FC<{f: number; mode?: 'day' | 'evening'}> = ({f, mode = 'day'}) => {
  const ev = mode === 'evening';
  return (
    <g>
      <defs>
        <linearGradient id={`bb-sky-${mode}`} x1="0" x2="0" y1="0" y2="1">
          <stop offset="0" stopColor={ev ? '#3B2F6B' : '#7CC4F2'} />
          <stop offset="1" stopColor={ev ? '#F08A5D' : '#DFF2FC'} />
        </linearGradient>
      </defs>
      <rect x={-300} y={-200} width={3000} height={1400} fill={`url(#bb-sky-${mode})`} />
      {Array.from({length: 14}).map((_, i) => {
        const h = 300 + rnd(i, 2) * 380;
        const x = -300 + i * 210;
        return (
          <g key={i}>
            <rect x={x} y={900 - h} width={190} height={h} fill={shade(ev ? '#5A4A78' : '#B8C4D4', -rnd(i, 3) * 0.2)} />
            {Array.from({length: Math.floor(h / 60)}).map((_, j) => [0, 1, 2].map((k) => (
              <rect key={`${j}${k}`} x={x + 20 + k * 56} y={900 - h + 24 + j * 60} width={36} height={30} fill={ev ? (rnd(i * 9 + j * 3 + k, 5) > 0.5 ? '#FFD98A' : '#3A3050') : '#E8F1F8'} opacity={0.9} />
            )))}
          </g>
        );
      })}
      {/* билборд */}
      <g transform="translate(1250 120)">
        <rect x={-14} y={420} width={28} height={360} fill="#555" />
        <rect x={-560} y={0} width={1120} height={440} fill="#222" />
        <CouplePhoto f={f} w={640} h={420} x={-550} y={10} />
        <rect x={90} y={10} width={460} height={420} fill="#FFF4D6" />
        <text x={320} y={150} textAnchor="middle" fontFamily={RUBIK} fontWeight={900} fontSize={110} fill="#E8590C">
          СОНЯ
        </text>
        <text x={320} y={215} textAnchor="middle" fontFamily={HAND} fontWeight={700} fontSize={50} fill="#2B3A67">
          вкус первой любви
        </text>
        <MiniBottle x={320} y={410} s={1.25} label="СОНЯ" />
        <CrookedSun x={480} y={70} r={34} />
      </g>
      <rect x={-300} y={900} width={3000} height={400} fill="#9A958E" />
      <rect x={-300} y={890} width={3000} height={14} fill="#C9C4BB" />
    </g>
  );
};

/** Полка магазина с бутылками «Соня» (SVG 1920×1080) */
export const Shelf: React.FC<{f: number}> = ({f}) => (
  <g>
    <rect x={0} y={0} width={1920} height={1080} fill="#F2F4F6" />
    {[260, 560, 860].map((y, j) => (
      <g key={y}>
        <rect x={0} y={y} width={1920} height={26} fill="#C9CED6" />
        <rect x={0} y={y + 26} width={1920} height={40} fill="#E9ECF0" />
        {Array.from({length: 13}).map((_, i) => (
          <g key={i}>
            <MiniBottle x={90 + i * 145} y={y} s={1.55} label="СОНЯ" tint={['#FFE36E', '#FFE36E', '#FF9EB5', '#9BE15D'][(i + j) % 4]} />
          </g>
        ))}
        {Array.from({length: 6}).map((_, i) => (
          <g key={'p' + i} transform={`translate(${160 + i * 310} ${y + 30})`}>
            <rect x={-50} y={0} width={100} height={34} fill="#FFE14D" />
            <text x={0} y={26} textAnchor="middle" fontFamily={RUBIK} fontWeight={900} fontSize={24} fill="#C92A2A">
              89₽
            </text>
          </g>
        ))}
      </g>
    ))}
    <rect x={0} y={0} width={1920} height={1080} fill="url(#none)" opacity={0} />
    {f < 0 ? null : null}
  </g>
);

/** Телестудия с интервью (SVG 1920×1080) */
export const TVStudio: React.FC<{f: number; mouth: number; hearts?: number; children?: React.ReactNode}> = ({f, mouth, children}) => (
  <g>
    <defs>
      <linearGradient id="tv-bg" x1="0" x2="1" y1="0" y2="1">
        <stop offset="0" stopColor="#1B2A6B" />
        <stop offset="1" stopColor="#5B2A86" />
      </linearGradient>
    </defs>
    <rect x={0} y={0} width={1920} height={1080} fill="url(#tv-bg)" />
    {Array.from({length: 9}).map((_, i) => <rect key={i} x={i * 240 - (f % 240)} y={0} width={110} height={1080} fill="#FFFFFF" opacity={0.03} />)}
    <circle cx={1500} cy={380} r={330} fill="#FFD43B" opacity={0.12} />
    <CrookedSun x={1500} y={380} r={150} color="#FFC21A" />
    <Person id="tv-den" kind="adultM" look={LOOKS.den24} x={800} y={1820} s={2.7} face={{mouth, smile: 0.7, lookX: 0.3, turn: 0.15, blink: Math.sin(f * 0.07) > 0.95 ? 1 : 0}} pose={{armR: 40, elbowR: -100, armL: -40, elbowL: 100}} />
    {children}
    {/* плашка */}
    <g transform={VERT.on ? `translate(${V0 + 40} 790) scale(0.85)` : 'translate(110 760)'}>
      <rect x={0} y={0} width={980} height={86} fill="#E8590C" />
      <rect x={0} y={86} width={760} height={56} fill="#FFFFFF" />
      <text x={30} y={60} fontFamily={RUBIK} fontWeight={900} fontSize={50} fill="#FFFFFF">
        ДЕНИС ГРОМОВ
      </text>
      <text x={30} y={126} fontFamily={SANS} fontWeight={800} fontSize={34} fill="#222">
        основатель «Соня»
      </text>
    </g>
    <g transform={VERT.on ? `translate(${V1 - 220} 70)` : 'translate(1660 70)'}>
      <rect x={0} y={0} width={180} height={56} rx={6} fill="#C92A2A" />
      <text x={90} y={40} textAnchor="middle" fontFamily={MONO} fontWeight={800} fontSize={30} fill="#FFFFFF">
        ● LIVE
      </text>
    </g>
  </g>
);

const LAB: Look = {...LOOKS.den24, skin: '#EBC3A3', hair: '#5A4632', hairStyle: 'short', top: '#F7F9FB', top2: '#DDE3E8', topStyle: 'coat', tie: undefined, glasses: true, sleeves: 'long', pants: '#47505E', legs: 'jeans'};
const LAB2: Look = {...LOOKS.sonya24, hair: '#2E2420', hairStyle: 'bob', top: '#F7F9FB', top2: '#DDE3E8', topStyle: 'coat', earring: false};

/** Лаборатория: доска «вкус №48», технологи (SVG мир 1920×1080, пол y=920) */
export const Lab: React.FC<{f: number; n?: number; grimace?: number}> = ({f, n = 48, grimace = 0}) => (
  <g>
    <rect x={0} y={0} width={1920} height={1080} fill="#E3ECF1" />
    {Array.from({length: 12}).map((_, i) => <rect key={i} x={0} y={i * 90} width={1920} height={2} fill="#C9D6DE" />)}
    <rect x={0} y={920} width={1920} height={160} fill="#B7C4CC" />
    {/* доска */}
    <g transform="translate(330 140)">
      <rect x={0} y={0} width={620} height={400} fill="#FFFFFF" stroke="#9AA6B2" strokeWidth={10} />
      <text x={40} y={90} fontFamily={HAND} fontWeight={700} fontSize={64} fill="#1C3D8F">
        Вкус №{n}
      </text>
      {['лимон ✓', 'мята ✓', 'мёд ✓', '??? — НЕ ТО'].map((t, i) => (
        <text key={i} x={60} y={170 + i * 56} fontFamily={HAND} fontWeight={700} fontSize={46} fill={i === 3 ? '#C92A2A' : '#1C3D8F'}>
          {t}
        </text>
      ))}
      <path d="M 400 60 L 560 330 M 560 60 L 400 330" stroke="#E03131" strokeWidth={16} strokeLinecap="round" opacity={0.85} />
    </g>
    {/* стол с колбами */}
    <rect x={1000} y={640} width={860} height={22} fill="#8D99A6" />
    <rect x={1040} y={662} width={18} height={258} fill="#6B7682" />
    <rect x={1800} y={662} width={18} height={258} fill="#6B7682" />
    {Array.from({length: 7}).map((_, i) => (
      <g key={i} transform={`translate(${1080 + i * 110} 640)`}>
        <path d="M -18 -100 L 18 -100 L 18 -60 L 40 0 L -40 0 L -18 -60 Z" fill="#E9F6FF" opacity={0.7} />
        <path d="M -30 -24 L 30 -24 L 40 0 L -40 0 Z" fill={['#FFE36E', '#FFD43B', '#FAB005', '#FFE066'][i % 4]} />
      </g>
    ))}
    <Person id="lab-1" kind="adultM" look={LAB} x={1180} y={920} s={0.95} face={{smile: grimace ? -0.6 : 0.1, browKnit: grimace, o: grimace * 0.4, lookX: 0.4, blink: Math.sin(f * 0.06) > 0.96 ? 1 : 0}} hold="glass" pose={{armR: 140, elbowR: 40}} />
    <Person id="lab-2" kind="adultF" look={LAB2} x={1560} y={920} s={0.95} face={{smile: grimace ? -0.5 : 0.1, browKnit: grimace * 0.8, lookX: -0.4, sad: grimace * 0.5}} pose={{armL: -40, elbowL: -60}} hold="glass" holdSide="L" />
  </g>
);

/** Телефон крупно (div, экранные координаты): рука держит телефон, screen — содержимое экрана 540×1000 */
export const PhoneCU: React.FC<{f: number; x?: number; y?: number; s?: number; rot?: number; screen: React.ReactNode; night?: boolean}> = ({x = 960, y = 560, s = 1, rot = -4, screen, night = true}) => (
  <div style={{position: 'absolute', left: x - 290 * s, top: y - 520 * s, width: 580 * s, height: 1100 * s, transform: `rotate(${rot}deg)`}}>
    <div style={{position: 'absolute', inset: 0, borderRadius: 70 * s, background: '#111', boxShadow: night ? '0 0 120px rgba(120,170,255,0.35)' : '0 30px 60px rgba(0,0,0,0.4)'}} />
    <div style={{position: 'absolute', left: 20 * s, top: 20 * s, right: 20 * s, bottom: 20 * s, borderRadius: 52 * s, overflow: 'hidden', background: '#FFFFFF'}}>
      <div style={{width: 540, height: 1060, transform: `scale(${s})`, transformOrigin: '0 0', position: 'relative'}}>{screen}</div>
    </div>
    <div style={{position: 'absolute', left: '50%', top: 34 * s, width: 120 * s, height: 30 * s, marginLeft: -60 * s, borderRadius: 20 * s, background: '#000'}} />
  </div>
);

/** Экраны телефона для поиска Ильи */
export const PhoneScreen: React.FC<{f: number; mode: 'search' | 'none' | 'call' | 'map' | 'card'; t: number; time?: string}> = ({f, mode, t, time = '02:14'}) => {
  const bar = (
    <div style={{height: 70, display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '0 40px', fontFamily: SANS, fontWeight: 800, fontSize: 26, color: '#111'}}>
      <span>{time}</span>
      <span>▮▮▮ 23%</span>
    </div>
  );
  const typed = 'Илья кафе лимонад'.slice(0, Math.floor(clamp(t / 50) * 17));
  if (mode === 'search' || mode === 'none') {
    return (
      <div style={{position: 'absolute', inset: 0, background: '#F4F5F7'}}>
        {bar}
        <div style={{margin: '20px 30px', padding: '18px 24px', background: '#FFFFFF', borderRadius: 40, fontFamily: SANS, fontWeight: 700, fontSize: 32, color: '#222', boxShadow: '0 4px 12px rgba(0,0,0,0.08)'}}>
          🔍 {mode === 'search' ? typed : 'Илья Белов'}
          {mode === 'search' && Math.floor(f / 15) % 2 ? '|' : ''}
        </div>
        {mode === 'none'
          ? ['ВКонтакте', 'Instagram', 'Telegram'].map((s, i) => (
              <div key={s} style={{margin: '22px 30px', padding: '28px 30px', background: '#FFFFFF', borderRadius: 24, fontFamily: SANS, fontWeight: 800, fontSize: 34, color: '#333', opacity: ramp(t, i * 10, i * 10 + 10), display: 'flex', justifyContent: 'space-between'}}>
                <span>{s}</span>
                <span style={{color: '#E03131'}}>не найден</span>
              </div>
            ))
          : null}
      </div>
    );
  }
  if (mode === 'call') {
    return (
      <div style={{position: 'absolute', inset: 0, background: 'linear-gradient(#2B3A67, #121A33)', color: '#FFFFFF', fontFamily: SANS, textAlign: 'center'}}>
        {bar}
        <div style={{marginTop: 120, width: 220, height: 220, borderRadius: 110, background: '#F2CF6B', margin: '120px auto 0', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 110, fontWeight: 900, color: '#2B3A67'}}>И</div>
        <div style={{marginTop: 40, fontSize: 54, fontWeight: 800}}>Илья (2015)</div>
        <div style={{marginTop: 20, fontSize: 34, fontWeight: 700, color: t > 60 ? '#FF8787' : '#C9D3F0'}}>{t > 60 ? 'Абонент недоступен' : 'Вызов' + '.'.repeat(1 + (Math.floor(f / 20) % 3))}</div>
        <div style={{marginTop: 300, width: 130, height: 130, borderRadius: 65, background: '#E03131', margin: '300px auto 0', fontSize: 60, lineHeight: '130px'}}>✆</div>
      </div>
    );
  }
  if (mode === 'map') {
    return (
      <div style={{position: 'absolute', inset: 0, background: '#E9EEE4'}}>
        {bar}
        <svg width={540} height={990} style={{position: 'absolute', top: 70}}>
          {Array.from({length: 12}).map((_, i) => <line key={i} x1={0} y1={i * 90 + 20} x2={540} y2={i * 90 - 60} stroke="#FFFFFF" strokeWidth={18} />)}
          {Array.from({length: 8}).map((_, i) => <line key={'v' + i} x1={i * 80} y1={0} x2={i * 80 + 60} y2={990} stroke="#FFFFFF" strokeWidth={14} />)}
          <rect x={60} y={500} width={200} height={140} fill="#C3E6B4" />
          <path d="M 80 900 Q 200 700 300 600 T 380 380" stroke="#4C6EF5" strokeWidth={10} fill="none" strokeDasharray="1000" strokeDashoffset={1000 * (1 - clamp(t / 60))} />
          <g transform={`translate(380 ${380 - Math.abs(Math.sin(f * 0.12)) * 14})`}>
            <path d="M 0 0 C -40 -50 -40 -100 0 -100 C 40 -100 40 -50 0 0 Z" fill="#E03131" />
            <circle cx={0} cy={-68} r={16} fill="#FFFFFF" />
          </g>
        </svg>
        <div style={{position: 'absolute', bottom: 40, left: 30, right: 30, padding: '24px 30px', background: '#FFFFFF', borderRadius: 24, fontFamily: SANS, fontWeight: 800, fontSize: 32, color: '#222'}}>другой конец города · 34 мин</div>
      </div>
    );
  }
  return (
    <div style={{position: 'absolute', inset: 0, background: '#F4F5F7', fontFamily: SANS}}>
      {bar}
      <div style={{margin: '30px', height: 380, borderRadius: 28, background: '#F3E3C7', position: 'relative', overflow: 'hidden'}}>
        <svg width={480} height={380}>
          <rect width={480} height={380} fill="#F3E3C7" />
          <rect x={0} y={250} width={480} height={130} fill="#B9794A" />
          <CrookedSun x={240} y={150} r={80} spin={Math.sin(f * 0.05) * 6} />
        </svg>
      </div>
      <div style={{margin: '0 40px', fontSize: 56, fontWeight: 900, color: '#111'}}>«Кривое солнце»</div>
      <div style={{margin: '14px 40px', fontSize: 32, fontWeight: 700, color: '#E8590C'}}>★★★★★ 4.9 · кафе</div>
      <div style={{margin: '14px 40px', fontSize: 30, fontWeight: 600, color: '#555', lineHeight: 1.3}}>«Лимонад как в детстве. Бариста в очках — золото»</div>
    </div>
  );
};

/** Зал презентации: LED-экран с фото, сцена y=760 (мир 2400×1200) */
export const EventHall: React.FC<{f: number; screen?: 'photo' | 'truth' | 'black'; spot?: number; spotX?: number; dim?: number}> = ({f, screen = 'photo', spot = 1, spotX = 1200, dim = 0}) => (
  <g>
    <rect x={-300} y={-200} width={3000} height={1400} fill="#0F0C1E" />
    {Array.from({length: 16}).map((_, i) => <rect key={i} x={-300 + i * 190} y={-200} width={6} height={1000} fill="#1E1A36" />)}
    {/* экран */}
    <g transform="translate(1200 330)">
      <rect x={-560} y={-260} width={1120} height={520} fill="#000" />
      {screen === 'photo' ? <CouplePhoto f={f} w={1100} h={500} x={-550} y={-250} bg="#FFD98A" event /> : null}
      {screen === 'truth' ? (
        <g>
          <rect x={-550} y={-250} width={1100} height={500} fill="#1A1A1A" />
          {Array.from({length: 40}).map((_, i) => <rect key={i} x={-550 + rnd(i + f, 1) * 1100} y={-250 + rnd(i + f, 2) * 500} width={30 + rnd(i, 3) * 200} height={4} fill="#FFFFFF" opacity={0.2} />)}
        </g>
      ) : null}
      {screen === 'photo' ? (
        <g>
          <rect x={-550} y={-250} width={1100} height={80} fill="#000" opacity={0.55} />
          <text x={0} y={-194} textAnchor="middle" fontFamily={RUBIK} fontWeight={900} fontSize={54} fill="#FFD43B">
            СОНЯ — вкус первой любви
          </text>
        </g>
      ) : null}
      {dim > 0 ? <rect x={-560} y={-260} width={1120} height={520} fill="#0F0C1E" opacity={dim} /> : null}
    </g>
    {/* сцена */}
    <rect x={300} y={760} width={1800} height={120} fill="#241C3A" />
    <rect x={300} y={750} width={1800} height={16} fill="#3E3266" />
    <rect x={-300} y={880} width={3000} height={400} fill="#120E22" />
    {/* трибуна */}
    <g transform="translate(1560 760)">
      <path d="M -70 0 L -54 -200 L 54 -200 L 70 0 Z" fill="#E9E4F5" />
      <CrookedSun x={0} y={-110} r={32} />
    </g>
    {/* прожектор */}
    {spot > 0 ? (
      <g opacity={spot}>
        <path d={`M ${spotX - 30} -200 L ${spotX + 30} -200 L ${spotX + 220} 880 L ${spotX - 220} 880 Z`} fill="#FFF3C4" opacity={0.14} />
        <ellipse cx={spotX} cy={870} rx={230} ry={36} fill="#FFF3C4" opacity={0.22} />
      </g>
    ) : null}
    {/* баннеры */}
    {[200, 2200].map((x) => (
      <g key={x} transform={`translate(${x} 120)`}>
        <rect x={-90} y={0} width={180} height={560} fill="#E8590C" />
        <CrookedSun x={0} y={120} r={50} color="#FFF3C4" />
        <text x={0} y={330} textAnchor="middle" fontFamily={RUBIK} fontWeight={900} fontSize={54} fill="#FFFFFF" transform={`rotate(90 0 330)`}>
          СОНЯ
        </text>
      </g>
    ))}
  </g>
);

/** Вспышки камер журналистов (div) */
export const Flashes: React.FC<{f: number; from: number; k?: number}> = ({f, from, k = 1}) => {
  if (f < from) return null;
  return (
    <div style={{position: 'absolute', inset: 0, pointerEvents: 'none'}}>
      {Array.from({length: 10}).map((_, i) => {
        const per = 22 + Math.floor(rnd(i, 4) * 30);
        const ph = (f - from + Math.floor(rnd(i, 5) * per)) % per;
        if (ph > 4) return null;
        const x = 100 + rnd(i, 6) * 1720;
        const y = 600 + rnd(i, 7) * 300;
        return <div key={i} style={{position: 'absolute', left: x - 140, top: y - 140, width: 280, height: 280, borderRadius: 140, background: 'radial-gradient(circle, rgba(255,255,255,1) 0%, rgba(255,255,255,0.4) 30%, rgba(255,255,255,0) 70%)', opacity: k * (1 - ph / 5)}} />;
      })}
      <div style={{position: 'absolute', inset: 0, background: '#FFFFFF', opacity: k * 0.12 * (Math.floor((f - from) / 3) % 5 === 0 ? 1 : 0)}} />
    </div>
  );
};

/** Заголовок новости (div) */
export const Headline: React.FC<{f: number; at: number; x: number; y: number; text: string; src: string; rot?: number}> = ({f, at, x, y, text, src, rot = -2}) => {
  if (f < at) return null;
  const a = ramp(f, at, at + 14);
  return (
    <V x={x} w={760} k={0.86}>
    <div style={{position: 'absolute', left: x, top: y, width: 760, transform: `rotate(${rot}deg) translateY(${(1 - a) * 40}px) scale(${0.9 + 0.1 * a})`, opacity: a, background: '#FFFFFF', borderRadius: 16, boxShadow: '0 16px 40px rgba(0,0,0,0.35)', padding: '22px 30px'}}>
      <div style={{fontFamily: MONO, fontWeight: 800, fontSize: 24, color: '#E03131', letterSpacing: 2}}>{src}</div>
      <div style={{fontFamily: RUBIK, fontWeight: 900, fontSize: 44, color: '#111', marginTop: 8, lineHeight: 1.1}}>{text}</div>
    </div>
    </V>
  );
};
