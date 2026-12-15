import {continueRender, delayRender} from 'remotion';
import m700c from '@fontsource/montserrat/files/montserrat-cyrillic-700-normal.woff2';
import m700l from '@fontsource/montserrat/files/montserrat-latin-700-normal.woff2';
import m800c from '@fontsource/montserrat/files/montserrat-cyrillic-800-normal.woff2';
import m800l from '@fontsource/montserrat/files/montserrat-latin-800-normal.woff2';
import m900c from '@fontsource/montserrat/files/montserrat-cyrillic-900-normal.woff2';
import m900l from '@fontsource/montserrat/files/montserrat-latin-900-normal.woff2';
import u700c from '@fontsource/unbounded/files/unbounded-cyrillic-700-normal.woff2';
import u700l from '@fontsource/unbounded/files/unbounded-latin-700-normal.woff2';
import u900c from '@fontsource/unbounded/files/unbounded-cyrillic-900-normal.woff2';
import u900l from '@fontsource/unbounded/files/unbounded-latin-900-normal.woff2';
import j500c from '@fontsource/jetbrains-mono/files/jetbrains-mono-cyrillic-500-normal.woff2';
import j500l from '@fontsource/jetbrains-mono/files/jetbrains-mono-latin-500-normal.woff2';
import j700c from '@fontsource/jetbrains-mono/files/jetbrains-mono-cyrillic-700-normal.woff2';
import j700l from '@fontsource/jetbrains-mono/files/jetbrains-mono-latin-700-normal.woff2';
import j800c from '@fontsource/jetbrains-mono/files/jetbrains-mono-cyrillic-800-normal.woff2';
import j800l from '@fontsource/jetbrains-mono/files/jetbrains-mono-latin-800-normal.woff2';
import c700c from '@fontsource/caveat/files/caveat-cyrillic-700-normal.woff2';
import c700l from '@fontsource/caveat/files/caveat-latin-700-normal.woff2';
import r900c from '@fontsource/rubik/files/rubik-cyrillic-900-normal.woff2';
import r900l from '@fontsource/rubik/files/rubik-latin-900-normal.woff2';

const CYR = 'U+0301, U+0400-045F, U+0490-0491, U+04B0-04B1, U+2116';
const LAT =
  'U+0000-00FF, U+0131, U+0152-0153, U+02BB-02BC, U+02C6, U+02DA, U+02DC, U+0304, U+0308, U+0329, U+2000-206F, U+20AC, U+2122, U+2191, U+2193, U+2212, U+2215, U+FEFF, U+FFFD';

export const SANS = 'Montserrat, sans-serif';
export const DISPLAY = 'Unbounded, Montserrat, sans-serif';
export const MONO = 'JBMono, monospace';
export const HAND = 'Caveat, cursive';
export const RUBIK = 'Rubik, Montserrat, sans-serif';

const faces: [string, string, string, string][] = [
  ['Montserrat', m700c, '700', CYR], ['Montserrat', m700l, '700', LAT],
  ['Montserrat', m800c, '800', CYR], ['Montserrat', m800l, '800', LAT],
  ['Montserrat', m900c, '900', CYR], ['Montserrat', m900l, '900', LAT],
  ['Unbounded', u700c, '700', CYR], ['Unbounded', u700l, '700', LAT],
  ['Unbounded', u900c, '900', CYR], ['Unbounded', u900l, '900', LAT],
  ['JBMono', j500c, '500', CYR], ['JBMono', j500l, '500', LAT],
  ['JBMono', j700c, '700', CYR], ['JBMono', j700l, '700', LAT],
  ['JBMono', j800c, '800', CYR], ['JBMono', j800l, '800', LAT],
  ['Caveat', c700c, '700', CYR], ['Caveat', c700l, '700', LAT],
  ['Rubik', r900c, '900', CYR], ['Rubik', r900l, '900', LAT],
];

if (typeof document !== 'undefined') {
  const handle = delayRender('Загрузка шрифтов');
  Promise.all(
    faces.map(([family, url, weight, range]) =>
      new FontFace(family, `url(${url}) format('woff2')`, {weight, unicodeRange: range}).load().then((f) => {
        document.fonts.add(f);
      }),
    ),
  )
    .then(() => continueRender(handle))
    .catch((e) => {
      console.error(e);
      continueRender(handle);
    });
}
