// @shader name("Dither Orb") tags(animated)
// @about("A slowly turning sphere lit in pure black and white dither.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#0c0c0f) label("Ink")
  ink: vec3f,
  // @color default(#ece8de) label("Paper")
  paper: vec3f,
  // @range(1, 8) step(1) default(3) unit("px") label("Pixel size")
  pixel: f32,
  // @enum(ordered, weave, grain) default(ordered) label("Dither")
  dither: u32,
  // @range(0.15, 0.45) default(0.31) label("Radius")
  radius: f32,
  // @range(0, 1) default(0.45) label("Surface relief")
  relief: f32,
  // @range(0, 1) default(0.5) label("Backdrop glow")
  glow: f32,
  // Whole turns per 8 s period, so every speed loops without a seam.
  // @range(0, 3) default(1) label("Spin")
  spin: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let cell = max(1.0, floor(params.pixel * frame.dpr + 0.5));
  let id = floor(px / cell);
  let p = aspect_uv((id + 0.5) * cell);
  let turn = TAU * fract(frame.time / 8.0);
  let r = params.radius;

  let away = (frame.pointer - 0.5) * frame.resolution / min(frame.resolution.x, frame.resolution.y);
  let push = clamp(vec2f(away.x, -away.y) * 3.0, vec2f(-1.6), vec2f(1.6));
  let light = normalize(vec3f(
    -0.55 + push.x + 0.14 * cos(turn),
    0.6 + push.y + 0.14 * sin(turn),
    0.55));

  // A pool of light behind the sphere leans towards the lamp; the floor shadow leans away.
  let behind = length(p - light.xy * r * 0.9);
  var v = params.glow * 0.42 * exp(-behind * behind / (r * r * 1.8));
  let floor_at = (p - vec2f(-light.x * r * 0.9, -r * 1.12)) / vec2f(r * 1.15, r * 0.2);
  v *= smoothstep(0.55, 1.15, length(floor_at));

  let q = p / r;
  let d2 = dot(q, q);
  if (d2 < 1.0) {
    let n = vec3f(q, sqrt(1.0 - d2));
    let swung = rot2(n.xz, TAU * fract(frame.time / 8.0 * f32(params.spin)));
    let land = vec3f(swung.x, n.y, swung.y);
    let bumps = gnoise3(land * 2.6) + 0.5 * gnoise3(land * 5.7 + vec3f(9.0));
    let lit = max(dot(n, light), 0.0);
    let shine = pow(max(dot(reflect(-light, n), vec3f(0.0, 0.0, 1.0)), 0.0), 18.0);
    let bounce = pow(1.0 - n.z, 2.0) * max(-dot(n.xy, light.xy), 0.0);
    v = 0.02 + pow(lit, 1.35) * (0.9 + params.relief * bumps * 1.1) + 0.55 * shine + 0.4 * bounce;
  }

  var threshold = bayer8(id);
  if (params.dither == 1u) { threshold = ign(id); }
  if (params.dither == 2u) { threshold = hash12(id); }
  return vec4f(select(params.ink, params.paper, v > threshold), 1.0);
}
