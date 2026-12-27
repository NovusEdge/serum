// @shader name("Paper Cutout") tags(animated)
// @about("Layered paper-cut hills with soft shadows, sliding in parallax under a paper sun.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#f6d3a8) label("Sky")
  sky: vec3f,
  // @color default(#e98f72) label("Far hills")
  far: vec3f,
  // @color default(#27304f) label("Near hills")
  near: vec3f,
  // @color default(#fff3d6) label("Sun")
  sun: vec3f,
  // @range(3, 7) default(5) int label("Layers")
  layers: u32,
  // @range(0.02, 0.12) default(0.075) label("Hill height")
  relief: f32,
  // @range(0, 0.7) default(0.38) label("Shadow")
  shadow: f32,
  // @range(0, 0.08) default(0.035) label("Paper grain")
  tooth: f32,
  // @range(-0.6, 0.6) default(0.34) label("Sun position")
  sun_x: f32,
}

// Repeats every 1 in u, so a whole number of repeats per loop closes it.
fn ridge(u: f32, seed: f32) -> f32 {
  let a = TAU * hash11(seed);
  let b = TAU * hash11(seed + 17.0);
  let c = TAU * hash11(seed + 41.0);
  return sin(TAU * u + a) + 0.45 * sin(2.0 * TAU * u + b) + 0.18 * sin(5.0 * TAU * u + c);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let edge = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let t = fract(frame.time / 8.0);

  var col = params.sky * (1.0 - 0.14 * smoothstep(0.0, 0.5, p.y));
  let centre = vec2f(params.sun_x, 0.21);
  // Two stacked paper discs, each dropping a shadow down and to the side.
  for (var i = 0; i < 2; i++) {
    let radius = 0.19 - 0.07 * f32(i);
    let drop_edge = length(p - centre - vec2f(0.012, -0.018)) - radius;
    col *= 1.0 - 0.5 * params.shadow * (1.0 - smoothstep(-0.02, 0.035, drop_edge));
    let disc = 1.0 - smoothstep(-edge, edge, length(p - centre) - radius);
    col = mix(col, mix(params.sky, params.sun, 0.55 + 0.45 * f32(i)), disc);
  }

  let last = f32(params.layers - 1u);
  for (var i = 0u; i < params.layers; i++) {
    let fi = f32(i);
    let depth = fi / last;
    let freq = 0.95 - 0.3 * depth;
    let u = p.x * freq + t * f32((i + 2u) / 2u);
    let base = mix(0.04, -0.34, depth);
    let top = base + params.relief * ridge(u, fi * 7.0 + 3.0);
    let above = p.y - top;
    let under = 1.0 - smoothstep(-0.01, 0.075, above);
    col *= 1.0 - params.shadow * under * under;
    let cover = 1.0 - smoothstep(-edge, edge, above);
    var sheet = mix_oklab(params.far, params.near, depth);
    // A lit cut edge and a slight fall-off below it give each sheet thickness.
    sheet *= 1.0 - 0.12 * smoothstep(0.0, 0.22, -above);
    sheet += 0.09 * (1.0 - smoothstep(0.0, 0.009, -above));
    col = mix(col, sheet, cover);
  }

  let fibre = vnoise(px * 0.55 / frame.dpr) - 0.5;
  col += params.tooth * fibre + grain(px, params.tooth * 0.5);
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
