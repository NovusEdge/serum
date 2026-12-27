// Prints the picture's cue frames as JSON for score.py, from the same timeline the video cuts to.
import { BEAT, CODE_AT, CUES, DURATION, FPS } from "../src/timeline.ts";

console.log(JSON.stringify({ fps: FPS, bpm: (FPS * 60) / BEAT, frames: DURATION, code: CODE_AT, ...CUES }));
