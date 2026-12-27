// @shader name("Starfield Drift") tags(animated)
// @about("Three parallax layers of twinkling stars drifting sideways over a faint nebula.")
// @serum tier(useful) category(background) period(16)
struct Params {
  // @color default(#070a16) label("Sky")
  sky: vec3f,
  // @color default(#3b2f6b) label("Nebula")
  nebula: vec3f,
  // @range(0, 1) default(0.45) label("Nebula amount")
  wash: f32,
  // @range(0.15, 0.9) default(0.5) label("Star density")
  density: f32,
  // @range(0.6, 2) default(1) label("Star size")
  size: f32,
  // @range(0, 1) default(0.5) label("Twinkle")
  twinkle: f32,
  // @range(0, 1) default(0.6) label("Colour temperature")
  warmth: f32,
  // @range(0, 2) default(1) label("Speed")
  speed: u32,
}

// `wrap` is both the tile width in cells and the distance drifted per period,
// which is what closes the loop.
fn stars(p: vec2f, t: f32, cells: f32, wrap: i32, radius: f32, seed: u32) -> vec3f {
  var q = p * cells;
  q.x += t * f32(wrap) * f32(params.speed);
  let cell = floor(q);
  let column = ((i32(cell.x) % wrap) + wrap) % wrap;
  let h = pcg3d(vec3u(u32(column), u32(i32(cell.y) + 512), seed));
  let r = vec3f(h >> vec3u(8u)) / 16777216.0;
  let k = pcg3d(h);
  let s = vec3f(k >> vec3u(8u)) / 16777216.0;
  if (r.x > params.density) { return vec3f(0.0); }

  let at = 0.2 + 0.6 * r.yz;
  let d = length(fract(q) - at) / cells * frame.resolution.y;
  let mag = 0.25 + 0.75 * s.x * s.x * s.x;
  let rad = radius * params.size * (0.6 + 0.6 * mag) * max(frame.resolution.y / 360.0, 1.0);
  let core = 1.0 - smoothstep(max(rad - 0.7, 0.0), rad + 0.7, d);
  // The halo must die before the cell edge or it gets clipped.
  let reach = 0.2 * frame.resolution.y / cells;
  let halo = max(1.0 - d / reach, 0.0);
  let glow = halo * halo * halo * 0.35 * smoothstep(0.5, 1.0, mag);

  let beats = f32(2u + h.x % 5u);
  let blink = 1.0 - params.twinkle * 0.6 * (0.5 + 0.5 * sin(TAU * (beats * t + s.y)));
  let cool = vec3f(0.66, 0.78, 1.0);
  let warm = vec3f(1.0, 0.8, 0.58);
  let tint = mix(vec3f(0.94), mix(cool, warm, smoothstep(0.35, 0.65, s.z)), params.warmth);
  return tint * (core + glow) * min(mag * 1.2, 1.0) * blink;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let t = fract(frame.time / 16.0);
  let a = TAU * t;
  let orbit = vec2f(cos(a), sin(a)) * 0.12;

  let warp = vec2f(fbm(p * 1.6 + orbit, 3), fbm(p * 1.6 + vec2f(5.2, 1.3) - orbit, 3));
  let cloud = fbm(p * vec2f(1.3, 2.2) + 1.6 * warp, 4);
  let lane = p.y - 0.28 * p.x + 0.02;
  let band = exp(-lane * lane * 9.0);
  let veil = smoothstep(-0.2, 0.45, cloud) * (0.3 + 0.7 * band);

  var c = params.sky * (1.0 - 0.25 * dot(p, p));
  c += params.nebula * veil * params.wash;
  c += stars(p, t, 22.0, 22, 0.35, 11u) * 0.6;
  c += stars(p + vec2f(0.0, 0.37), t, 11.0, 18, 0.65, 23u) * 0.85;
  c += stars(p + vec2f(0.0, 0.71), t, 5.0, 13, 1.1, 47u);
  return vec4f(c + grain(px, 0.012), 1.0);
}
