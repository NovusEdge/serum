// @shader name("Moire Rings") tags(animated)
// @about("Two sets of fine concentric rings sliding across each other into shifting interference.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#f4f1ea) label("Paper")
  paper: vec3f,
  // @color default(#08080a) label("Ink")
  ink: vec3f,
  // @range(10, 34) default(24) label("Ring density")
  density: f32,
  // @range(0.25, 0.75) default(0.5) label("Line weight")
  weight: f32,
  // @range(0.02, 0.4) default(0.17) label("Separation")
  separation: f32,
  // @enum(difference, overprint) default(difference) label("Blend")
  blend: u32,
  // @range(0, 1) default(0.35) label("Vignette")
  vignette: f32,
}

// Ink coverage of one ring set, antialiased over one pixel.
fn rings(dist: f32, per_unit: f32, pixels: f32) -> f32 {
  let tri = abs(fract(dist * per_unit) - 0.5) * 2.0;
  return clamp(0.5 + (params.weight - tri) * pixels * 0.5, 0.0, 1.0);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let a = TAU * fract(frame.time / 8.0);
  let short_side = min(frame.resolution.x, frame.resolution.y);
  // Below about five pixels a ring the pattern turns into noise, so small canvases get fewer.
  let per_unit = min(params.density, short_side / 5.0);
  let pixels = short_side / per_unit;
  let reach = params.separation * (0.8 + 0.2 * cos(2.0 * a));
  let centre = reach * vec2f(cos(a), 0.55 * sin(a));
  let one = rings(length(p - centre), per_unit, pixels);
  let two = rings(length(p + centre), per_unit, pixels);
  var cover = one + two - 2.0 * one * two;
  if (params.blend == 1u) {
    cover = one + two - one * two;
  }
  var c = mix(params.paper, params.ink, cover);
  c *= 1.0 - params.vignette * smoothstep(0.35, 1.05, length(p));
  return vec4f(c, 1.0);
}
