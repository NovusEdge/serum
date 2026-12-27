// @shader name("Halftone Waves") tags(animated)
// @about("Rotated CMYK dot screens printing a slow wave gradient on paper.")
// @serum tier(useful) category(pattern) period(8)
struct Params {
  // @color default(#f3eee2) label("Paper")
  paper: vec3f,
  // @color default(#2fa8c9) label("Cyan ink")
  cyan: vec3f,
  // @color default(#d9528a) label("Magenta ink")
  magenta: vec3f,
  // @color default(#f2c744) label("Yellow ink")
  yellow: vec3f,
  // @range(5, 20) default(8) unit("px") label("Dot pitch")
  pitch: f32,
  // @range(0.2, 1) default(0.66) label("Ink coverage")
  coverage: f32,
  // @range(1, 8) default(2.6) label("Wave scale")
  scale: f32,
  // @range(0, 1) default(0.18) label("Key black")
  black: f32,
  // Whole cycles per 8 s period, so every value loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
}

fn wave(p: vec2f, plate: i32, t: f32) -> f32 {
  let turn = TAU * t * f32(params.speed);
  let k = f32(plate) * 2.1;
  let dir = vec2f(cos(k * 0.45 + 0.5), sin(k * 0.45 + 0.5));
  let bend = 1.3 * sin(dot(p, vec2f(-dir.y, dir.x)) * params.scale * 1.4 + turn + k);
  return 0.5 + 0.5 * sin(dot(p, dir) * params.scale * 2.2 + bend - turn + k * 1.7);
}

// Ink coverage of one screen at this pixel.
fn plate_dot(px: vec2f, plate: i32, angle: f32, t: f32) -> f32 {
  let pitch = params.pitch * frame.dpr;
  let g = rot2(px - 0.5 * frame.resolution, angle) / pitch;
  let centre = floor(g) + 0.5;
  let at = rot2(centre * pitch, -angle) / min(frame.resolution.x, frame.resolution.y);
  var v = wave(at, plate, t);
  var full = params.coverage;
  if (plate == 3) {
    v = smoothstep(0.55, 1.0, v);
    full = params.black;
  }
  // Radius goes with sqrt so dot area tracks the tone; capped so dots stay inside their cell.
  let r = 0.54 * sqrt(v * full);
  let edge = 0.8 / pitch;
  return (1.0 - smoothstep(r - edge, r + edge, length(g - centre))) * smoothstep(0.0, edge, r);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  var c = params.paper;
  c = mix(c, c * params.cyan, plate_dot(px, 0, 0.262, t));
  c = mix(c, c * params.magenta, plate_dot(px, 1, 1.309, t));
  c = mix(c, c * params.yellow, plate_dot(px, 2, 0.0, t));
  c = mix(c, c * 0.22, plate_dot(px, 3, 0.785, t));
  c += grain(px, 0.02);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
