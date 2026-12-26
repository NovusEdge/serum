// @shader name("String Harmonics") tags(animated)
// @about("Glowing strings ringing in standing waves, still at the nodes and blurred with light between.")
// @serum tier(showpiece) category(showpiece) period(4)
struct Params {
  // @color default(#05060f) label("Background")
  background: vec3f,
  // @color default(#ff8a4c) label("Low string")
  low: vec3f,
  // @color default(#4cc9ff) label("High string")
  high: vec3f,
  // @range(2, 7) default(5) int label("Strings")
  strings: u32,
  // @range(1, 4) default(1) int label("Lowest harmonic")
  harmonic: u32,
  // @range(0.1, 1) default(0.62) label("Amplitude")
  amplitude: f32,
  // @range(0.2, 2) default(1) label("Glow")
  glow: f32,
  // @range(0, 2) default(1) label("Motion blur")
  blur: f32,
  // Scales each string's whole number of cycles per 4 s period, so the loop stays closed.
  // @range(1, 3) default(1) label("Tempo")
  tempo: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let m = min(frame.resolution.x, frame.resolution.y);
  let edge = 1.0 / m;
  let wide = 0.5 * frame.resolution.x / m - 0.09;
  let t = fract(frame.time / 4.0);
  let u = (p.x + wide) / (2.0 * wide);
  let inside = smoothstep(-0.004, 0.004, u) * (1.0 - smoothstep(0.996, 1.004, u));

  let count = f32(params.strings);
  let pitch = 0.86 / count;
  var light = vec3f(0.0);
  for (var i = 0u; i < params.strings; i++) {
    let fi = f32(i);
    let n = f32(params.harmonic + i);
    // The lowest string sits at the bottom.
    let base = (fi + 0.5) * pitch - 0.43;
    let amp = params.amplitude * pitch * 0.8;
    // A string's glow has died out 0.13 beyond its swing; pixels further off skip it.
    if (abs(p.y - base) > amp + 0.13) { continue; }
    let tint = mix_oklab(params.low, params.high, fi / max(count - 1.0, 1.0));
    let shape = sin(n * PI * u);
    let slope = cos(n * PI * u) * n * PI / (2.0 * wide);
    let phase = TAU * fract(t * f32((i + 2u) * params.tempo)) + fi * 0.9;
    let y = p.y - base;

    // Time spent at each height peaks at the turning points of the swing.
    let reach = max(amp * abs(shape), 0.002);
    let across = y / reach;
    let body = (1.0 - smoothstep(0.85, 1.12, abs(across))) / sqrt(max(1.15 - across * across, 0.15));
    light += tint * body * 0.11 * params.blur * inside * smoothstep(0.0, 0.03, reach);

    // The live string and two fading echoes of where it just was.
    for (var k = 0; k < 3; k++) {
      let lag = f32(k);
      let swing = amp * cos(phase - 0.38 * lag);
      let tilt = swing * slope;
      let d = abs(y - swing * shape) / sqrt(1.0 + tilt * tilt);
      let core = 1.0 - smoothstep(0.0012, 0.0012 + 1.6 * edge, d);
      let halo = exp(-d / 0.014) * 0.45 * params.glow;
      let weight = (1.0 - 0.36 * lag) * inside;
      light += (tint * (core * 0.8 + halo) + vec3f(core * 0.55 * (1.0 - min(lag, 1.0)))) * weight;
    }

    let near = clamp(floor(u * n + 0.5), 0.0, n);
    let node = vec2f(-wide + 2.0 * wide * near / n, base);
    let dist = length(p - node);
    let bead = 1.0 - smoothstep(0.006, 0.006 + 1.6 * edge, dist);
    light += (tint * 0.5 * exp(-dist / 0.018) * params.glow + vec3f(bead * 0.85));
  }

  let vignette = 1.0 - 0.45 * dot(p, p);
  var col = params.background * vignette + (1.0 - exp(-light * 1.25));
  col += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
