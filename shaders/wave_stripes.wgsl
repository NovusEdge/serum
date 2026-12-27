// @shader name("Wave Stripes") tags(animated)
// @about("Stacked wavy lines undulating in a calm op-art rhythm.")
// @serum tier(useful) category(pattern) period(8)
struct Params {
  // @color default(#ece5d8) label("Paper")
  paper: vec3f,
  // @color default(#22324f) label("Left ink")
  ink: vec3f,
  // @color default(#a9503f) label("Right ink")
  accent: vec3f,
  // @range(4, 28) default(13) label("Lines")
  lines: f32,
  // @range(0.1, 0.8) default(0.42) label("Line weight")
  weight: f32,
  // @range(0, 0.15) default(0.055) label("Wave height")
  height: f32,
  // @range(0.3, 3) default(1.1) label("Waves across")
  waves: f32,
  // @range(0, 12) default(4.5) label("Line-to-line shift")
  shift: f32,
  // Whole cycles per 8 s period, so every speed loops without a seam.
  // @int @range(0, 3) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let phase = TAU * fract(frame.time / 8.0 * f32(params.speed));
  let k = TAU * params.waves;
  let a = k * p.x + params.shift * p.y + phase;
  let b = 0.5 * k * p.x - 1.7 * params.shift * p.y - phase;
  let offset = params.height * (sin(a) + 0.5 * sin(b));
  let s = (p.y + offset) * params.lines;

  // Analytic gradient of s gives the line coverage per pixel without screen-space derivatives.
  let dx = params.height * (k * cos(a) + 0.25 * k * cos(b));
  let dy = 1.0 + params.height * params.shift * (cos(a) - 0.85 * cos(b));
  let res = min(frame.resolution.x, frame.resolution.y);
  let pixel = max(params.lines * length(vec2f(dx, dy)) / res, 0.0001);

  let d = abs(fract(s) - 0.5);
  var cover = clamp((0.5 * params.weight - d) / pixel + 0.5, 0.0, 1.0);
  // Past about half a period per pixel the lines alias, so fade to their average tone.
  cover = mix(cover, params.weight, smoothstep(0.3, 0.6, pixel));

  let ink = mix_oklab(params.ink, params.accent, smoothstep(0.15, 0.95, uv.x));
  return vec4f(mix(params.paper, ink, cover) + grain(px, 0.012), 1.0);
}
