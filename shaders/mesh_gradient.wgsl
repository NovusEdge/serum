// @shader name("Mesh Drift") tags(animated)
// @about("Five colour points drifting and melting into one smooth gradient.")
// @serum tier(useful) category(background) period(10)
struct Params {
  // @color default(#1b1f5e) label("Point one")
  first: vec3f,
  // @color default(#e8588a) label("Point two")
  second: vec3f,
  // @color default(#ffb38a) label("Point three")
  third: vec3f,
  // @color default(#5b3fd1) label("Point four")
  fourth: vec3f,
  // @color default(#3cc5d9) label("Point five")
  fifth: vec3f,
  // @range(0, 1) default(0.45) label("Softness")
  softness: f32,
  // @range(0, 1) default(0.5) label("Swirl")
  swirl: f32,
  // @range(0, 0.15) default(0.025) label("Grain")
  grain_amount: f32,
  // Whole cycles per 10 s period, so every speed loops.
  // @range(0, 3) default(1) label("Speed")
  speed: u32,
}

// Weighted Oklab colour in xyz, weight in w. Inverse distance never underflows to 0/0.
fn point(p: vec2f, at: vec2f, colour: vec3f) -> vec4f {
  let d = p - at;
  let w = pow(dot(d, d) + 0.03, -mix(3.5, 1.3, params.softness));
  return vec4f(srgb_to_oklab(colour) * w, w);
}

fn orbit(a: f32) -> vec2f {
  return vec2f(cos(a), sin(a));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let a = TAU * fract(frame.time / 10.0 * f32(params.speed));
  // Half extents of the canvas, so the points cover any aspect ratio.
  let h = 0.5 * frame.resolution / min(frame.resolution.x, frame.resolution.y);
  var p = aspect_uv(px);
  p += 0.22 * params.swirl * vec2f(
    gnoise(p * 1.7 + 0.4 * orbit(a) + vec2f(3.1, 7.4)),
    gnoise(p * 1.7 + 0.4 * orbit(a + 2.0) + vec2f(9.2, 1.8)));

  var sum = point(p, h * vec2f(-0.7, 0.6) + 0.22 * orbit(a), params.first);
  sum += point(p, h * vec2f(0.65, 0.55) + 0.26 * orbit(2.0 - a), params.second);
  sum += point(p, h * vec2f(0.6, -0.65) + 0.2 * orbit(a + 3.5), params.third);
  sum += point(p, h * vec2f(-0.6, -0.6) + 0.24 * orbit(4.5 - a), params.fourth);
  sum += point(p, 0.3 * orbit(a + 1.0), params.fifth);

  let c = oklab_to_srgb(sum.xyz / sum.w) + grain(px, params.grain_amount);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
