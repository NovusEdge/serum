// @shader name("Caustic Pool") tags(animated)
// @about("Rippling nets of sunlight dancing over the tiled floor of a swimming pool.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#0e8fb0) label("Water")
  water: vec3f,
  // @color default(#d8fff2) label("Sunlight")
  sun: vec3f,
  // @color default(#0a4f73) label("Grout")
  grout: vec3f,
  // @range(3, 14) default(6) label("Tiles across")
  tiles: f32,
  // @range(2, 9) default(4) label("Ripple scale")
  scale: f32,
  // @range(0, 2) default(0.85) label("Brightness")
  bright: f32,
  // @range(0, 1) default(0.5) label("Refraction")
  bend: f32,
  // @int @range(0, 3) default(1) label("Speed")
  speed: u32,
}

// Gap between the two nearest drifting points: zero along the lines where light focuses.
fn web(q: vec2f, time: f32, salt: f32) -> f32 {
  let cell = floor(q);
  let f = q - cell;
  var a = 8.0;
  var b = 8.0;
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      let o = vec2f(f32(i), f32(j));
      let h = hash22(cell + o + salt);
      let r = o + 0.5 + 0.36 * vec2f(cos(TAU * (time + h.x)), sin(TAU * (time + h.y))) - f;
      let d = dot(r, r);
      if (d < a) { b = a; a = d; }
      else if (d < b) { b = d; }
    }
  }
  return sqrt(b) - sqrt(a);
}

fn swell(p: vec2f, time: f32) -> vec2f {
  let w = TAU * time;
  return vec2f(
    sin(p.y * 9.0 + w) + 0.6 * sin(p.x * 6.0 + p.y * 13.0 - w),
    cos(p.x * 8.0 - w) + 0.6 * cos(p.y * 7.0 - p.x * 12.0 + w));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let time = fract(frame.time / 8.0 * f32(params.speed));
  let p = aspect_uv(px);
  let wave = swell(p, time);
  let e = 1.0 / min(frame.resolution.x, frame.resolution.y);

  // Floor tiles seen through the moving surface.
  let floor_p = (p + 0.012 * params.bend * wave) * (1.0 + 0.18 * p.y) * params.tiles;
  let cell = floor(floor_p);
  let f = abs(floor_p - cell - 0.5);
  let edge = (0.5 - max(f.x, f.y)) / (params.tiles * e);
  let line = 1.0 - smoothstep(0.4, 1.6, edge);
  var c = params.water * (0.9 + 0.2 * hash12(cell));
  c = mix(c, params.grout, line * 0.8);

  let q = (p + 0.028 * params.bend * wave + 0.03 * vec2f(gnoise(p * 5.0), gnoise(p * 5.0 + 8.0))) * params.scale;
  let near = web(q, time, 0.0);
  let far = web(rot2(q, 0.7) * 1.37 + 4.2, fract(time + 0.5), 57.0);
  // Line width has a floor of a pixel or so to stop the net from breaking up.
  let soft = params.scale * e * 1.5;
  let thin = pow(1.0 - smoothstep(0.0, 0.32 + soft, near), 3.0);
  let faint = pow(1.0 - smoothstep(0.0, 0.34 + soft, far), 3.0);
  let light = params.bright * (thin + 0.35 * faint + 0.8 * thin * faint);
  // Shallower, sunlit water toward the top right.
  let shallow = smoothstep(-0.9, 0.9, p.x * 0.6 + p.y);
  c *= 0.62 + 0.55 * shallow;
  c += params.sun * light * (0.5 + 0.35 * shallow);
  c += vec3f(0.0, 0.05, 0.07) * (1.0 - smoothstep(0.0, 0.7, near));
  c += vec3f(grain(px, 0.012));
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
