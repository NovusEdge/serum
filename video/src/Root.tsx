import { Composition } from "remotion";
import { Release } from "./Release";
import { DURATION, FPS, HEIGHT, WIDTH } from "./timeline";

export const Root = () => (
  <Composition id="Release" component={Release} durationInFrames={DURATION} fps={FPS} width={WIDTH} height={HEIGHT} />
);
