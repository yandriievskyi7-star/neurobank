import React from 'react';

/** Камера: точка (x,y) сцены ставится в точку экрана (sx,sy), масштаб z, поворот r. */
export const Cam: React.FC<{
  x: number; y: number; z: number; r?: number; sx?: number; sy?: number; w?: number; h?: number;
  style?: React.CSSProperties; children: React.ReactNode;
}> = ({x, y, z, r = 0, sx = 960, sy = 540, w = 1920, h = 1080, style, children}) => (
  <div style={{position: 'absolute', inset: 0, overflow: 'hidden', ...style}}>
    <div
      style={{
        position: 'absolute', left: 0, top: 0, width: w, height: h, transformOrigin: '0 0',
        transform: `translate(${sx}px, ${sy}px) rotate(${r}deg) scale(${z}) translate(${-x}px, ${-y}px)`,
      }}
    >
      {children}
    </div>
  </div>
);

export const Svg: React.FC<{w?: number; h?: number; children: React.ReactNode; style?: React.CSSProperties}> = ({w = 1920, h = 1080, children, style}) => (
  <svg width={w} height={h} viewBox={`0 0 ${w} ${h}`} style={{position: 'absolute', left: 0, top: 0, overflow: 'visible', ...style}}>
    {children}
  </svg>
);
