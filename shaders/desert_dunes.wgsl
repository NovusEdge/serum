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
// Farthest ground drawn.
const FAR = 70.0;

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

// Share of the view lost to haze at `dist`, complete at FAR.
fn haze_at(dist: f32) -> f32 {
  return max(1.0 - exp(-max(dist - 4.0, 0.0) * 0.034), smoothstep(0.6 * FAR, FAR, dist));
}

fn sky(dir: vec3f, sun_dir: vec3f) -> vec3f {
  let up = max(dir.y, 0.0);
  var c = mix(params.haze, params.zenith, smoothstep(0.0, 0.34, up));
  let near = max(dot(dir, sun_dir), 0.0);
  c += vec3f(1.0, 0.72, 0.4) * (0.25 * pow(near, 8.0) + 0.5 * pow(near, 120.0));
  c = mix(c, vec3f(1.0, 0.95, 0.82), smoothstep(0.99925, 0.9995, near));
  return c;
}

// Sand colour at the ground point `g`, `dist` from the eye, before haze.
fn sand_at(g: vec2f, dist: f32, toward_eye: vec2f, sun_dir: vec3f) -> vec3f {
  let h = ground(g);
  // A difference taken across a crest gives a false slope and speckles the crest line, so
  // the steps are well under a pixel and lean toward the eye, onto the face it sees.
  let e = (0.003 + 0.0005 * dist) * toward_eye;
  let slope = vec2f(ground(g + vec2f(e.x, 0.0)) - h, ground(g + vec2f(0.0, e.y)) - h) / e;

  // Ripples tilt the normal only; they fade out before they reach pixel size.
  let fine = params.ripples * (1.0 - smoothstep(2.5, 8.0, dist));
  let phase = g.x * 27.0 + 2.2 * sin(TAU * g.y * 9.0 / STRETCH + g.x * 1.7) + TAU * g.y * 40.0 / STRETCH;
  let n = normalize(vec3f(-slope.x + 0.11 * fine * cos(phase), 1.0, -slope.y + 0.05 * fine * cos(phase)));

  let at = vec3f(g.x, h, g.y);
  let top = params.height * 1.2;
  var open = 1.0;
  var s = 0.12;
  for (var i = 0; i < 14; i++) {
    let q = at + sun_dir * s;
    open = min(open, clamp(0.5 + 9.0 * (q.y - ground(q.xz)) / s, 0.0, 1.0));
    if (open <= 0.0 || q.y > top) { break; }
    s *= 1.35;
  }

  let light = smoothstep(0.0, 0.55, dot(n, sun_dir)) * open;
  let skylight = 0.55 + 0.45 * n.y;
  let low = clamp(h / max(params.height, 0.1), 0.0, 1.0);
  let c = params.shade_tint * skylight * (0.72 + 0.28 * low);
  return mix(c, params.sand * (0.9 + 0.2 * low), light);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let t = fract(frame.time / 12.0);
  let eye = vec3f(0.3 * sin(TAU * t), params.altitude + 0.1 * sin(TAU * t + 1.0), t * STRETCH);
  let dir = normalize(vec3f(p.x, p.y - 0.13, 0.95));
  let sun_dir = normalize(vec3f(0.82, params.sun, 0.5));
  let toward_eye = vec2f(select(1.0, -1.0, dir.x > 0.0), -1.0);
  let dither = grain(px, 0.012);

  let top = params.height * 1.2;
  if (dir.y >= 0.0 && eye.y > top) { return vec4f(sky(dir, sun_dir) + dither, 1.0); }
  // Everything at FAR has dissolved into this, so a ray that runs out of range shows no seam.
  let air = sky(vec3f(dir.x, 0.0, dir.z), sun_dir);

  var dist = 0.2;
  if (eye.y > top) { dist = max(dist, (eye.y - top) / -dir.y); }
  // A step of gap * stride cannot pass through a slip face head on.
  let stride = 1.0 / (0.3 + 5.6 * params.height / params.spacing);
  // Radians per pixel, to measure how closely a ray clears a crest.
  let pixel = 1.0 / (0.95 * frame.resolution.y);
  var last = dist;
  var prior = dist;
  var hit = false;
  var before = 1e9;
  // Closest pass over a crest on the way, in pixels, bracketed by the samples either side.
  var graze = 1e9;
  var graze_lo = 0.0;
  var graze_hi = 0.0;
  for (var i = 0; i < 56; i++) {
    if (dist > FAR) { break; }
    let at = eye + dir * dist;
    if (dir.y >= 0.0 && at.y > top) { break; }
    let gap = at.y - ground(at.xz);
    if (gap < 0.0) { hit = true; break; }
    let clear = gap / (dist * pixel);
    if (clear > before && before < graze) {
      graze = before;
      graze_lo = prior;
      graze_hi = dist;
    }
    before = clear;
    prior = last;
    last = dist;
    // Out of steps means skimming just above the sand: draw the sand below.
    if (i == 55) { hit = true; break; }
    dist += gap * stride + 0.006 * dist;
  }

  var c = air;
  if (hit) {
    // Tighten the hit so crest lines stay clean against what lies behind.
    var lo = last;
    var hi = dist;
    for (var i = 0; i < 5; i++) {
      let mid = 0.5 * (lo + hi);
      let at = eye + dir * mid;
      if (at.y < ground(at.xz)) { hi = mid; } else { lo = mid; }
    }
    dist = 0.5 * (lo + hi);
    let at = eye + dir * dist;
    c = mix(sand_at(at.xz, dist, toward_eye, sun_dir), air, haze_at(dist));
  } else if (dir.y >= 0.0) {
    c = sky(dir, sun_dir);
  }
  // A ray that clears a crest by under a pixel takes a share of the crest's colour, which
  // softens the silhouette. The samples straddle the closest pass, so narrow it down first.
  if (graze < 4.0) {
    for (var i = 0; i < 6; i++) {
      let third = (graze_hi - graze_lo) / 3.0;
      let a = eye + dir * (graze_lo + third);
      let b = eye + dir * (graze_hi - third);
      if ((a.y - ground(a.xz)) * (graze_hi - third) < (b.y - ground(b.xz)) * (graze_lo + third)) {
        graze_hi -= third;
      } else {
        graze_lo += third;
      }
    }
    let pass_dist = 0.5 * (graze_lo + graze_hi);
    let over = eye + dir * pass_dist;
    let cover = 1.0 - (over.y - ground(over.xz)) / (pass_dist * pixel);
    if (cover > 0.0) {
      // Step back toward the eye to land on the face of the crest that the eye sees.
      let seen_dist = graze_lo - 0.05 - 0.02 * pass_dist;
      let seen = eye + dir * seen_dist;
      let crest = mix(sand_at(seen.xz, seen_dist, toward_eye, sun_dir), air, haze_at(seen_dist));
      c = mix(c, crest, min(cover, 1.0));
    }
  }
  return vec4f(c + dither, 1.0);
}
