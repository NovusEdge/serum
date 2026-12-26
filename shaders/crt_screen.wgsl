// @shader name("CRT Screen") tags(animated)
// @about("A curved phosphor monitor running a terminal test pattern, with glare that follows the pointer.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#d4ffe2) label("Tint")
  tint: vec3f,
  // @range(0, 0.3) default(0.11) label("Curvature")
  curvature: f32,
  // @range(0, 1) default(0.55) label("Scanlines")
  scanlines: f32,
  // @enum(aperture, shadow, slot) default(aperture) label("Mask")
  mask: u32,
  // @range(0, 1) default(0.5) label("Mask depth")
  depth: f32,
  // @range(0, 2) default(1) label("Glow")
  glow: f32,
  // @range(0, 1) default(0.5) label("Glare")
  glare: f32,
}

fn tri(x: f32) -> f32 {
  return abs(fract(x) * 2.0 - 1.0);
}

fn inside(s: vec2f, lo: vec2f, hi: vec2f) -> bool {
  return s.x >= lo.x && s.x < hi.x && s.y >= lo.y && s.y < hi.y;
}

// The picture on the tube: s is 0..1 with y down, t is the loop phase.
fn picture(s: vec2f, t: f32) -> vec3f {
  var c = vec3f(0.015, 0.035, 0.05);
  let grid = abs(fract(s * vec2f(16.0, 9.0)) - 0.5);
  c += vec3f(0.05, 0.11, 0.12) * step(0.47, max(grid.x, grid.y));

  if inside(s, vec2f(0.08, 0.08), vec2f(0.92, 0.25)) {
    // Seven bars, stepping through the on/off combinations of R, G and B.
    let n = 7u - u32(floor((s.x - 0.08) / 0.12));
    let bar = vec3f(f32((n >> 1u) & 1u), f32((n >> 2u) & 1u), f32(n & 1u));
    return bar * select(0.78, 0.3, s.y > 0.21);
  }

  if inside(s, vec2f(0.08, 0.33), vec2f(0.6, 0.91)) {
    // 16 rows scroll per loop and the text repeats every 16 rows, so the loop closes.
    let at = vec2f((s.x - 0.08) / 0.02, (s.y - 0.33) / 0.058 + t * 16.0);
    let cell = floor(at);
    let text_row = cell.y % 16.0;
    let f = fract(at);
    let length_in_cells = floor(6.0 + 20.0 * hash12(vec2f(text_row, 3.0)));
    let dot_at = floor(f * vec2f(4.0, 6.0));
    let lit = hash12(vec2f(cell.x * 4.0 + dot_at.x, text_row * 6.0 + dot_at.y)) > 0.42;
    let space = hash12(vec2f(cell.x, text_row + 40.0)) < 0.18;
    if cell.x < length_in_cells && !space && lit && dot_at.x < 3.0 && dot_at.y > 0.0 && dot_at.y < 5.0 {
      c = vec3f(0.35, 1.0, 0.55);
    }
    // Block cursor after the last row, blinking twice a second.
    if text_row == 15.0 && cell.x == length_in_cells && fract(t * 16.0) < 0.5 {
      c = vec3f(0.6, 1.0, 0.7);
    }
    return c;
  }

  let dial = (s - vec2f(0.77, 0.62)) * vec2f(1.7778, 1.0);
  let r = length(dial);
  if abs(r - 0.25) < 0.008 || abs(r - 0.16) < 0.004 {
    c = vec3f(0.85);
  }
  if r < 0.25 && min(abs(dial.x), abs(dial.y)) < 0.003 {
    c = vec3f(0.6);
  }
  let sweep = fract(atan2(dial.y, dial.x) / TAU - t * 4.0);
  if r < 0.25 {
    c += vec3f(0.05, 0.45, 0.25) * pow(sweep, 4.0);
  }

  let ball = vec2f(mix(0.1, 0.9, tri(t + 0.3)), mix(0.3, 0.88, tri(t * 3.0 + 0.2)));
  let off = abs(s - ball) * vec2f(1.7778, 1.0);
  if off.x + off.y < 0.07 {
    c = vec3f(1.0, 0.45, 0.2);
  }
  return c;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  var d = uv * 2.0 - 1.0;
  d *= 1.0 + params.curvature * vec2f(d.y * d.y, d.x * d.x);
  var s = d * 0.5 + 0.5;

  // Degauss ripple and glare both sit under the pointer.
  let aspect = vec2f(frame.resolution.x / frame.resolution.y, 1.0);
  let from_pointer = (uv - frame.pointer) * aspect;
  let near = exp(-18.0 * dot(from_pointer, from_pointer));
  let wave = sin(length(from_pointer) * 60.0 - TAU * t * 16.0);
  s += vec2f(wave, 0.4 * wave) * near * 0.004;

  let edge = max(abs(s.x - 0.5), abs(s.y - 0.5));
  let soft = 2.0 / frame.resolution.y;
  let on_glass = 1.0 - smoothstep(0.5 - soft, 0.5 + soft, edge);

  var light = vec3f(0.0);
  if on_glass > 0.0 {
    let sharp = picture(s, t);
    var bloom = vec3f(0.0);
    // Four diagonal taps at two radii; picture() dominates the frame cost, so taps are kept few.
    for (var i = 0; i < 4; i++) {
      let angle = TAU * (f32(i) + 0.5) / 4.0;
      let reach = select(0.009, 0.018, i % 2 == 1);
      bloom += picture(s + vec2f(cos(angle) * 0.5625, sin(angle)) * reach, t);
    }
    bloom /= 4.0;
    light = sharp + bloom * params.glow * 0.8;

    // Fewer lines on small outputs keeps at least three pixels per line, which avoids moire.
    let lines = floor(min(220.0, frame.resolution.y / 3.0));
    let scan = 0.5 + 0.5 * cos(TAU * s.y * lines);
    light *= 1.0 - params.scanlines * 0.65 * (1.0 - scan) * (1.0 - 0.4 * luma(sharp));

    let pitch = max(1.0, floor(frame.resolution.y / 540.0));
    var cell = floor(px / pitch);
    if params.mask == 1u {
      cell.x += 1.5 * (floor(cell.y / 2.0) % 2.0);
    }
    let stripe = floor(cell.x) % 3.0;
    var phosphor = vec3f(
      select(0.0, 1.0, stripe == 0.0),
      select(0.0, 1.0, stripe == 1.0),
      select(0.0, 1.0, stripe == 2.0),
    );
    if params.mask == 2u && (cell.y + 2.0 * (floor(cell.x / 3.0) % 2.0)) % 4.0 == 0.0 {
      phosphor *= 0.3;
    }
    // The 1.8 gain restores the brightness the dark stripes take away.
    // One-pixel stripes on a small output read as colour noise, so the mask eases off there.
    let mask_depth = params.depth * mix(0.55, 1.0, smoothstep(240.0, 720.0, frame.resolution.y));
    light *= mix(vec3f(1.0), phosphor * 1.8 + 0.25, mask_depth);

    let roll = fract(s.y - t * 3.0);
    light *= 1.0 + 0.22 * smoothstep(0.75, 0.98, roll) * (1.0 - smoothstep(0.98, 1.0, roll));
    light *= params.tint;

    let v = max(s * (1.0 - s), vec2f(0.0));
    light *= pow(clamp(v.x * v.y * 18.0, 0.0, 1.0), 0.3);
  }

  let bezel = vec3f(0.035, 0.033, 0.038) * (1.2 - 0.5 * uv.y) + params.tint * 0.03 * exp(-40.0 * max(edge - 0.5, 0.0));
  var c = mix(bezel, light, on_glass);

  let streak = (uv - vec2f(0.24, 0.17)) * aspect;
  let room = exp(-14.0 * dot(streak, streak * vec2f(0.5, 3.0)));
  c += params.glare * on_glass * (0.11 * room + 0.2 * near);
  return vec4f(c + grain(px, 0.025), 1.0);
}
