// @shader name("Tumbling Blocks")
// @about("The quilt-block illusion of stacked cubes, pieced from three tones of rhombus.")
// @serum tier(useful) category(pattern)
struct Params {
  // @color default(#e6dac3) label("Top face")
  top: vec3f,
  // @color default(#a8715a) label("Left face")
  left: vec3f,
  // @color default(#3f4c63) label("Right face")
  right: vec3f,
  // @color default(#2a2a33) label("Seam")
  seam: vec3f,
  // @range(16, 128) default(40) unit("px") label("Cube width")
  size: f32,
  // @range(0, 3) default(0.9) unit("px") label("Seam width")
  width: f32,
  // @range(0, 1) default(0.35) label("Fabric variation")
  variation: f32,
  // @range(0, 1) default(0.6) label("Stitching")
  stitch: f32,
  // @seed default(2) label("Fabric cut")
  cut_seed: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let side = params.size * frame.dpr;
  // y up, so the light top face sits on top of each cube.
  let p = vec2f(px.x - 0.5 * frame.resolution.x, 0.5 * frame.resolution.y - px.y) / side;
  let r = vec2f(1.0, 1.7320508);
  let a = p - r * floor(p / r) - 0.5 * r;
  let q = p - 0.5 * r;
  let b = q - r * floor(q / r) - 0.5 * r;
  var local = a;
  if (dot(b, b) < dot(a, a)) { local = b; }
  let center = p - local;

  // The three rhombuses meet on rays at 30, 150 and 270 degrees.
  let turn = fract((atan2(local.y, local.x) - PI / 6.0) / TAU);
  var color = params.top;
  var face = 0.0;
  if (turn >= 0.6666667) {
    color = params.right;
    face = 2.0;
  } else if (turn >= 0.3333333) {
    color = params.left;
    face = 1.0;
  }

  let m = abs(local);
  let rim = 0.5 - max(m.x, dot(m, vec2f(0.5, 0.8660254)));
  var spoke = 10.0;
  for (var i = 0; i < 3; i++) {
    let ang = PI / 6.0 + f32(i) * TAU / 3.0;
    let dir = vec2f(cos(ang), sin(ang));
    let h = max(dot(local, dir), 0.0);
    spoke = min(spoke, length(local - dir * h));
  }
  let edge = min(rim, spoke) * side;

  let tone = hash13(vec3f(floor(center * 4.0 + 0.5), face + 3.0 * params.cut_seed)) - 0.5;
  color *= 1.0 + 0.2 * params.variation * tone;
  // Each patch is cut with its weave running a different way.
  let weave_dir = face * TAU / 3.0 + 0.3;
  let w = rot2(px / frame.dpr, weave_dir);
  color *= 1.0 + params.variation * 0.09 * (vnoise(vec2f(w.x * 0.12, w.y * 0.6)) - 0.5);

  // Running stitch just inside each patch, broken into dashes along the diagonal.
  let inset = abs(edge - 0.085 * side);
  let dash = smoothstep(-0.3, 0.3, sin((px.x + px.y * 0.6) / frame.dpr * 1.1));
  let thread = clamp(1.0 - inset, 0.0, 1.0) * dash * params.stitch * smoothstep(24.0, 40.0, params.size);
  color = mix(color, mix(color, vec3f(1.0), 0.35), thread);

  let half_width = 0.5 * params.width * frame.dpr;
  let line = clamp(half_width - edge + 0.5, 0.0, 1.0) * min(params.width * 2.0, 1.0);
  return vec4f(mix(color, params.seam, line) + grain(px, 0.012), 1.0);
}
