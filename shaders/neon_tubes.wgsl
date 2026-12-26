// @shader name("Neon Tubes") tags(animated)
// @about("A circle, a triangle and a square of neon tube glowing on a dark brick wall.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#ff2e88) label("First tube")
  first: vec3f,
  // @color default(#22d3ee) label("Second tube")
  second: vec3f,
  // @color default(#ffb224) label("Third tube")
  third: vec3f,
  // @color default(#5a3a36) label("Brick")
  brick: vec3f,
  // @range(0.2, 2.5) default(1) label("Glow")
  glow: f32,
  // @range(0.004, 0.025) default(0.011) label("Tube width")
  tube: f32,
  // @range(0, 1) default(0.4) label("Flicker")
  flicker: f32,
  // @range(0.04, 0.16) default(0.075) label("Brick height")
  brick_size: f32,
}

fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
  let pa = p - a;
  let ba = b - a;
  return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// Distance to the centre line of one tube: 0 circle, 1 triangle, 2 square, 3 underline.
fn tube_distance(p: vec2f, which: i32) -> f32 {
  if (which == 0) {
    let q = p - vec2f(-0.48, 0.07);
    // Real tubes cannot close on themselves: leave a gap for the electrodes at the bottom.
    let dir = vec2f(sin(0.28), -cos(0.28));
    let m = vec2f(abs(q.x), q.y);
    if (m.y < 0.0 && m.x < -m.y * (dir.x / -dir.y)) { return length(m - dir * 0.19); }
    return abs(length(q) - 0.19);
  }
  if (which == 1) {
    let top = vec2f(0.02, 0.33);
    let lo = vec2f(-0.23, -0.1);
    let hi = vec2f(0.27, -0.1);
    return min(segment(p, lo, top), min(segment(p, top, hi), segment(p, hi, vec2f(-0.15, -0.1))));
  }
  if (which == 2) {
    let q = rot2(p - vec2f(0.51, 0.04), -0.2);
    return abs(sd_round_box(q, vec2f(0.165, 0.165), 0.045));
  }
  // A zigzag of ten strokes; only the strokes beside this column can be nearest.
  let at = i32(clamp(floor((p.x + 0.5) * 10.0), 0.0, 9.0));
  var d = 10.0;
  for (var i = max(at - 1, 0); i <= min(at + 1, 9); i++) {
    let from_end = vec2f(-0.5 + f32(i) * 0.1, -0.28 + select(0.0, 0.055, (i & 1) == 1));
    let to_end = vec2f(-0.4 + f32(i) * 0.1, -0.28 + select(0.055, 0.0, (i & 1) == 1));
    d = min(d, segment(p, from_end, to_end));
  }
  return d;
}

// Brightness of one tube now: 1 lit, low while it stutters.
fn power(which: i32) -> f32 {
  let loop_t = fract(frame.time / 8.0);
  let burst = floor(loop_t * 16.0);
  let step_id = floor(loop_t * 96.0);
  let w = f32(which);
  let hum = 0.96 + 0.04 * cos(TAU * (loop_t * 3.0 + w * 0.27));
  // The first burst slot stays lit so the loop's opening frame shows every tube.
  if (burst < 0.5 || hash12(vec2f(burst, w + 11.0)) > params.flicker * 0.3) { return hum; }
  if (hash12(vec2f(step_id, w + 41.0)) < 0.55) { return 0.12; }
  return hum;
}

fn wall(p: vec2f) -> vec3f {
  let h = params.brick_size;
  let w = h * 2.3;
  let row = floor(p.y / h);
  let shifted = p.x / w + 0.5 * (row - 2.0 * floor(row * 0.5));
  let id = vec2f(floor(shifted), row);
  let local = vec2f(fract(shifted) * w, fract(p.y / h) * h);
  let edge = min(min(local.x, w - local.x), min(local.y, h - local.y));
  let pixel = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let face = smoothstep(0.004, 0.004 + 1.5 * pixel, edge);
  let tone = 0.75 + 0.5 * hash12(id);
  let rough = 1.0 + 0.45 * fbm(p * 26.0, 2);
  // Light from above catches the top lip of each brick.
  let lip = 1.0 + 0.35 * smoothstep(0.018, 0.004, h - local.y);
  return mix(params.brick * 0.3, params.brick * tone * rough * lip, face);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let pixel = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let albedo = wall(p);
  var light = vec3f(0.018, 0.02, 0.035);
  var halo = vec3f(0.0);
  var glass = vec3f(0.0);
  var cover = 0.0;
  var shadow = 1.0;
  for (var i = 0; i < 4; i++) {
    var color = params.first;
    if (i == 1) { color = params.second; }
    if (i == 2) { color = params.third; }
    if (i == 3) { color = params.first; }
    let d = tube_distance(p, i);
    let on = power(i);
    let strength = on * params.glow * select(1.0, 0.5, i == 3);
    let width = params.tube * select(1.0, 0.75, i == 3);
    light += color * strength * 0.62 / (1.0 + pow(d / 0.11, 2.0));
    halo += color * strength * (0.5 * exp(-d / (width * 1.6)) + 0.1 * exp(-d / 0.06));
    // Each tube stands off the wall and drops a soft shadow just below itself.
    if (d < 0.08) {
      shadow *= 1.0 - 0.5 * smoothstep(width * 2.0, 0.0, tube_distance(p + vec2f(-0.008, 0.016), i));
    }
    let body = clamp((width - d) / pixel + 0.5, 0.0, 1.0);
    let hot = smoothstep(width, 0.0, d);
    let lit = mix(color, vec3f(1.0), 0.75 * hot * hot);
    let off = color * 0.22 + 0.06;
    glass = mix(glass, mix(off, lit, on), body);
    cover = max(cover, body);
  }
  let vignette = 1.0 - 0.35 * dot(p, p);
  var c = albedo * light * 1.9 * shadow * vignette + halo;
  c = mix(c, glass, cover);
  return vec4f(c + (ign(px) - 0.5) / 128.0, 1.0);
}
