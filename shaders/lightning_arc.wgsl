// @shader name("Lightning Arc") tags(animated)
// @about("Forked violet lightning striking from a charged orb to the pointer, lighting storm clouds over wet ground.")
// @serum tier(showpiece) category(showpiece) period(4) interactive
struct Params {
  // @color default(#8a5cff) label("Charge")
  charge: vec3f,
  // @color default(#090a16) label("Sky")
  sky: vec3f,
  // @color default(#39405f) label("Cloud")
  cloud: vec3f,
  // @range(1, 3) default(1) @int label("Bolts")
  bolts: f32,
  // @range(2, 12) default(6) @int label("Strikes per loop")
  strikes: f32,
  // @range(0.2, 1.6) default(1) label("Jaggedness")
  jag: f32,
  // @range(0, 1.5) default(1) label("Forks")
  forks: f32,
  // @range(0.3, 2) default(1) label("Glow")
  glow: f32,
}

const HORIZON: f32 = -0.37;
const ORB_Y: f32 = -0.285;
const ORB_RADIUS: f32 = 0.045;

// Sideways offset (x) and slope (y) of a midpoint-displaced path at fraction s, in path lengths.
// Level l moves only the odd knots of a 2^(l+1) grid, so both ends stay pinned, the knots of a
// coarse level keep their place under the finer ones, and each level costs one hash.
fn wander(s: f32, key: vec2f, levels: i32, rough: f32) -> vec2f {
  var grid = 2.0;
  var amp = rough;
  var bend = vec2f(0.0);
  for (var l = 0; l < levels; l++) {
    let x = s * grid;
    let cell = floor(x);
    let f = x - cell;
    let rising = cell % 2.0 == 0.0;
    let knot = select(cell, cell + 1.0, rising);
    let h = (hash12(key + vec2f(knot, 71.0 * f32(l))) - 0.5) * amp;
    bend += h * vec2f(select(1.0 - f, f, rising), select(-grid, grid, rising));
    grid *= 2.0;
    amp *= 0.55;
  }
  return bend;
}

// Distance from p to the jagged path a..b (x) and the fraction along it (y).
fn channel(p: vec2f, a: vec2f, b: vec2f, key: vec2f, levels: i32, rough: f32) -> vec2f {
  let ab = b - a;
  let len = max(length(ab), 0.0001);
  let dir = ab / len;
  let rel = p - a;
  let along = dot(rel, dir) / len;
  let s = clamp(along, 0.0, 1.0);
  let bend = wander(s, key, levels, rough);
  let across = dot(rel, vec2f(-dir.y, dir.x)) - bend.x * len;
  // The slope correction holds only close to the path. Left on everywhere it creases the far
  // glow at every kink.
  let near = 1.0 / (1.0 + across * across * 900.0);
  let d = abs(across) / sqrt(1.0 + bend.y * bend.y * near);
  return vec2f(length(vec2f(d, (along - s) * len)), s);
}

// Brightness y seconds after a return stroke: the stroke itself (x) and its afterglow (y).
// The stroke holds for 20 ms so a 24 fps frame never lands only on its tail.
fn pulse(y: f32) -> vec2f {
  return step(0.0, y) * vec2f(exp(-max(y - 0.02, 0.0) / 0.04), exp(-max(y, 0.0) / 0.2));
}

// One strike x seconds after its first return stroke: all strokes (x), the first stroke alone with
// a short tail (y), afterglow (z), and how far along the path the leader has crawled (w, 2 once the
// path is whole).
fn strike(x: f32, lead: f32, pace: f32, key: vec2f) -> vec4f {
  let first = pulse(x);
  let gaps = (0.07 + 0.09 * hash32(key + vec2f(0.0, 1.0))) * pace;
  let amps = 0.35 + 0.55 * hash32(key + vec2f(0.0, 2.0));
  let extra = hash12(key + vec2f(0.0, 3.0));
  let second = x - gaps.x;
  let third = second - gaps.y;
  let sum = first + amps.x * pulse(second)
    + step(0.25, extra) * amps.y * pulse(third)
    + step(0.6, extra) * amps.z * pulse(third - gaps.z);
  return vec4f(sum.x, first.x + 0.12 * first.y * first.y, min(sum.y, 1.0), select(2.0, 1.0 + x / lead, x < 0.0));
}

// The leader shows the path up to its front, dim with a bright tip, and hands over to the strokes.
fn leader(front: f32, along: f32) -> f32 {
  if front > 1.5 { return 0.0; }
  // A hard cut at the front would slice the halo along a straight line.
  let ahead = 1.0 - smoothstep(0.0, 0.05, along - front);
  return ahead * (0.07 + 0.6 * exp(-22.0 * max(front - along, 0.0)));
}

// Light one strike sheds at p: white-hot core (x), coloured halo (y), broad wash for the clouds (z).
fn bolt(p: vec2f, target_pos: vec2f, key: vec2f, lit: vec4f) -> vec3f {
  let orb = vec2f(0.0, ORB_Y);
  let span = target_pos - orb;
  let reach = max(length(span), 0.001);
  let dir = span / reach;
  let rough = 0.3 * params.jag;
  let width = max(0.0022, 0.7 / min(frame.resolution.x, frame.resolution.y));

  let trunk = channel(p, orb, target_pos, key, 6, rough);
  let d = trunk.x;
  let power = lit.x + leader(lit.w, trunk.y);
  let trunk_width = width * (1.2 - 0.4 * trunk.y);
  var light = vec3f(
    power * exp(-pow(d / trunk_width, 2.0)),
    power * 0.006 / (d + 0.006) * exp(-6.0 * d),
    lit.x * exp(-3.5 * d),
  );
  if lit.z > 0.0 && d < 6.0 * width {
    // The fading channel breaks into beads instead of dimming evenly.
    let bead = smoothstep(0.3, 0.6, vnoise(vec2f(trunk.y * 30.0, key.x + 0.5)));
    light.y += lit.z * 0.45 * mix(bead, 1.0, lit.z) * exp(-pow(d / (2.2 * width), 2.0));
  }

  // Re-strikes follow the trunk only, so forks show for the leader and the first stroke. Every
  // fork roots on the trunk, which bounds how far from it one can reach.
  let fork_span = params.forks * (0.7 * reach + 0.15);
  if fork_span > 0.0 && (lit.y > 0.01 || lit.w < 1.5) && d < fork_span + 0.13 {
    // Forks alternate sides, starting on the outside of the trunk's largest bend.
    var side = select(1.0, -1.0, wander(0.5, key, 1, 1.0).x > 0.0);
    for (var i = 0; i < 3; i++) {
      side = -side;
      let fork_key = key + vec2f(0.0, 1.0 + f32(i));
      let r = hash32(fork_key + vec2f(90.0, 0.0));
      // Forks leave from knots of the trunk's third level, which the finer levels do not move.
      let s0 = (1.0 + 2.0 * f32(i) + floor(r.x * 2.999)) / 8.0;
      let bend = wander(s0, key, 3, rough).x;
      let root = orb + span * s0 + vec2f(-dir.y, dir.x) * bend * reach;
      let turn = side * (0.3 + 0.55 * r.y);
      let len = (0.5 + 0.5 * r.z) * fork_span;
      let tip = root + rot2(dir, turn) * len;
      let fade = 1.0 - smoothstep(0.6, 1.0, length(p - 0.5 * (root + tip)) / (0.5 * len + 0.12));
      if fade > 0.0 {
        let fork = channel(p, root, tip, fork_key, 4, rough * 1.2);
        let taper = 1.0 - fork.y;
        let fork_power = (lit.y + leader(lit.w, s0 + fork.y * len / reach)) * (0.15 + 0.5 * taper) * fade;
        light += fork_power * vec3f(
          exp(-pow(fork.x / (width * (0.45 + 0.4 * taper)), 2.0)),
          0.004 / (fork.x + 0.004) * exp(-9.0 * fork.x),
          0.0,
        );
      }
    }
  }
  return light;
}

// Short slots squeeze the leader and the re-strike gaps so a whole strike still fits in one.
fn pace(slot_len: f32) -> f32 {
  return min(1.0, slot_len / 0.9);
}

// Seconds into its slot at which a strike's first return stroke fires.
fn first_stroke(key: vec2f, slot_len: f32) -> f32 {
  return 0.125 * pace(slot_len) + 0.3 * slot_len * hash12(key + vec2f(100.0, 0.0));
}

// Loop position in strike slots. The shift puts t = 0 just after bolt 0's first stroke of slot 0,
// so the still frame is a strike.
fn beat_at(t: f32) -> f32 {
  let slots = floor(params.strikes);
  return t * slots + (first_stroke(vec2f(0.0), 4.0 / slots) + 0.012) * slots / 4.0;
}

// Light from every bolt at p (xyz as in bolt) and the stroke power of the whole frame (w).
fn storm(p: vec2f, target_pos: vec2f, t: f32) -> vec4f {
  let slots = floor(params.strikes);
  let slot_len = 4.0 / slots;
  let lead = 0.125 * pace(slot_len);
  var light = vec4f(0.0);
  let count = i32(params.bolts);
  for (var i = 0; i < count; i++) {
    let k = f32(i);
    let beat = beat_at(t) + 0.41 * k;
    // The modulo makes the last slot of the loop wrap onto the first.
    let slot = floor(beat) % slots;
    let into = fract(beat) * slot_len;
    let key = vec2f(slot * 128.0, k * 8.0);
    let x = into - first_stroke(key, slot_len);
    if x > -lead {
      // Each strike ends inside its slot, so one slot per bolt is all a pixel evaluates.
      let window = 1.0 - smoothstep(0.82 * slot_len, slot_len, into);
      let dim = select(1.0, 0.75, i > 0);
      let lit = strike(x, lead, pace(slot_len), key + vec2f(100.0, 0.0)) * vec4f(vec3f(window * dim), 1.0);
      // Once the strokes have died only the beaded afterglow is left, and it hugs the trunk.
      // The trunk strays at most 0.34 * jag path lengths from the straight line, so pixels
      // beyond that skip the path entirely.
      let orb = vec2f(0.0, ORB_Y);
      let span = target_pos - orb;
      let h = clamp(dot(p - orb, span) / max(dot(span, span), 0.000001), 0.0, 1.0);
      let spent = lit.x < 0.004 && lit.y < 0.01 && lit.w > 1.5;
      if spent && length(p - orb - span * h) > 0.34 * params.jag * length(span) + 0.03 {
        continue;
      }
      light += vec4f(bolt(p, target_pos, key, lit), lit.x);
    }
  }
  return light;
}

// Cloud deck coordinates: a plane overhead that recedes to the horizon.
fn deck(q: vec2f) -> vec2f {
  let depth = 1.0 / (max(q.y - HORIZON, 0.0) + 0.3);
  return vec2f(q.x * depth, depth) * 2.2;
}

// The storm above the horizon, before tone mapping.
fn scene(q: vec2f, target_pos: vec2f, t: f32) -> vec3f {
  let orb = vec2f(0.0, ORB_Y);
  let light = storm(q, target_pos, t);
  let haze = exp(-6.0 * max(q.y - HORIZON, 0.0));
  var c = params.sky * (0.6 + 1.5 * haze);

  var ridge = HORIZON;
  if q.y < HORIZON + 0.035 {
    ridge += 0.004 + 0.022 * vnoise(vec2f(q.x * 4.0 + 20.0, 0.5)) + 0.008 * vnoise(vec2f(q.x * 19.0, 7.5));
  }
  if q.y < ridge {
    c = params.sky * 0.3;
  } else {
    let churn = 0.35 * vec2f(cos(TAU * t), sin(TAU * t));
    let at = deck(q);
    let warp = 0.8 * fbm(at * 0.9 + churn, 1);
    let dens = fbm(at + warp, 4);
    // A second, coarser sample a step toward the bolt: where the cloud thins that way, it faces the light.
    let lamp = orb + 0.7 * (target_pos - orb);
    let toward = normalize(lamp - q + vec2f(0.0001, 0.0)) * 0.035;
    let thin = fbm(deck(q + toward) + warp, 2);
    let puff = smoothstep(-0.25, 0.45, dens);
    let relief = clamp(0.5 + 1.5 * (dens - thin), 0.0, 1.0);
    c = mix(c, mix(params.cloud * 0.5, c, 0.6 * haze) * (0.6 + 0.4 * relief), puff * 0.8);
    // Sheet lightning inside the deck, late in each slot when bolt 0 is spent, fills the quiet.
    let slots = floor(params.strikes);
    let beat = beat_at(t);
    let r = hash32(vec2f(floor(beat) % slots, 40.0));
    let since = (fract(beat) - 0.55 - 0.25 * r.z) * 4.0 / slots;
    let off = q - vec2f(1.5 * r.x - 0.75, 0.05 + 0.3 * r.y);
    let sheet = (pulse(since).x + 0.6 * pulse(since - 0.1).x) * exp(-5.0 * dot(off, off));
    let flash = light.w * 0.1 + light.z * 0.8 + sheet * 0.5;
    c += (params.cloud + params.charge * 0.6) * puff * flash * (0.2 + 1.3 * relief) * params.glow;
    c += params.charge * light.z * 0.05;
  }

  c += params.charge * light.y * 1.5 * params.glow + mix(vec3f(1.0), params.charge, 0.15) * light.x * 3.5;

  let from_orb = length(q - orb);
  let to_target = length(q - target_pos);
  let energy = 0.45 + 0.55 * min(light.w, 1.0);
  c += params.charge * params.glow * energy * 0.02 / (from_orb + 0.03) * exp(-5.0 * from_orb);
  c += mix(vec3f(1.0), params.charge, 0.3) * params.glow * light.w * 0.012 / (to_target + 0.012) * exp(-12.0 * to_target);

  let pixel = 1.0 / min(frame.resolution.x, frame.resolution.y);
  if from_orb < ORB_RADIUS + pixel {
    // Orb: dark glassy centre, hot rim, churning filaments.
    let inside = 1.0 - smoothstep(ORB_RADIUS - pixel, ORB_RADIUS + pixel, from_orb);
    let rim = pow(clamp(from_orb / ORB_RADIUS, 0.0, 1.0), 3.0);
    let swirl = 0.12 * vec2f(cos(TAU * t), sin(TAU * t));
    let vein = pow(max(1.0 - abs(2.0 * fbm((q - orb) * 55.0 + swirl * 25.0, 3)), 0.0), 5.0);
    let body = params.charge * (0.35 + 0.9 * rim) + vec3f(0.85, 0.8, 1.0) * (vein * 0.8 + pow(rim, 3.0) * 0.5);
    c = mix(c, body * (0.6 + 0.8 * energy), inside);
  }
  return c;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 4.0);
  let p = aspect_uv(px);
  let target_pos = aspect_uv(frame.pointer * frame.resolution);

  var c = vec3f(0.0);
  if p.y >= HORIZON {
    c = scene(p, target_pos, t);
  } else {
    // Wet ground: the storm mirrored in the horizon, with ripples that grow toward the viewer.
    let drop = HORIZON - p.y;
    let ripple = vnoise(vec2f(p.x * 3.0 / (drop + 0.04), 1.2 / (drop + 0.02))) - 0.5;
    let q = vec2f(p.x + ripple * (0.004 + 0.2 * drop), HORIZON + drop * (1.7 + ripple));
    c = scene(q, target_pos, t) * (0.25 + 0.5 * exp(-9.0 * drop));
    if target_pos.y < HORIZON + 0.02 {
      // The mirror holds only what is above the horizon. A bolt aimed at the ground is drawn on it.
      let light = storm(p, target_pos, t);
      c += params.charge * light.y * 1.5 * params.glow + mix(vec3f(1.0), params.charge, 0.15) * light.x * 3.5;
    }
  }

  // Roll off instead of clipping so the halo keeps its hue around the white core.
  c = vec3f(1.0) - exp(-c * 1.35);
  return vec4f(c + grain(px, 0.012), 1.0);
}
