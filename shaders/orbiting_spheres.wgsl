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

// Lays the sphere at `c` over `col`. `a` and `b` are the other two spheres, which shade it.
// `pixel` is radians per pixel; the rim fades over one pixel instead of stepping.
fn sphere_over(col: vec3f, ro: vec3f, rd: vec3f, c: vec3f, tint: vec3f, a: vec3f, b: vec3f, l: vec3f, pixel: f32) -> vec3f {
  let to = c - ro;
  let along = dot(to, rd);
  let off = rd * along - to;
  let miss = length(off);
  let cover = clamp(0.5 + (params.size - miss) / (along * pixel), 0.0, 1.0);
  if (cover <= 0.0) {
    return col;
  }
  // A ray that just misses is shaded as the rim it passes.
  let reach = min(miss, params.size);
  let depth = sqrt(params.size * params.size - reach * reach);
  let n = (off * (reach / max(miss, 0.00001)) - rd * depth) / params.size;
  let pos = c + n * params.size;
  let shadow = lit(pos, l, a) * lit(pos, l, b);
  // The floor blocks the lower hemisphere of each sphere.
  let sky = (0.55 + 0.45 * n.y) * open_sky(pos, n, a) * open_sky(pos, n, b);
  let base = srgb_to_linear(tint);
  // Light wraps a little past the terminator, which would otherwise show as a crease.
  let wrap = clamp((dot(n, l) + 0.3) / 1.3, 0.0, 1.0);
  return mix(col, base * (0.45 * sky + 0.75 * wrap * wrap * shadow), cover);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let ro = vec3f(0.0, 3.4, -5.2);
  let forward = normalize(vec3f(0.0, 0.25, 0.0) - ro);
  let right = vec3f(1.0, 0.0, 0.0);
  let up = cross(forward, right);
  let rd = normalize(forward * 1.7 + right * p.x + up * p.y);
  let pixel = 1.0 / (1.7 * frame.resolution.y);
  let l = normalize(vec3f(cos(params.light), 1.3, sin(params.light)));

  let c0 = center(0);
  let c1 = center(1);
  let c2 = center(2);

  // Every shape is intersected directly, so there is no march.
  let backdrop = srgb_to_linear(params.ground);
  var col = backdrop * 0.9;
  if (rd.y < 0.0) {
    let floor_t = -ro.y / rd.y;
    let pos = ro + rd * floor_t;
    let n = vec3f(0.0, 1.0, 0.0);
    let shadow = lit(pos, l, c0) * lit(pos, l, c1) * lit(pos, l, c2);
    let sky = open_sky(pos, n, c0) * open_sky(pos, n, c1) * open_sky(pos, n, c2);
    // Far floor fades to the backdrop so there is no hard horizon.
    col = mix(backdrop * (0.45 * sky + 0.65 * l.y * shadow), col, smoothstep(7.0, 16.0, floor_t));
  }

  // Farthest first. The centres share a height and the eye looks along +z, so z orders them.
  if (c0.z >= c1.z && c0.z >= c2.z) {
    col = sphere_over(col, ro, rd, c0, params.first, c1, c2, l, pixel);
    if (c1.z >= c2.z) {
      col = sphere_over(col, ro, rd, c1, params.second, c0, c2, l, pixel);
      col = sphere_over(col, ro, rd, c2, params.third, c0, c1, l, pixel);
    } else {
      col = sphere_over(col, ro, rd, c2, params.third, c0, c1, l, pixel);
      col = sphere_over(col, ro, rd, c1, params.second, c0, c2, l, pixel);
    }
  } else if (c1.z >= c2.z) {
    col = sphere_over(col, ro, rd, c1, params.second, c0, c2, l, pixel);
    if (c0.z >= c2.z) {
      col = sphere_over(col, ro, rd, c0, params.first, c1, c2, l, pixel);
      col = sphere_over(col, ro, rd, c2, params.third, c0, c1, l, pixel);
    } else {
      col = sphere_over(col, ro, rd, c2, params.third, c0, c1, l, pixel);
      col = sphere_over(col, ro, rd, c0, params.first, c1, c2, l, pixel);
    }
  } else {
    col = sphere_over(col, ro, rd, c2, params.third, c0, c1, l, pixel);
    if (c0.z >= c1.z) {
      col = sphere_over(col, ro, rd, c0, params.first, c1, c2, l, pixel);
      col = sphere_over(col, ro, rd, c1, params.second, c0, c2, l, pixel);
    } else {
      col = sphere_over(col, ro, rd, c1, params.second, c0, c2, l, pixel);
      col = sphere_over(col, ro, rd, c0, params.first, c1, c2, l, pixel);
    }
  }

  col *= 1.0 - 0.18 * dot(p, p);
  let srgb = linear_to_srgb(clamp(col, vec3f(0.0), vec3f(1.0)));
  return vec4f(srgb + (ign(px) - 0.5) / 255.0, 1.0);
}
