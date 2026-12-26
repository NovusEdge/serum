// @shader name("Board-Formed Concrete")
// @about("Cast concrete with faint plank lines, pores, air holes and patchy tone.")
// @serum tier(useful) category(texture)
struct Params {
  // @color default(#a3a09a) label("Concrete")
  base: vec3f,
  // @range(2, 12) default(5) label("Boards")
  boards: f32,
  // @range(0, 1) default(0.5) label("Board lines")
  seams: f32,
  // @range(0, 1) default(0.5) label("Grain imprint")
  imprint: f32,
  // @range(0, 1) default(0.5) label("Pores")
  pores: f32,
  // @range(0, 1) default(0.4) label("Air holes")
  holes: f32,
  // @range(0, 1) default(0.55) label("Patchiness")
  patches: f32,
  // @seed default(7) label("Seed")
  seed: u32,
}

fn random3(cell: vec2f, salt: u32) -> vec3f {
  let h = pcg3d(vec3u(u32(i32(cell.x) + 4096), u32(i32(cell.y) + 4096), params.seed * 61u + salt));
  return vec3f(h >> vec3u(8u)) / 16777216.0;
}

// Tone change from one jittered pit per grid cell: dark floor, shadowed under the
// top edge, with a lit lower lip. `unit` is pixels per grid cell.
fn pits(q: vec2f, unit: f32, chance: f32, small: f32, big: f32, salt: u32) -> f32 {
  let cell = floor(q);
  let r = random3(cell, salt);
  if (r.x > chance) { return 0.0; }
  let s = random3(cell, salt + 1u);
  let radius = mix(small, big, s.x * s.x);
  let at = vec2f(0.5) + (r.yz - 0.5) * (1.0 - 2.4 * radius);
  var v = fract(q) - at;
  v.x *= 0.85 + 0.3 * s.y;
  let ragged = 1.0 + 0.35 * (vnoise(q * 9.0) - 0.5);
  let d = (length(v) - radius * ragged) * unit;
  // Pits under a pixel wide fade out instead of sparkling.
  let visible = smoothstep(0.3, 1.2, radius * unit);
  let inside = 1.0 - smoothstep(-0.8, 0.8, d);
  let down = clamp(v.y / radius, -1.0, 1.0);
  let rim = max(1.0 - abs(d - 1.0) / 1.4, 0.0);
  return visible * (inside * (-0.2 + 0.12 * down) + rim * max(down, 0.0) * 0.1);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let h = frame.resolution.y;
  let p = px / h;
  let shift = vec2f(f32(params.seed % 97u) * 3.17, f32(params.seed % 89u) * 1.71);

  let row = p.y * params.boards + 0.35;
  let board = floor(row);
  let tone = random3(vec2f(board, 0.0), 3u);
  var v = 1.0 + (tone.x - 0.5) * 0.09;

  // Sawn-board grain: noise stretched along the plank, different on every board.
  let along = vec2f(p.x * 2.2 + tone.y * 40.0, row * 16.0 + 0.6 * gnoise(vec2f(p.x * 3.0, board * 7.3)));
  v += fbm(along, 3) * 0.14 * params.imprint;

  let broad = fbm(p * 2.3 + shift, 4);
  let mid = fbm(p * 7.0 + shift.yx, 3);
  v += (broad * 0.3 + mid * 0.13) * params.patches;
  v += fbm(p * 55.0 + shift, 2) * 0.09;
  v += (hash12(floor(px) + shift) - 0.5) * 0.035;

  // Distance to the nearest board joint in pixels, positive below the joint.
  let f = row - floor(row + 0.5);
  let d = f * h / params.boards + 1.2 * (vnoise(vec2f(p.x * 30.0, floor(row + 0.5) * 9.0)) - 0.5);
  let w = max(h / 360.0, 1.0);
  let groove = max(1.0 - abs(d) / (1.3 * w), 0.0);
  let lip = max(1.0 - abs(d - 2.2 * w) / (1.6 * w), 0.0);
  let bleed = exp(-abs(d) / (7.0 * w));
  let worn = 0.55 + 0.45 * vnoise(vec2f(p.x * 6.0, floor(row + 0.5) * 3.1));
  v += (lip * 0.08 - groove * 0.19 - bleed * 0.03) * params.seams * worn * 1.6;

  v += pits(p * 46.0 + shift, h / 46.0, params.pores * 0.8, 0.04, 0.13, 11u);
  v += pits(p * 23.0 + shift.yx, h / 23.0, params.pores * 0.3, 0.03, 0.09, 17u);
  v += pits(p * 8.0 + shift, h / 8.0, params.holes * 0.45, 0.025, 0.11, 29u);

  let warm = vec3f(1.0) + vec3f(0.015, 0.0, -0.02) * (broad * 4.0);
  let light = 1.04 - 0.09 * uv.y - 0.03 * uv.x;
  return vec4f(params.base * v * warm * light, 1.0);
}
