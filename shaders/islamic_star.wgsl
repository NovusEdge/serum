// @shader name("Girih Star")
// @about("An eight-fold star and cross tiling whose two inked bands interlace over and under on cream.")
// @serum tier(useful) category(pattern)
struct Params {
  // @color default(#efe6d2) label("Paper")
  paper: vec3f,
  // @color default(#1f4e79) label("Star ink")
  star_ink: vec3f,
  // @color default(#a8552f) label("Lattice ink")
  lattice_ink: vec3f,
  // @range(1.2, 6) default(2) label("Tiles high")
  tiles: f32,
  // @range(0.012, 0.045) default(0.026) label("Band width")
  width: f32,
  // @range(0.006, 0.025) default(0.011) label("Interlace gap")
  gap: f32,
  // @range(0, 1) default(0.55) label("Cross wash")
  wash: f32,
  // @range(0, 1) default(0.4) label("Paper grain")
  tooth: f32,
}

// Half side of each star's upright square. Its partner square turned 45 degrees then has its
// tips at the tile edge, where neighbouring stars join into unbroken diagonals.
const HALF: f32 = 0.35355;

// One strand over whatever is in `c`: a paper gap, the ink, and a fine paper line down the middle.
fn band(c: vec3f, d: f32, ink: vec3f, aa: f32) -> vec3f {
  var o = mix(c, params.paper, 1.0 - smoothstep(-aa, aa, d - params.width - params.gap));
  o = mix(o, ink, 1.0 - smoothstep(-aa, aa, d - params.width));
  let pin = params.width * 0.16;
  return mix(o, params.paper, 0.75 * (1.0 - smoothstep(-aa, aa, d - pin)));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let aa = 0.7 * params.tiles / frame.resolution.y;
  let p = aspect_uv(px) * params.tiles + vec2f(0.5, 0.0);
  let g = p - floor(p + 0.5);
  let a = abs(g);

  let upright = max(a.x, a.y);
  let turned = (a.x + a.y) * 0.70711;
  let inside = min(upright - HALF, turned - HALF);
  var c = params.paper;
  // Tinting the crosses leaves the eight-point stars as the light figure.
  c = mix(c, mix(params.paper, params.star_ink, 0.7), params.wash * smoothstep(-aa, aa, inside));
  // A small eight-point rosette marks each star's centre.
  let rosette = min(upright - 0.085, turned - 0.085);
  c = mix(c, params.lattice_ink, 1.0 - smoothstep(-aa, aa, rosette));
  c = mix(c, params.paper, 1.0 - smoothstep(-aa, aa, length(g) - 0.035));
  // And a paper diamond sits in each cross between four stars.
  let corner = 0.5 - a;
  c = mix(c, params.paper, 1.0 - smoothstep(-aa, aa, (corner.x + corner.y) * 0.70711 - 0.06));

  let d_square = abs(upright - HALF);
  let d_fall = abs(fract(p.x + p.y) - 0.5) * 0.70711;
  let d_rise = abs(fract(p.x - p.y) - 0.5) * 0.70711;

  // Diagonal over diagonal: the falling one wins at side tips, the rising one at top and bottom.
  let side_tip = a.x > a.y;
  let d_low = select(d_fall, d_rise, side_tip);
  let d_high = select(d_rise, d_fall, side_tip);

  // Which strand is on top flips with every mirror of the tile, which makes the weave alternate.
  var parity = g.x * g.y;
  if (!side_tip) { parity = -parity; }

  if (parity > 0.0) {
    c = band(c, d_low, params.lattice_ink, aa);
    c = band(c, d_high, params.lattice_ink, aa);
    c = band(c, d_square, params.star_ink, aa);
  } else {
    c = band(c, d_square, params.star_ink, aa);
    c = band(c, d_low, params.lattice_ink, aa);
    c = band(c, d_high, params.lattice_ink, aa);
  }

  let tex = vnoise(px / (2.5 * frame.dpr)) + vnoise(px / (23.0 * frame.dpr)) - 1.0;
  c += params.tooth * (0.05 * tex + grain(px, 0.02));
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
