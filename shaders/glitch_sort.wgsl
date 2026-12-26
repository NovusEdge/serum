// @shader name("Glitch Sort") tags(animated)
// @about("A sunset torn into vertical runs of sorted colour that slide and snap like a pixel-sort glitch.")
// @serum tier(showpiece) category(showpiece) period(6)
struct Params {
  // @color default(#191341) label("Zenith")
  zenith: vec3f,
  // @color default(#d8356b) label("Dusk")
  dusk: vec3f,
  // @color default(#ffb347) label("Horizon")
  horizon: vec3f,
  // @range(1, 12) default(3) unit("px") label("Column width")
  column: f32,
  // @range(0, 1) default(0.7) label("Tear amount")
  tear: f32,
  // @range(0.1, 0.8) default(0.36) label("Run length")
  run: f32,
  // @int @range(0, 8) default(4) label("Snaps per loop")
  snaps: u32,
  // @seed default(9) label("Glitch")
  glitch_seed: f32,
}

// The undamaged picture: gradient sky, slotted sun, dark water with its reflection.
fn sunset(x: f32, y: f32) -> vec3f {
  let sea = 0.68;
  let aspect = frame.resolution.x / frame.resolution.y;
  if (y < sea) {
    let h = clamp(y / sea, 0.0, 1.0);
    var c = mix_oklab(params.zenith, params.dusk, smoothstep(0.1, 0.75, h));
    c = mix_oklab(c, params.horizon, smoothstep(0.62, 1.0, h));
    let d = length(vec2f((x - 0.5) * aspect, y - 0.49));
    let slot = select(1.0, smoothstep(0.25, 0.4, fract(y * 26.0)), y > 0.52);
    let sun = smoothstep(0.235, 0.228, d) * slot;
    let disc = mix(vec3f(1.0, 0.94, 0.66), params.horizon, smoothstep(0.3, 0.68, y));
    c += params.horizon * 0.25 * exp(-max(d - 0.23, 0.0) * 9.0);
    return mix(c, disc, sun);
  }
  let depth = (y - sea) / (1.0 - sea);
  var water = mix_oklab(params.dusk * 0.55, params.zenith * 0.45, smoothstep(0.0, 0.8, depth));
  let ripple = step(0.55, fract(depth * depth * 9.0 + depth * 4.0));
  let spread = 0.2 * (1.0 - 0.5 * depth);
  let glint = ripple * smoothstep(spread, spread * 0.6, abs(x - 0.5) * aspect);
  water = mix(water, params.horizon, glint * (1.0 - 0.7 * depth));
  return water;
}

// Vertical slide of a column in run lengths: holds, then snaps to the next offset.
fn slide(column: f32) -> f32 {
  let n = f32(params.snaps);
  if (n < 0.5) { return hash12(vec2f(column, params.glitch_seed)); }
  let phase = fract(frame.time / 6.0) * n + 0.3 * hash12(vec2f(column, 3.0));
  let k = floor(phase);
  let from_key = k - n * floor(k / n);
  let to_key = (k + 1.0) - n * floor((k + 1.0) / n);
  let ease = smoothstep(0.72, 0.9, fract(phase));
  let a = hash12(vec2f(column + 613.0 * params.glitch_seed, from_key));
  let b = hash12(vec2f(column + 613.0 * params.glitch_seed, to_key));
  return mix(a, b, ease) * 0.9;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let cw = max(floor(params.column * frame.dpr + 0.5), 1.0);
  let col = floor(px.x / cw);
  // Neighbouring columns tear together in clumps, with single strays between them.
  var group = floor((col + floor(3.0 * vnoise(vec2f(col * 0.21, params.glitch_seed)))) / 4.0);
  if (hash12(vec2f(col, params.glitch_seed + 29.0)) < 0.25) { group = col + 4096.0; }
  let x = (col + 0.5) * cw / frame.resolution.x;

  let len = params.run * (0.45 + 1.1 * hash12(vec2f(group, params.glitch_seed + 7.0)));
  let seg = uv.y / len + slide(group);
  let id = floor(seg);
  let f = seg - id;

  // Tearing is densest around the sun and horizon and leaves the zenith mostly intact.
  let band = exp(-pow((uv.y - 0.6) / 0.33, 2.0));
  let chance = params.tear * (0.3 + 0.95 * band);
  let pick = hash12(vec2f(group * 3.0 + params.glitch_seed, id + 101.0));
  if (pick >= chance) { return vec4f(sunset(uv.x, uv.y), 1.0); }

  // A sorted run restretches the slice of picture it covers into a monotonic smear.
  let start = (id - slide(group)) * len;
  let h = hash12(vec2f(group, id + 7.0 * params.glitch_seed));
  let sorted = f * f;
  let source = start + len * mix(0.15 + 0.7 * h, sorted, 0.45);
  var c = sunset(x, clamp(source, 0.0, 1.0));
  c *= mix(0.6, 1.3, sorted);
  let head = smoothstep(1.0 - 2.5 / (len * frame.resolution.y), 1.0, f);
  c = mix(c, vec3f(1.0, 0.92, 0.85), head * step(0.6, fract(h * 7.0)) * 0.75);
  return vec4f(c, 1.0);
}
