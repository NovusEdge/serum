// @shader name("Ripple Water") tags(animated)
// @about("A clear tiled or pebbled pool seen from above, stirred into rings by the pointer.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#1fa9b8) label("Water")
  water: vec3f,
  // @color default(#d9e4d2) label("Floor")
  stone: vec3f,
  // @enum(tiles, pebbles) default(tiles) label("Bed")
  bed: u32,
  // @range(4, 16) default(8) label("Stone count")
  density: f32,
  // @range(0.2, 2) default(1) label("Wake")
  wake: f32,
  // @range(0, 2) default(1) label("Refraction")
  refraction: f32,
  // @range(0, 2) default(1) label("Caustics")
  caustics: f32,
  // @range(0, 12) default(6) @int label("Drops")
  drops: u32,
}

// Surface height at q; `pointer` is in the same aspect_uv space.
fn height(q: vec2f, pointer: vec2f, t: f32) -> f32 {
  let r = length(q - pointer);
  let train = 0.75 + 0.25 * sin(24.0 * r - TAU * 3.0 * t);
  var h = 0.0055 * params.wake * sin(68.0 * r - TAU * 8.0 * t) * train
    * exp(-2.6 * r) * smoothstep(0.0, 0.06, r);

  for (var i = 0u; i < params.drops; i++) {
    let rnd = hash32(vec2f(f32(i), 7.0));
    let at = (rnd.xy - 0.5) * vec2f(1.6, 0.9);
    // Two lives per period. The height is zero at both ends of a life, so the wrap is invisible.
    let age = fract(2.0 * t + rnd.z);
    let off = length(q - at) - 0.45 * age;
    let life = smoothstep(0.0, 0.08, age) * (1.0 - age) * (1.0 - age);
    h += 0.006 * life * sin(75.0 * off) * exp(-off * off * 700.0);
  }

  // Long swell, so water far from any ring still moves.
  h += 0.0022 * sin(dot(q, vec2f(11.0, 6.0)) + TAU * 2.0 * t);
  h += 0.0018 * sin(dot(q, vec2f(-7.0, 13.0)) - TAU * 3.0 * t + 1.7);
  return h;
}

fn tile_bed(q: vec2f) -> vec3f {
  let g = q * params.density;
  let id = floor(g);
  let f = abs(fract(g) - 0.5);
  let face = 1.0 - smoothstep(0.445, 0.475, max(f.x, f.y));
  let tone = 0.82 + 0.26 * hash12(id + 31.0) + 0.14 * (fbm(g * 3.0, 3) - 0.5);
  let glaze = 1.0 - 0.3 * dot(f, f);
  return mix(params.stone * 0.45, params.stone * tone * glaze, face);
}

fn pebble_bed(q: vec2f) -> vec3f {
  let g = q * params.density * 1.3;
  let id = floor(g);
  let f = fract(g);
  var near = 8.0;
  var second = 8.0;
  var pick = vec2f(0.0);
  var lean = vec2f(0.0);
  for (var y = -1; y <= 1; y++) {
    for (var x = -1; x <= 1; x++) {
      let n = vec2f(f32(x), f32(y));
      let d = n + 0.15 + 0.7 * hash22(id + n) - f;
      let len = length(d);
      if len < near {
        second = near;
        near = len;
        pick = id + n;
        lean = d;
      } else if len < second {
        second = len;
      }
    }
  }
  let body = smoothstep(0.02, 0.16, second - near);
  let dome = 0.82 + 0.45 * dot(lean, vec2f(0.5, -0.6));
  let k = hash32(pick + 5.0);
  let hue = params.stone * (0.55 + 0.55 * k.x) + (k - 0.5) * vec3f(0.16, 0.06, -0.1);
  let speckle = 0.9 + 0.2 * vnoise(g * 9.0);
  return mix(params.stone * 0.32, hue * dome * speckle, body);
}

// Bright where two drifting noise fields cross, which gives a closed net of thin lines.
fn caustic_net(q: vec2f, t: f32) -> f32 {
  let drift = 0.35 * vec2f(cos(TAU * t), sin(TAU * t));
  let a = gnoise(q * 7.0 + drift);
  let b = gnoise(q * 7.0 + vec2f(19.3, 4.1) - drift.yx);
  let ridge = clamp(1.0 - 3.2 * abs(a - b), 0.0, 1.0);
  return ridge * ridge * ridge;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  let pointer = aspect_uv(frame.pointer * frame.resolution);

  let e = 0.004;
  let h = height(p, pointer, t);
  let hl = height(p - vec2f(e, 0.0), pointer, t);
  let hr = height(p + vec2f(e, 0.0), pointer, t);
  let hd = height(p - vec2f(0.0, e), pointer, t);
  let hu = height(p + vec2f(0.0, e), pointer, t);
  let slope = vec2f(hr - hl, hu - hd) / (2.0 * e);
  // Negative curvature is a crest, which acts as a converging lens on the floor below it.
  let curve = (hl + hr + hd + hu - 4.0 * h) / (e * e);

  let q = p + slope * 0.055 * params.refraction;
  var floor_color = vec3f(0.0);
  if params.bed == 0u {
    floor_color = tile_bed(q);
  } else {
    floor_color = pebble_bed(q);
  }

  let focus = clamp(-curve * 0.028, 0.0, 1.0);
  let light = params.caustics * (0.38 * caustic_net(q + slope * 0.04, t) + 0.55 * focus * focus);
  let shading = 1.0 + 0.32 * dot(slope, vec2f(-0.6, 0.8)) - 0.12 * clamp(curve * 0.028, 0.0, 1.0);

  // Water absorbs red first, so the floor takes the water colour, more so toward the edges.
  let depth = 0.45 + 0.35 * smoothstep(0.15, 0.95, length(p));
  let tinted = mix(floor_color, floor_color * params.water * 1.15, depth);
  var c = tinted * shading + light * mix(params.water, vec3f(1.0), 0.65);

  let n = normalize(vec3f(-slope, 1.0));
  let half_way = normalize(vec3f(-0.22, 0.3, 1.0));
  c += 0.7 * pow(max(dot(n, half_way), 0.0), 220.0) * smoothstep(0.1, 0.35, length(slope));
  c += grain(px, 0.012);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
