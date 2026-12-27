// Shared by the Remotion composition, the GPU capture page and the score, so a clip's length,
// start time, cursor path and every cut stay on one beat grid.

export const FPS = 30;
export const WIDTH = 1920;
export const HEIGHT = 1080;
export const BPM = 130;
export const VERSION = "v0.2.0";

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

// The cast. Swapping a shader here changes the picture and the capture list and nothing else; the
// layout reads only these lists. Each list notes what its slot asks of a shader.

/** Captured as `reel-<id>`, 30 frames each. */
export const REEL = [
  // the five in OPEN
  "caustic_pool",
  "mesh_gradient",
  "halftone_cmyk",
  "curl_streams",
  "stained_glass",
  // the rest of the reel, in shot order: dark and light frames alternate where they can
  "neon_tubes",
  "dither_landscape",
  "smoke_ring",
  "bauhaus_grid",
  "fluted_glass",
  "ink_bloom",
  "god_rays",
  "grass_ball",
  "grain_gradient",
  "dither_wave",
  "vhs_tape",
] as const;

// Play inside the letters of the opening word, one per beat, so each must also be in REEL. They need
// saturated colour edge to edge: a dark or centred subject, or black shapes, leaves the letterforms
// unreadable. The word swells open onto the last one, which plays on as the first reel shot: that
// clip runs two beats, and 30 frames cover two beats down to 120 BPM.
export const OPEN = ["caustic_pool", "mesh_gradient", "halftone_cmyk", "curl_streams", "stained_glass"] as const;

/** In REEL (so still captured) but not shown. The reel runs 12 beats: REEL less OPEN less these, plus the hand-over shot. */
const BENCHED: readonly string[] = [];

// The last one closes down into the count's digits, so it wants colour across the whole frame.
export const REEL_SHOTS = [OPEN[OPEN.length - 1], ...REEL.filter((id) => !BENCHED.includes(id) && !(OPEN as readonly string[]).includes(id))];

// The two pointer shots, in order. Both must be `interactive` in index.json. Captured as
// `pointer-<id>`. The grid zooms into the first one's cell, so its subject should sit mid-frame.
export const POINTERS = ["liquid_chrome", "gravity_lens"] as const;

/** The shader the two-line snippet loads. Captured as `code-<id>`. */
export const CODE_SHADER = "caustic_pool";

/** Fills the wordmark on the end card. Captured as `end-<id>`. Light footage reads best in the letters. */
export const END_SHADER = "ink_bloom";

// Closed Catmull-Rom through these points, one path per pointer shot; one lap per POINTER_LAP frames.
// A shot shows about the first 60 frames, so the first three points are the ones seen. The first
// path must start at the centre: the grid cell it is matched to was rendered with the pointer there.
const CURSOR_PATHS: Pointer[][] = [
  // liquid_chrome: the drop fills x 0.29-0.70, y 0.13-0.83. Out to its right flank and down, pressing the rim.
  [[0.5, 0.5], [0.66, 0.4], [0.62, 0.68], [0.38, 0.7], [0.34, 0.36]],
  // gravity_lens: wide, so the hole drags the rings across the frame.
  [[0.5, 0.5], [0.72, 0.38], [0.66, 0.66], [0.3, 0.6], [0.34, 0.36]],
];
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
  return catmullRom(CURSOR_PATHS[(POINTERS as readonly string[]).indexOf(shader)], frame / POINTER_LAP);
}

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
  ask: count + 24, // "Want some shaders in"
  blood: count + 26, // Blood's drop lands and the word fills
  end: count + 30, // the serum. wordmark and the URL
  out: count + 38,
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
    beat(B.ask),
  ],
  words: [beat(B.open), beat(B.forBlood), beat(B.interactive), beat(B.codeRuns + 1), beat(B.ask), beat(B.end + 2), beat(B.end + 4), beat(B.end + 5)],
  thumps: [beat(B.countLands), beat(B.blood), beat(B.end)],
  pulse: [beat(B.reel), beat(B.code)],
  end: beat(B.end),
};

// The end card's 8 beats are 111 frames at 130 BPM; 150 covers them at full speed down to 96 BPM.
export const END_CLIP_FRAMES = 150;

export const CLIPS: Clip[] = [
  ...REEL.map((shader) => ({ name: `reel-${shader}`, shader, frames: 30, start: 1 })),
  ...POINTERS.map((shader, i) => ({
    name: `pointer-${shader}`,
    shader,
    frames: POINTER_LAP,
    // The grid zooms into the first pointer shader's cell and cuts to this capture. The cell's loop
    // has then played since the count began, so the capture starts at that shader time and the cut
    // matches frame for frame (both have the pointer at the centre).
    start: i === 0 ? (beat(B.lens) - beat(B.count)) / FPS : 0,
    pointer: (f: number) => cursorAt(shader, f),
  })),
  { name: `code-${CODE_SHADER}`, shader: CODE_SHADER, frames: 210, start: 2 },
  { name: `end-${END_SHADER}`, shader: END_SHADER, frames: END_CLIP_FRAMES, start: 0 },
];
