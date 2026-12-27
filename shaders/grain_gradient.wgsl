// @shader name("Grain Bloom") tags(animated)
// @about("Soft glowing shapes dissolving into heavy film grain.")
// @serum tier(useful) category(background) period(10)
struct Params {
  // @color default(#14111c) label("Ground")
  ground: vec3f,
  // @color default(#2e4bb8) label("Deep")
  deep: vec3f,
  // @color default(#e4572e) label("Ember")
  ember: vec3f,
  // @color default(#f6c9a0) label("Light")
  light: vec3f,
  // @range(0.1, 0.8) default(0.45) label("Softness")
  softness: f32,
  // @range(0, 1) default(0.55) label("Grain")
  roughness: f32,
  // @range(1, 4) step(0.5) default(1.5) unit("px") label("Grain size")
  speck: f32,
  // Whole cycles per 10 s period, so every speed loops.
  // @range(0, 3) default(1) label("Speed")
  speed: u32,
}

fn mass(p: vec2f, at: vec2f, radius: f32, soft: f32, scatter: f32, warp: vec2f) -> f32 {
  let d = length((p + warp - at) * vec2f(0.85, 1.15)) + scatter;
  return 1.0 - smoothstep(radius - soft * 0.5, radius + soft * 0.5, d);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let a = TAU * fract(frame.time / 10.0 * f32(params.speed));
  let turn = vec2f(cos(a), sin(a));
  // The grain stays put while the shapes move under it, like the tooth of a paper stock.
  let cell = px / (params.speck * frame.dpr);
  let speck = grain(cell, 1.0);
  // Jittering the distance by the grain stipples the shape edges instead of only speckling on top.
  let scatter = speck * params.roughness * 0.16;
  let warp = 0.18 * vec2f(
    gnoise(p * 1.8 + 0.35 * turn + vec2f(5.3, 2.1)),
    gnoise(p * 1.8 + 0.35 * turn.yx + vec2f(1.7, 8.9)));

  var c = params.ground;
  c = mix(c, params.deep, mass(p, vec2f(-0.42, 0.14) + 0.16 * turn, 0.55, params.softness, scatter, warp));
  c = mix(c, params.ember, mass(p, vec2f(0.34, -0.2) - 0.18 * turn.yx, 0.42, params.softness, scatter, warp));
  c = mix(c, params.light, mass(p, vec2f(0.22, -0.3) + 0.14 * turn.yx, 0.24, params.softness * 2.0, scatter * 0.4, warp) * 0.9);
  // Signed grain, scaled down near black and white so it reads as texture and not as static.
  let body = 0.35 + 0.65 * sqrt(clamp(4.0 * luma(c) * (1.0 - luma(c)), 0.0, 1.0));
  c += speck * params.roughness * 0.2 * body;
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
