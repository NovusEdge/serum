// Shared by the Remotion composition, the GPU capture page and the score, so a clip's length,
// start time, cursor path and every cut stay on one beat grid.

export const FPS = 30;
export const WIDTH = 1920;
export const HEIGHT = 1080;
export const BPM = 128;

/** Frame of beat n. Rounded per beat: adding a rounded 14 per beat drifts 2 frames by beat 32. */
export const beat = (n: number) => Math.round((n * FPS * 60) / BPM);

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
  "neon_tubes",
  "desert_dunes",
  "jellyfish_drift",
  "bauhaus_grid",
  "ringed_planet",
  "curl_streams",
  "ink_bloom",
  "low_poly_sea",
  "julia_morph",
  "grass_ball",
  "paper_cutout",
  "stained_glass",
  "column_hall",
  "lightning_arc",
  "vhs_tape",
] as const;

// Closed Catmull-Rom through these points; one lap per POINTER_LAP frames.
const CURSOR_PATHS: Record<string, Pointer[]> = {
  gravity_lens: [[0.5, 0.5], [0.72, 0.38], [0.66, 0.66], [0.3, 0.6], [0.34, 0.36]],
  prism_beam: [[0.45, 0.5], [0.62, 0.32], [0.7, 0.62], [0.4, 0.7], [0.3, 0.42]],
};
const POINTER_LAP = 105;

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

export function cursorAt(shader: string, frame: number): Pointer {
  return catmullRom(CURSOR_PATHS[shader], frame / POINTER_LAP);
}

/** Section starts, in beats. */
export const B = {
  title: 0, // SHADERS / FOR / BLOOD
  reel: 6, // one shader per beat
  count: 22, // 0 -> 70 over the grid
  countLands: 26,
  live: 30, // LIVE
  lens: 31,
  cursorWords: 35, // FOLLOWS / YOUR CURSOR
  prism: 37,
  code: 41,
  twoLines: 46,
  end: 50,
  out: 56,
} as const;

export const DURATION = beat(B.out);

/** Picture events the score hits, by frame. */
export const CUES = {
  beats: Array.from({ length: B.out }, (_, n) => beat(n)),
  cuts: [...REEL.map((_, i) => beat(B.reel + i)), beat(B.count), beat(B.live), beat(B.lens), beat(B.cursorWords), beat(B.prism), beat(B.code), beat(B.twoLines)],
  words: [beat(1), beat(2), beat(3), beat(B.live), beat(B.cursorWords), beat(B.cursorWords + 1), beat(B.twoLines), beat(B.twoLines + 1)],
  thumps: [beat(B.countLands), beat(B.end)],
  pulse: [beat(B.reel), beat(B.code)],
  end: beat(B.end),
};

export const CLIPS: Clip[] = [
  ...REEL.map((shader) => ({ name: `reel-${shader}`, shader, frames: 30, start: 1 })),
  ...(["gravity_lens", "prism_beam"] as const).map((shader) => ({
    name: `pointer-${shader}`,
    shader,
    frames: POINTER_LAP,
    start: 0,
    pointer: (f: number) => cursorAt(shader, f),
  })),
  { name: "code-caustic_pool", shader: "caustic_pool", frames: 210, start: 2 },
];
