// @shader name("Dissolve Loader") tags(animated)
// @about("A progress bar that fills behind a crumbling front of dithered pixels.")
// @serum tier(useful) category(ui) period(4)
struct Params {
  // @color default(#101117) label("Background")
  background: vec3f,
  // @color default(#262936) label("Track")
  track: vec3f,
  // @color default(#7ee0a8) label("Fill")
  fill: vec3f,
  // @range(1, 8) step(1) default(3) unit("px") label("Pixel size")
  pixel: f32,
  // @range(0.03, 0.18) default(0.075) label("Half height")
  height: f32,
  // @range(0.03, 0.6) default(0.28) label("Front length")
  front: f32,
  // @enum(ordered, grain) default(ordered) label("Dither")
  dither: u32,
  // Whole fills per 4 s period, so every speed loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let cell = max(1.0, floor(params.pixel * frame.dpr + 0.5));
  let id = floor(px / cell);
  let p = aspect_uv((id + 0.5) * cell);
  let m = min(frame.resolution.x, frame.resolution.y);
  let wide = min(0.5 * frame.resolution.x / m - 0.1, 0.68);
  let h = params.height;
  // Offset so that frame 0, used for stills, shows a part-filled bar.
  let t = fract(frame.time / 4.0 * f32(params.speed) + 0.36);
  let turn = TAU * t;

  let outer = sd_round_box(p, vec2f(wide, h), min(h, 0.03));
  var col = params.background;
  if (outer < 0.0) { col = params.track; }

  var threshold = bayer8(id);
  if (params.dither == 1u) { threshold = hash12(id); }

  if (outer < -0.014) {
    let soft = params.front;
    let grown = smoothstep(0.02, 0.7, t);
    // A second front empties the bar from the left; fading the whole fill shows the dither grid.
    let left = smoothstep(0.74, 0.97, t);
    // Both fronts start and end far enough outside the bar that the wobble cannot reach into it.
    let head = mix(-wide - 0.5 * soft, wide + 1.5 * soft, grown);
    let tail = mix(-wide - 1.5 * soft, wide + 0.5 * soft, left);
    let wobble = clamp(1.6 * gnoise3(vec3f(p * 13.0, 0.0) + vec3f(0.0, cos(turn), sin(turn))), -0.5, 0.5);
    // The subtracted terms drop the lone pixels of a barely started or nearly gone fill.
    let ahead = (head - p.x) / soft - 0.3 * (1.0 - smoothstep(0.0, 0.15, grown));
    let behind = (p.x - tail) / soft - 0.3 * smoothstep(0.85, 1.0, left);
    if (min(ahead, behind) + wobble > threshold) {
      let sheen = fract(p.x * 1.3 - p.y * 1.3 - 3.0 * t);
      let glint = smoothstep(0.75, 0.88, sheen) * (1.0 - smoothstep(0.88, 1.0, sheen));
      col = mix(params.fill, vec3f(1.0), 0.45 * step(threshold, glint * 0.8));
    }
  }
  return vec4f(col, 1.0);
}
