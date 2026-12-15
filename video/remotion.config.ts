import {Config} from '@remotion/cli/config';

// Предустановленный headless Chromium (скачивание браузера Remotion в этой среде недоступно)
Config.setBrowserExecutable('/opt/pw-browsers/chromium_headless_shell');
Config.setVideoImageFormat('jpeg');
Config.setJpegQuality(92);
Config.setConcurrency(4);
Config.setCodec('h264');
Config.setCrf(18);
Config.setPixelFormat('yuv420p');
Config.setX264Preset('medium');
Config.setChromiumOpenGlRenderer('swangle');
