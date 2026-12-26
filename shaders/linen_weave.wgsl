// @shader name("Linen Weave")
// @about("Woven linen with uneven threads and slubs, a tactile single-tone surface.")
// @serum tier(useful) category(texture)
struct Params {
  // @color default(#d8cfbd) label("Linen")
  tone: vec3f,
  // @range(3, 20) default(6) unit("px") label("Thread size")
  thread: f32,
  // @range(0, 1) default(0.5) label("Unevenness")
  uneven: f32,
  // @range(0, 1) default(0.5) label("Slubs")
  slubs: f32,
  // @range(0, 1) default(0.5) label("Weave depth")
  depth: f32,
  // @range(0, 1) default(0.4) label("Fibre grain")
  fibre: f32,
}

// Light on one thread: x = rounded cross-section height, y = tone offset.
// `across` is in thread pitches from the centre, `along` in pitches down its length.
fn yarn(id: f32, across: f32, along: f32, lane: f32) -> vec2f {
  // Slubs are the occasional thick, pale stretches of hand-spun flax.
  let knot = vnoise(vec2f(along / 9.0, id * 13.7 + lane));
  let slub = params.slubs * smoothstep(0.62, 0.86, knot);
  let thick = vnoise(vec2f(along / 4.0, id * 7.3 + lane + 51.0)) - 0.5;
  let half = 0.46 + params.uneven * (0.22 * thick + 0.14 * (hash11(id + lane) - 0.5)) + 0.2 * slub;
  let r = across / max(half, 0.1);
  let round_h = sqrt(max(1.0 - r * r, 0.0));
  let shift = (hash11(id + lane + 300.0) - 0.5) * 0.16 * params.uneven + 0.09 * slub;
  return vec2f(round_h, shift);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let q = px / (params.thread * frame.dpr);
  let wob = vec2f(vnoise(vec2f(q.y / 11.0, q.x / 5.0)), vnoise(vec2f(q.x / 11.0, q.y / 5.0 + 40.0)));
  let s = q + (wob - 0.5) * params.uneven * 0.7;
  let cell = floor(s);
  let f = s - cell - 0.5;
  let warp = yarn(cell.x, f.x, s.y, 0.0);
  let weft = yarn(cell.y, f.y, s.x, 1000.0);
  // Plain weave: warp and weft swap which one is on top at each crossing.
  let checker = sin(PI * s.x) * sin(PI * s.y);
  let lift = clamp(checker * 2.0, -1.0, 1.0);
  let warp_h = warp.x * (0.72 + 0.28 * lift);
  let weft_h = weft.x * (0.72 - 0.28 * lift);
  let top = smoothstep(-0.12, 0.12, warp_h - weft_h);
  let h = max(warp_h, weft_h);
  let shift = mix(weft.y, warp.y, top);
  let light = (h - 0.7) * 0.5 * params.depth + shift;
  // Fibres run along whichever thread is on top.
  let streak_uv = mix(vec2f(s.x * 0.8, s.y * 6.0), vec2f(s.x * 6.0, s.y * 0.8), top);
  let streak = (vnoise(streak_uv) - 0.5) * 0.1 * params.fibre;
  let cloud = gnoise(q / 23.0) * 0.05 * params.uneven;
  let c = params.tone * (1.0 + light + streak + cloud) + grain(px, 0.03 * params.fibre);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
