// @shader name("Progress Wave") tags(animated)
// @about("A horizontal progress bar filled with liquid that sloshes at its leading edge.")
// @serum tier(useful) category(ui) period(2)
struct Params {
  // @color default(#11141a) label("Background")
  background: vec3f,
  // @color default(#222733) label("Track")
  track: vec3f,
  // @color default(#38b2c8) label("Liquid")
  liquid: vec3f,
  // @range(0, 1) default(0.62) label("Fill level")
  level: f32,
  // @range(0, 0.08) default(0.035) label("Slosh")
  slosh: f32,
  // @range(0.03, 0.18) default(0.085) label("Half height")
  height: f32,
  // @range(0, 1) default(0.6) label("Bubbles")
  bubbles: f32,
  // Whole sloshes per 2 s period, so every value loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let m = min(frame.resolution.x, frame.resolution.y);
  let edge = 1.0 / m;
  let wide = min(0.5 * frame.resolution.x / m - 0.1, 0.68);
  let h = params.height;
  let t = fract(frame.time / 2.0 * f32(params.speed));

  let outer = sd_round_box(p, vec2f(wide, h), h);
  let pad = 0.014;
  let inner = sd_round_box(p, vec2f(wide - pad, h - pad), h - pad);

  let y = p.y / h;
  // Waves flatten at empty and full so both read exactly.
  let amp = params.slosh * smoothstep(0.0, 0.08, params.level) * (1.0 - smoothstep(0.92, 1.0, params.level));
  let front = mix(-wide, wide, params.level);
  let near = front + amp * (0.8 * sin(TAU * t + 0.6) * y + 0.45 * sin(2.6 * y - 2.0 * TAU * t));
  let far = front + amp * (0.5 + 0.7 * sin(TAU * t + 2.8) * y + 0.45 * sin(3.1 * y + TAU * t));
  let filled = step(0.0001, params.level) * (1.0 - smoothstep(-edge, edge, inner));
  let near_cover = filled * (1.0 - smoothstep(-edge, edge, p.x - near));
  let far_cover = filled * (1.0 - smoothstep(-edge, edge, p.x - far));

  var col = mix(params.background, params.track, 1.0 - smoothstep(-edge, edge, outer));
  col = mix(col, params.liquid, far_cover * 0.45);
  var body = params.liquid * (0.9 + 0.16 * y);
  body += 0.22 * exp(-abs(p.x - near) / 0.018);
  body += 0.14 * (1.0 - smoothstep(0.03, 0.2, abs(y - 0.45)));

  // One bubble per cell, drifting a whole number of cells per loop.
  let cell = 0.1;
  let gx = p.x / cell - 4.0 * t;
  let id = floor(gx);
  // Ids repeat every 4 cells of travel, which keeps the drift periodic.
  let key = id - 4.0 * floor(id / 4.0);
  let at = vec2f((id + 0.5) * cell, (hash11(key + 3.0) - 0.5) * h);
  let dist = length(vec2f(gx * cell, p.y) - at);
  let radius = 0.006 + 0.008 * hash11(key + 11.0);
  body += params.bubbles * 0.3 * (1.0 - smoothstep(radius - edge, radius + edge, dist));

  col = mix(col, body, near_cover);
  col += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
