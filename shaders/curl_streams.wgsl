// @shader name("Curl Streams") tags(animated)
// @about("Streaky ribbons of colour flowing along a swirling field, like dye drawn through slow water.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#0b1020) label("Water")
  water: vec3f,
  // @color default(#1f7a8c) label("First dye")
  dye_a: vec3f,
  // @color default(#e4572e) label("Second dye")
  dye_b: vec3f,
  // @color default(#f3d9a4) label("Third dye")
  dye_c: vec3f,
  // @range(2, 9) default(4.5) label("Swirl scale")
  swirl: f32,
  // @range(0.3, 2) default(1) label("Streak length")
  stretch: f32,
  // @range(10, 60) default(28) label("Streak fineness")
  fineness: f32,
  // Whole pulses per 8 s period.
  // @range(0, 6) default(3) @int label("Flow speed")
  speed: f32,
}

// Curl of the stream function sin(x) sin(y) + 0.6 sin(0.8x - 1.3y), normalised.
fn flow(q: vec2f, sway: vec2f) -> vec2f {
  let a = q.x + sway.x;
  let b = 1.2 * q.y + sway.y;
  let c = cos(0.8 * q.x - 1.3 * q.y - sway.x);
  let v = vec2f(1.2 * sin(a) * cos(b) - 0.78 * c, -cos(a) * sin(b) - 0.48 * c);
  // The soft floor slows the walk in slow water, so paths that part at a stagnation point
  // stay closer together and the crease along the dividing streamline is fainter.
  return v / sqrt(dot(v, v) + 0.6);
}

// The grain the flow smears into streaks: a bent lattice of bumps, 0..1. The walk samples it
// twelve times a pixel, and this costs a third of hashed value noise on the CPU renderer.
fn speckle(q: vec2f) -> f32 {
  let a = q * 2.1 + 1.9 * sin(q.yx * 0.83 + vec2f(1.0, 4.0)) + 1.3 * sin(q.yx * 0.31 + vec2f(2.5, 0.7));
  return 0.5 + 0.5 * sin(a.x) * sin(a.y);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let turn = TAU * frame.time / 8.0;
  let sway = 0.7 * vec2f(cos(turn), sin(turn));
  var p = aspect_uv(px);

  let q0 = p * params.swirl;
  let psi = sin(q0.x + sway.x) * sin(1.2 * q0.y + sway.y) + 0.6 * sin(0.8 * q0.x - 1.3 * q0.y - sway.x);

  // Under one noise cell per step, so neighbouring samples blend into a streak.
  let h = 0.72 * params.stretch / params.fineness;
  var sum = 0.0;
  var weight = 0.0;
  for (var k = 0; k < 12; k++) {
    let s = f32(k);
    // The pulse travelling up the kernel makes the dye appear to move downstream.
    let w = sin(PI * (s + 0.5) / 12.0) * (1.0 + 0.7 * cos(TAU * (s / 12.0) - params.speed * turn));
    sum += w * speckle(p * params.fineness);
    weight += w;
    p -= h * flow(p * params.swirl, sway);
  }
  let streak = smoothstep(0.28, 0.72, sum / weight);

  // psi is constant along a streamline, so colour bands follow the flow.
  let band = psi * 1.1 + 0.25 * streak;
  var dye = mix_oklab(params.dye_a, params.dye_b, smoothstep(-0.25, 0.25, sin(2.6 * band)));
  dye = mix_oklab(dye, params.dye_c, smoothstep(0.55, 0.95, sin(4.3 * band + 1.7)));

  var c = mix(params.water, dye, 0.12 + 0.88 * streak);
  c += dye * 0.35 * smoothstep(0.75, 1.0, streak);
  c += grain(px, 0.012);
  return vec4f(c, 1.0);
}
