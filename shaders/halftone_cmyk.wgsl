// @shader name("Process Print") tags(animated)
// @about("Cyan, magenta, yellow and black dot screens printing a drifting gradient on paper.")
// @serum tier(useful) category(pattern) period(8)
struct Params {
  // @color default(#f7f3ea) label("Paper")
  paper: vec3f,
  // @color default(#f2a48f) label("Gradient warm")
  warm: vec3f,
  // @color default(#94b4d8) label("Gradient cool")
  cool: vec3f,
  // @color default(#f7dc9a) label("Gradient accent")
  accent: vec3f,
  // @range(5, 24) default(6.5) unit("px") label("Dot pitch")
  pitch: f32,
  // @range(0.2, 1) default(0.7) label("Ink strength")
  ink: f32,
  // @range(0, 10) default(1) unit("px") label("Misregistration")
  slip: f32,
  // @range(0.5, 3) default(1.2) label("Gradient scale")
  scale: f32,
  // Whole cycles per 8 s period, so every speed loops.
  // @range(0, 3) default(1) label("Speed")
  speed: u32,
}

// The artwork being printed, in centred units.
fn art(p: vec2f) -> vec3f {
  let a = TAU * fract(frame.time / 8.0 * f32(params.speed));
  let q = p * params.scale;
  let sway = vec2f(cos(a), sin(a));
  let w = 0.5 + 0.5 * sin(q.x * 2.6 + q.y * 1.4 + 1.2 * sin(q.y * 2.1 + a) + 0.6);
  var c = mix(params.cool, params.warm, smoothstep(0.15, 0.85, w));
  let d = q - vec2f(0.25, 0.1) - 0.3 * sway;
  c = mix(c, params.accent, exp(-dot(d, d) * 7.0));
  let e = q + vec2f(0.45, 0.15) + 0.25 * sway.yx;
  return mix(c, vec3f(1.0), 0.9 * exp(-dot(e, e) * 9.0));
}

// Ink coverage of one plate's screen at this pixel. Plates: cyan, magenta, yellow, black.
fn screen_dot(px: vec2f, plate: u32, angle: f32, offset: vec2f) -> f32 {
  let pitch = params.pitch * frame.dpr;
  let at = px - 0.5 * frame.resolution - offset * params.slip * frame.dpr;
  let g = rot2(at, angle) / pitch;
  let centre = rot2((floor(g) + 0.5) * pitch, -angle);
  let rgb = art(vec2f(centre.x, -centre.y) / min(frame.resolution.x, frame.resolution.y));
  // Partial black replacement leaves enough colour in the shadows for rosettes to show.
  let k = 0.7 * (1.0 - max(rgb.r, max(rgb.g, rgb.b)));
  let cmy = clamp((1.0 - rgb - k) / (1.0 - k), vec3f(0.0), vec3f(1.0));
  var tone = k;
  if (plate == 0u) { tone = cmy.x; }
  if (plate == 1u) { tone = cmy.y; }
  if (plate == 2u) { tone = cmy.z; }
  // Radius goes with sqrt so dot area tracks the tone.
  let r = 0.6 * sqrt(tone);
  let edge = 0.75 / pitch;
  let cover = 1.0 - smoothstep(r - edge, r + edge, length(fract(g) - 0.5));
  return params.ink * cover * smoothstep(0.0, edge, r);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  // Classic screen angles 15, 75, 0 and 45 degrees; multiplying inks mixes them subtractively.
  var c = params.paper;
  c *= mix(vec3f(1.0), vec3f(0.0, 0.66, 0.91), screen_dot(px, 0u, radians(15.0), vec2f(-1.0, 0.3)));
  c *= mix(vec3f(1.0), vec3f(0.93, 0.08, 0.54), screen_dot(px, 1u, radians(75.0), vec2f(0.8, 0.6)));
  c *= mix(vec3f(1.0), vec3f(1.0, 0.91, 0.05), screen_dot(px, 2u, 0.0, vec2f(0.2, -1.0)));
  c *= mix(vec3f(1.0), vec3f(0.12, 0.11, 0.13), screen_dot(px, 3u, radians(45.0), vec2f(0.0)));
  c += grain(px, 0.025);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
