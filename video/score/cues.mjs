// Prints the picture's cue frames as JSON for score.py, from the same timeline the video cuts to.
import { BPM, CUES, DURATION, FPS } from "../src/timeline.ts";

console.log(JSON.stringify({ fps: FPS, bpm: BPM, frames: DURATION, ...CUES }));
