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

// Slope added by the hand's recent path. Written out per slot: a loop would need an array.
fn hand_wake(q: vec2f) -> vec2f {
  let g = ring_packet(q, params.trail0, 0.0)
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

// Linear-light albedo. `aa` is one pixel in q units.
fn tile_bed(q: vec2f, aa: f32) -> vec3f {
  let g = q * params.density;
  let id = floor(g);
  let f = fract(g) - 0.5;
  let edge = 0.5 - max(abs(f.x), abs(f.y));
  let soft = aa * params.density;
  let face = smoothstep(0.022 - soft, 0.022 + soft, edge);
  let tone = 0.84 + 0.24 * hash12(id + 31.0) + 0.3 * (vnoise(g * 3.0 + 11.0) - 0.5);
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
  let cloud = smoothstep(0.25, 0.95, 0.65 * vnoise(at * 2.3 + vec2f(3.0, 8.0)) + 0.35 * vnoise(at * 5.3 + vec2f(1.0, 4.0)));
  return mix(vec3f(0.25, 0.5, 0.95), vec3f(2.6, 2.7, 2.8), cloud);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  let aa = 1.0 / min(frame.resolution.x, frame.resolution.y);

  // Slope g of the water height and its second derivatives, summed wave by wave in closed form.
  // Bending the wave coordinates keeps the straight wave fronts from showing as a lattice.
  let bend_a = p.yx * vec2f(7.3, 6.1) + vec2f(TAU * t, 2.0 - TAU * t);
  let bend_b = p.yx * vec2f(15.7, 17.9) + vec2f(4.0 + TAU * 2.0 * t, 1.0);
  let w = p + 0.035 * sin(bend_a) + 0.018 * sin(bend_b);
  // x = d(w.x)/dy and y = d(w.y)/dx; the other two terms of the bend's Jacobian are 1.
  let shear = 0.035 * vec2f(7.3, 6.1) * cos(bend_a) + 0.018 * vec2f(15.7, 17.9) * cos(bend_b);
  var g = vec2f(0.0);
  var hxx = 0.0;
  var hyy = 0.0;
  var hxy = 0.0;
  // Each set turns by the golden angle from the last, so no two run parallel, and is 1.17
  // times finer.
  var dir = vec2f(cos(0.4), sin(0.4));
  var k = 17.0;
  for (var i = 0u; i < 9u; i++) {
    let fi = f32(i);
    if i > 0u {
      dir = vec2f(-0.737369 * dir.x - 0.675490 * dir.y, 0.675490 * dir.x - 0.737369 * dir.y);
      k *= 1.17;
    }
    // Deep water dispersion (omega ~ sqrt(k)), rounded to whole cycles so the loop closes.
    let cycles = round(0.75 * sqrt(k));
    let phase = k * dot(dir, w) - TAU * cycles * t + 5.3 * fi * fi;
    // Equal curvature per set, so short and long waves both focus light.
    let curve = -params.swell * 2.1 * sin(phase);
    g += dir * (params.swell * 2.1 / k) * cos(phase);
    let across = vec2f(dir.x + dir.y * shear.y, dir.x * shear.x + dir.y);
    hxx += curve * dir.x * across.x;
    hyy += curve * dir.y * across.y;
    hxy += 0.5 * curve * (dir.y * across.x + dir.x * across.y);
  }

  for (var i = 0u; i < params.drops; i++) {
    let rnd = hash32(vec2f(f32(i), 7.0));
    // Two lives per period. The slope is zero at both ends of a life, so the wrap is invisible.
    let age = fract(2.0 * t + rnd.z);
    let off_centre = p - (rnd.xy - 0.5) * vec2f(1.6, 0.9);
    let d = max(length(off_centre), 0.001);
    let off = d - 0.34 * age - 0.01;
    // The ring packet is a few hundredths wide; the rest of the pool skips it.
    if abs(off) > 0.1 { continue; }
    let life = smoothstep(0.0, 0.08, age) * (1.0 - age) * (1.0 - age);
    let envelope = 0.13 * life * exp(-off * off * 900.0);
    let amp = envelope * cos(95.0 * off);
    let amp_slope = envelope * (-95.0 * sin(95.0 * off) - 1800.0 * off * cos(95.0 * off));
    let out_dir = off_centre / d;
    g += out_dir * amp;
    // A radial slope field curves along the radius by amp_slope and across it by amp / d.
    let round_part = amp / d;
    hxx += amp_slope * out_dir.x * out_dir.x + round_part * out_dir.y * out_dir.y;
    hyy += amp_slope * out_dir.y * out_dir.y + round_part * out_dir.x * out_dir.x;
    hxy += (amp_slope - round_part) * out_dir.x * out_dir.y;
  }

  // The wake costs three passes over the trail, so it runs only while some sample is young.
  let youngest = min(
    min(min(params.trail0.z, params.trail1.z), min(params.trail2.z, params.trail3.z)),
    min(min(min(params.trail4.z, params.trail5.z), min(params.trail6.z, params.trail7.z)),
      min(min(params.trail8.z, params.trail9.z), min(params.trail10.z, params.trail11.z))));
  if youngest < 3.0 {
    let e = 0.003;
    let wake = hand_wake(p);
    let wake_x = hand_wake(p + vec2f(e, 0.0));
    let wake_y = hand_wake(p + vec2f(0.0, e));
    g += wake;
    hxx += (wake_x.x - wake.x) / e;
    hyy += (wake_y.y - wake.y) / e;
    hxy += 0.5 * (wake_x.y - wake.y + wake_y.x - wake.x) / e;
  }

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
  c += vec3f(1.0, 0.94, 0.82) * (0.9 * pow(glint, 200.0) + 0.1 * pow(max(dot(mirrored, sun), 0.0), 40.0));

  // Soft shoulder, so caustics and glints roll off without clipping to flat patches.
  let over = max(c - 0.7, vec3f(0.0));
  c = min(c, vec3f(0.7)) + 0.3 * (1.0 - exp(-over / 0.3));
  let out_color = linear_to_srgb(c) + grain(px, 0.012);
  return vec4f(clamp(out_color, vec3f(0.0), vec3f(1.0)), 1.0);
}
