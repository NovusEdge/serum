// @shader name("Prism Beam") tags(animated)
// @about("A white beam splitting into a spectrum through a glass prism; the beam passes through the pointer.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#12141c) label("Wall")
  wall: vec3f,
  // @color default(#f4f6ff) label("Light")
  light: vec3f,
  // @range(0.04, 0.2) default(0.14) label("Dispersion")
  dispersion: f32,
  // @range(0.003, 0.02) default(0.007) label("Beam width")
  width: f32,
  // @range(0.18, 0.34) default(0.27) label("Prism size")
  size: f32,
  // @range(0, 2) default(1) label("Glow")
  glow: f32,
  // @range(0, 1) default(0.6) label("Dust")
  dust: f32,
}

// Index of the glass for red light; violet adds the dispersion.
const RED_INDEX: f32 = 1.4;

fn segment_distance(p: vec2f, a: vec2f, b: vec2f) -> f32 {
  let ab = b - a;
  let h = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
  return length(p - a - ab * h);
}

fn cross2(a: vec2f, b: vec2f) -> f32 {
  return a.x * b.y - a.y * b.x;
}

fn beam(dist: f32, width: f32) -> f32 {
  let core = exp(-dist * dist / (width * width));
  return core + params.glow * 0.22 * exp(-dist / (width * 5.0));
}

// Snell's law; the CPU interpreter has no `refract`. `n` faces against `d`.
fn bend(d: vec2f, n: vec2f, eta: f32) -> vec2f {
  let c = dot(n, d);
  let k = max(1.0 - eta * eta * (1.0 - c * c), 0.0);
  return eta * d - (eta * c + sqrt(k)) * n;
}

// Outward normals of the prism's left, right and bottom faces.
fn face_normal(k: i32) -> vec2f {
  if (k == 0) {
    return vec2f(-0.866, 0.5);
  }
  if (k == 1) {
    return vec2f(0.866, 0.5);
  }
  return vec2f(0.0, -1.0);
}

// Where the ray o + d t meets the triangle, `o` relative to its centre and `h` its inradius.
// Returns (distance in, distance out, face entered); it misses when in >= out.
fn clip_ray(o: vec2f, d: vec2f, h: f32) -> vec3f {
  var near = 0.0;
  var far = 100.0;
  var entered = 0.0;
  for (var k = 0; k < 3; k++) {
    let n = face_normal(k);
    let toward = dot(d, n);
    let gap = h - dot(o, n);
    if (abs(toward) < 0.00001) {
      if (gap < 0.0) {
        far = -1.0;
      }
    } else if (toward < 0.0) {
      if (gap / toward > near) {
        near = gap / toward;
        entered = f32(k);
      }
    } else {
      far = min(far, gap / toward);
    }
  }
  return vec3f(near, far, entered);
}

// Follows light that entered at `q` to where it leaves the glass, reflecting inside when it must.
// Returns (exit point, exit direction); the direction's length is the brightness that gets out.
fn leave(q: vec2f, incoming: vec2f, n_in: vec2f, index: f32, h: f32) -> vec4f {
  var at = q;
  var d = bend(incoming, n_in, 1.0 / index);
  for (var bounce = 0; bounce < 3; bounce++) {
    var far = 100.0;
    var n = vec2f(0.0, 1.0);
    for (var k = 0; k < 3; k++) {
      let face = face_normal(k);
      let toward = dot(d, face);
      if (toward > 0.00001 && (h - dot(at, face)) / toward < far) {
        far = (h - dot(at, face)) / toward;
        n = face;
      }
    }
    at += d * far;
    let c = dot(d, n);
    if (index * index * (1.0 - c * c) < 1.0) {
      let out = bend(d, -n, index);
      // Transmission falls to nothing as the exit ray grazes the face.
      return vec4f(at, out * smoothstep(0.0, 0.35, dot(out, n)));
    }
    d = reflect(d, n);
  }
  return vec4f(at, vec2f(0.0));
}

// Distance from `p` (relative to the centre) to the light's path inside the glass.
fn inner_distance(p: vec2f, q: vec2f, incoming: vec2f, n_in: vec2f, index: f32, h: f32) -> f32 {
  var at = q;
  var d = bend(incoming, n_in, 1.0 / index);
  var nearest = 100.0;
  for (var bounce = 0; bounce < 3; bounce++) {
    let hit = clip_ray(at + d * 0.0001, d, h);
    let next = at + d * (hit.y + 0.0001);
    nearest = min(nearest, segment_distance(p, at, next));
    var n = face_normal(0);
    for (var k = 1; k < 3; k++) {
      if (dot(next, face_normal(k)) > dot(next, n)) {
        n = face_normal(k);
      }
    }
    let c = dot(d, n);
    if (index * index * (1.0 - c * c) < 1.0) {
      break;
    }
    at = next;
    d = reflect(d, n);
  }
  return nearest;
}

// Red at 0 through to violet at 1.
fn spectrum(u: f32) -> vec3f {
  let h = 0.77 * clamp(u, 0.0, 1.0);
  let c = abs(fract(vec3f(h) + vec3f(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0;
  return clamp(c, vec3f(0.0), vec3f(1.0));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  let shorter = min(frame.resolution.x, frame.resolution.y);
  let pixel = 1.0 / shorter;

  let radius = params.size;
  let inradius = 0.5 * radius;
  let centre = vec2f(-0.08, -0.03);
  let apex = centre + vec2f(0.0, radius);
  let left = centre + vec2f(-0.866 * radius, -0.5 * radius);
  let right = centre + vec2f(0.866 * radius, -0.5 * radius);
  let rel = p - centre;

  // The lamp sits just past the left edge and aims straight through the pointer.
  let lamp = vec2f(-0.5 * frame.resolution.x * pixel - 0.02, -0.34);
  var cursor = aspect_uv(frame.pointer * frame.resolution);
  cursor.x = max(cursor.x, lamp.x + 0.05);
  let inbound = normalize(cursor - lamp);
  let clip = clip_ray(lamp - centre, inbound, inradius);
  let struck = clip.x < clip.y;
  let entry = lamp + inbound * clip.x;
  let n_in = face_normal(i32(clip.z));

  // Signed distance to the triangle's three face lines, negative in the glass.
  let inside = max(max(dot(rel, face_normal(0)), dot(rel, face_normal(1))), dot(rel, face_normal(2))) - inradius;
  let outside = smoothstep(-pixel, pixel, inside);

  // Plaster: a soft pool of spill light over a mottled wall.
  let mottle = fbm(p * 7.0, 3) - 0.5;
  var col = params.wall * (1.0 + 0.45 * mottle) * (1.25 - 0.9 * dot(p, p));
  col += (hash12(floor(px)) - 0.5) * 0.012;

  var lit = vec3f(0.0);
  let shimmer = 0.93 + 0.07 * sin(dot(p - lamp, inbound) * 38.0 - TAU * 3.0 * t);
  var far_end = lamp + inbound * 4.0;
  if (struck) {
    far_end = entry;
  }
  lit += params.light * beam(segment_distance(p, lamp, far_end), params.width) * shimmer * outside;
  lit += params.light * exp(-length(p - lamp) / 0.04) * 0.8;

  let glass = 1.0 - outside;
  var glint = 0.0;
  if (struck) {
    // A weak reflection off the face the beam meets.
    let bounce = entry + reflect(inbound, n_in) * 1.4;
    lit += params.light * beam(segment_distance(p, entry, bounce), params.width * 0.8) * 0.16 * exp(-2.5 * length(p - entry)) * outside;

    // The fan is two wedges between three traced wavelengths; more cost too much on the CPU renderer.
    var prev = leave(entry - centre, inbound, n_in, RED_INDEX, inradius);
    glint = exp(-length(rel - prev.xy) * 9.0);
    for (var i = 1; i < 3 && outside > 0.0; i++) {
      let next = leave(entry - centre, inbound, n_in, RED_INDEX + params.dispersion * f32(i) * 0.5, inradius);
      let power_a = length(prev.zw);
      let power_b = length(next.zw);
      let a = prev;
      prev = next;
      if (power_a < 0.001 || power_b < 0.001) {
        continue;
      }
      let dir_a = a.zw / power_a;
      let dir_b = next.zw / power_b;
      // Two wavelengths that leave by different faces bound no wedge.
      if (dot(dir_a, dir_b) < 0.8) {
        continue;
      }
      let side_a = cross2(dir_a, rel - a.xy);
      let side_b = cross2(dir_b, rel - next.xy);
      let gap = side_a - side_b;
      let span = max(abs(gap), 0.25 * params.width);
      let u = side_a / (span * select(-1.0, 1.0, gap >= 0.0));
      let soft = min(0.1 + 0.25 * params.width / span, 0.5);
      let wedge = smoothstep(-soft, soft, u) * (1.0 - smoothstep(1.0 - soft, 1.0 + soft, u));
      let ahead = smoothstep(0.0, 0.03, dot(rel - a.xy, dir_a));
      let hue = (f32(i - 1) + clamp(u, 0.0, 1.0)) * 0.5;
      let total = 2.0 * span;
      // Close to the glass the colours still overlap and read as white.
      let parted = smoothstep(params.width * 1.5, params.width * 7.0, total);
      let tone = mix(params.light, spectrum(hue) * params.light, parted);
      let streak = 0.9 + 0.1 * sin(hue * 23.0 + TAU * t) * sin(dot(rel - a.xy, dir_a) * 21.0 - TAU * 2.0 * t);
      let strength = 0.5 * (power_a + power_b) * ahead * outside;
      lit += tone * wedge * strength * streak * 1.15 / (1.0 + 1.6 * total);
      let haze = exp(-70.0 * max(max(-u, u - 1.0), 0.0) * span);
      lit += spectrum(hue) * haze * strength * params.glow * 0.07;
    }

    if (glass > 0.0) {
      let path_red = inner_distance(rel, entry - centre, inbound, n_in, RED_INDEX, inradius);
      let path_violet = inner_distance(rel, entry - centre, inbound, n_in, RED_INDEX + params.dispersion, inradius);
      lit += params.light * beam(min(path_red, path_violet), params.width) * 0.6 * glass;
    }
    lit += params.light * exp(-length(p - entry) / 0.022) * 0.5 * params.glow;
    glint += exp(-length(p - entry) * 9.0);
  }

  // Mostly clear glass with a brighter rim, strongest on the faces the light meets.
  let depth = max(-inside, 0.0);
  let sheen = 0.035 + 0.11 * exp(-depth * 24.0) + 0.035 * smoothstep(left.y, apex.y, p.y);
  col = mix(col, col * 0.8 + vec3f(0.5, 0.66, 0.8) * sheen, glass);
  let edge = min(min(segment_distance(p, left, apex), segment_distance(p, apex, right)), segment_distance(p, left, right));
  let catchlight = glint + 0.6 * exp(-length(p - apex) * 14.0);
  col += vec3f(0.65, 0.78, 0.95) * (1.0 - smoothstep(0.0, 2.5 * pixel + 0.002, edge)) * (0.35 + 0.65 * catchlight);

  // Dust motes circle once per period and show mostly where light falls on them.
  let grid = p * 26.0;
  let id = floor(grid);
  let h = hash22(id);
  let spin = TAU * (t + hash12(id + 37.0));
  let at = fract(grid) - 0.5 - (h - 0.5) * 0.4 - 0.18 * vec2f(cos(spin), sin(spin));
  let mote = (1.0 - smoothstep(0.03, 0.14, length(at))) * step(0.55, hash12(id + 11.0));
  lit *= 1.0 + 2.5 * params.dust * mote;
  lit += vec3f(mote * params.dust * 0.025);

  col += lit;
  col = col / (1.0 + 0.12 * col);
  col += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
