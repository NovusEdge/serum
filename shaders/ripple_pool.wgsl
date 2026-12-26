// @shader name("Ripple Pool") tags(animated)
// @about("Faint rings spreading from slow drops on still water.")
// @serum tier(useful) category(background) period(8)
struct Params {
  // @color default(#10262f) label("Deep water")
  deep: vec3f,
  // @color default(#26505a) label("Shallow water")
  shallow: vec3f,
  // @color default(#b4dad6) label("Glint")
  glint: vec3f,
  // @range(1, 10) default(6) int label("Drops")
  drops: u32,
  // @range(0.035, 0.12) default(0.06) label("Ring spacing")
  spacing: f32,
  // @range(0.3, 1.2) default(0.75) label("Spread")
  reach: f32,
  // @range(0, 1) default(0.4) label("Ripple strength")
  strength: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let span = frame.resolution / min(frame.resolution.x, frame.resolution.y);
  let t = fract(frame.time / 8.0);
  var slope = vec2f(0.0);
  for (var i = 0u; i < params.drops; i++) {
    let fi = f32(i);
    let at = (fract(vec2f(0.12, 0.33) + fi * vec2f(0.7548777, 0.5698403)) - 0.5) * span * 0.9;
    // Each slot drops once per loop; the golden ratio keeps neighbours in the list out of step.
    let age = fract(t + 0.35 + fi * 0.618034);
    let away = p - at;
    let dist = length(away);
    // Distance behind the leading ring, which carries the train of smaller ones.
    let behind = age * params.reach - dist;
    let width = params.spacing * 2.2;
    if (behind < -width * 0.5 || behind > width * 2.0) {
      continue;
    }
    let envelope = smoothstep(-width * 0.5, width * 0.2, behind) * (1.0 - smoothstep(width * 0.2, width * 2.0, behind));
    let fade = smoothstep(0.0, 0.08, age) * (1.0 - age) * (1.0 - age);
    let wave = sin(TAU * behind / params.spacing);
    slope += away / max(dist, 0.001) * wave * envelope * fade;
  }
  let lit = dot(slope, vec2f(-0.55, 0.835));
  var c = mix_oklab(params.shallow, params.deep, smoothstep(-0.1, 1.1, uv.y + 0.25 * (uv.x - 0.5)));
  c = mix(c, params.glint, clamp(lit * params.strength * 1.5, 0.0, 1.0));
  c *= 1.0 - clamp(-lit * params.strength, 0.0, 0.5);
  c += grain(px, 0.01);
  return vec4f(c, 1.0);
}
