import React from 'react';
import {V} from '../vert';
import {back, clamp, easeOut, ramp, rnd} from '../anim';
import {HAND} from '../fonts';
import {Drops} from './Fx';
import {CrookedSun} from './Text';

/** Крупная бутылка лимонада (SVG <g>), центр дна в (x,y), высота ~ 760*s */
export const BigBottle: React.FC<{f: number; x: number; y: number; s?: number; tint?: string; text?: string; write?: number; sun?: number; rot?: number; level?: number; name?: string}> = ({
  f, x, y, s = 1, tint = '#FFE36E', text = 'Пей. Станет легче', write = 1, sun = 1, rot = 0, level = 1, name,
}) => {
  const id = `bb${Math.round(x)}${Math.round(y)}`;
  const H = 760;
  const body = `M -150 0 L -150 -430 Q -150 -500 -90 -540 L -60 -560 L -60 -680 L 60 -680 L 60 -560 L 90 -540 Q 150 -500 150 -430 L 150 0 Q 150 20 130 20 L -130 20 Q -150 20 -150 0 Z`;
  const liquidTop = -520 + (1 - level) * 480;
  return (
    <g transform={`translate(${x} ${y}) rotate(${rot}) scale(${s})`}>
      <defs>
        <clipPath id={`${id}-c`}>
          <path d={body} />
        </clipPath>
        <linearGradient id={`${id}-g`} x1="0" x2="1" y1="0" y2="0">
          <stop offset="0" stopColor={tint} stopOpacity="0.95" />
          <stop offset="0.5" stopColor={tint} stopOpacity="0.75" />
          <stop offset="1" stopColor={tint} stopOpacity="0.95" />
        </linearGradient>
      </defs>
      <ellipse cx={0} cy={26} rx={190} ry={26} fill="#000" opacity={0.22} />
      <path d={body} fill="#EAF7FF" opacity={0.35} />
      <g clipPath={`url(#${id}-c)`}>
        <rect x={-160} y={liquidTop} width={320} height={H} fill={`url(#${id}-g)`} />
        {level > 0.05 ? (
          <>
            {/* дольки лимона и мята внутри */}
            {[[-70, -140, 0], [60, -260, 1], [-40, -380, 2]].map(([lx, ly, i]) => (
              <g key={i} transform={`translate(${lx} ${ly + Math.sin(f * 0.03 + i) * 6}) rotate(${i * 40 + f * 0.1})`}>
                <circle r={46} fill="#FFF3A0" opacity={0.85} />
                <circle r={46} fill="none" stroke="#F2C230" strokeWidth={6} />
                {Array.from({length: 8}).map((_, k) => <line key={k} x1={0} y1={0} x2={Math.cos((k / 8) * 6.28) * 40} y2={Math.sin((k / 8) * 6.28) * 40} stroke="#F2C230" strokeWidth={3} />)}
              </g>
            ))}
            {[[70, -110], [-80, -300], [80, -420]].map(([lx, ly], i) => (
              <ellipse key={'m' + i} cx={lx} cy={ly + Math.sin(f * 0.04 + i) * 5} rx={18} ry={36} fill="#5DBB63" transform={`rotate(${30 + i * 50} ${lx} ${ly})`} />
            ))}
            {Array.from({length: 14}).map((_, i) => {
              const by = -((f * (1.2 + rnd(i, 3)) + rnd(i, 4) * 500) % 500);
              return <circle key={'b' + i} cx={-120 + rnd(i, 5) * 240} cy={by} r={3 + rnd(i, 6) * 5} fill="#FFFFFF" opacity={0.6} />;
            })}
          </>
        ) : null}
        <rect x={-110} y={-520} width={26} height={500} fill="#FFFFFF" opacity={0.35} />
        <Drops x={-150} y={-540} w={300} h={540} n={34} f={f} />
      </g>
      {/* крышка */}
      <rect x={-68} y={-720} width={136} height={50} rx={10} fill="#3BA55C" />
      {Array.from({length: 9}).map((_, i) => <rect key={i} x={-62 + i * 15} y={-716} width={6} height={42} fill="#2F8A4A" />)}
      {/* этикетка */}
      <g>
        <rect x={-150} y={-330} width={300} height={230} fill="#FFFDF3" />
        <rect x={-150} y={-330} width={300} height={230} fill="none" stroke="#E9DFC8" strokeWidth={4} />
        {sun > 0 ? (
          <g opacity={sun} transform={`translate(0 ${-250}) scale(${0.7 + 0.3 * sun})`}>
            <CrookedSun x={0} y={0} r={48} spin={Math.sin(f * 0.05) * 4} />
          </g>
        ) : null}
        {name ? (
          <text x={0} y={-150} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={54} fill="#E8590C">
            {name}
          </text>
        ) : null}
        {!name ? (
          <g>
            <clipPath id={`${id}-w`}>
              <rect x={-140} y={-190} width={280 * write} height={90} />
            </clipPath>
            <text x={0} y={-150} textAnchor="middle" fontFamily={HAND} fontWeight={700} fontSize={44} fill="#2B3A67" clipPath={`url(#${id}-w)`}>
              {text}
            </text>
          </g>
        ) : null}
      </g>
    </g>
  );
};

/** Значок вкуса (лимон/мята/мёд/?) — всплывает с пружинкой. Экранные координаты, div. */
export const FlavorPop: React.FC<{f: number; at: number; x: number; y: number; kind: 'lemon' | 'mint' | 'honey' | 'mystery' | 'berry' | 'melon' | 'cucumber' | 'salt'; label: string}> = ({f, at, x, y, kind, label}) => {
  if (f < at) return null;
  const a = ramp(f, at, at + 16, back);
  const fl = Math.sin((f - at) * 0.06) * 8;
  const icon = (() => {
    switch (kind) {
      case 'lemon':
        return (
          <g>
            <circle r={62} fill="#FFF3A0" stroke="#F2C230" strokeWidth={10} />
            {Array.from({length: 8}).map((_, k) => <line key={k} x1={0} y1={0} x2={Math.cos((k / 8) * 6.28) * 52} y2={Math.sin((k / 8) * 6.28) * 52} stroke="#F2C230" strokeWidth={5} />)}
          </g>
        );
      case 'mint':
        return (
          <g>
            <ellipse cx={-22} cy={0} rx={30} ry={60} fill="#51CF66" transform="rotate(-30 -22 0)" />
            <ellipse cx={22} cy={-6} rx={30} ry={60} fill="#40C057" transform="rotate(25 22 -6)" />
            <line x1={0} y1={50} x2={0} y2={-20} stroke="#2B8A3E" strokeWidth={6} />
          </g>
        );
      case 'honey':
        return <path d="M 0 -64 C 40 -10 52 20 40 44 C 26 70 -26 70 -40 44 C -52 20 -40 -10 0 -64 Z" fill="#FFB400" stroke="#E08A00" strokeWidth={6} />;
      case 'berry':
        return <path d="M 0 60 C -60 20 -54 -40 0 -36 C 54 -40 60 20 0 60 Z" fill="#E03131" />;
      case 'melon':
        return <path d="M -64 -10 A 64 64 0 0 0 64 -10 Z" fill="#FF6B81" stroke="#2F9E44" strokeWidth={14} />;
      case 'cucumber':
        return <ellipse rx={70} ry={34} fill="#69DB7C" stroke="#2B8A3E" strokeWidth={10} />;
      case 'salt':
        return (
          <g>
            {Array.from({length: 16}).map((_, k) => <rect key={k} x={-40 + rnd(k, 1) * 80} y={-40 + rnd(k, 2) * 80} width={10} height={10} fill="#FFFFFF" transform={`rotate(${k * 23})`} />)}
          </g>
        );
      default:
        return (
          <g>
            <circle r={70} fill="#7048E8" opacity={0.35 + 0.2 * Math.sin(f * 0.2)} />
            <text x={0} y={34} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={110} fill="#FFFFFF">?</text>
          </g>
        );
    }
  })();
  return (
    <V x={x - 130} w={260}>
    <div style={{position: 'absolute', left: x - 110, top: y - 110 + fl, width: 220, height: 280, transform: `scale(${a})`, opacity: clamp(a * 2)}}>
      <svg width={220} height={220} viewBox="-110 -110 220 220" style={{filter: 'drop-shadow(0 10px 12px rgba(0,0,0,0.25))'}}>
        {icon}
      </svg>
      <div style={{position: 'absolute', left: '50%', top: 200, transform: 'translateX(-50%)', fontFamily: 'Rubik', fontWeight: 900, fontSize: 34, lineHeight: 1.05, color: '#FFFFFF', padding: '6px 14px 8px', background: '#E8590C', borderRadius: 10, boxShadow: '0 5px 0 rgba(0,0,0,0.25)', whiteSpace: 'nowrap'}}>{label}</div>
    </div>
    </V>
  );
};

/** Кошка: сидит или уходит (walk 0..1) */
export const Cat: React.FC<{f: number; x: number; y: number; s?: number; walk?: number; look?: number; flip?: boolean}> = ({f, x, y, s = 1, walk = 0, look = 0, flip}) => {
  const ph = f * 0.35;
  const walking = walk > 0;
  return (
    <g transform={`translate(${x} ${y}) scale(${flip ? -s : s} ${s})`}>
      {walking ? (
        <g>
          <ellipse cx={0} cy={-46} rx={58} ry={30} fill="#F08C3A" />
          {[-38, -18, 22, 42].map((lx, i) => <line key={i} x1={lx} y1={-30} x2={lx + Math.sin(ph + i * 1.6) * 12} y2={0} stroke="#E0782A" strokeWidth={12} strokeLinecap="round" />)}
          <circle cx={60} cy={-72} r={26} fill="#F08C3A" />
          <path d="M 46 -92 L 50 -114 L 62 -96 M 70 -94 L 80 -112 L 82 -90" fill="#F08C3A" />
          <path d={`M -56 -52 Q -96 -70 ${-90 + Math.sin(ph) * 8} -110`} stroke="#F08C3A" strokeWidth={10} fill="none" strokeLinecap="round" />
          <circle cx={68} cy={-74} r={4} fill="#222" />
        </g>
      ) : (
        <g>
          <ellipse cx={0} cy={-40} rx={38} ry={42} fill="#F08C3A" />
          <circle cx={0} cy={-96} r={30} fill="#F08C3A" />
          <path d="M -24 -112 L -20 -140 L -6 -120 M 24 -112 L 20 -140 L 6 -120" fill="#F08C3A" />
          {[-12, 12].map((ex) => <ellipse key={ex} cx={ex + look * 6} cy={-98} rx={5} ry={look < -0.5 ? 2 : 7} fill="#222" />)}
          <path d="M -5 -86 L 5 -86 L 0 -80 Z" fill="#E8590C" />
          <path d={`M 30 -10 Q 70 -10 ${64 + Math.sin(f * 0.07) * 8} -50`} stroke="#F08C3A" strokeWidth={10} fill="none" strokeLinecap="round" />
          {[-14, 14].map((sx) => <path key={sx} d={`M ${sx} -90 l ${sx * 2} -4 M ${sx} -86 l ${sx * 2} 2`} stroke="#6B3A1A" strokeWidth={1.5} />)}
        </g>
      )}
    </g>
  );
};

/** Конверт крупно; glow 0..1 — просвечивает «РЕЦЕПТ» */
export const BigEnvelope: React.FC<{f: number; x: number; y: number; s?: number; rot?: number; glow?: number; crumple?: number; to?: string}> = ({f, x, y, s = 1, rot = -4, glow = 0, crumple = 0, to = 'Соне'}) => (
  <g transform={`translate(${x} ${y}) rotate(${rot}) scale(${s})`}>
    <rect x={-330} y={-200} width={660} height={400} rx={10} fill="#F3E7CC" />
    {glow > 0 ? <rect x={-330} y={-200} width={660} height={400} rx={10} fill="#FFF1B0" opacity={glow * 0.8} /> : null}
    {glow > 0 ? (
      <g opacity={glow}>
        <text x={0} y={40} textAnchor="middle" fontFamily="Rubik" fontWeight={900} fontSize={120} fill="#C99A2E" opacity={0.55}>
          РЕЦЕПТ
        </text>
        {[0, 1, 2].map((i) => <line key={i} x1={-200} x2={200 - i * 60} y1={90 + i * 26} y2={90 + i * 26} stroke="#C99A2E" strokeWidth={8} opacity={0.4} />)}
      </g>
    ) : null}
    <path d="M -330 -200 L 0 40 L 330 -200" stroke="#C9B48A" strokeWidth={8} fill="none" />
    <path d="M -330 200 L -60 0 M 330 200 L 60 0" stroke="#D8C49C" strokeWidth={5} fill="none" />
    <text x={-150} y={150} fontFamily={HAND} fontWeight={700} fontSize={96} fill="#2B3A67" transform="rotate(-6 -150 150)">
      {to}
    </text>
    <CrookedSun x={240} y={-120} r={46} spin={Math.sin(f * 0.04) * 5} />
    {crumple > 0
      ? [0, 1, 2, 3, 4].map((i) => <path key={i} d={`M ${-300 + i * 140} ${-200 + (i % 2) * 60} l ${60} ${200 + (i % 3) * 60}`} stroke="#BFA87A" strokeWidth={3} opacity={crumple} />)
      : null}
  </g>
);

/** Рамка «комикс-панели» (div) */
export const Panel: React.FC<{f: number; at: number; x: number; y: number; w: number; h: number; rot?: number; children: React.ReactNode; out?: number; vk?: number}> = ({f, at, x, y, w, h, rot = 0, children, out = 1e9, vk = 0.78}) => {
  if (f < at || f > out) return null;
  const a = ramp(f, at, at + 14, back);
  const o = 1 - ramp(f, out - 10, out);
  return (
    <V x={x} w={w} k={vk}>
    <div style={{position: 'absolute', left: x, top: y, width: w, height: h, transform: `rotate(${rot}deg) scale(${0.6 + 0.4 * a})`, opacity: Math.min(clamp(a * 2), o), border: '10px solid #FFFFFF', borderRadius: 8, boxShadow: '0 18px 40px rgba(0,0,0,0.45)', overflow: 'hidden', background: '#222'}}>
      {children}
    </div>
    </V>
  );
};

/** Пузырёк «подпись» в стиле комикса */
export const Caption: React.FC<{f: number; at: number; text: string; x: number; y: number; rot?: number; size?: number}> = ({f, at, text, x, y, rot = -3, size = 44}) => {
  if (f < at) return null;
  const a = ramp(f, at, at + 12, easeOut);
  return (
    <V x={x} w={text.length * size * 0.5 + 40}>
    <div style={{position: 'absolute', left: x, top: y, transform: `rotate(${rot}deg) translateY(${(1 - a) * 20}px)`, opacity: a, background: '#FFE14D', color: '#1A1A1A', fontFamily: HAND, fontWeight: 700, fontSize: size, padding: '2px 16px 6px', borderRadius: 6, boxShadow: '0 6px 0 rgba(0,0,0,0.25)'}}>
      {text}
    </div>
    </V>
  );
};
