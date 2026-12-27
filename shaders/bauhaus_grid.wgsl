// @shader name("Bauhaus Grid") tags(animated)
// @about("Circles, quarter circles and bars in primary colours on cream, rearranging tile by tile on each beat.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#efe6d2) label("Paper")
  paper: vec3f,
  // @color default(#d1362f) label("Red")
  red: vec3f,
  // @color default(#1f4e9c) label("Blue")
  blue: vec3f,
  // @color default(#f2b90f) label("Yellow")
  yellow: vec3f,
  // @color default(#1c1b1a) label("Black")
  black: vec3f,
  // @range(2, 12) default(5) @int label("Tiles")
  tiles: f32,
  // @range(1, 8) default(4) @int label("Beats per loop")
  beats: u32,
  // @range(0, 1) default(0.45) label("Tiles changed per beat")
  change: f32,
}

fn flips(cell: vec2f, beat: u32) -> bool {
  return hash13(vec3f(cell, f32(beat) + 64.0)) < params.change;
}

// The beat whose arrangement this tile holds at `beat`: its last flip, wrapping round the loop.
fn held(cell: vec2f, beat: u32) -> u32 {
  for (var i = 0u; i < params.beats; i++) {
    let b = (beat + params.beats - i) % params.beats;
    if (flips(cell, b)) { return b; }
  }
  return params.beats;
}

fn ink(i: f32) -> vec3f {
  if (i < 0.3) { return params.red; }
  if (i < 0.55) { return params.blue; }
  if (i < 0.8) { return params.yellow; }
  return params.black;
}

// Signed distance in tile units; q is centred on the tile, which spans -0.5..0.5.
fn shape(q: vec2f, kind: f32) -> f32 {
  let box = max(abs(q.x), abs(q.y)) - 0.5;
  if (kind < 0.28) { return length(q) - 0.4; }
  if (kind < 0.58) { return max(length(q + 0.5) - 1.0, box); }
  if (kind < 0.74) { return max(length(q - vec2f(0.0, -0.5)) - 0.5, box); }
  let bar = abs(abs(q.y) - 0.22) - 0.11;
  return max(bar, box);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let side = min(frame.resolution.x, frame.resolution.y) / params.tiles;
  let g = (px - 0.5 * frame.resolution) / side + 0.5 * params.tiles;
  let cell = floor(g);

  let clock = fract(frame.time / 8.0) * f32(params.beats);
  let beat = u32(clock) % params.beats;
  let delay = 0.55 * hash13(vec3f(cell, 200.0));
  var u = smoothstep(delay, delay + 0.4, fract(clock));

  var state_beat = beat;
  var scale = 1.0;
  if (flips(cell, beat)) {
    // The old tile shrinks away, then the new one grows in.
    if (u < 0.5) { state_beat = (beat + params.beats - 1u) % params.beats; }
    scale = abs(1.0 - 2.0 * u);
  }
  let arrangement = f32(held(cell, state_beat));
  let r = hash33(vec3f(cell, arrangement));

  // A quarter turn lands with the new tile, on top of its own orientation.
  let spin = 0.5 * PI * (floor(hash13(vec3f(cell, arrangement + 128.0)) * 4.0) + 1.0 - scale);
  let q = rot2(fract(g) - 0.5, spin) / max(scale, 0.001);

  // Colour and kind are independent draws.
  let kind = r.x;
  let d = shape(q, kind) * scale * side;
  let cover = (1.0 - smoothstep(-0.6, 0.6, d)) * step(0.001, scale);
  var c = mix(params.paper, ink(r.y), cover);

  // Some circles carry a second, smaller disc.
  if (kind < 0.28 && r.z < 0.5) {
    let inner = (length(q) - 0.17) * scale * side;
    let other = ink(fract(r.y + 0.45));
    c = mix(c, other, (1.0 - smoothstep(-0.6, 0.6, inner)) * step(0.001, scale));
  }
  c += grain(px, 0.018);
  return vec4f(c, 1.0);
}
