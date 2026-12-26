// @shader name("Prism Beam") tags(animated)
// @about("A white beam splitting into a spectrum through a glass prism; the pointer aims the light.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#12141c) label("Wall")
  wall: vec3f,
  // @color default(#f4f6ff) label("Light")
  light: vec3f,
  // Above 0.2 violet can reflect back inside the glass instead of leaving it.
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

// Red at 0 through to violet at 1.
fn spectrum(u: f32) -> vec3f {
  let h = 0.77 * clamp(u, 0.0, 1.0);
  let c = abs(fract(vec3f(h) + vec3f(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0;
  return clamp(c, vec3f(0.0), vec3f(1.0));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  let pixel = 1.0 / min(frame.resolution.x, frame.resolution.y);

  let radius = params.size;
  let centre = vec2f(-0.08, -0.03);
  let apex = centre + vec2f(0.0, radius);
  let left = centre + vec2f(-0.866 * radius, -0.5 * radius);
  let right = centre + vec2f(0.866 * radius, -0.5 * radius);
  let n_left = vec2f(-0.866, 0.5);
  let n_right = vec2f(0.866, 0.5);
  let entry = mix(left, apex, 0.52);

  // The beam's climb is limited to the angles that cross the glass and leave by the right face.
  let aim = vec2f(-0.74, -0.17) + (frame.pointer - 0.5) * vec2f(0.7, -0.9);
  let toward = entry - aim;
  let angle = clamp(atan2(toward.y, toward.x), 0.1, 0.7);
  let inbound = vec2f(cos(angle), sin(angle));
  let lamp = entry - inbound * max(length(toward), 0.3);

  let in_red = bend(inbound, n_left, 1.0 / 1.4);
  let in_violet = bend(inbound, n_left, 1.0 / (1.4 + params.dispersion));
  let to_exit = 0.5 * radius - dot(entry - centre, n_right);
  let hit_red = entry + in_red * (to_exit / dot(in_red, n_right));
  let hit_violet = entry + in_violet * (to_exit / dot(in_violet, n_right));
  let out_red = bend(in_red, -n_right, 1.4);
  let out_violet = bend(in_violet, -n_right, 1.4 + params.dispersion);

  // Signed distance to the triangle's three face lines, negative in the glass.
  let inside = max(max(dot(p - centre, n_left), dot(p - centre, n_right)), centre.y - p.y) - 0.5 * radius;
  let outside = smoothstep(-pixel, pixel, inside);

  // Plaster: a soft pool of spill light over a mottled wall.
  let mottle = fbm(p * 7.0, 4) - 0.5;
  var col = params.wall * (1.0 + 0.45 * mottle) * (1.25 - 0.9 * dot(p, p));
  col += (hash12(floor(px)) - 0.5) * 0.012;

  var lit = vec3f(0.0);
  let shimmer = 0.93 + 0.07 * sin(dot(p - lamp, inbound) * 38.0 - TAU * 3.0 * t);
  lit += params.light * beam(segment_distance(p, lamp, entry), params.width) * shimmer * outside;
  lit += params.light * exp(-length(p - lamp) / 0.025) * 0.8;

  // A weak reflection off the entry face.
  let bounce = entry + reflect(inbound, n_left) * 1.4;
  let travelled = length(p - entry);
  lit += params.light * beam(segment_distance(p, entry, bounce), params.width * 0.8) * 0.16 * exp(-2.5 * travelled) * outside;

  // Fan: how far this pixel sits between the red exit ray and the violet one.
  let below_red = -cross2(out_red, p - hit_red);
  let above_violet = cross2(out_violet, p - hit_violet);
  let span = max(below_red + above_violet, params.width);
  let u = below_red / span;
  let soft = 0.06 + 0.9 * params.width / span;
  let fan = smoothstep(-soft, soft, u) * (1.0 - smoothstep(1.0 - soft, 1.0 + soft, u));
  let ahead = smoothstep(0.0, 0.03, dot(p - hit_red, out_red));
  // Close to the glass the colours still overlap and read as white.
  let parted = smoothstep(params.width * 1.5, params.width * 7.0, span);
  let tone = mix(params.light, spectrum(u) * params.light, parted);
  let streak = 0.9 + 0.1 * sin(u * 23.0 + TAU * t) * sin(dot(p - hit_red, out_red) * 21.0 - TAU * 2.0 * t);
  let power = 1.15 / (1.0 + 1.6 * span);
  lit += tone * fan * ahead * power * streak * outside;
  let haze = exp(-70.0 * max(max(-u, u - 1.0), 0.0) * span);
  lit += spectrum(u) * haze * ahead * outside * params.glow * 0.07;

  // Inside the glass: the two extreme paths.
  let glass = 1.0 - outside;
  let path_red = segment_distance(p, entry, hit_red);
  let path_violet = segment_distance(p, entry, hit_violet);
  lit += params.light * beam(min(path_red, path_violet), params.width) * 0.6 * glass;

  // Mostly clear glass with a brighter rim, strongest on the faces the light meets.
  let depth = max(-inside, 0.0);
  let sheen = 0.035 + 0.11 * exp(-depth * 24.0) + 0.035 * smoothstep(left.y, apex.y, p.y);
  col = mix(col, col * 0.8 + vec3f(0.5, 0.66, 0.8) * sheen, glass);
  let edge = min(min(segment_distance(p, left, apex), segment_distance(p, apex, right)), segment_distance(p, left, right));
  let catchlight = exp(-length(p - entry) * 9.0) + exp(-length(p - hit_red) * 9.0) + 0.6 * exp(-length(p - apex) * 14.0);
  col += vec3f(0.65, 0.78, 0.95) * (1.0 - smoothstep(0.0, 2.5 * pixel + 0.002, edge)) * (0.35 + 0.65 * catchlight);
  lit += params.light * exp(-length(p - entry) / 0.022) * 0.5 * params.glow;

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
