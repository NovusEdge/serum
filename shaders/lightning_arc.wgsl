// @shader name("Lightning Arc") tags(animated)
// @about("Forked violet lightning arcing from a charged orb to the pointer under storm clouds.")
// @serum tier(showpiece) category(showpiece) period(4) interactive
struct Params {
  // @color default(#8a5cff) label("Charge")
  charge: vec3f,
  // @color default(#090a16) label("Sky")
  sky: vec3f,
  // @color default(#39405f) label("Cloud")
  cloud: vec3f,
  // @range(1, 3) default(2) @int label("Bolts")
  bolts: f32,
  // @range(2, 16) default(8) @int label("Strikes per loop")
  strikes: f32,
  // @range(0.2, 1.6) default(1) label("Jaggedness")
  jag: f32,
  // @range(0, 1.5) default(1) label("Forks")
  forks: f32,
  // @range(0.3, 2) default(1) label("Glow")
  glow: f32,
}

fn seg(p: vec2f, a: vec2f, b: vec2f) -> f32 {
  let pa = p - a;
  let ba = b - a;
  let h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.000001), 0.0, 1.0);
  return length(pa - ba * h);
}

fn kink(a: vec2f, b: vec2f, key: vec2f, amp: f32) -> vec2f {
  let e = b - a;
  return 0.5 * (a + b) + vec2f(-e.y, e.x) * (hash12(key) - 0.5) * amp;
}

// Distance to the four-segment midpoint-displaced path from a to b.
fn jagged(p: vec2f, a: vec2f, b: vec2f, key: vec2f, amp: f32) -> f32 {
  let m = kink(a, b, key, amp);
  let l = kink(a, m, key + vec2f(1.0, 0.0), amp);
  let r = kink(m, b, key + vec2f(2.0, 0.0), amp);
  return min(min(seg(p, a, l), seg(p, l, m)), min(seg(p, m, r), seg(p, r, b)));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 4.0);
  let p = aspect_uv(px);
  let orb = vec2f(0.0, -0.35);
  let target_pos = aspect_uv(frame.pointer * frame.resolution);
  let span = target_pos - orb;
  let reach = length(span);
  let strikes = floor(params.strikes);
  let count = i32(params.bolts);
  let pixel = 1.0 / frame.resolution.y;

  var core = 0.0;
  var halo = 0.0;
  var wash = 0.0;
  var charge_now = 0.0;
  for (var i = 0; i < count; i++) {
    let k = f32(i);
    // Bolts re-strike a third of a beat apart. The modulo makes the last beat of the loop wrap.
    let beat = t * strikes + k / 3.0;
    let tick = floor(beat) % strikes;
    let age = fract(beat);
    let seed = vec2f(tick * 16.0 + k * 311.0, k * 53.0 + 7.0);
    let flicker = 0.7 + 0.3 * hash12(seed + vec2f(floor(age * 6.0), 101.0));
    var power = (0.5 + 0.5 * exp(-4.0 * age)) * flicker;
    if i > 0 { power *= 0.6; }

    let amp = params.jag * 0.5;
    let side = vec2f(-span.y, span.x);
    let mid = kink(orb, target_pos, seed, amp * 1.2) + side * (k - 0.5 * f32(count - 1)) * 0.22;
    let q1 = kink(orb, mid, seed + vec2f(1.0, 1.0), amp);
    let q3 = kink(mid, target_pos, seed + vec2f(2.0, 1.0), amp);
    var d = jagged(p, orb, q1, seed + vec2f(0.0, 2.0), amp);
    d = min(d, jagged(p, q1, mid, seed + vec2f(0.0, 3.0), amp));
    d = min(d, jagged(p, mid, q3, seed + vec2f(0.0, 4.0), amp));
    d = min(d, jagged(p, q3, target_pos, seed + vec2f(0.0, 5.0), amp));

    var fork = 10.0;
    if params.forks > 0.0 {
      let rnd = hash32(seed + vec2f(9.0, 9.0));
      let turn = select(-1.0, 1.0, rnd.x > 0.5);
      let stretch = params.forks * (0.35 * reach + 0.07);
      let dir = span / max(reach, 0.001);
      let end1 = q1 + rot2(dir, turn * (0.6 + 0.5 * rnd.y)) * stretch;
      let end2 = mid + rot2(dir, -turn * (0.5 + 0.6 * rnd.z)) * stretch * 0.8;
      fork = min(
        jagged(p, q1, end1, seed + vec2f(0.0, 6.0), amp * 1.2),
        jagged(p, mid, end2, seed + vec2f(0.0, 7.0), amp * 1.2),
      );
    }

    let width = max(0.0035, 0.8 * pixel);
    let main_core = exp(-pow(d / width, 2.0));
    let fork_core = exp(-pow(fork / (0.6 * width), 2.0)) * 0.65;
    core = max(core, max(main_core, fork_core) * min(1.0, power * 1.5));
    halo += power * (0.0085 / (d + 0.012) + 0.003 / (fork + 0.012)) * exp(-3.0 * d);
    wash += power * exp(-5.0 * min(d, fork + 0.04));
    charge_now = max(charge_now, power);
  }

  let drift = 0.12 * vec2f(cos(TAU * t), sin(TAU * t));
  let q = p * vec2f(2.4, 4.0) + drift;
  let warp = fbm(q * 1.7 - drift * 2.0, 3);
  let puff = smoothstep(0.32, 0.78, fbm(q + warp * 1.4, 5));

  var c = params.sky * (0.7 + 0.6 * uv.y);
  c = mix(c, params.cloud * 0.55, puff * 0.6);
  c += (params.cloud + params.charge) * puff * puff * wash * 0.55 * params.glow;
  c += params.charge * (halo * params.glow + wash * 0.1);

  let from_orb = length(p - orb);
  let to_target = length(p - target_pos);
  c += params.charge * charge_now * params.glow
    * (0.022 / (from_orb + 0.03) * exp(-4.0 * from_orb) + 0.008 / (to_target + 0.015) * exp(-9.0 * to_target));

  // Orb: dark glassy centre, hot rim, churning filaments.
  let radius = 0.052;
  let inside = 1.0 - smoothstep(radius - pixel, radius + pixel, from_orb);
  let rim = pow(clamp(from_orb / radius, 0.0, 1.0), 3.0);
  let churn = fbm((p - orb) * 55.0 + drift * 25.0, 3);
  let vein = pow(max(1.0 - abs(2.0 * churn - 1.0), 0.0), 5.0);
  let body = params.charge * (0.35 + 0.9 * rim) + vec3f(0.85, 0.8, 1.0) * (vein * 0.8 + pow(rim, 3.0) * 0.5);
  c = mix(c, body, inside);

  // Roll off instead of clipping so the halo keeps its hue near the core.
  c = vec3f(1.0) - exp(-c * 1.35);
  let white_violet = mix(vec3f(1.0), params.charge, 0.12);
  c = mix(c, white_violet, clamp(core, 0.0, 1.0));
  return vec4f(c + grain(px, 0.012), 1.0);
}
