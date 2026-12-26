// @shader name("Rain Glass") tags(animated)
// @about("Rain beading and running down a night window, with blurred city lights behind.")
// @serum tier(useful) category(background) period(8)
struct Params {
  // @color default(#0d1524) label("Night")
  night: vec3f,
  // @color default(#e8a35c) label("Warm lights")
  warm: vec3f,
  // @color default(#4f9bb8) label("Cool lights")
  cool: vec3f,
  // @range(0, 1.5) default(0.8) label("Glow")
  glow: f32,
  // @range(0.3, 1) default(0.7) label("Bokeh blur")
  blur: f32,
  // @range(0, 1) default(0.55) label("Droplets")
  drops: f32,
  // @range(0, 1) default(0.55) label("Streaks")
  streaks: f32,
  // Whole falls per 8 s period, so every value loops without a seam.
  // @range(1, 3) default(1) label("Speed")
  speed: u32,
}

fn city(p: vec2f, blur: f32) -> vec3f {
  var c = params.night * (1.15 - 0.7 * p.y);
  let base = floor(p / 0.17);
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      let cell = base + vec2f(f32(i), f32(j));
      let h = hash32(cell);
      let at = (cell + hash22(cell + 31.0)) * 0.17;
      let r = 0.022 + 0.05 * h.x;
      let disc = 1.0 - smoothstep(r * (1.0 - blur), r * (1.0 + blur), length(p - at));
      // Lights cluster in a street band below the middle.
      let band = exp(-9.0 * (at.y + 0.14) * (at.y + 0.14));
      let tint = select(params.cool, params.warm, h.y > 0.42);
      c += tint * disc * (0.15 + 0.85 * h.z * h.z) * (0.12 + band) * params.glow;
    }
  }
  return c;
}

// Light seen through one bead: a flipped, sharper piece of the city with a dark upper rim.
fn bead(p: vec2f, q: vec2f, r: f32) -> vec3f {
  let seen = city(p - q * r * 5.0, 0.3);
  let rim = smoothstep(0.35, 1.0, length(q)) * smoothstep(-0.5, 0.8, q.y);
  let low = smoothstep(0.2, 0.8, -q.y) * (1.0 - smoothstep(0.7, 1.0, length(q)));
  return seen * (1.25 - 0.8 * rim) + (seen + 0.12) * low * 0.7;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let aa = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let t = fract(frame.time / 8.0);

  // One runner per column.
  let col = floor(p.x / 0.13);
  let h = hash32(vec2f(col, 3.0));
  let runs = h.x < params.streaks;
  let ph = fract(h.y + t * f32(params.speed));
  // Stick-and-slip fall; the sine stays small enough that a drop never climbs.
  let head = 0.65 - 1.9 * (ph + 0.022 * sin(TAU * ph * 6.0));
  let lane = (col + 0.3 + 0.4 * h.z) * 0.13;
  let off = p.x - lane - 0.009 * sin(p.y * 21.0 + h.z * TAU) - 0.004 * sin(p.y * 57.0 + h.y * TAU);
  var wiped = 0.0;
  if (runs && p.y > head) {
    wiped = (1.0 - smoothstep(0.1, 0.55, p.y - head)) * (1.0 - smoothstep(0.009, 0.017, abs(off)));
  }

  // The wiped trail is clearer glass than its fogged surroundings.
  var c = city(p, params.blur * (1.0 - 0.6 * wiped)) * (1.0 + 0.3 * wiped) + 0.018 * wiped;

  for (var k = 0; k < 2; k++) {
    let size = select(0.034, 0.078, k == 1);
    let cell = floor(p / size);
    let n = hash32(cell + f32(k) * 57.0);
    if (n.x < params.drops * select(0.5, 0.45, k == 1)) {
      let at = (cell + 0.3 + 0.4 * hash22(cell + 11.0 + f32(k))) * size;
      let r = size * (0.16 + 0.14 * n.y);
      let q = (p - at) / r;
      let m = 1.0 - smoothstep(1.0 - aa / r, 1.0 + aa / r, length(q));
      if (m > 0.0) {
        c = mix(c, bead(p, q, r), m * (1.0 - wiped));
      }
    }
  }

  if (runs) {
    // Beads left behind in the trail.
    let step_y = 0.047;
    let idx = floor(p.y / step_y);
    let mid = (idx + 0.5) * step_y;
    if (mid > head + 0.035) {
      let r = 0.0095 * (1.0 - smoothstep(0.1, 0.5, mid - head)) * (0.5 + hash12(vec2f(col, idx)));
      if (r > 0.003) {
        let q = vec2f(off, p.y - mid) / r;
        let m = 1.0 - smoothstep(1.0 - aa / r, 1.0 + aa / r, length(q));
        if (m > 0.0) {
          c = mix(c, bead(p, q, r), m);
        }
      }
    }
    // Teardrop head: narrower above than below.
    var d = vec2f(p.x - lane - 0.009 * sin(head * 21.0 + h.z * TAU) - 0.004 * sin(head * 57.0 + h.y * TAU), p.y - head);
    d.y /= select(1.25, 2.1, d.y > 0.0);
    let r = 0.021;
    let q = d / r;
    let taper = vec2f(q.x * (1.0 + 0.5 * max(q.y, 0.0)), q.y);
    let m = 1.0 - smoothstep(1.0 - aa / r, 1.0 + aa / r, length(taper));
    if (m > 0.0) {
      c = mix(c, bead(p, taper, r * 1.3), m);
    }
  }
  c += grain(px, 0.015);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
