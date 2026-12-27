// @shader name("Column Hall") tags(animated)
// @about("Walking an endless sunlit colonnade that fades into warm haze.")
// @serum tier(showpiece) category(showpiece) period(6)
struct Params {
  // @color default(#cbb49a) label("Stone")
  stone: vec3f,
  // @color default(#e9b684) label("Haze")
  haze: vec3f,
  // @color default(#ffd9a0) label("Sunlight")
  sunlight: vec3f,
  // @range(0.02, 0.2) default(0.075) label("Haze density")
  density: f32,
  // @range(0.18, 0.5) default(0.3) label("Column radius")
  radius: f32,
  // @range(1.3, 2.6) default(1.85) label("Aisle half width")
  aisle: f32,
  // The camera travels exactly one spacing per loop.
  // @range(1.8, 3.6) default(2.4) label("Column spacing")
  spacing: f32,
  // @range(0.4, 1.6) default(0.85) label("Sun height")
  sun_height: f32,
}

fn box3(p: vec3f, b: vec3f) -> f32 {
  let q = abs(p) - b;
  return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn scene(p: vec3f) -> f32 {
  let x = abs(p.x);
  let z = p.z - params.spacing * round(p.z / params.spacing);
  // A second row stands behind the first on each side.
  let row = select(params.aisle, params.aisle + 2.4, x > params.aisle + 1.2);
  let q = vec3f(x - row, p.y, z);
  let r = params.radius;
  let from_axis = length(q.xz);
  // Most samples are in open air. Far from a column its bounding cylinder stands in for the
  // shaft, plinth and capital, and below the lintels a plane stands in for them. Both are
  // lower bounds, used only past 0.5 so the sun shadow's penumbra never sees them.
  var d = from_axis - r * 1.95;
  if (d < 0.5) {
    d = max(from_axis - r * (1.0 - 0.05 * p.y), p.y - 3.3);
    d = min(d, box3(q - vec3f(0.0, 0.11, 0.0), vec3f(r * 1.35, 0.11, r * 1.35)));
    d = min(d, box3(q - vec3f(0.0, 3.2, 0.0), vec3f(r * 1.35, 0.1, r * 1.35)));
  }
  var above = 3.3 - p.y;
  if (above < 0.5) {
    above = length(max(abs(vec2f(q.x, p.y - 3.52)) - vec2f(r * 1.15, 0.22), vec2f(0.0)));
    above = min(above, box3(vec3f(p.x, p.y - 3.86, z), vec3f(params.aisle + r, 0.12, 0.16)));
  }
  return min(min(d, above), p.y);
}

// The stone at q, lit by the sun and seen through `dist` of haze.
fn stone_at(q: vec3f, dist: f32, air: vec3f, sun: vec3f) -> vec3f {
  let e = 0.003 * max(dist, 1.0);
  let k = vec2f(1.0, -1.0);
  let n = normalize(k.xyy * scene(q + k.xyy * e) + k.yyx * scene(q + k.yyx * e)
    + k.yxy * scene(q + k.yxy * e) + k.xxx * scene(q + k.xxx * e));

  var lit = 1.0;
  var along = 0.04;
  let start = q + n * 0.02;
  for (var i = 0; i < 28; i++) {
    let s = start + sun * along;
    if (s.y > 4.0) {
      break;
    }
    let d = scene(s);
    lit = min(lit, clamp(14.0 * d / along, 0.0, 1.0));
    if (lit < 0.01) {
      break;
    }
    along += clamp(d, 0.05, 1.2);
  }

  var albedo = params.stone;
  if (q.y < 0.01) {
    // Paving: two tiles per column bay, so the pattern repeats with the dolly.
    let tile = floor(vec2f(q.x, q.z) * 2.0 / params.spacing);
    let check = tile.x + tile.y - 2.0 * floor((tile.x + tile.y) / 2.0);
    albedo *= mix(0.9, 0.68 + 0.14 * check, exp(-0.05 * dist));
  }
  let diffuse = max(dot(n, sun), 0.0) * lit;
  let ambient = (0.42 + 0.14 * n.y - 0.08 * n.z) * mix(vec3f(1.0), params.haze, 0.6);
  // Corners between floor and column read darker.
  let contact = 0.6 + 0.4 * clamp(scene(q + n * 0.25) * 4.0, 0.0, 1.0);
  let surface = albedo * (ambient * contact + params.sunlight * diffuse * 1.05);
  // The march stops at 40, so thin haze must still finish its fade by then.
  let seen = exp(-params.density * max(dist - 1.5, 0.0)) * (1.0 - smoothstep(24.0, 40.0, dist));
  return mix(air, surface, seen);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let t = fract(frame.time / 6.0);
  let ro = vec3f(0.0, 1.45, params.spacing * t);
  let rd = normalize(vec3f(p.x, p.y + 0.07, 0.82));
  // Angle one pixel subtends.
  let pixel = 1.0 / (0.82 * min(frame.resolution.x, frame.resolution.y));

  var dist = 0.1;
  var hit = false;
  // The closest the ray came to stone it then passed, in pixels, and where. A pass within a
  // pixel is a silhouette edge that covers part of this pixel.
  var last_gap = 1000.0;
  var last_dist = dist;
  var edge_gap = 1.0;
  var edge_dist = 0.0;
  for (var i = 0; i < 72; i++) {
    let d = scene(ro + rd * dist);
    if (d < 0.0015 * dist) {
      hit = true;
      break;
    }
    let gap = d / (dist * pixel);
    if (gap > last_gap && last_gap < edge_gap) {
      edge_gap = last_gap;
      edge_dist = last_dist;
    }
    last_gap = gap;
    last_dist = dist;
    dist += d;
    if (dist > 40.0) {
      break;
    }
  }

  let sun = normalize(vec3f(-0.75, params.sun_height, 0.4));
  let glow = pow(max(rd.z, 0.0), 14.0);
  let air = mix(params.haze * (0.82 + 0.25 * smoothstep(-0.1, 0.5, rd.y)), params.sunlight, 0.75 * glow);
  var col = air;
  if (hit) {
    col = stone_at(ro + rd * dist, dist, air, sun);
  }
  if (edge_gap < 1.0) {
    // A hit is declared at 0.0015 / pixel of a pixel, so coverage is full there.
    let cover = clamp((1.0 - edge_gap) / (1.0 - 0.0015 / pixel), 0.0, 1.0);
    col = mix(col, stone_at(ro + rd * edge_dist, edge_dist, air, sun), cover);
  }

  col *= 1.0 - 0.28 * dot(p, p);
  col += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
