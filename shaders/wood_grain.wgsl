// @shader name("Wood Grain")
// @about("Planed timber with flowing growth rings and the occasional knot.")
// @serum tier(useful) category(texture)
struct Params {
  // @color default(#bd8a55) label("Early wood")
  light: vec3f,
  // @color default(#73462a) label("Late wood")
  dark: vec3f,
  // @range(4, 30) default(13) label("Ring density")
  rings: f32,
  // @range(0, 1) default(0.5) label("Figure")
  figure: f32,
  // @range(0, 1) default(0.6) label("Knots")
  knots: f32,
  // @range(0, 1) default(0.5) label("Pores")
  pores: f32,
  // @int @range(0, 100) default(3) label("Seed")
  seed: u32,
}

// x = ring coordinate at p, y = knot core darkness, z = halo around the nearest knot.
fn growth(p: vec2f) -> vec3f {
  let s = f32(params.seed) * 7.13;
  let wander = fbm(vec2f(p.x * 0.9 + s, p.y * 1.8), 3);
  var v = p.y + params.figure * (0.28 * wander + 0.09 * gnoise(vec2f(p.x * 2.3, p.y * 4.0 + s)));
  var core = 0.0;
  var halo = 0.0;
  let size = vec2f(0.9, 0.55);
  let cell = floor(p / size);
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      let id = cell + vec2f(f32(i), f32(j));
      let h = hash32(id + s);
      if (h.z > params.knots * 0.45) { continue; }
      let d = (p - (id + 0.2 + 0.6 * h.xy) * size) * vec2f(0.6, 1.0);
      // Noise keeps the knot's outline from reading as a drawn circle.
      let r = length(d) * (1.0 + 0.5 * gnoise(d * 45.0));
      let radius = 0.025 + 0.03 * fract(h.z * 17.0);
      // Grain parts around a knot: rings are pushed away on both sides of its centre.
      let bend = exp(-dot(d, d) / (16.0 * radius * radius));
      v -= clamp(d.y / radius, -1.0, 1.0) * radius * 2.2 * bend;
      let inside = 1.0 - smoothstep(radius * 0.7, radius * 1.25, r);
      core = max(core, inside * (0.82 + 0.12 * cos(r / radius * 9.0)));
      halo = max(halo, 1.0 - smoothstep(radius, radius * 2.2, r));
    }
  }
  return vec3f(v * params.rings, core, halo);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let e = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let g = growth(p);
  // Rings per pixel, estimated instead of measured with a second growth() call: the ring
  // coordinate rises by about `rings` per unit height, and up to three times faster where
  // the grain squeezes past a knot.
  let step_v = e * params.rings * (1.0 + 2.0 * g.z);
  // Uneven ring spacing: some years grow wide, some narrow.
  let v = g.x + 0.7 * vnoise(vec2f(g.x * 0.8, 3.0));
  let f = fract(v);
  let late = smoothstep(0.35, 0.86, f) * (1.0 - smoothstep(0.86, 1.0, f));
  // Rings finer than a few pixels fade to their mean instead of shimmering.
  let band = mix(late, 0.3, smoothstep(0.15, 0.45, step_v));
  let year = hash11(floor(v) + 5.0);
  var t = band * (0.45 + 0.45 * year) + 0.18 * vnoise(vec2f(p.x * 1.3, g.x * 0.45)) + 0.2 * g.z;
  let fine = vnoise(vec2f(p.x * 30.0, p.y * 90.0)) - 0.5;
  let pore = smoothstep(0.66, 0.85, vnoise(p * vec2f(30.0, 110.0)));
  t += params.pores * (0.14 * fine + 0.22 * pore * (0.4 + band));
  var c = mix_oklab(params.light, params.dark, clamp(t, 0.0, 1.0));
  c = mix(c, params.dark * 0.45, g.y);
  c *= 1.0 + 0.07 * gnoise(vec2f(p.x * 1.2, p.y * 9.0 + 20.0)) + grain(px, 0.025);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
