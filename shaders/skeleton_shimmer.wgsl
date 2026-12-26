// @shader name("Skeleton Shimmer") tags(animated)
// @about("Placeholder list rows with a soft light sweeping across them while content loads.")
// @serum tier(useful) category(ui) period(2)
struct Params {
  // @color default(#14171d) label("Background")
  background: vec3f,
  // @color default(#262b35) label("Placeholder")
  bar: vec3f,
  // @color default(#414958) label("Highlight")
  highlight: vec3f,
  // @range(1, 5) default(3) int label("Rows")
  rows: u32,
  // @range(0, 0.05) default(0.022) label("Corner radius")
  corner: f32,
  // @range(0.08, 0.6) default(0.28) label("Sweep width")
  sweep: f32,
  // @range(0, 1) default(0.35) label("Sweep tilt")
  tilt: f32,
  // Whole sweeps per 2 s period, so every value loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let m = min(frame.resolution.x, frame.resolution.y);
  let edge = 1.0 / m;
  let half = 0.5 * frame.resolution / m;
  let wide = min(half.x - 0.08, 0.66);

  let rows = f32(params.rows);
  let pitch = min(0.9 / rows, 0.28);
  let top = 0.5 * pitch * rows;
  let row = clamp(floor((top - p.y) / pitch), 0.0, rows - 1.0);
  let q = vec2f(p.x, p.y - (top - (row + 0.5) * pitch));

  let avatar = pitch * 0.3;
  var d = length(q - vec2f(-wide + avatar, 0.0)) - avatar;
  let left = -wide + 2.0 * avatar + 0.06;
  let room = wide - left;
  let thick = pitch * 0.09;
  let corner = min(params.corner, thick);
  // Line lengths vary by row so the block reads as text, not a table.
  let first = room * (0.96 - 0.22 * fract(row * 0.618));
  let second = room * (0.45 + 0.3 * fract(row * 0.618 + 0.4));
  d = min(d, sd_round_box(q - vec2f(left + 0.5 * first, pitch * 0.14), vec2f(0.5 * first, thick), corner));
  d = min(d, sd_round_box(q - vec2f(left + 0.5 * second, -pitch * 0.16), vec2f(0.5 * second, thick), corner));
  let cover = 1.0 - smoothstep(-edge, edge, d);

  // The sweep is centred at t = 0 and wraps while it is fully off screen.
  let t = fract(frame.time / 2.0 * f32(params.speed) + 0.5);
  let reach = half.x + params.tilt * half.y + params.sweep;
  let along = p.x + params.tilt * p.y - mix(-reach, reach, t);
  let x = clamp(1.0 - abs(along) / params.sweep, 0.0, 1.0);
  let light = x * x * (3.0 - 2.0 * x);

  let fill = mix(params.bar, params.highlight, light);
  let col = mix(params.background, fill, cover) + (ign(px) - 0.5) / 255.0;
  return vec4f(col, 1.0);
}
