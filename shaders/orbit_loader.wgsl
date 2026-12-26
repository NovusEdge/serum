// @shader name("Orbit Loader") tags(animated)
// @about("A loading spinner of three dots circling a centre, each drawing a fading trail.")
// @serum tier(useful) category(ui) period(1.5)
struct Params {
  // @color default(#14161c) label("Background")
  background: vec3f,
  // @color default(#8ab4ff) label("Dot")
  dot_color: vec3f,
  // @range(0.12, 0.4) default(0.24) label("Orbit radius")
  orbit: f32,
  // @range(0.02, 0.09) default(0.05) label("Dot size")
  size: f32,
  // @range(0, 0.32) default(0.26) label("Trail length")
  trail: f32,
  // Whole turns per 1.5 s period, so every value loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
  // Kept below 1 so the dots never run backwards.
  // @range(0, 0.9) default(0.45) label("Surge")
  surge: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let edge = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let beat = TAU * fract(frame.time / 1.5 * f32(params.speed));
  let turn = beat + params.surge * sin(beat);
  let around = atan2(p.y, p.x);
  let off_ring = abs(length(p) - params.orbit);

  var cover = 0.0;
  for (var i = 0; i < 3; i++) {
    // Clockwise on screen (p has y up), so the trail lies counterclockwise of its head.
    let head = -(turn + TAU * f32(i) / 3.0);
    let at = params.orbit * vec2f(cos(head), sin(head));
    let disc = 1.0 - smoothstep(params.size - edge, params.size + edge, length(p - at));
    cover = max(cover, disc);

    let behind = fract((around - head) / TAU);
    if (behind < params.trail) {
      let fade = 1.0 - behind / params.trail;
      let half_width = params.size * fade;
      let streak = 1.0 - smoothstep(half_width - edge, half_width + edge, off_ring);
      cover = max(cover, streak * fade * 0.85);
    }
  }
  return vec4f(mix(params.background, params.dot_color, cover), 1.0);
}
