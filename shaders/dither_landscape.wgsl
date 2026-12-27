// @shader name("Pixel Journey") tags(animated)
// @about("Rolling hills, a striped sun and drifting clouds in grainy 1-bit dither.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#1d1b2f) label("Ink")
  ink: vec3f,
  // @color default(#f1e6c8) label("Paper")
  paper: vec3f,
  // @range(1, 8) step(1) default(3) unit("px") label("Pixel size")
  pixel: f32,
  // @enum(grain, weave, ordered) default(weave) label("Dither")
  dither: u32,
  // @range(0.05, 0.22) default(0.13) label("Sun size")
  sun: f32,
  // @range(0, 1) default(0.55) label("Clouds")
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
  return 0.55 * sin(a + seed) + 0.3 * sin(2.0 * a + seed * 2.3) + 0.15 * sin(5.0 * a + seed * 4.1);
}

// How far inside a row of pines q is; q.x counts tree slots, q.y is height above the ground.
fn pine(q: vec2f, slot: f32, tall: f32) -> bool {
  if (hash11(slot + 41.0) < 0.35) { return false; }
  let h = tall * (0.6 + 0.4 * hash11(slot + 7.0));
  let y = q.y / h;
  let width = 0.42 * (1.0 - y) + 0.14 * fract(-y * 3.0) * step(0.0, y);
  return q.y > -0.02 && y < 1.0 && abs(fract(q.x) - 0.5) < width;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let cell = max(1.0, floor(params.pixel * frame.dpr + 0.5));
  let id = floor(px / cell);
  let p = aspect_uv((id + 0.5) * cell);
  let dot_y = cell / min(frame.resolution.x, frame.resolution.y);
  let phase = fract(frame.time / 8.0 * f32(params.speed));
  let turn = TAU * phase;

  var v = mix(0.78, 0.12, smoothstep(-0.12, 0.5, p.y));

  let from_sun = p - vec2f(0.22, 0.12);
  let reach = length(from_sun) - params.sun;
  v += 0.22 * (1.0 - smoothstep(0.0, 0.16, reach));
  // Slits widen towards the bottom of the disc and crawl downwards.
  let slit = fract(from_sun.y / 0.034 + phase * 4.0);
  let cut = from_sun.y < 0.01 && slit < clamp(-from_sun.y / params.sun, 0.0, 0.7);
  if (reach < 0.0 && !cut) { v = 1.0; }

  // Cloud noise is sampled around a cylinder so one pass of the sky repeats.
  let around = TAU * fract(p.x / 2.4 + phase);
  let at = vec3f(cos(around) * 1.5, sin(around) * 1.5, p.y * 7.0);
  let puff = gnoise3(at * 1.3) + 0.5 * gnoise3(at * 2.9 + vec3f(3.0));
  let band = smoothstep(0.03, 0.14, p.y) * (1.0 - smoothstep(0.34, 0.48, p.y));
  let cover = smoothstep(0.0, 0.22, puff + params.clouds * 0.7 - 0.6) * band * step(0.001, params.clouds);
  v = mix(v, 0.97, cover);

  let far_y = -0.02 + params.relief * 0.12 * ridge(p.x / 1.1 + phase, 1.3);
  if (p.y < far_y) {
    v = mix(0.55, 0.78, smoothstep(0.0, 0.18, far_y - p.y));
    if (far_y - p.y < dot_y) { v = 0.1; }
  }

  let mid_u = p.x / 1.4 + phase;
  let mid_y = -0.14 + params.relief * 0.085 * ridge(mid_u, 4.0);
  // 28 slots per scroll period, so the trees wrap with the hill.
  let mid_slot = fract(mid_u) * 28.0;
  let mid_tree = pine(vec2f(mid_slot, p.y - mid_y), floor(mid_slot), 0.075);
  if (p.y < mid_y || mid_tree) {
    v = mix(0.36, 0.18, smoothstep(0.0, 0.2, mid_y - p.y));
    if (mid_tree && p.y >= mid_y) { v = 0.2; }
    if (!mid_tree && mid_y - p.y < dot_y) { v = 0.95; }
  }

  let near_u = p.x / 2.2 + phase;
  let near_y = -0.3 + params.relief * 0.07 * ridge(near_u, 2.2);
  let near_slot = fract(near_u) * 16.0;
  let near_tree = pine(vec2f(near_slot, p.y - near_y), floor(near_slot) + 100.0, 0.19);
  if (p.y < near_y || near_tree) {
    v = 0.03;
    let tufts = hash12(vec2f(floor(fract(near_u) * 320.0), floor((near_y - p.y) / 0.02)));
    if (p.y < near_y && near_y - p.y < 0.06 && tufts > 0.75) { v = 0.5; }
    if (!near_tree && near_y - p.y < dot_y) { v = 0.9; }
  }

  var threshold = hash12(id);
  if (params.dither == 1u) { threshold = ign(id); }
  if (params.dither == 2u) { threshold = bayer8(id); }
  return vec4f(select(params.ink, params.paper, v > threshold), 1.0);
}
