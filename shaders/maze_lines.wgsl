// @shader name("Maze Lines") tags(animated)
// @about("A maze grows outward from the centre, a path traces its solution corner to corner, and the walls draw back in.")
// @serum tier(useful) category(pattern) period(12)
struct Params {
  // @color default(#f1ede4) label("Paper")
  paper: vec3f,
  // @color default(#2b3140) label("Ink")
  ink: vec3f,
  // @color default(#d0613f) label("Path")
  trace: vec3f,
  // @range(6, 16) default(10) @int label("Rows")
  rows: u32,
  // @range(0.06, 0.22) default(0.11) label("Line width")
  weight: f32,
  // @range(0, 99) default(7) @int label("Layout")
  variant: u32,
}

// Every cell links to one neighbour nearer the root, which makes the maze perfect (a spanning tree).
fn parent_of(c: vec2i, root: vec2i) -> vec2i {
  let d = root - c;
  let along_x = vec2i(c.x + sign(d.x), c.y);
  let along_y = vec2i(c.x, c.y + sign(d.y));
  if (d.x == 0) { return along_y; }
  if (d.y == 0) { return along_x; }
  let coin = pcg3d(vec3u(u32(c.x), u32(c.y), params.variant)).x >> 31u;
  if (coin == 0u) { return along_x; }
  return along_y;
}

fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
  let ab = b - a;
  let h = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.000001), 0.0, 1.0);
  return length(p - a - ab * h);
}

// Distance to the wall from grid vertex v along axis, drawn as far as `front` has reached.
fn wall(q: vec2f, v: vec2i, axis: vec2i, grid: vec2i, root: vec2i, front: f32) -> f32 {
  let w = v + axis;
  if (v.x < 0 || v.y < 0 || w.x > grid.x || w.y > grid.y) { return 9.0; }
  let cell = v - vec2i(axis.y, axis.x);
  if (cell.x >= 0 && cell.y >= 0 && v.x < grid.x && v.y < grid.y) {
    if (all(parent_of(cell, root) == v) || all(parent_of(v, root) == cell)) { return 9.0; }
  }
  let hub = vec2f(root) + 0.5;
  var a = vec2f(v);
  var b = vec2f(w);
  if (length(b - hub) < length(a - hub)) {
    a = vec2f(w);
    b = vec2f(v);
  }
  let start = length((a + b) * 0.5 - hub) + hash12(vec2f(v * 2 + axis)) * 1.5;
  let grown = clamp((front - start) / 1.5, 0.0, 1.0);
  if (grown <= 0.0) { return 9.0; }
  return segment(q, a, mix(a, b, grown));
}

// Walks from a cell to the root. `origin` and `dir` give each step its distance along the solution.
fn route(q: vec2f, start_cell: vec2i, root: vec2i, origin: f32, dir: f32, head: f32) -> f32 {
  var c = start_cell;
  var best = 9.0;
  var at = origin;
  for (var i = 0; i < 48; i++) {
    if (all(c == root)) { break; }
    let n = parent_of(c, root);
    var a = vec2f(c) + 0.5;
    var b = vec2f(n) + 0.5;
    var lo = at;
    if (dir < 0.0) {
      a = vec2f(n) + 0.5;
      b = vec2f(c) + 0.5;
      lo = at - 1.0;
    }
    let part = clamp(head - lo, 0.0, 1.0);
    if (part > 0.0) {
      best = min(best, segment(q, a, mix(a, b, part)));
    }
    at += dir;
    c = n;
  }
  return best;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let short_side = min(frame.resolution.x, frame.resolution.y);
  let size = 0.88 / f32(params.rows);
  let wide = frame.resolution.x / short_side - 0.12;
  let grid = vec2i(max(i32(wide / size), 3), i32(params.rows));
  let root = grid / 2;
  let q = p / size + vec2f(grid) * 0.5;
  let edge = 1.0 / (short_side * size);

  // The solved maze holds from 0.6 to 0.86 of the loop. The offset puts t = 0 and t = 1 s
  // (the still and the golden frame) inside that hold.
  let u = fract(frame.time / 12.0 + 0.7);
  let reach = length(vec2f(grid) * 0.5) + 3.0;
  // The walls retract to a few around the centre and grow back, so no frame is blank.
  let growth = 1.0 - clamp(u / 0.3, 0.0, 1.0);
  let regrown = 1.0 - growth * growth - smoothstep(0.9, 1.0, u);
  let front = mix(4.2, reach, regrown);
  let fade = 1.0 - smoothstep(0.86, 0.9, u);

  let v = vec2i(floor(q + 0.5));
  var d = wall(q, v, vec2i(1, 0), grid, root, front);
  d = min(d, wall(q, v - vec2i(1, 0), vec2i(1, 0), grid, root, front));
  d = min(d, wall(q, v, vec2i(0, 1), grid, root, front));
  d = min(d, wall(q, v - vec2i(0, 1), vec2i(0, 1), grid, root, front));
  // The outer frame stays while the walls retract.
  let half_grid = vec2f(grid) * 0.5;
  let outside = abs(q - half_grid) - half_grid;
  let frame_d = abs(length(max(outside, vec2f(0.0))) + min(max(outside.x, outside.y), 0.0));
  let line = 1.0 - smoothstep(params.weight - edge, params.weight + edge, min(d, frame_d));

  let exit_cell = grid - 1;
  let first = root.x + root.y;
  let total = first + exit_cell.x - root.x + exit_cell.y - root.y;
  let head = smoothstep(0.33, 0.6, u) * f32(total);
  var way = 9.0;
  if (head > 0.0) {
    way = route(q, vec2i(0), root, 0.0, 1.0, head);
    way = min(way, route(q, exit_cell, root, f32(total), -1.0, head));
  }
  let thick = params.weight * 1.25;
  var mark = 1.0 - smoothstep(thick - edge, thick + edge, way);
  let ends = min(length(q - 0.5), length(q - vec2f(exit_cell) - 0.5));
  let shown = smoothstep(0.29, 0.34, u);
  mark = max(mark, (1.0 - smoothstep(0.24 - edge, 0.24 + edge, ends)) * shown);

  var c = params.paper + grain(px, 0.012);
  c = mix(c, params.trace, mark * fade);
  c = mix(c, params.ink, line);
  return vec4f(c, 1.0);
}
