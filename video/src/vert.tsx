import React from 'react';

/**
 * Вертикальный режим (Shorts 9:16): кадр 16:9 увеличивается в VS раз и обрезается по ширине до 1080.
 * Экранные плашки (панели, подписи, «удары») сдвигаются к центру и ужимаются, чтобы не уйти за край.
 */
export const VERT = {on: false};
export const VS = 0.92;
export const VW = 1080 / VS;
export const V0 = 960 - VW / 2;
export const V1 = 960 + VW / 2;
export const vx = (x: number) => (VERT.on ? 960 + (x - 960) * 0.5 : x);

/** Обёртка для плашки шириной w с левым краем x (экранные координаты 16:9) */
export const V: React.FC<{x: number; w: number; k?: number; children: React.ReactNode}> = ({x, w, k = 1, children}) => {
  if (!VERT.on) return <>{children}</>;
  const s = Math.min(k, (VW * 0.9) / w);
  const cx = x + w / 2;
  const half = (w * s) / 2;
  const nx = Math.max(V0 + 18 + half, Math.min(V1 - 18 - half, vx(cx)));
  return (
    <div style={{position: 'absolute', left: 0, top: 0, width: 1920, height: 1080, transform: `translateX(${nx - cx}px) scale(${s})`, transformOrigin: `${cx}px 540px`, pointerEvents: 'none'}}>
      {children}
    </div>
  );
};
