// @shader name("Sand Ripples")
// @about("Wind-formed ripples in fine sand, lit by a low raking sun.")
// @serum tier(useful) category(texture)
struct Params {
  // @color default(#c9a57b) label("Sand")
  sand: vec3f,
  // @color default(#76584a) label("Shadow")
  shadow: vec3f,
  // @range(3, 16) default(7) label("Ripples")
  ripples: f32,
  // @range(0, 1) default(0.5) label("Meander")
  meander: f32,
  // @angle default(2.7) label("Sun direction")
  sun: f32,
  // @range(0.15, 0.9) default(0.38) label("Sun height")
  elevation: f32,
  // @range(0, 1) default(0.45) label("Grain")
  grit: f32,
}

// Height in wavelengths: a long windward rise and a short lee face.
fn height(p: vec2f) -> f32 {
  let bend = gnoise(p * 2.3 + vec2f(3.1, 7.7)) * 1.7 + gnoise(p * 6.1) * 0.35;
  let q = rot2(p, -0.22);
  let x = fract(q.x * params.ripples + bend * params.meander * 1.6);
  var h = 0.5 - 0.5 * cos(PI * pow(x / 0.72, 1.15));
  if (x > 0.72) {
    h = 0.5 + 0.5 * cos(PI * (x - 0.72) / 0.28);
  }
  // Crests fade in places so neighbouring ripples appear to merge.
  let strength = 0.75 + 0.55 * gnoise(p * 3.7 + vec2f(11.0, 2.0));
  return h * clamp(strength, 0.25, 1.0) * 0.13;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let e = 1.2 / min(frame.resolution.x, frame.resolution.y);
  let h = height(p);
  let slope = vec2f(height(p + vec2f(e, 0.0)) - h, height(p + vec2f(0.0, e)) - h)
    / (e * params.ripples);

  let n = normalize(vec3f(-slope, 1.0));
  let level = sin(params.elevation);
  let to_sun = vec3f(vec2f(cos(params.sun), sin(params.sun)) * cos(params.elevation), level);
  // 0.5 on flat ground whatever the sun height.
  let light = 0.5 * max(dot(n, to_sun), 0.0) / level;

  let tone = gnoise(p * 1.6 + vec2f(5.0, 9.0));
  let sunlit = min(params.sand * 1.16 + vec3f(0.04, 0.025, 0.0), vec3f(1.0));
  var c = mix_oklab(params.shadow, params.sand, smoothstep(0.05, 0.5, light));
  c = mix(c, sunlit, smoothstep(0.5, 0.95, light));
  c *= 1.0 + 0.07 * tone;

  let speck = hash32(floor(px / frame.dpr));
  c *= 1.0 + (speck.x - 0.5) * 0.22 * params.grit;
  let glint = step(0.985, speck.y) * smoothstep(0.35, 0.8, light);
  c += vec3f(0.3, 0.26, 0.18) * glint * params.grit;
  return vec4f(c, 1.0);
}
