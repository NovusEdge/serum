// @shader name("Shadow Pillars") tags(animated)
// @about("Pillars seen from above, throwing long soft shadows from a lamp that follows the pointer.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#8f8a86) label("Floor")
  ground: vec3f,
  // @color default(#c9bfb2) label("Pillar")
  pillar: vec3f,
  // @color default(#ffc07a) label("Lamp")
  lamp: vec3f,
  // @range(3, 10) default(6) label("Grid")
  cells: f32,
  // @range(0.2, 1) default(0.7) label("Density")
  density: f32,
  // Stays above the tallest pillar (1.1), so the lamp is never inside one.
  // @range(1.25, 4) default(1.9) label("Lamp height")
  lift: f32,
  // @range(0.02, 0.4) default(0.12) label("Softness")
  softness: f32,
  // @range(0, 1) default(0.5) label("Flicker")
  flicker: f32,
}

// Centre, radius and height (0 for an empty cell) in grid units. Centre offset plus radius stays
// under 0.5, so a pillar never leaves its cell and the four nearest cells are enough to find it.
fn pillar_at(id: vec2f) -> vec4f {
  // Cell (0, 0) is where the centred lamp hangs.
  if all(id == vec2f(0.0)) { return vec4f(0.0); }
  let h = hash32(id + 17.0);
  if fract(h.x * 31.7) > params.density { return vec4f(0.0); }
  let centre = id + 0.5 + (h.xy - 0.5) * 0.36;
  let breathe = 0.07 * sin(TAU * (frame.time / 8.0 + h.z * 7.0));
  return vec4f(centre, 0.13 + 0.17 * h.z, 0.55 + 0.48 * fract(h.z * 5.3) + breathe);
}

fn outline_distance(q: vec2f, c: vec4f) -> f32 {
  if c.w <= 0.0 { return 9.0; }
  return length(q - c.xy) - c.z;
}

// Share of the lamp seen past one pillar by the whole ray from q to the lamp. The march only picks
// which pillars to test: a value that depended on the step position would band.
fn lit_past(q: vec2f, dir: vec2f, run: f32, climb: f32, pix: f32, c: vec4f) -> f32 {
  if c.w <= 0.0 { return 1.0; }
  let s = clamp(dot(c.xy - q, dir), 0.0, run);
  // The ray is lowest where it enters the disc, one radius before the closest point.
  let d = max(length(q + dir * s - c.xy) - c.z, (climb * (s - c.z) - c.w) * 0.6);
  // Wider than 0.3, the penumbra would reach past the four cells searched and cut off in arcs.
  return clamp(0.5 + d / (min(2.0 * params.softness * s, 0.3) + pix), 0.0, 1.0);
}

// Skips cells of the 2x2 block at `seen`, which the previous step already tested.
fn lit_cell(id: vec2f, seen: vec2f, q: vec2f, dir: vec2f, run: f32, climb: f32, pix: f32) -> f32 {
  let k = id - seen;
  if k.x >= 0.0 && k.x <= 1.0 && k.y >= 0.0 && k.y <= 1.0 { return 1.0; }
  return lit_past(q, dir, run, climb, pix, pillar_at(id));
}

// The smallest share over the pillars newly covered by the 2x2 block at b.
fn lit_block(b: vec2f, seen: vec2f, q: vec2f, dir: vec2f, run: f32, climb: f32, pix: f32) -> f32 {
  let near = min(lit_cell(b, seen, q, dir, run, climb, pix),
    lit_cell(b + vec2f(1.0, 0.0), seen, q, dir, run, climb, pix));
  let far = min(lit_cell(b + vec2f(0.0, 1.0), seen, q, dir, run, climb, pix),
    lit_cell(b + vec2f(1.0, 1.0), seen, q, dir, run, climb, pix));
  return min(near, far);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  // The half-cell shift puts the frame centre mid-cell, so the centred lamp is between pillars.
  let q = p * params.cells + 0.5;
  let pix = params.cells / frame.resolution.y;

  let orbit = 0.02 * vec2f(cos(TAU * t), sin(TAU * t));
  let lp = aspect_uv(frame.pointer * frame.resolution) + orbit;
  let lq = lp * params.cells + 0.5;
  let flame = 1.0 + params.flicker * (0.07 * sin(TAU * 7.0 * t) + 0.04 * sin(TAU * 13.0 * t + 2.0));

  let own = pillar_at(floor(q));
  var own_d = 9.0;
  if own.w > 0.0 { own_d = length(q - own.xy) - own.z; }
  let on_top = clamp(0.5 - own_d / pix, 0.0, 1.0);

  let warm = srgb_to_linear(params.lamp);
  let flat_run = length(lq - q);
  let away = length(lp - p);
  let falloff = flame / (1.0 + 3.0 * away * away);
  let speck = 0.9 + 0.2 * vnoise(q * 9.0) + 0.08 * (vnoise(q * 31.0) - 0.5);

  var floor_col = vec3f(0.0);
  if on_top < 1.0 {
    let dir = (lq - q) / max(flat_run, 0.001);
    let climb = params.lift / max(flat_run, 0.001);
    var shadow = 1.0;
    var s = 0.17;
    var seen = vec2f(-1000.0);
    for (var i = 0; i < 16; i++) {
      // 1.1 is the tallest pillar. Once the ray is above it (0.3 past for the widest disc), or the
      // march is past the lamp, nothing new can block.
      if s >= flat_run + 0.17 || climb * (s - 0.3) > 1.1 || shadow <= 0.0 { break; }
      let b = floor(q + dir * min(s, flat_run) - 0.5);
      if any(b != seen) {
        shadow = min(shadow, lit_block(b, seen, q, dir, flat_run, climb, pix));
        seen = b;
      }
      s += 0.34;
    }
    shadow = shadow * shadow * (3.0 - 2.0 * shadow);
    let b = floor(q - 0.5);
    let gap = min(
      min(outline_distance(q, pillar_at(b)), outline_distance(q, pillar_at(b + vec2f(1.0, 0.0)))),
      min(outline_distance(q, pillar_at(b + vec2f(0.0, 1.0))), outline_distance(q, pillar_at(b + vec2f(1.0, 1.0)))),
    );
    let contact = 0.45 + 0.55 * clamp(gap / 0.22, 0.0, 1.0);
    let lambert = params.lift / length(vec2f(flat_run * 0.35, params.lift));
    let albedo = srgb_to_linear(params.ground) * speck;
    floor_col = albedo * (warm * falloff * lambert * shadow * 2.4 + vec3f(0.035, 0.05, 0.095)) * contact;
  }

  var top_col = vec3f(0.0);
  if on_top > 0.0 {
    let r = (q - own.xy) / own.z;
    let edge = smoothstep(0.62, 1.0, length(r));
    let n = normalize(vec3f(r * edge * 1.4, 1.0));
    let l = normalize(vec3f(lq - q, params.lift - own.w));
    let albedo = srgb_to_linear(params.pillar) * speck * (0.75 + 0.25 * own.w);
    let ring = 1.0 - 0.14 * clamp(1.0 - abs(length(r) - 0.55) * own.z / pix, 0.0, 1.0);
    top_col = albedo * ring * (warm * falloff * max(dot(n, l), 0.0) * 2.2 + vec3f(0.05, 0.065, 0.12));
  }

  var col = mix(floor_col, top_col, on_top);
  col += warm * flame * (0.1 * exp(-away * away * 90.0) + 1.6 * exp(-away * away * 2500.0));
  col *= 1.0 - 0.35 * dot(p, p);
  let toned = col / (1.0 + 0.3 * col);
  return vec4f(linear_to_srgb(toned) + grain(px, 0.012), 1.0);
}
