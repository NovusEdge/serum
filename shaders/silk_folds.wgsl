// @shader name("Silk Folds") tags(animated)
// @about("Large soft folds of satin, lit from one side and slowly shifting.")
// @serum tier(useful) category(background) period(8)
struct Params {
  // @color default(#1d1f33) label("Shadow")
  shadow: vec3f,
  // @color default(#565a80) label("Satin")
  satin: vec3f,
  // @color default(#d9cbd6) label("Sheen")
  sheen: vec3f,
  // @range(3, 12) default(6.5) label("Fold frequency")
  folds: f32,
  // @range(-1.5, 1.5) default(0.55) label("Fold direction")
  direction: f32,
  // @range(0.2, 1.5) default(0.8) label("Fold depth")
  depth: f32,
  // @range(0, 1) default(0.5) label("Gloss")
  gloss: f32,
  // @range(0, 1) default(0.5) label("Movement")
  movement: f32,
}

fn height(p: vec2f, sway: vec2f) -> f32 {
  var q = rot2(p, params.direction);
  q.x += 0.22 * sin(q.y * 2.3 + sway.x) + 0.3 * gnoise(p * 1.1 + 0.25 * sway + vec2f(4.7, 1.3));
  let f = params.folds;
  let broad = sin(q.x * f + sway.y);
  let fine = sin(q.x * f * 1.73 + q.y * 1.9 - sway.x + 2.0);
  return (broad + 0.35 * fine) / f;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let a = TAU * fract(frame.time / 8.0);
  // Phases swing on a circle, so the folds settle back and forth instead of scrolling.
  let sway = 0.8 * params.movement * vec2f(cos(a), sin(a));
  let e = 0.004;
  let h = height(p, sway);
  let slope = vec2f(height(p + vec2f(e, 0.0), sway) - h, height(p + vec2f(0.0, e), sway) - h) / e;
  let n = normalize(vec3f(-slope * params.depth, 1.0));
  let light = normalize(vec3f(-0.75, 0.35, 0.56));
  let diffuse = dot(n, light) * 0.5 + 0.5;
  var c = mix_oklab(params.shadow, params.satin, smoothstep(0.2, 0.95, diffuse));
  let half_dir = normalize(light + vec3f(0.0, 0.0, 1.0));
  let facing = max(dot(n, half_dir), 0.0);
  let shine = 0.55 * pow(facing, 18.0) + 0.2 * pow(facing, 4.0);
  c = mix(c, params.sheen, shine * params.gloss);
  c += grain(px, 0.01);
  return vec4f(c, 1.0);
}
