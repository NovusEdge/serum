// Shared by the Remotion composition, the GPU capture page and the score, so a clip's length,
// start time, cursor path and every cut stay on one beat grid.

export const FPS = 30;
export const WIDTH = 1920;
export const HEIGHT = 1080;
export const BPM = 130;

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

// The shaders that play inside the letters of the opening word, one per beat. Chosen for saturated
// colour edge to edge: a dark or centred subject, or black shapes, leaves the letterforms unreadable.
export const OPEN = ["caustic_pool", "desert_dunes", "curl_streams", "stained_glass"] as const;
// The opening word swells open onto its last shader, which then plays on as the first reel shot:
// that clip runs two beats, and 30 frames cover two beats down to 120 BPM. column_hall sits out so
// the reel still ends on a 16-beat boundary.
export const REEL_SHOTS = [OPEN[OPEN.length - 1], ...REEL.filter((id) => id !== "column_hall" && !(OPEN as readonly string[]).includes(id))];

const reel = OPEN.length;
const count = reel + REEL_SHOTS.length;

/** Section starts, in beats. */
export const B = {
  open: 0, // SHADERS as a window onto one shader per beat
  forBlood: 2,
  reel, // one full-frame shader per beat
  count, // 00 -> 70 as a window onto the grid
  countLands: count + 2,
  grid: count + 4, // all 70 playing
  interactive: count + 6, // only the pointer shaders stay lit
  lens: count + 8,
  prism: count + 12,
  code: count + 16, // the two lines type
  codeRuns: count + 20, // the shader they load fills the frame
  end: count + 24,
  out: count + 32,
} as const;

export const DURATION = beat(B.out);

/** Picture events the score hits, by frame. */
export const CUES = {
  beats: Array.from({ length: B.out }, (_, n) => beat(n)),
  cuts: [
    ...Array.from({ length: B.count - 1 }, (_, i) => beat(i + 1)),
    beat(B.count),
    beat(B.grid),
    beat(B.lens),
    beat(B.prism),
    beat(B.code),
    beat(B.codeRuns),
  ],
  words: [beat(B.open), beat(B.forBlood), beat(B.interactive), beat(B.codeRuns + 1), beat(B.end + 2), beat(B.end + 4)],
  thumps: [beat(B.countLands), beat(B.end)],
  pulse: [beat(B.reel), beat(B.code)],
  end: beat(B.end),
};

// The end card's 8 beats are 111 frames at 130 BPM; 150 covers them at full speed down to 96 BPM.
export const END_CLIP_FRAMES = 150;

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
  { name: "end-ink_bloom", shader: "ink_bloom", frames: END_CLIP_FRAMES, start: 0 },
];
