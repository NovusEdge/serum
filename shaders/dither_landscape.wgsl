// @shader name("Pixel Journey") tags(animated)
// @about("Flat pixel hills scrolling under a striped sun and a dithered evening sky.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#1d1b2f) label("Ink")
  ink: vec3f,
  // @color default(#f1e6c8) label("Paper")
  paper: vec3f,
  // @range(1, 8) step(1) default(2) unit("px") label("Pixel size")
  pixel: f32,
  // @enum(ordered, weave, grain) default(ordered) label("Sky dither")
  dither: u32,
  // @range(0.05, 0.22) default(0.14) label("Sun size")
  sun: f32,
  // @range(0, 1.5) default(1) label("Cloud size")
  clouds: f32,
  // @range(0.3, 1.6) default(1) label("Hill height")
  relief: f32,
  // Whole scrolls per 8 s period, so every speed loops without a seam.
  // @range(0, 3) default(1) label("Speed")
  speed: u32,
}

// Ridge height at u, which repeats every 1.
fn ridge(u: f32, seed: f32) -> f32 {
  let a = TAU * fract(u);
  return 0.7 * sin(a + seed) + 0.3 * sin(2.0 * a + seed * 2.3) + 0.1 * sin(3.0 * a + seed * 4.1);
}

// Whether q is inside a row of pines; q.x counts tree slots, q.y is height above the ground.
fn pine(q: vec2f, slot: f32, tall: f32) -> bool {
  if (hash11(slot + 41.0) < 0.6) { return false; }
  let h = tall * (0.7 + 0.3 * hash11(slot + 7.0));
  let y = q.y / h;
  let width = 0.42 * (1.0 - y) + 0.1 * fract(-y * 3.0) * step(0.0, y);
  return q.y > -0.03 && y < 1.0 && abs(fract(q.x) - 0.5) < width;
}

// A flat-bottomed heap of three discs, repeating every 2.4 across the sky.
fn cloud(p: vec2f, phase: f32, offset: f32, height: f32, size: f32) -> bool {
  if (size <= 0.0) { return false; }
  let x = (fract(p.x / 2.4 + phase + offset) - 0.5) * 2.4;
  let q = vec2f(x, p.y - height) / size;
  if (q.y < -0.022) { return false; }
  return length(q - vec2f(-0.085, 0.0)) < 0.05
    || length(q - vec2f(0.0, 0.025)) < 0.078
    || length(q - vec2f(0.09, 0.002)) < 0.055;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let cell = max(1.0, floor(params.pixel * frame.dpr + 0.5));
  let id = floor(px / cell);
  let p = aspect_uv((id + 0.5) * cell);
  let dot_y = cell / min(frame.resolution.x, frame.resolution.y);
  let phase = fract(frame.time / 8.0 * f32(params.speed));

  var threshold = bayer8(id);
  if (params.dither == 1u) { threshold = ign(id); }
  if (params.dither == 2u) { threshold = hash12(id); }

  let from_sun = p - vec2f(0.24, 0.16);
  let reach = length(from_sun) - params.sun;
  var sky = mix(0.7, 0.04, smoothstep(-0.1, 0.45, p.y));
  sky += 0.3 * (1.0 - smoothstep(0.0, 0.13, reach));
  // Slits widen towards the bottom of the disc and crawl downwards.
  let slit = fract(from_sun.y / 0.04 + phase * 4.0);
  let cut = from_sun.y < 0.01 && slit < clamp(-from_sun.y / params.sun, 0.0, 0.65);

  // tone runs from 0 (ink) to 1 (paper); everything but the sky is a flat fill.
  var tone = select(0.0, 1.0, sky > threshold);
  if (reach < 0.0) { tone = select(1.0, 0.0, cut); }

  if (cloud(p, phase, 0.08, 0.37, params.clouds)
    || cloud(p, phase, 0.43, 0.35, params.clouds * 0.7)
    || cloud(p, phase, 0.74, 0.41, params.clouds * 0.85)) {
    tone = 1.0;
  }

  let far_y = -0.01 + params.relief * 0.1 * ridge(p.x / 1.2 + phase, 1.3);
  if (p.y < far_y) {
    tone = 0.5;
    if (far_y - p.y < dot_y) { tone = 0.0; }
  }

  let mid_u = p.x / 1.4 + phase;
  let mid_y = -0.15 + params.relief * 0.07 * ridge(mid_u, 4.0);
  // Whole slot counts per scroll period, so the trees wrap with their hill.
  let mid_slot = fract(mid_u) * 28.0;
  if (p.y < mid_y || pine(vec2f(mid_slot, p.y - mid_y), floor(mid_slot), 0.09)) {
    tone = 0.22;
  }

  let near_u = p.x / 2.2 + phase;
  let near_y = -0.31 + params.relief * 0.06 * ridge(near_u, 2.2);
  let near_slot = fract(near_u) * 16.0;
  if (p.y < near_y || pine(vec2f(near_slot, p.y - near_y), floor(near_slot) + 100.0, 0.2)) {
    tone = 0.0;
  }

  return vec4f(mix(params.ink, params.paper, tone), 1.0);
}
