// @shader name("Reed Field") tags(animated)
// @about("Rows of tall reeds swaying against a dusk sky, parting around the pointer like grass around a hand.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#232a55) label("Sky")
  sky: vec3f,
  // @color default(#f29a62) label("Horizon")
  horizon: vec3f,
  // @color default(#100c14) label("Reeds")
  reed: vec3f,
  // @range(0.4, 1.6) default(1) label("Density")
  density: f32,
  // @range(0, 1) default(0.5) label("Wind")
  wind: f32,
  // @range(0, 0.9) default(0.88) label("Parting")
  parting: f32,
  // @range(0.1, 0.8) default(0.42) label("Reach")
  reach: f32,
  // @range(0, 1) default(0.5) label("Mist")
  mist: f32,
}

// Coverage at column u (cell units) and height y by the reed rooted in cell id.
fn blade(u: f32, y: f32, id: f32, row: f32, base: f32, tall: f32, freq: f32, stretch: f32, pix: f32) -> f32 {
  let h = hash32(vec2f(id, row * 31.0 + 5.0));
  let top = base + tall * (0.6 + 0.4 * h.x);
  if y > top { return 0.0; }
  let up = clamp((y - base) / (top - base), 0.0, 1.0);
  let lean = (h.y - 0.5) * 0.55 * up * up;
  let centre = id + 0.5 + (h.z - 0.5) * 0.4 + lean;
  let d = abs(u - centre) / (freq * stretch);
  var half_w = (0.09 + 0.08 * h.y) * (1.0 - 0.85 * up * up) / freq;
  // A third of the reeds carry a cattail head just under the tip.
  if fract(h.z * 7.7) > 0.67 {
    let along = (y - (top - tall * 0.11)) / (tall * 0.065);
    half_w = max(half_w, 0.22 / freq * sqrt(max(1.0 - along * along * along * along, 0.0)));
  }
  return clamp((half_w - d) / pix + 0.5, 0.0, 1.0);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  let pix = 1.0 / frame.resolution.y;
  let hand = aspect_uv(frame.pointer * frame.resolution);

  let height = clamp((p.y + 0.22) / 0.72, 0.0, 1.0);
  var col = mix_oklab(params.horizon, params.sky, smoothstep(0.0, 1.0, sqrt(height)));
  let sun = length(p - vec2f(0.0, -0.06));
  col += params.horizon * 0.35 * exp(-sun * sun * 16.0);
  col = mix(col, vec3f(1.0, 0.88, 0.66), clamp((0.085 - sun) / pix + 0.5, 0.0, 1.0));
  if height < 1.0 {
    let cloud = fbm(vec2f(p.x * 2.2 + 0.12 * cos(TAU * t), p.y * 11.0 + 0.12 * sin(TAU * t)), 2);
    col = mix(col, params.horizon, 0.35 * smoothstep(0.5, 0.75, cloud) * (1.0 - height));
  }

  // Back to front: each row is nearer, darker, coarser and parts further.
  for (var i = 0; i < 4; i++) {
    let row = f32(i);
    let near = row / 3.0;
    let base = -0.3 - 0.26 * near;
    let tall = 0.5 + 0.36 * near;
    // Sky above the tallest tip: most of the frame, and the CPU renderer feels every row skipped.
    if p.y > base + tall { continue; }

    // Warp the column back to where the reed stood before the hand and the wind moved it.
    // Full parting is reached a little below the pointer, so the gap is open at its height.
    let lift = smoothstep(0.0, 1.0, (p.y - base) / max(hand.y - 0.06 - base, 0.12));
    let away = (p.x - hand.x) / params.reach;
    let bell = exp(-away * away);
    let k = params.parting * (0.8 + 0.2 * near) * lift;
    let bend = clamp((p.y - base) / tall, 0.0, 1.2);
    let gust = TAU * t - p.x * 4.0 + row * 1.7;
    let sway = params.wind * (0.035 * sin(gust) + 0.012 * sin(2.0 * gust + row)) * bend * bend;
    let x = p.x - k * (p.x - hand.x) * bell - sway;
    // dx_rest / dx_screen. Distances are divided by it, so opening the gap does not fatten the
    // reeds in it.
    let stretch = max(1.0 - k * (1.0 - 2.0 * away * away) * bell, 0.1);

    let freq = params.density * (30.0 - 16.0 * near);
    let u = x * freq + row * 0.37;
    let cell = floor(u - 0.5);
    var cover = blade(u, p.y, cell, row, base - 0.1, tall + 0.1, freq, stretch, pix);
    cover = max(cover, blade(u, p.y, cell + 1.0, row, base - 0.1, tall + 0.1, freq, stretch, pix));
    // Solid bank under each row so no sky shows between the stems.
    if p.y < base + 0.04 {
      let bank = base + 0.03 * vnoise(vec2f(p.x * 3.0 + row * 9.0, row));
      cover = max(cover, clamp((bank - p.y) / pix, 0.0, 1.0));
    }

    let haze = (1.0 - near) * (1.0 - near);
    col = mix(col, mix(params.reed, params.horizon, 0.62 * haze), cover);

    let low = exp(-max(p.y - base, 0.0) * 11.0);
    col = mix(col, params.horizon, params.mist * 0.4 * low * (1.0 - near));
  }

  // Fireflies on small closed orbits.
  let fq = p * 7.0;
  let fid = floor(fq);
  let fh = hash32(fid + 41.0);
  if fh.z > 0.72 && p.y < 0.05 {
    let a = TAU * (t + fh.x);
    let pos = fid + 0.5 + (fh.xy - 0.5) * 0.4 + 0.18 * vec2f(cos(a), sin(a));
    let d = length(fq - pos);
    let blink = 0.5 + 0.5 * sin(TAU * (2.0 * t + fh.y));
    col += vec3f(1.0, 0.8, 0.4) * blink * (0.9 * exp(-d * d * 500.0) + 0.18 * exp(-d * d * 40.0));
  }

  col *= 1.0 - 0.3 * dot(p, p);
  return vec4f(col + grain(px, 0.015), 1.0);
}
