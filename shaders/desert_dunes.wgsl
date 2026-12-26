// @shader name("Desert Dunes") tags(animated)
// @about("A low flight over sharp-crested dunes at golden hour.")
// @serum tier(showpiece) category(showpiece) period(12)
struct Params {
  // @color default(#eda55c) label("Sunlit sand")
  sand: vec3f,
  // @color default(#6d4560) label("Shade")
  shade_tint: vec3f,
  // @color default(#53709f) label("Upper sky")
  zenith: vec3f,
  // @color default(#f6c38d) label("Haze")
  haze: vec3f,
  // @range(0.4, 2) default(1.25) label("Dune height")
  height: f32,
  // @range(5, 14) default(8) label("Dune spacing")
  spacing: f32,
  // @range(0.12, 0.7) default(0.28) label("Sun height")
  sun: f32,
  // @range(1.2, 4) default(2.3) label("Flight height")
  altitude: f32,
  // @range(0, 1) default(0.6) label("Ripples")
  ripples: f32,
}

// Ground covered in one period. Everything that varies along z repeats over it.
const STRETCH = 24.0;

fn ground(q: vec2f) -> f32 {
  let w = TAU * q.y / STRETCH;
  let u = q.x / params.spacing + 0.3 * sin(w + q.x * 0.13) + 0.13 * sin(2.0 * w - q.x * 0.31 + 1.7) + 0.2;
  let s = fract(u);
  // Long concave windward slope up to a knife edge, then a short slip face.
  var profile = 0.0;
  if (s < 0.68) {
    let a = s / 0.68;
    profile = a * (0.35 + 0.65 * a);
  } else {
    let b = (1.0 - s) / 0.32;
    profile = b * (0.6 + 0.4 * b);
  }
  let amp = 0.72 + 0.28 * sin(w + floor(u) * 2.4);
  let swell = 0.16 * sin(q.x * 0.47 + 2.0 * w) * sin(q.x * 0.19 - w);
  return params.height * (profile * amp + swell);
}

fn sky(dir: vec3f, sun_dir: vec3f) -> vec3f {
  let up = max(dir.y, 0.0);
  var c = mix(params.haze, params.zenith, smoothstep(0.0, 0.34, up));
  let near = max(dot(dir, sun_dir), 0.0);
  c += vec3f(1.0, 0.72, 0.4) * (0.25 * pow(near, 8.0) + 0.5 * pow(near, 120.0));
  c = mix(c, vec3f(1.0, 0.95, 0.82), smoothstep(0.99925, 0.9995, near));
  return c;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let t = fract(frame.time / 12.0);
  let eye = vec3f(0.3 * sin(TAU * t), params.altitude + 0.1 * sin(TAU * t + 1.0), t * STRETCH);
  let dir = normalize(vec3f(p.x, p.y - 0.13, 0.95));
  let sun_dir = normalize(vec3f(0.82, params.sun, 0.5));

  let top = params.height * 1.2;
  var dist = 0.2;
  var last = 0.2;
  var hit = false;
  for (var i = 0; i < 72; i++) {
    let at = eye + dir * dist;
    if (dir.y >= 0.0 && at.y > top) { break; }
    let gap = at.y - ground(at.xz);
    if (gap < 0.002 * dist) { hit = true; break; }
    last = dist;
    dist += max(gap * 0.6, 0.012 * dist);
    if (dist > 90.0) { break; }
  }
  let backdrop = sky(dir, sun_dir);
  if (!hit) { return vec4f(backdrop + grain(px, 0.012), 1.0); }

  // Tighten the hit so crest lines stay clean against what lies behind.
  var lo = last;
  var hi = dist;
  for (var i = 0; i < 6; i++) {
    let mid = 0.5 * (lo + hi);
    let at = eye + dir * mid;
    if (at.y < ground(at.xz)) { hi = mid; } else { lo = mid; }
  }
  dist = 0.5 * (lo + hi);
  let at = eye + dir * dist;

  let e = 0.01 + 0.002 * dist;
  let slope = vec2f(
    ground(at.xz + vec2f(e, 0.0)) - ground(at.xz - vec2f(e, 0.0)),
    ground(at.xz + vec2f(0.0, e)) - ground(at.xz - vec2f(0.0, e)),
  ) / (2.0 * e);

  // Ripples tilt the normal only; they fade out before they reach pixel size.
  let fine = params.ripples * (1.0 - smoothstep(2.5, 8.0, dist));
  let phase = at.x * 27.0 + 2.2 * sin(TAU * at.z * 9.0 / STRETCH + at.x * 1.7) + TAU * at.z * 40.0 / STRETCH;
  let n = normalize(vec3f(-slope.x + 0.11 * fine * cos(phase), 1.0, -slope.y + 0.05 * fine * cos(phase)));

  var open = 1.0;
  var s = 0.12;
  for (var i = 0; i < 16; i++) {
    let q = at + sun_dir * s;
    open = min(open, clamp(0.5 + 9.0 * (q.y - ground(q.xz)) / s, 0.0, 1.0));
    if (open <= 0.0 || q.y > top) { break; }
    s *= 1.3;
  }

  let light = smoothstep(0.0, 0.55, dot(n, sun_dir)) * open;
  let skylight = 0.55 + 0.45 * n.y;
  let low = clamp(at.y / max(params.height, 0.1), 0.0, 1.0);
  var c = params.shade_tint * skylight * (0.72 + 0.28 * low);
  c = mix(c, params.sand * (0.9 + 0.2 * low), light);

  let far = 1.0 - exp(-max(dist - 4.0, 0.0) * 0.034);
  let air = mix(params.haze, sky(vec3f(dir.x, 0.0, dir.z), sun_dir), 0.6);
  c = mix(c, air, far);
  return vec4f(c + grain(px, 0.012), 1.0);
}
