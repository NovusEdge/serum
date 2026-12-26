// @shader name("Blueprint Grid")
// @about("A faint engineering grid with major and minor lines, tick marks and a soft vignette.")
// @serum tier(useful) category(background)
struct Params {
  // @color default(#10233f) label("Paper")
  paper: vec3f,
  // @color default(#8fb4e3) label("Ink")
  ink: vec3f,
  // @range(8, 48) default(16) unit("px") label("Minor spacing")
  spacing: f32,
  // @range(2, 10) default(5) int label("Cells per major line")
  cells: u32,
  // @range(0, 0.5) default(0.1) label("Minor lines")
  minor: f32,
  // @range(0, 0.8) default(0.26) label("Major lines")
  major: f32,
  // @range(0, 8) default(3) unit("px") label("Tick length")
  tick: f32,
  // @range(0, 0.8) default(0.45) label("Vignette")
  vignette: f32,
}

// Distance in pixels from x to the nearest multiple of step_size.
fn line_dist(x: vec2f, step_size: f32) -> vec2f {
  return abs(x - floor(x / step_size + 0.5) * step_size);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  // Whole-pixel spacing with the origin on a pixel centre keeps every line one pixel sharp.
  let cell = max(floor(params.spacing * frame.dpr + 0.5), 4.0);
  let x = px - floor(frame.resolution * 0.5) - 0.5;
  let width = max(floor(frame.dpr), 1.0);
  let big = cell * f32(params.cells);
  let to_minor = line_dist(x, cell);
  let to_major = line_dist(x, big);
  let thin = vec2f(1.0) - smoothstep(vec2f(width * 0.5 - 0.5), vec2f(width * 0.5 + 0.5), to_minor);
  let thick = vec2f(1.0) - smoothstep(vec2f(width * 0.5 - 0.5), vec2f(width * 0.5 + 0.5), to_major);
  var a = params.minor * max(thin.x, thin.y);
  a = max(a, params.major * max(thick.x, thick.y));

  // Ticks sit on the major lines at every half minor cell.
  let to_half = line_dist(x, floor(cell * 0.5));
  let reach = params.tick * frame.dpr + 0.5;
  let on_vertical = to_half.y < width * 0.5 && to_major.x <= reach;
  let on_horizontal = to_half.x < width * 0.5 && to_major.y <= reach;
  if (params.tick > 0.0 && (on_vertical || on_horizontal)) {
    a = max(a, params.major);
  }
  // A brighter cross marks each major intersection.
  let arm = 2.0 * reach;
  if (params.tick > 0.0 && ((thick.x > 0.5 && to_major.y <= arm) || (thick.y > 0.5 && to_major.x <= arm))) {
    a = max(a, min(params.major * 2.0, 1.0));
  }

  let q = uv - 0.5;
  let edge = smoothstep(0.15, 0.75, length(q));
  var c = mix(params.paper, params.ink, a * (1.0 - params.vignette * edge));
  c *= 1.0 - params.vignette * 0.6 * edge;
  c += grain(px, 0.008);
  return vec4f(c, 1.0);
}
