// @shader name("VHS Tape") tags(animated)
// @about("Worn tape playback of a lighthouse at dusk; the pointer's height adjusts tracking.")
// @serum tier(showpiece) category(showpiece) period(6) interactive
struct Params {
  // @range(0, 1) default(0.5) label("Tracking error")
  tracking: f32,
  // @range(0, 2) default(1) label("Chroma bleed")
  bleed: f32,
  // @range(0, 1) default(0.4) label("Tape noise")
  noise: f32,
  // @range(0, 1) default(0.4) label("Jitter")
  jitter: f32,
  // @range(0, 1.8) default(1.25) label("Saturation")
  saturation: f32,
  // @bool default(true) label("Timestamp")
  osd: u32,
}

// The recorded scene: s is 0..1 with y down, t is the loop phase.
fn scene(s: vec2f, t: f32) -> vec3f {
  let horizon = 0.64;
  let sun = vec2f(0.34, 0.5);
  var c = mix(vec3f(0.09, 0.07, 0.28), vec3f(0.78, 0.22, 0.45), smoothstep(0.0, 0.42, s.y));
  c = mix(c, vec3f(1.0, 0.62, 0.25), smoothstep(0.38, horizon, s.y));
  let from_sun = length((s - sun) * vec2f(1.7778, 1.0));
  c += vec3f(0.35, 0.18, 0.05) * exp(-7.0 * from_sun);
  c = mix(c, vec3f(1.0, 0.9, 0.55), 1.0 - smoothstep(0.125, 0.135, from_sun));

  // scene runs eight times a pixel, so each noise lookup is gated to the rows it can change.
  // The ridge never rises more than 0.15 above the horizon.
  if s.y > horizon - 0.15 && s.y < horizon {
    let ridge = horizon - 0.02 - 0.13 * vnoise(vec2f(s.x * 6.0, 4.0)) * smoothstep(0.3, 0.75, s.x);
    if s.y > ridge {
      c = vec3f(0.16, 0.07, 0.22);
    }
  }
  if s.y >= horizon {
    let deep = (s.y - horizon) / (1.0 - horizon);
    c = mix(vec3f(0.42, 0.16, 0.34), vec3f(0.03, 0.04, 0.15), sqrt(deep));
    let ripple = sin(s.y * 190.0 / (0.4 + deep) - TAU * t * 6.0 + 2.0 * sin(s.x * 23.0));
    let path = exp(-pow((s.x - sun.x) / (0.04 + 0.16 * deep), 2.0));
    c += vec3f(1.0, 0.6, 0.25) * path * smoothstep(0.1, 0.9, ripple);
    c += vec3f(0.1, 0.07, 0.12) * smoothstep(0.7, 1.0, ripple);
  }

  // Headland, tower and lamp.
  if s.x > 0.62 && s.y > 0.63 && s.y < 0.85 {
    let land = 0.72 - 0.09 * smoothstep(0.62, 0.8, s.x) + 0.02 * vnoise(vec2f(s.x * 30.0, 9.0));
    if s.y > land && s.y < 0.8 + 0.05 * smoothstep(0.62, 0.9, s.x) {
      c = vec3f(0.05, 0.03, 0.09);
    }
  }
  let lamp = vec2f(0.79, 0.34);
  let half_width = 0.014 + 0.05 * (s.y - 0.36) * 0.5625;
  if s.y > 0.36 && s.y < 0.65 && abs(s.x - lamp.x) < half_width {
    let stripe = step(0.5, fract((s.y - 0.36) * 11.0));
    c = mix(vec3f(0.85, 0.78, 0.8), vec3f(0.6, 0.08, 0.14), stripe);
    c *= 1.0 - 0.45 * smoothstep(-half_width, half_width, s.x - lamp.x);
  }
  if abs(s.x - lamp.x) < 0.02 && abs(s.y - 0.34) < 0.022 {
    c = vec3f(1.0, 0.95, 0.7);
  }
  if abs(s.x - lamp.x) < 0.028 - (0.318 - s.y) && s.y < 0.318 && s.y > 0.29 {
    c = vec3f(0.12, 0.03, 0.08);
  }
  let ray = (s - lamp) * vec2f(1.7778, 1.0);
  let turn = cos(TAU * t * 2.0);
  let spread = abs(ray.y) / (0.012 + 0.11 * abs(ray.x));
  let beam = exp(-spread * spread) * exp(-2.2 * abs(ray.x)) * smoothstep(0.0, 0.3, turn * sign(ray.x));
  c += vec3f(1.0, 0.85, 0.55) * (beam * 0.6 * abs(turn) + 0.25 * exp(-30.0 * length(ray)));
  return c;
}

fn bar(p: vec2f, centre: vec2f, half_size: vec2f) -> bool {
  let d = abs(p - centre);
  return d.x < half_size.x && d.y < half_size.y;
}

// Seven-segment digit in a 1 x 2 box; bit 0 is the top bar, then clockwise, bit 6 the middle.
fn digit(p: vec2f, n: i32) -> bool {
  var bits = 0x3fu;
  if n == 1 { bits = 0x06u; }
  if n == 2 { bits = 0x5bu; }
  if n == 3 { bits = 0x4fu; }
  if n == 4 { bits = 0x66u; }
  if n == 5 { bits = 0x6du; }
  let flat_size = vec2f(0.32, 0.09);
  let tall = vec2f(0.09, 0.4);
  return ((bits & 1u) != 0u && bar(p, vec2f(0.5, 0.1), flat_size))
    || ((bits & 2u) != 0u && bar(p, vec2f(0.86, 0.55), tall))
    || ((bits & 4u) != 0u && bar(p, vec2f(0.86, 1.45), tall))
    || ((bits & 8u) != 0u && bar(p, vec2f(0.5, 1.9), flat_size))
    || ((bits & 16u) != 0u && bar(p, vec2f(0.14, 1.45), tall))
    || ((bits & 32u) != 0u && bar(p, vec2f(0.14, 0.55), tall))
    || ((bits & 64u) != 0u && bar(p, vec2f(0.5, 1.0), flat_size));
}

// Play arrow top left, a 0:00:0N counter bottom left.
fn overlay(s: vec2f, t: f32) -> bool {
  let arrow = (s - vec2f(0.07, 0.11)) * vec2f(1.7778, 1.0);
  if arrow.x > 0.0 && arrow.x < 0.06 && abs(arrow.y) < 0.035 * (1.0 - arrow.x / 0.06) {
    return true;
  }
  let at = (s - vec2f(0.07, 0.81)) * vec2f(1.7778, 1.0) / 0.035;
  if at.y < 0.0 || at.y >= 2.0 || at.x < 0.0 || at.x >= 10.5 {
    return false;
  }
  let slot = i32(floor(at.x / 1.5));
  let p = vec2f(at.x - 1.5 * f32(slot), at.y);
  if slot == 1 || slot == 4 {
    return bar(p, vec2f(0.5, 0.6), vec2f(0.12)) || bar(p, vec2f(0.5, 1.4), vec2f(0.12));
  }
  var n = 0;
  if slot == 6 { n = i32(floor(t * 6.0)); }
  return p.x < 1.0 && digit(p, n);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 6.0);
  // Noise changes 24 times a second; the small bias stops float error repeating a step.
  let tick = floor(t * 144.0 + 0.01);
  // Pointer at mid height plays the slider's value; top is clean, bottom is twice as bad.
  let error = params.tracking * 2.0 * clamp(frame.pointer.y, 0.0, 1.0);

  var s = uv;
  s.y += (hash11(tick + 3.0) - 0.5) * 0.008 * params.jitter;
  let row = floor(s.y * 240.0);
  let line_rnd = hash12(vec2f(row, tick));
  s.x += (line_rnd - 0.5) * 0.004 * params.jitter + 0.0015 * sin(s.y * 40.0 + TAU * t * 9.0) * params.jitter;

  // Two tracking bands roll down, at different speeds.
  let d1 = fract(s.y - t * 2.0 - 0.22) - 0.5;
  let d2 = fract(s.y - t * 3.0 - 0.67) - 0.5;
  let band = min(1.0, exp(-d1 * d1 * 500.0) + 0.6 * exp(-d2 * d2 * 2500.0)) * error;
  s.x += band * ((line_rnd - 0.5) * 0.09 + 0.025 * sin(row * 0.35));

  // Head switching: the last lines of the field tear sideways.
  let torn = smoothstep(0.945, 0.975, uv.y);
  s.x += torn * (0.08 + 0.05 * hash12(vec2f(row, tick + 500.0)) + 0.03 * sin(TAU * t * 4.0));

  // Tape keeps far less colour detail than brightness: sharp luma, chroma smeared from the left.
  let sharp = scene(s, t);
  var soft_luma = 0.0;
  var chroma = vec3f(0.0);
  for (var i = 0; i < 6; i++) {
    let lag = (f32(i) * 0.008 + 0.004) * params.bleed;
    let tap = scene(s - vec2f(lag, 0.0), t);
    chroma += tap - vec3f(luma(tap));
    // The nearest chroma tap doubles as the luma softening sample.
    if i == 0 { soft_luma = luma(tap); }
  }
  chroma /= 6.0;
  let y = mix(luma(sharp), soft_luma, 0.35);
  var c = vec3f(y) + chroma * params.saturation;
  let fringe = scene(s + vec2f(0.007 * params.bleed, 0.0), t);
  c.r += (fringe.r - sharp.r) * 0.35;

  if params.osd == 1u {
    if overlay(s, t) {
      c = vec3f(0.95);
    } else if overlay(s - vec2f(0.004, 0.007), t) {
      c *= 0.25;
    }
  }

  // Dropout streaks are short horizontal runs, denser inside a tracking band.
  let run = vec2f(floor(uv.x * 45.0 + 13.0 * line_rnd), row + tick * 241.0);
  let speck = hash12(run);
  let dropout = step(1.0 - 0.35 * band - 0.002 * params.noise - 0.25 * torn * params.noise, speck);
  c = mix(c, vec3f(0.92), dropout * (0.4 + 0.6 * hash12(floor(px) + tick)));

  let snow = hash12(floor(vec2f(uv.x * 400.0, uv.y * 240.0)) + vec2f(tick * 17.0, tick * 31.0)) - 0.5;
  c += snow * (0.22 * params.noise + 0.35 * band);
  c = c * 0.92 + 0.035;
  c *= 0.94 + 0.06 * cos(TAU * uv.y * min(240.0, frame.resolution.y / 3.0));
  let v = uv - 0.5;
  c *= 1.0 - 0.45 * dot(v, v);
  return vec4f(c, 1.0);
}
