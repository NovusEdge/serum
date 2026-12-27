// @shader name("Jellyfish Drift") tags(animated)
// @about("Translucent glowing jellyfish pulsing upward through dark water, trailing tentacles.")
// @serum tier(showpiece) category(showpiece) period(12)
struct Params {
  // @color default(#04101f) label("Deep water")
  water: vec3f,
  // @color default(#5fd8ff) label("Bell")
  bell: vec3f,
  // @color default(#d46bff) label("Core")
  core: vec3f,
  // @range(1, 5) default(5) @int label("Jellyfish")
  count: u32,
  // @range(0.6, 1.4) default(1) label("Size")
  size: f32,
  // @range(0.4, 1.4) default(1) label("Tentacle length")
  reach: f32,
  // @range(0, 1.5) default(1) label("Glow")
  glow: f32,
  // @range(0, 1) default(0.6) label("Particles")
  motes: f32,
}

// x, share of the upward trip done at frame 0 (0.5 is mid-view), and scale. The trips are
// staggered so that with all five, at least two bells are in view at every moment.
fn place(i: u32) -> vec3f {
  if (i == 0u) { return vec3f(-0.2, 0.56, 1.15); }
  if (i == 1u) { return vec3f(0.43, 0.4, 0.82); }
  if (i == 2u) { return vec3f(-0.6, 0.85, 0.7); }
  if (i == 3u) { return vec3f(0.68, 0.62, 0.42); }
  return vec3f(0.1, 0.1, 0.92);
}

// One jellyfish in its own units, bell centred at the origin. Returns added light.
fn jelly(q: vec2f, beat: f32, seed: f32, edge: f32) -> vec3f {
  let squeeze = pow(0.5 + 0.5 * sin(beat), 1.6);
  let w = 0.17 * (1.0 - 0.2 * squeeze);
  let h = 0.13 * (1.0 + 0.22 * squeeze);
  var light = vec3f(0.0);

  let halo = q - vec2f(0.0, 0.03);
  light += params.bell * 0.12 * exp(-dot(halo, halo) / 0.03);

  let u = q.x / w;
  let lip = -0.012 + 0.03 * u * u * squeeze + 0.007 * cos(u * 14.0);
  let shell = (length(q / vec2f(w, h)) - 1.0) * min(w, h);
  let d = max(shell, lip - q.y);
  let inside = 1.0 - smoothstep(-edge, edge, d);
  if (inside > 0.0) {
    let rim = exp(min(shell, 0.0) / 0.018);
    let around = atan2(q.x, q.y + 0.07);
    let canals = pow(0.5 + 0.5 * cos(around * 14.0), 4.0);
    var body = params.bell * (0.16 + 0.6 * rim + 0.14 * canals);
    let organ = (q - vec2f(0.0, h * 0.42)) / vec2f(w * 0.55, h * 0.3);
    let lobes = 0.75 + 0.25 * cos(organ.x * 9.0);
    body += params.core * exp(-dot(organ, organ) * 1.6) * 0.8 * lobes;
    light += body * inside;
  }
  light += params.bell * 0.55 * exp(-abs(q.y - lip) / 0.006) * (1.0 - smoothstep(0.85, 1.02, abs(u)));

  let depth = lip - q.y;
  let long = 0.5 * params.reach;
  if (depth > 0.0 && depth < long && abs(q.x) < 0.3) {
    let tail = depth / long;
    for (var j = 0; j < 7; j++) {
      let fj = f32(j);
      let anchor = (fj / 6.0 - 0.5) * 1.7 * w;
      let wave = sin(depth * 22.0 - beat + fj * 2.4 + seed) * (0.004 + 0.035 * tail);
      let x = anchor * (1.0 + 0.35 * tail - 0.25 * squeeze) + wave;
      let off = (q.x - x) / (0.0016 + 0.8 * edge);
      let own = 1.0 - smoothstep(0.45, 1.0, tail / (0.6 + 0.4 * fract(fj * 0.618 + seed)));
      light += params.bell * exp(-off * off) * own * 0.42;
    }
    let arm_tail = depth / (long * 0.6);
    if (arm_tail < 1.0) {
      for (var j = 0; j < 3; j++) {
        let fj = f32(j) - 1.0;
        let x = fj * 0.03 + sin(depth * 30.0 - beat + fj * 2.0 + seed) * (0.006 + 0.022 * arm_tail);
        let frill = (0.008 + 0.004 * sin(depth * 120.0 + fj)) * (1.0 - arm_tail);
        let ribbon = 1.0 - smoothstep(frill - edge, frill + edge, abs(q.x - x));
        light += params.core * ribbon * (1.0 - arm_tail) * 0.34;
      }
    }
  }
  return light;
}

// Specks on a grid that scrolls a whole number of cells per period, hashed modulo that number.
fn specks(p: vec2f, t: f32, cells: f32, scroll: i32, edge: f32) -> f32 {
  let g = p * cells + vec2f(0.25 * sin(TAU * t + p.y * 7.0), -t * f32(scroll));
  let id = vec2i(floor(g));
  let row = ((id.y % scroll) + scroll) % scroll;
  let h = hash32(vec2f(f32(id.x), f32(row) + cells));
  let at = 0.2 + 0.6 * h.xy;
  let d = length(fract(g) - at) / cells;
  let r = 0.0012 + 0.0025 * h.z * h.z;
  return (1.0 - smoothstep(r - edge, r + edge, d)) * step(0.45, h.z);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let edge = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let t = fract(frame.time / 12.0);

  var c = mix(params.water * 0.45, params.water * 2.1, smoothstep(-0.55, 0.65, p.y));
  let slant = p.x + p.y * 0.28;
  let rays = 0.5 + 0.5 * sin(slant * 17.0 + 1.3 * sin(slant * 7.0 + TAU * t));
  c += params.bell * rays * rays * smoothstep(-0.2, 0.6, p.y) * 0.07;

  c += params.bell * specks(p, t, 13.0, 7, edge) * 0.35 * params.motes;
  c += vec3f(0.75, 0.88, 1.0) * specks(p + vec2f(3.7, 1.9), t, 7.0, 5, edge) * 0.5 * params.motes;

  for (var i = 0u; i < params.count; i++) {
    let at = place(i);
    let scale = at.z * params.size;
    let seed = f32(i) * 1.7;
    // One trip per period, wrapping while fully outside the view.
    let span = 0.5 + scale * (0.25 + 0.5 * params.reach);
    let y = fract(at.y + t) * 2.0 * span - span;
    let beat = TAU * fract(t * f32(6u + i % 3u)) + seed * 2.0 + 0.6;
    let sway = 0.035 * (sin(TAU * t + seed) - sin(seed));
    let centre = vec2f(at.x + sway, y + 0.018 * sin(beat - 1.2));
    let q = rot2(p - centre, 0.12 * cos(TAU * t + seed)) / scale;
    if (abs(q.x) < 0.45 && q.y < 0.4 && q.y > -0.8) {
      let dim = 0.35 + 0.65 * smoothstep(0.35, 1.0, at.z);
      // Fade the halo out before the bounding box so its edge never shows.
      let window = (1.0 - smoothstep(0.3, 0.45, abs(q.x))) * (1.0 - smoothstep(0.25, 0.4, q.y))
        * smoothstep(-0.8, -0.65, q.y);
      c += jelly(q, beat, seed, edge / scale) * window * dim * params.glow;
    }
  }
  // Soft shoulder so overlapping glows stay coloured instead of clipping to white.
  c = c / (1.0 + max(c - 0.6, vec3f(0.0)) * 0.7);
  return vec4f(c + grain(px, 0.01), 1.0);
}
