import React from 'react';
import {Composition} from 'remotion';
import {Part} from './Part';
import {Episode, EPISODES} from './Episode';
import {FPS, framesOf} from './tl';
import './fonts';

export const Root: React.FC = () => (
  <>
    {[1, 2, 3].map((p) => (
      <Composition key={p} id={`Part${p}`} component={Part} defaultProps={{part: p}} durationInFrames={framesOf(p)} fps={FPS} width={1920} height={1080} />
    ))}
    {EPISODES.map((e) => (
      <Composition key={`e${e.n}`} id={`Episode${e.n}`} component={Episode} defaultProps={{n: e.n}} durationInFrames={e.frames} fps={FPS} width={1920} height={1080} />
    ))}
  </>
);
