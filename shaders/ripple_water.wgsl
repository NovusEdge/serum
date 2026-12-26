// @shader name("Ripple Water") tags(animated)
// @about("Clear pool water over tiles or pebbles, with a caustic web, sun glints and a wake behind a moving pointer.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#45c6d6) label("Water")
  water: vec3f,
  // @color default(#d8ded0) label("Floor")
  stone: vec3f,
  // @enum(tiles, pebbles) default(tiles) label("Bed")
  bed: u32,
  // @range(4, 16) default(7) label("Stone count")
  density: f32,
  // @range(0.4, 2) default(1) label("Depth")
  depth: f32,
  // @range(0, 2) default(1) label("Swell")
  swell: f32,
  // @range(0, 2) default(1) label("Wake")
  wake: f32,
  // @range(0, 2) default(1) label("Caustics")
  caustics: f32,
  // @range(0, 12) default(5) @int label("Drops")
  drops: u32,
  // Pointer history, newest first: (x, y as canvas fractions, age in seconds, speed in canvas
  // short sides per second). The host fills these; the defaults are too old to draw anything.
  // Interim until anomalyco/blood#8226 adds frame.trail.
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail0: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail1: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail2: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail3: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail4: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail5: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail6: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail7: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail8: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail9: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail10: vec4f,
  // @hidden default(0.5, 0.5, 1e9, 0)
  trail11: vec4f,
}

// Damped ring packet left by one trail sample.
fn ring_packet(q: vec2f, s: vec4f, slot: f32) -> vec2f {
  let age = s.z;
  if age >= 3.0 { return vec2f(0.0); }
  let off_hand = q - aspect_uv(s.xy * frame.resolution);
  let d = max(length(off_hand), 0.001);
  let off = d - 0.3 * age - 0.012;
  let fade = 1.0 - age / 3.0;
  // The last slots fade out so a sample pushed off the end does not pop.
  let tail_fade = 1.0 - smoothstep(6.0, 12.0, slot);
  let amp = 0.085 * smoothstep(0.02, 1.6, s.w) * smoothstep(0.0, 0.1, age) * fade * fade * tail_fade;
  return off_hand / d * amp * cos(75.0 * off) * exp(-off * off * 500.0);
}

// Two arms trailing from the newest sample while the hand moves fast.
fn bow_wake(q: vec2f) -> vec2f {
  let head = params.trail0;
  let tail = params.trail3;
  if head.z >= 0.4 || tail.z - head.z >= 0.4 { return vec2f(0.0); }
  let at = aspect_uv(head.xy * frame.resolution);
  let travel = at - aspect_uv(tail.xy * frame.resolution);
  if length(travel) <= 0.02 { return vec2f(0.0); }
  let v = normalize(travel);
  let side = vec2f(-v.y, v.x);
  let rel = q - at;
  let behind = -dot(rel, v);
  let lateral = dot(rel, side);
  let f = abs(lateral) - 0.36 * behind;
  let amp = 0.2 * smoothstep(0.45, 1.8, head.w) * (1.0 - smoothstep(0.1, 0.4, head.z))
    * smoothstep(0.0, 0.08, behind) * exp(-3.5 * behind);
  return normalize(sign(lateral) * side + 0.36 * v) * amp * cos(80.0 * f) * exp(-f * f * 700.0);
}

// Slope added by the hand's recent path. Written out per slot: a loop would need an array.
fn hand_wake(q: vec2f) -> vec2f {
  let g = bow_wake(q)
    + ring_packet(q, params.trail0, 0.0)
    + ring_packet(q, params.trail1, 1.0)
    + ring_packet(q, params.trail2, 2.0)
    + ring_packet(q, params.trail3, 3.0)
    + ring_packet(q, params.trail4, 4.0)
    + ring_packet(q, params.trail5, 5.0)
    + ring_packet(q, params.trail6, 6.0)
    + ring_packet(q, params.trail7, 7.0)
    + ring_packet(q, params.trail8, 8.0)
    + ring_packet(q, params.trail9, 9.0)
    + ring_packet(q, params.trail10, 10.0)
    + ring_packet(q, params.trail11, 11.0);
  // Overlapping samples add up; the cap keeps the floor readable.
  return params.wake * g * min(1.0, 0.45 / max(length(g), 0.001));
}

// Gradient of the water height at q.
fn slope_at(q: vec2f, t: f32) -> vec2f {
  // Bending the wave coordinates keeps the straight wave fronts from showing as a lattice.
  let w = q
    + 0.035 * sin(q.yx * vec2f(7.3, 6.1) + vec2f(TAU * t, 2.0 - TAU * t))
    + 0.018 * sin(q.yx * vec2f(15.7, 17.9) + vec2f(4.0 + TAU * 2.0 * t, 1.0));
  var g = vec2f(0.0);
  for (var i = 0u; i < 9u; i++) {
    let fi = f32(i);
    // Golden-angle directions, so no two sets run parallel.
    let angle = 2.39996 * fi + 0.4;
    let dir = vec2f(cos(angle), sin(angle));
    let k = 17.0 * pow(1.17, fi);
    // Deep water dispersion (omega ~ sqrt(k)), rounded to whole cycles so the loop closes.
    let cycles = round(0.75 * sqrt(k));
    // Equal curvature per set, so short and long waves both focus light.
    g += dir * (params.swell * 2.1 / k)
      * cos(k * dot(dir, w) - TAU * cycles * t + 5.3 * fi * fi);
  }

  g += hand_wake(q);

  for (var i = 0u; i < params.drops; i++) {
    let rnd = hash32(vec2f(f32(i), 7.0));
    // Two lives per period. The slope is zero at both ends of a life, so the wrap is invisible.
    let age = fract(2.0 * t + rnd.z);
    let off_centre = q - (rnd.xy - 0.5) * vec2f(1.6, 0.9);
    let d = max(length(off_centre), 0.001);
    let off = d - 0.34 * age - 0.01;
    let life = smoothstep(0.0, 0.08, age) * (1.0 - age) * (1.0 - age);
    g += off_centre / d * 0.13 * life * cos(95.0 * off) * exp(-off * off * 900.0);
  }
  return g;
}

// Linear-light albedo. `aa` is one pixel in q units.
fn tile_bed(q: vec2f, aa: f32) -> vec3f {
  let g = q * params.density;
  let id = floor(g);
  let f = fract(g) - 0.5;
  let edge = 0.5 - max(abs(f.x), abs(f.y));
  let soft = aa * params.density;
  let face = smoothstep(0.022 - soft, 0.022 + soft, edge);
  let tone = 0.84 + 0.24 * hash12(id + 31.0) + 0.22 * fbm(g * 2.5 + 11.0, 3);
  // Rounded tile edges catch the sun on two sides and shade the other two.
  let bevel = (1.0 - smoothstep(0.022, 0.1, edge))
    * select(sign(f.y) * 0.8, -sign(f.x) * 0.6, abs(f.x) > abs(f.y));
  let occlusion = 0.78 + 0.22 * smoothstep(0.02, 0.14, edge);
  let base = srgb_to_linear(params.stone);
  return mix(base * 0.22, base * tone * occlusion * (1.0 + 0.3 * bevel), face);
}

fn pebble_bed(q: vec2f) -> vec3f {
  let g = q * params.density * 1.6;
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
  let body = smoothstep(0.0, 0.2, second - near);
  let dome = clamp(1.0 - 0.7 * near * near + 0.7 * dot(lean, vec2f(0.6, -0.8)), 0.25, 1.4);
  let k = hash32(pick + 5.0);
  let tint = params.stone * (0.4 + 0.65 * k.x) + (k - 0.5) * vec3f(0.2, 0.08, -0.12);
  let speckle = 0.85 + 0.3 * vnoise(g * 11.0);
  let base = srgb_to_linear(clamp(tint, vec3f(0.0), vec3f(1.0)));
  return mix(srgb_to_linear(params.stone) * 0.12, base * dome * speckle, body);
}

// Sky radiance in the mirrored view direction: blue overhead with broken bright cloud.
fn sky(dir: vec3f) -> vec3f {
  let at = dir.xy / max(dir.z, 0.2);
  let cloud = smoothstep(-0.05, 0.45, fbm(at * 2.3 + vec2f(3.0, 8.0), 3));
  return mix(vec3f(0.25, 0.5, 0.95), vec3f(2.6, 2.7, 2.8), cloud);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  let aa = 1.0 / min(frame.resolution.x, frame.resolution.y);

  let e = 0.003;
  let g = slope_at(p, t);
  let gx = slope_at(p + vec2f(e, 0.0), t);
  let gy = slope_at(p + vec2f(0.0, e), t);
  let hxx = (gx.x - g.x) / e;
  let hyy = (gy.y - g.y) / e;
  let hxy = 0.5 * (gx.y - g.y + gy.x - g.x) / e;

  // Shallow at the lower left, deep at the upper right.
  let depth = params.depth * (0.35 + 1.45 * smoothstep(-0.8, 0.8, dot(p, vec2f(0.75, 0.66))));

  // A vertical sun ray bends by about slope/4 (n = 1.33), so it lands at x + lens * grad(h).
  // Brightness is the inverse of how much that map stretches area: 1 / |det(I + lens * H)|.
  // Red bends least and blue most, which tints the edges of the web.
  let lens = vec3f(0.96, 1.0, 1.05) * (0.15 + 0.035 * depth);
  let det = (1.0 + lens * hxx) * (1.0 + lens * hyy) - lens * lens * hxy * hxy;
  let gathered = 1.0 / (abs(det) + vec3f(0.11));
  // Sharpen: dim cells between thin bright filaments.
  let web = 0.28 * gathered + 0.045 * pow(gathered, vec3f(2.4));
  let light = vec3f(0.5) + 0.8 * mix(vec3f(0.5), web, params.caustics);

  let q = p - g * 0.15 * depth;
  var albedo = vec3f(0.0);
  if params.bed == 0u {
    albedo = tile_bed(q, aa);
  } else {
    albedo = pebble_bed(q);
  }

  // Beer-Lambert: the water colour is what survives one unit of depth, so red dies first.
  let absorb = -log(clamp(srgb_to_linear(params.water), vec3f(0.03), vec3f(0.97)));
  let through = exp(-absorb * depth * 0.85);
  let scatter = srgb_to_linear(params.water) * vec3f(0.05, 0.16, 0.22);
  var c = albedo * light * through + scatter * (1.0 - through);

  // Surface: Schlick fresnel against the sky, plus the sun's mirror image.
  let n = normalize(vec3f(-g, 1.0));
  let view = normalize(vec3f(-0.35 * p.x, -0.4 - 0.55 * p.y, 1.0));
  let fresnel = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 5.0);
  let mirrored = reflect(-view, n);
  c = mix(c, sky(mirrored), clamp(fresnel * 1.6, 0.0, 1.0));
  let sun = normalize(vec3f(-0.42, 0.62, 0.7));
  // Capillary chop, too small to bend the floor visibly, breaks the sun into sparkles.
  let chop = 0.07 * params.swell * vec2f(
    cos(dot(p, vec2f(121.0, 57.0)) + 3.0 * sin(p.y * 31.0) - TAU * 11.0 * t),
    cos(dot(p, vec2f(-64.0, 133.0)) + 3.0 * sin(p.x * 27.0) - TAU * 13.0 * t));
  let rough = reflect(-view, normalize(vec3f(-g - chop, 1.0)));
  let glint = max(dot(rough, sun), 0.0);
  c += vec3f(1.0, 0.94, 0.82) * (6.0 * pow(glint, 900.0) + 0.1 * pow(max(dot(mirrored, sun), 0.0), 40.0));

  // Soft shoulder, so caustics and glints roll off without clipping to flat patches.
  let over = max(c - 0.7, vec3f(0.0));
  c = min(c, vec3f(0.7)) + 0.3 * (1.0 - exp(-over / 0.3));
  let out_color = linear_to_srgb(c) + grain(px, 0.012);
  return vec4f(clamp(out_color, vec3f(0.0), vec3f(1.0)), 1.0);
}
