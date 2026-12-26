// @shader name("Orbiting Spheres") tags(animated)
// @about("Three matte spheres circling on a pale floor under one soft light.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#e4572e) label("First sphere")
  first: vec3f,
  // @color default(#2e86ab) label("Second sphere")
  second: vec3f,
  // @color default(#f2b134) label("Third sphere")
  third: vec3f,
  // @color default(#e9e4dc) label("Floor")
  ground: vec3f,
  // Below 0.8 the largest spheres would intersect.
  // @range(0.8, 1.5) default(1.1) label("Orbit radius")
  orbit: f32,
  // @range(0.25, 0.6) default(0.5) label("Sphere size")
  size: f32,
  // @angle default(2.3) label("Light direction")
  light: f32,
  // @range(0.05, 0.8) default(0.3) label("Shadow softness")
  softness: f32,
  // Whole turns per 8 s period, so every setting loops without a seam.
  // @range(0, 3) default(1) label("Turns") @int
  turns: u32,
}

fn center(i: i32) -> vec3f {
  let a = TAU * (fract(frame.time / 8.0) * f32(params.turns) + f32(i) / 3.0);
  return vec3f(params.orbit * cos(a), params.size, params.orbit * sin(a));
}

// How much of the light reaches `p`, from the closest pass of the light ray to the sphere.
fn lit(p: vec3f, l: vec3f, c: vec3f) -> f32 {
  let to = c - p;
  let along = dot(to, l);
  if (along <= 0.0) {
    return 1.0;
  }
  let miss = length(to - l * along) - params.size;
  let width = params.softness * along;
  return smoothstep(-width, width, miss);
}

// Share of the sky above `p` that the sphere leaves open.
fn open_sky(p: vec3f, n: vec3f, c: vec3f) -> f32 {
  let to = c - p;
  let d = length(to);
  let cover = max(dot(n, to / d), 0.0) * params.size * params.size / (d * d);
  return 1.0 - clamp(cover, 0.0, 1.0);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let ro = vec3f(0.0, 3.4, -5.2);
  let forward = normalize(vec3f(0.0, 0.25, 0.0) - ro);
  let right = vec3f(1.0, 0.0, 0.0);
  let up = cross(forward, right);
  let rd = normalize(forward * 1.7 + right * p.x + up * p.y);

  let c0 = center(0);
  let c1 = center(1);
  let c2 = center(2);

  // The floor is intersected directly; only the spheres are marched.
  var floor_t = 100.0;
  if (rd.y < 0.0) {
    floor_t = -ro.y / rd.y;
  }
  var t = 3.0;
  var id = -1;
  for (var i = 0; i < 48; i++) {
    let q = ro + rd * t;
    let d0 = length(q - c0);
    let d1 = length(q - c1);
    let d2 = length(q - c2);
    let d = min(d0, min(d1, d2)) - params.size;
    if (d < 0.002) {
      id = 0;
      if (d1 < d0 && d1 <= d2) {
        id = 1;
      } else if (d2 < d0 && d2 < d1) {
        id = 2;
      }
      break;
    }
    t += d;
    if (t > floor_t || t > 12.0) {
      break;
    }
  }

  let l = normalize(vec3f(cos(params.light), 1.3, sin(params.light)));
  let backdrop = srgb_to_linear(params.ground);
  var base = backdrop;
  var n = vec3f(0.0, 1.0, 0.0);
  var pos = ro + rd * floor_t;
  var shadow = 1.0;
  var sky = 1.0;
  if (id >= 0) {
    pos = ro + rd * t;
    var c = c0;
    base = srgb_to_linear(params.first);
    if (id == 1) {
      c = c1;
      base = srgb_to_linear(params.second);
    } else if (id == 2) {
      c = c2;
      base = srgb_to_linear(params.third);
    }
    n = normalize(pos - c);
    // The floor blocks the lower hemisphere of each sphere.
    sky = 0.55 + 0.45 * n.y;
  }
  if (id != 0) {
    shadow *= lit(pos, l, c0);
    sky *= open_sky(pos, n, c0);
  }
  if (id != 1) {
    shadow *= lit(pos, l, c1);
    sky *= open_sky(pos, n, c1);
  }
  if (id != 2) {
    shadow *= lit(pos, l, c2);
    sky *= open_sky(pos, n, c2);
  }

  let diffuse = max(dot(n, l), 0.0) * shadow;
  var col = base * (0.45 * sky + 0.65 * diffuse);
  if (id < 0) {
    // Far floor fades to the backdrop so there is no hard horizon.
    let fade = smoothstep(7.0, 16.0, floor_t);
    col = mix(col, backdrop * 0.9, fade);
  }
  col *= 1.0 - 0.18 * dot(p, p);
  let srgb = linear_to_srgb(clamp(col, vec3f(0.0), vec3f(1.0)));
  return vec4f(srgb + (ign(px) - 0.5) / 255.0, 1.0);
}
