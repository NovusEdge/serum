// @shader name("Truchet Arcs")
// @about("Quarter-circle tiles whose two-ink ribbons join into long meandering paths.")
// @serum tier(useful) category(pattern)
struct Params {
  // @color default(#f1ebdf) label("Paper")
  paper: vec3f,
  // @color default(#264653) label("First ink")
  ink: vec3f,
  // @color default(#d9724c) label("Second ink")
  accent: vec3f,
  // @range(16, 160) default(48) unit("px") label("Tile size")
  tile: f32,
  // @range(0.08, 0.4) default(0.22) label("Ribbon width")
  width: f32,
  // @range(0, 0.6) default(0.07) label("Side tint")
  tint: f32,
  // @seed default(3) label("Layout")
  layout_seed: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let side = params.tile * frame.dpr;
  let grid = px / side;
  let cell = floor(grid);
  var f = fract(grid);
  let flipped = hash12(cell + vec2f(params.layout_seed * 17.0, params.layout_seed * 31.0)) > 0.5;
  if (flipped) { f.x = 1.0 - f.x; }

  // Arcs sit on the (0,0) and (1,1) corners of the unflipped tile; take the nearer one.
  var d = length(f);
  var corner = vec2f(0.0);
  let d1 = length(f - 1.0);
  if (abs(d1 - 0.5) < abs(d - 0.5)) {
    d = d1;
    corner = vec2f(1.0);
  }
  if (flipped) { corner.x = 1.0 - corner.x; }

  // Colouring grid vertices like a checkerboard keeps each ink on the same side of a path
  // from one tile to the next, whatever the tile orientations are.
  let vertex = vec2i(cell + corner);
  let odd = ((vertex.x + vertex.y) & 1) != 0;
  var signed_d = d - 0.5;
  if (odd) { signed_d = -signed_d; }

  let edge = 1.0 / side;
  let ribbon = 1.0 - smoothstep(0.5 * params.width - edge, 0.5 * params.width + edge, abs(signed_d));
  let second = smoothstep(-edge, edge, signed_d);
  let ground = mix(params.paper, params.ink, params.tint * second);
  let c = mix(ground, mix(params.ink, params.accent, second), ribbon);
  return vec4f(c, 1.0);
}
