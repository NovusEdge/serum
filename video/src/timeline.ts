// Shared by the Remotion composition and the GPU capture page, so a clip's length, start time and
// cursor path cannot drift between what is captured and what is cut.

export const FPS = 30;
export const WIDTH = 1920;
export const HEIGHT = 1080;
export const DURATION = 1260;
export const BEAT = 15;

export type Pointer = readonly [x: number, y: number];

export interface Clip {
  /** File name under public/clips/, without extension. */
  name: string;
  shader: string;
  frames: number;
  /** Shader time of the clip's first frame, in seconds. */
  start: number;
  /** Normalised pointer (0..1, y down) per frame; absent means the centre, as offline renders use. */
  pointer?: (frame: number) => Pointer;
}

export const REEL = [
  "caustic_pool",
  "desert_dunes",
  "neon_tubes",
  "jellyfish_drift",
  "bauhaus_grid",
  "ringed_planet",
  "curl_streams",
  "low_poly_sea",
  "julia_morph",
  "paper_cutout",
  "column_hall",
  "vhs_tape",
] as const;
export const REEL_CUT = 2 * BEAT;
export const WALL_FRAMES = 210;
// The wall opens on the last reel shader at full frame and pulls back, so that clip runs on at
// 1080p through the whole wall shot instead of cutting to its 320x180 CI loop.
export const WALL_FOCUS = REEL[REEL.length - 1];

// Closed Catmull-Rom through these points; one lap per clip.
const CURSOR_PATHS: Record<string, Pointer[]> = {
  gravity_lens: [[0.5, 0.5], [0.72, 0.38], [0.66, 0.66], [0.3, 0.6], [0.34, 0.36]],
  prism_beam: [[0.45, 0.5], [0.62, 0.32], [0.7, 0.62], [0.4, 0.7], [0.3, 0.42]],
};

function catmullRom(points: Pointer[], u: number): Pointer {
  const n = points.length;
  const s = (((u % 1) + 1) % 1) * n;
  const i = Math.floor(s);
  const t = s - i;
  const [p0, p1, p2, p3] = [-1, 0, 1, 2].map((k) => points[(i + k + n) % n]);
  const axis = (a: number) =>
    0.5 * (2 * p1[a] + (-p0[a] + p2[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t * t + (-p0[a] + 3 * p1[a] - 3 * p2[a] + p3[a]) * t * t * t);
  return [axis(0), axis(1)];
}

export function cursorAt(shader: string, frame: number, frames: number): Pointer {
  return catmullRom(CURSOR_PATHS[shader], frame / frames);
}

export const POINTER_CLIP_FRAMES = 105;
export const CODE_CLIP_FRAMES = 210;

export const OPEN = 90;
export const REEL_AT = OPEN;
export const WALL_AT = REEL_AT + REEL.length * REEL_CUT;
export const WALL_LANDS = WALL_AT + 60;
export const POINTER_AT = WALL_AT + WALL_FRAMES;
export const CODE_AT = POINTER_AT + 2 * POINTER_CLIP_FRAMES;
export const END_AT = CODE_AT + CODE_CLIP_FRAMES;

/** Picture events the score hits, by frame. */
export const CUES = {
  cuts: [...REEL.map((_, i) => REEL_AT + i * REEL_CUT), WALL_AT, POINTER_AT, POINTER_AT + POINTER_CLIP_FRAMES, CODE_AT],
  thumps: [WALL_LANDS, END_AT],
  reel: [REEL_AT, WALL_AT],
  end: END_AT,
};

export const CLIPS: Clip[] = [
  { name: "open-ink_bloom", shader: "ink_bloom", frames: 90, start: 0 },
  ...REEL.map((shader) => ({ name: `reel-${shader}`, shader, frames: shader === WALL_FOCUS ? REEL_CUT + WALL_FRAMES : REEL_CUT, start: 1 })),
  ...(["gravity_lens", "prism_beam"] as const).map((shader) => ({
    name: `pointer-${shader}`,
    shader,
    frames: POINTER_CLIP_FRAMES,
    start: 0,
    pointer: (f: number) => cursorAt(shader, f, POINTER_CLIP_FRAMES),
  })),
  { name: "code-caustic_pool", shader: "caustic_pool", frames: CODE_CLIP_FRAMES, start: 2 },
];
