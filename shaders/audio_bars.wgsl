// @shader name("Audio Bars") tags(animated)
// @about("Rounded equaliser bars bouncing to a synthetic beat, with peak caps that sink slowly.")
// @serum tier(useful) category(ui) period(4)
struct Params {
  // @color default(#12151f) label("Background")
  back: vec3f,
  // @color default(#3a7ca5) label("Bar base")
  low: vec3f,
  // @color default(#9fd8cb) label("Bar top")
  high: vec3f,
  // @color default(#e9e4d8) label("Peak cap")
  cap: vec3f,
  // @range(8, 48) default(24) @int label("Bars")
  bars: f32,
  // @range(0.15, 0.7) default(0.35) label("Gap")
  gap: f32,
  // @range(0.3, 1) default(0.85) label("Energy")
  energy: f32,
  // @range(0.5, 2) default(0.9) label("Cap fall")
  fall: f32,
}

// Level of one bar at `beat`, an eight-beat bar that repeats. `f` runs 0 (bass) to 1 (treble).
fn level(i: f32, f: f32, beat: f32) -> f32 {
  let b = beat - 8.0 * floor(beat / 8.0);
  let kick = exp(-3.5 * fract(b)) * (1.0 - smoothstep(0.05, 0.5, f));
  // Snare on every second beat.
  let off = b + 1.0 - 2.0 * floor((b + 1.0) / 2.0);
  let snare = exp(-4.0 * off) * exp(-18.0 * (f - 0.5) * (f - 0.5));
  let hat = exp(-5.0 * fract(b * 2.0)) * smoothstep(0.55, 0.95, f);
  // Notes change each half beat and glide from the one before.
  let h = b * 2.0;
  let step0 = floor(h);
  let prev = step0 - 1.0 - 16.0 * floor((step0 - 1.0) / 16.0);
  let note = mix(hash22(vec2f(i, prev)).x, hash22(vec2f(i, step0)).x, smoothstep(0.0, 0.45, h - step0));
  let sway = 0.5 + 0.5 * sin(TAU * (b / 4.0 + i * 0.13));
  let v = 0.08 + 0.55 * kick + 0.42 * snare + 0.25 * hat + note * (0.3 - 0.08 * f) + 0.12 * sway;
  return clamp(v, 0.04, 1.0);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let res = frame.resolution;
  let margin = 0.08 * res.x;
  let pitch = (res.x - 2.0 * margin) / params.bars;
  let i = floor((px.x - margin) / pitch);
  var c = mix(params.back * 1.25, params.back * 0.8, uv.y);

  let floor_y = 0.84 * res.y;
  let span = 0.68 * res.y * params.energy;
  if (i >= 0.0 && i < params.bars) {
    let f = (i + 0.5) / params.bars;
    let beat = frame.time * 2.0;
    let now = level(i, f, beat);

    let half_w = 0.5 * pitch * (1.0 - params.gap);
    let x = px.x - margin - (i + 0.5) * pitch;
    let tall = max(now * span, 2.0 * half_w);
    let cap_h = max(1.5 * frame.dpr, 0.16 * half_w);

    // The cap is the highest level of the last beat and a half, each sinking under gravity.
    // Samples sit on a fixed 1/16-beat grid so the cap does not jitter between frames.
    // Only pixels in the strip the cap can occupy pay for the history.
    var peak = now;
    let cap_top = floor_y - max(span, tall) - 4.0 * cap_h - 1.0;
    if (abs(x) < half_w + 1.0 && px.y < floor_y - tall && px.y > cap_top) {
      let grid = floor(beat * 16.0);
      for (var k = 0; k < 24; k++) {
        let at = (grid - f32(k)) / 16.0;
        let age = beat - at;
        peak = max(peak, level(i, f, at) - params.fall * age * age * 0.5);
      }
    }

    let d = sd_round_box(vec2f(x, px.y - (floor_y - 0.5 * tall)), vec2f(half_w, 0.5 * tall), half_w);
    let rise = clamp((floor_y - px.y) / span, 0.0, 1.0);
    let fill = mix_oklab(params.low, params.high, rise);
    c += params.low * 0.18 * exp(-max(d, 0.0) / (0.5 * pitch)) * now;
    c = mix(c, fill, 1.0 - smoothstep(-0.7, 0.7, d));

    let cap_y = floor_y - max(peak * span, tall) - 3.0 * cap_h;
    let dc = sd_round_box(vec2f(x, px.y - cap_y), vec2f(half_w, cap_h), cap_h);
    c = mix(c, params.cap, (1.0 - smoothstep(-0.7, 0.7, dc)) * 0.85);

    // Faint reflection under the floor line.
    let below = px.y - floor_y - 4.0 * frame.dpr;
    if (below > 0.0 && abs(x) < half_w) {
      let fade = max(1.0 - below / (0.14 * res.y), 0.0);
      c = mix(c, params.low, 0.3 * fade * fade * step(below, tall));
    }
  }

  c += grain(px, 0.008);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
