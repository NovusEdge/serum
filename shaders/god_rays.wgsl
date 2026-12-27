// @shader name("God Rays") tags(animated)
// @about("Shafts of light from above the frame, broken by slow cloud and floating dust.")
// @serum tier(useful) category(background) period(12)
struct Params {
  // @color default(#090d1a) label("Air")
  air: vec3f,
  // @color default(#ffb24d) label("Light")
  light: vec3f,
  // @range(-0.9, 0.9) default(-0.45) label("Source position")
  lamp_x: f32,
  // @range(4, 24) default(11) label("Shafts")
  shafts: f32,
  // @range(0, 1) default(0.6) label("Cloud")
  cloud: f32,
  // @range(0, 1) default(0.75) label("Dust")
  dust: f32,
  // @range(0.4, 1.8) default(1) label("Brightness")
  brightness: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let phase = fract(frame.time / 12.0);
  let lap = vec2f(cos(TAU * phase), sin(TAU * phase));
  let wide = frame.resolution.x / min(frame.resolution.x, frame.resolution.y);
  let lamp = vec2f(params.lamp_x * wide * 0.7, 0.72);
  let d = p - lamp;
  let dist = length(d);
  // The lamp is above the frame, so the angle never wraps inside it.
  let angle = atan2(d.x, -d.y) * params.shafts;

  let broad = vnoise(vec2f(angle, 3.0) + 0.55 * lap);
  let fine = vnoise(vec2f(angle * 2.7, 11.0) - 0.8 * lap.yx);
  let beam = pow(clamp(broad * 0.75 + fine * 0.45 - 0.12, 0.0, 1.0), 2.4) * 1.7;

  // Walk toward the lamp; every cloud crossed takes some of the light.
  var clear = 0.0;
  let jitter = ign(px);
  for (var i = 0; i < 24; i++) {
    let at = p - d * ((f32(i) + jitter) / 24.0) * 0.8;
    let body = vnoise(at * 4.2 + 0.5 * lap) * 0.7 + vnoise(at * 9.0 - 0.6 * lap) * 0.3;
    clear += 1.0 - params.cloud * smoothstep(0.45, 0.7, body);
  }
  clear /= 24.0;

  let falloff = exp(-1.15 * max(dist - 0.2, 0.0));
  let shaft = beam * clear * clear * falloff;
  let haze = 0.16 * clear * falloff;

  var mote = 0.0;
  for (var layer = 0; layer < 2; layer++) {
    let grid = p * (10.0 + 9.0 * f32(layer)) + f32(layer) * 41.0;
    let id = floor(grid);
    let h = hash22(id);
    let turn = TAU * (phase + hash12(id + 37.0));
    let at = fract(grid) - 0.5 - (h - 0.5) * 0.35 - 0.2 * vec2f(cos(turn), sin(turn));
    let twinkle = 0.6 + 0.4 * sin(2.0 * turn + h.x * TAU);
    mote += (1.0 - smoothstep(0.03, 0.15, length(at))) * step(0.55, hash12(id + 11.0)) * twinkle;
  }

  var c = params.air * (1.15 - 0.6 * (0.5 - p.y));
  let amount = (shaft + haze) * params.brightness;
  let glare = exp(-3.6 * dist) * 1.2 * params.brightness;
  let lit = 1.0 - exp(-(amount + glare));
  // Squaring the light colour keeps the dim end amber; a straight mix turns it beige.
  let tint = mix(params.light * params.light, params.light, lit);
  c = c + (tint - c * 0.5) * lit;
  let caught = 0.18 + 0.9 * clamp(shaft + 2.0 * haze, 0.0, 1.0);
  c += mix(params.light, vec3f(1.0), 0.45) * mote * params.dust * caught * params.brightness;
  c += grain(px, 0.012);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
