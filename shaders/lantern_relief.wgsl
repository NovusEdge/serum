// @shader name("Lantern Relief") tags(animated)
// @about("A wall of embossed geometric tiles lit by a warm lantern that follows the pointer.")
// @serum tier(showpiece) category(showpiece) period(6) interactive
struct Params {
  // @color default(#9a8878) label("Stone")
  stone: vec3f,
  // @color default(#ffb366) label("Lantern")
  lamp: vec3f,
  // @range(3, 12) default(6) label("Tiles")
  tiles: f32,
  // @range(0.2, 1.6) default(1) label("Relief")
  relief: f32,
  // @range(0.12, 1) default(0.42) label("Lantern height")
  lift: f32,
  // @range(0.4, 2.5) default(1.1) label("Reach")
  reach: f32,
  // @range(0, 1) default(0.5) label("Flicker")
  flicker: f32,
}

// Height of the wall in tile units at q, also in tile units.
fn height(q: vec2f) -> f32 {
  let id = floor(q);
  let f = abs(fract(q) - 0.5);
  // No bevel is narrower than two pixels, so the carved edges do not stair-step.
  let fine = 2.0 * params.tiles / min(frame.resolution.x, frame.resolution.y);
  let narrow = max(0.035, fine);
  let slab = 0.07 * clamp((0.485 - max(f.x, f.y)) / max(0.045, fine), 0.0, 1.0);
  let diag = (f.x + f.y) * 0.7071;
  let r = length(f);
  var motif = 0.0;
  if ((i32(id.x) + i32(id.y)) & 1) == 0 {
    // Eight-point star with a sunk eye and a boss inside it.
    let star = min(max(f.x, f.y) - 0.27, diag - 0.27);
    motif = 0.13 * clamp(-star / max(0.07, fine), 0.0, 1.0)
      - 0.08 * clamp((0.15 - r) / narrow, 0.0, 1.0)
      + 0.1 * sqrt(max(1.0 - r * r / 0.0064, 0.0));
  } else {
    // Stepped diamond pyramid.
    let d = f.x + f.y;
    motif = 0.06 * clamp((0.44 - d) / narrow, 0.0, 1.0)
      + 0.06 * clamp((0.31 - d) / narrow, 0.0, 1.0)
      + 0.12 * clamp((0.18 - d) / 0.16, 0.0, 1.0);
  }
  return (slab + motif) * params.relief;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 6.0);
  let p = aspect_uv(px);
  let q = p * params.tiles;
  // Half a pixel, and never finer than the carving's own detail.
  let e = max(0.012, 0.5 * params.tiles / min(frame.resolution.x, frame.resolution.y));
  let h = height(q);
  let slope = vec2f(height(q + vec2f(e, 0.0)) - h, height(q + vec2f(0.0, e)) - h) / e;
  let n = normalize(vec3f(-slope, 1.0));

  let sway = params.flicker * 0.02 * vec2f(sin(TAU * 2.0 * t), sin(TAU * 3.0 * t + 1.0));
  let flame = 1.0 + params.flicker * (0.09 * sin(TAU * 5.0 * t) + 0.05 * sin(TAU * 11.0 * t + 2.0));
  let light = aspect_uv(frame.pointer * frame.resolution) + sway;
  let to_light = vec3f((light - p) * params.tiles, params.lift * params.tiles - h);
  let l = normalize(to_light);

  // March toward the lantern, comparing the ray with the relief, for soft contact shadows.
  let run = max(length(to_light.xy), 0.001);
  let dir = to_light.xy / run;
  let climb = to_light.z / run;
  var shadow = 1.0;
  for (var i = 1; i <= 10; i++) {
    let s = 0.055 * f32(i);
    // Nothing on the wall stands taller than 0.3 of the relief.
    if s > run || h + climb * s > 0.3 * params.relief { break; }
    let gap = h + climb * s - height(q + dir * s);
    shadow = min(shadow, clamp(1.0 + gap / (0.22 * s), 0.0, 1.0));
  }

  let dist = length(to_light) / params.tiles / params.reach;
  let falloff = flame / (1.0 + 1.6 * dist * dist * dist);
  let half_way = normalize(l + vec3f(0.0, 0.0, 1.0));
  let spec = 0.18 * pow(max(dot(n, half_way), 0.0), 30.0);
  let cell = floor(q);
  let mottle = 0.78 + 0.2 * hash12(cell + 71.0) + 0.14 * (vnoise(q * 7.0) - 0.5) + 0.08 * (vnoise(q * 19.0 + 3.0) - 0.5);
  let occlusion = 0.6 + 0.4 * clamp(h / (0.2 * params.relief), 0.0, 1.0);

  let albedo = srgb_to_linear(params.stone) * mottle;
  let warm = srgb_to_linear(params.lamp);
  let direct = warm * falloff * shadow * (albedo * max(dot(n, l) * 0.8 + 0.2, 0.0) * 3.2 + spec);
  // Lamplight bounced off the room keeps the shadowed faces warm instead of black.
  let ambient = albedo * (vec3f(0.035, 0.045, 0.075) + warm * falloff * 0.22) * occlusion;
  let lit = direct + ambient;
  let toned = lit / (1.0 + 0.25 * lit);
  return vec4f(linear_to_srgb(toned) + grain(px, 0.015), 1.0);
}
