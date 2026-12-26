// @shader name("Turing Spots") tags(animated)
// @about("Animal markings in two inks that slowly merge and split like a reaction-diffusion field.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#e9d8b4) label("Hide")
  ground: vec3f,
  // @color default(#1d1a22) label("Marking")
  ink: vec3f,
  // @color default(#c2622d) label("Halo")
  halo: vec3f,
  // @range(3, 14) default(7) label("Pattern scale")
  scale: f32,
  // @range(-1, 1) default(0.45) label("Stripes to spots")
  spots: f32,
  // @range(0, 1) default(0.5) label("Organic warp")
  warp: f32,
  // @int @range(0, 3) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let time = fract(frame.time / 8.0 * f32(params.speed));
  let p0 = aspect_uv(px);
  let p = p0 + params.warp * 0.11 * vec2f(gnoise(p0 * 3.1 + 4.0), gnoise(p0 * 3.1 + 19.0));
  let k = TAU * params.scale;
  // Waves of one wavelength in many directions have the single length scale of a Turing
  // pattern; their phases turn one whole cycle per period, so the field loops exactly.
  var sum = 0.0;
  var grad = vec2f(0.0);
  for (var i = 0; i < 11; i++) {
    let n = f32(i);
    let a = n * PI / 11.0 + 0.5 * (hash11(n + 3.0) - 0.5);
    let dir = vec2f(cos(a), sin(a));
    let stretch = 0.9 + 0.2 * hash11(n + 40.0);
    let turn = select(-1.0, 1.0, i % 2 == 0);
    let phase = k * stretch * dot(dir, p) + TAU * (hash11(n + 9.0) + turn * time);
    sum += cos(phase);
    grad -= sin(phase) * stretch * dir;
  }
  let v = sum / 2.35;
  // Local patches lean toward spots or stripes, as on a real coat.
  let level = params.spots + 0.45 * gnoise(p0 * 2.2 + 31.0);
  let slope = max(length(grad) * k / 2.35, 2.0);
  let dist = (v - level) / slope * min(frame.resolution.x, frame.resolution.y);
  let mark = smoothstep(-0.9, 0.9, dist);
  let ring = smoothstep(-0.75, -0.05, v - level);
  var c = mix(params.ground, params.halo, ring * 0.9);
  c = mix(c, params.ink, mark);
  // A lighter heart in the large blotches.
  c = mix(c, mix(params.ink, params.halo, 0.55), smoothstep(0.55, 1.0, v - level));
  c *= 1.0 - 0.2 * dot(p0, p0);
  c += vec3f(grain(px, 0.025));
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
