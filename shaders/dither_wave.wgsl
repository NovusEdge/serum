// @shader name("Dither Wave") tags(animated)
// @about("Flowing noise in four flat colours, woven together with ordered dither.")
// @serum tier(useful) category(background) period(8)
struct Params {
  // @enum(handheld, ink, dusk, lagoon, custom) default(handheld)
  palette: u32,
  // @color default(#1b1a2e) label("Custom 1")
  tone1: vec3f,
  // @color default(#5a3d6b) label("Custom 2")
  tone2: vec3f,
  // @color default(#d9705a) label("Custom 3")
  tone3: vec3f,
  // @color default(#f6e3b4) label("Custom 4")
  tone4: vec3f,
  // @range(1, 12) step(1) default(3) unit("px") label("Pixel size")
  pixel: f32,
  // @range(0.6, 4) default(1.6) label("Wave scale")
  scale: f32,
  // @range(0, 1.5) default(0.7) label("Swirl")
  swirl: f32,
  // Whole cycles per 8 s period, so every speed loops without a seam.
  // @range(0, 3) default(1) label("Speed")
  speed: u32,
}

fn tone(i: u32) -> vec3f {
  if (params.palette == 0u) {
    // Held to a narrow value range so text stays readable over every band.
    if (i == 0u) { return vec3f(0.110, 0.271, 0.137); }
    if (i == 1u) { return vec3f(0.188, 0.384, 0.188); }
    if (i == 2u) { return vec3f(0.290, 0.463, 0.165); }
    return vec3f(0.408, 0.557, 0.157);
  }
  if (params.palette == 1u) {
    if (i == 0u) { return vec3f(0.102, 0.110, 0.157); }
    if (i == 1u) { return vec3f(0.290, 0.314, 0.420); }
    if (i == 2u) { return vec3f(0.659, 0.639, 0.612); }
    return vec3f(0.949, 0.922, 0.851);
  }
  if (params.palette == 2u) {
    if (i == 0u) { return vec3f(0.129, 0.071, 0.212); }
    if (i == 1u) { return vec3f(0.420, 0.153, 0.400); }
    if (i == 2u) { return vec3f(0.878, 0.345, 0.337); }
    return vec3f(1.000, 0.773, 0.420);
  }
  if (params.palette == 3u) {
    if (i == 0u) { return vec3f(0.027, 0.110, 0.180); }
    if (i == 1u) { return vec3f(0.031, 0.310, 0.416); }
    if (i == 2u) { return vec3f(0.086, 0.647, 0.627); }
    return vec3f(0.800, 0.961, 0.878);
  }
  if (i == 0u) { return params.tone1; }
  if (i == 1u) { return params.tone2; }
  if (i == 2u) { return params.tone3; }
  return params.tone4;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let cell = max(1.0, floor(params.pixel * frame.dpr + 0.5));
  let id = floor(px / cell);
  let p = aspect_uv((id + 0.5) * cell) * params.scale;
  let turn = TAU * fract(frame.time / 8.0 * f32(params.speed));
  // Moving the noise around a circle is what closes the loop.
  let orbit = vec3f(0.0, cos(turn), sin(turn)) * 0.45;

  let warp = vec2f(
    gnoise3(vec3f(p, 0.0) + orbit),
    gnoise3(vec3f(p + vec2f(5.2, 1.3), 0.0) + orbit));
  let q = p + warp * params.swirl * 1.6;
  let n = gnoise3(vec3f(q.x * 0.8, q.y * 1.3, 2.0) + orbit.zxy);
  let ridge = sin(q.y * 4.0 + q.x * 1.5 + n * 5.0);
  let v = clamp(0.5 + n * 0.75 + ridge * 0.22, 0.0, 1.0);

  // Narrowing the dithered part of each step leaves flat areas of pure colour between blends.
  let steps = v * 3.0;
  let low = min(floor(steps), 2.0);
  let blend = smoothstep(0.15, 0.85, steps - low);
  let level = u32(low) + select(0u, 1u, blend > bayer8(id));
  return vec4f(tone(level), 1.0);
}
