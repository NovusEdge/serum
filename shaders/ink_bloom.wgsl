// @shader name("Ink Bloom") tags(animated)
// @about("Drops of blue and red ink billowing through water into curling tendrils that slowly diffuse.")
// @serum tier(showpiece) category(showpiece) period(12)
struct Params {
  // @color default(#f1ede4) label("Water")
  water: vec3f,
  // @color default(#123a8c) label("Blue ink")
  blue: vec3f,
  // @color default(#b3142f) label("Red ink")
  red: vec3f,
  // @range(0.5, 1.6) default(1) label("Bloom size")
  size: f32,
  // @range(0, 2) default(0.8) label("Curl")
  curl: f32,
  // @range(0, 1) default(0.7) label("Tendrils")
  tendrils: f32,
  // @range(0.4, 2.5) default(1.1) label("Density")
  density: f32,
}

// Twists q around a vortex core; two mirrored cores roll a drop into a mushroom cap.
fn vortex(q: vec2f, core: vec2f, angle: f32) -> vec2f {
  let r = q - core;
  return core + rot2(r, angle * exp(-2.6 * dot(r, r)));
}

// Optical thickness of one drop. `age` 0..1 is its whole life, so drops loop exactly.
fn drop_ink(p: vec2f, centre: vec2f, age: f32, seed: f32, reach: f32) -> f32 {
  let grow = 1.0 - exp(-3.2 * age);
  let radius = reach * params.size * (0.07 + 0.33 * grow);
  let sink = vec2f(0.0, -0.13 * grow);
  var q = (p - centre - sink) / radius;
  let fade = smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.62, 1.0, age));

  var thick = 0.0;
  // The thread of ink the drop left behind on its way down.
  let above = p.y - centre.y - sink.y;
  if (above > 0.0) {
    let wig = 0.035 * gnoise(vec2f(p.y * 9.0 - age * 3.0, seed)) + 0.015 * gnoise(vec2f(p.y * 23.0, seed + 5.0 + age * 2.0));
    let thin = 0.004 + 0.012 * exp(-above * 9.0);
    let off = abs(p.x - centre.x - wig);
    thick += 0.55 * exp(-off * off / (thin * thin)) * (1.0 - smoothstep(0.1, 0.5, above));
  }
  if (dot(q, q) > 6.0) { return thick * fade; }

  let twist = params.curl * (0.8 + 2.2 * grow);
  q = vortex(q, vec2f(0.55, -0.1), -twist);
  q = vortex(q, vec2f(-0.55, -0.1), twist);
  let s = vec2f(seed * 19.1, seed * 7.7);
  let w = vec2f(gnoise(q * 1.6 + s + age), gnoise(q * 1.6 + s + 31.0 - age));
  let w2 = vec2f(gnoise(q * 3.8 + s + 2.0 * w), gnoise(q * 3.8 + s + 17.0 - 2.0 * w));
  let m = q + (0.4 + 0.6 * grow) * w + 0.3 * w2;

  let rim = length(m * vec2f(0.9, 1.1));
  let body = 1.0 - smoothstep(0.55, 1.15, rim);
  // Ridges of warped noise: thin bright filaments where the ink has folded over itself.
  let ridge = 1.0 - abs(gnoise(m * 2.4 + s + 1.6 * w2));
  let fine = 1.0 - abs(gnoise(m * 4.6 + s + 1.2 * w));
  let strand = pow(clamp(ridge, 0.0, 1.0), 4.0) + 0.3 * pow(clamp(fine, 0.0, 1.0), 6.0);
  let shell = exp(-7.0 * (rim - 0.8) * (rim - 0.8));
  let smoke = 0.3 + 0.9 * clamp(0.5 + w.x + 0.5 * w2.y, 0.0, 1.0);
  let soft = body * smoke;
  let sharp = body * (0.35 * smoke + 1.1 * strand) + 0.55 * shell * strand;
  thick += mix(soft, sharp, params.tendrils) * (1.0 + 0.7 * (1.0 - grow));
  return thick * fade * (1.0 - 0.45 * age);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let t = frame.time / 12.0;
  let wide = frame.resolution.x / frame.resolution.y;
  let span = min(wide / 1.778, 1.0);

  // Three drops, a third of a period apart, so one is always young and one fully open.
  let a0 = fract(t + 0.36);
  let a1 = fract(t + 0.36 + 1.0 / 3.0);
  let a2 = fract(t + 0.36 + 2.0 / 3.0);
  let blue_t = drop_ink(p, vec2f(-0.34 * span, 0.14), a0, 1.0, 1.15);
  let red_t = drop_ink(p, vec2f(0.34 * span, 0.1), a1, 2.0, 1.0);
  let mid = drop_ink(p, vec2f(0.03 * span, 0.2), a2, 3.0, 0.95);

  // Beer-Lambert absorption, so crossing inks darken into violet.
  let k_blue = -log(clamp(params.blue, vec3f(0.02), vec3f(0.98)));
  let k_red = -log(clamp(params.red, vec3f(0.02), vec3f(0.98)));
  let absorb = (k_blue * (blue_t + 0.3 * mid) + k_red * (red_t + 0.25 * mid)) * params.density;

  let v = length(p * vec2f(0.7, 1.0));
  var c = params.water * (1.04 - 0.2 * v * v);
  c *= exp(-absorb);
  c += grain(px, 0.012);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
