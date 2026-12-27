// @shader name("Tesseract") tags(animated)
// @about("A glowing wireframe hypercube turning through the fourth dimension, inside out.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#5ee7ff) label("Near cube")
  near: vec3f,
  // @color default(#a24bff) label("Far cube")
  far: vec3f,
  // @color default(#05060d) label("Void")
  base: vec3f,
  // @range(0.2, 2.5) default(1) label("Glow")
  glow: f32,
  // @range(0.5, 4) default(1.3) unit("px") label("Edge width")
  width: f32,
  // @range(0.05, 0.16) default(0.118) label("Size")
  size: f32,
  // @range(2, 5) default(2.6) label("4D depth")
  depth4: f32,
  // Quarter turns map the hypercube onto itself, so any whole number loops.
  // @int @range(0, 4) default(1) label("Quarter turns")
  turns: u32,
  // @range(-1, 1) default(0.34) label("Tilt")
  tilt: f32,
}

// One vertex on screen. xk is (x * k4, k4) after the turn in the xw plane; tc is (cos, sin) of the
// tilt. z of the result is k4, large meaning near in w.
fn vertex(xk: vec2f, y: f32, z: f32, tc: vec2f) -> vec3f {
  let zk = z * xk.y;
  // Fixed yaw of 0.52 rad.
  let x = 0.8678 * xk.x - 0.4969 * zk;
  let depth = 0.4969 * xk.x + 0.8678 * zk;
  let yk = y * xk.y;
  let up = tc.x * yk - tc.y * depth;
  let toward = tc.y * yk + tc.x * depth;
  return vec3f(vec2f(x, up) * (7.0 / (7.0 - toward)) * params.size, xk.y);
}

// One edge at p: (glow weight, glow weight times nearness, core strength, nearness). Passing two
// scalars lets the caller sum 32 edges and mix the two colours once.
fn edge(p: vec2f, a: vec3f, b: vec3f, pixel: f32, beads: bool) -> vec4f {
  let pa = p - a.xy;
  let ba = b.xy - a.xy;
  let h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.000001), 0.0, 1.0);
  let d = length(pa - ba * h);
  // The glow reaches zero here; skipping the rest keeps the CPU render affordable.
  if (d > 0.244) { return vec4f(0.0); }
  let k = mix(a.z, b.z, h);
  let nearness = smoothstep(0.75, 1.55, k);
  let radius = 0.5 * params.width * pixel * frame.dpr * (0.55 + 0.45 * k);
  var light = (0.35 + 0.45 * k) * (0.0022 / (d + 0.006) - 0.0022 / 0.25);
  var cover = clamp((radius - d) / pixel + 0.5, 0.0, 1.0);
  if (beads) {
    let end = min(length(pa), length(p - b.xy));
    let bead = radius * 2.2;
    cover = max(cover, clamp((bead - end) / pixel + 0.5, 0.0, 1.0));
    light += 0.25 * exp(-end / (bead * 2.0));
  }
  return vec4f(light, light * nearness, cover * (0.55 + 0.45 * nearness), nearness);
}

// Sums the glow and keeps the strongest core.
fn over(total: vec4f, one: vec4f) -> vec4f {
  return vec4f(total.xy + one.xy, select(total.zw, one.zw, one.z > total.z));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let pixel = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let angle = fract(frame.time / 8.0) * f32(params.turns) * 0.5 * PI;
  let c = cos(angle);
  let s = sin(angle);
  let tc = vec2f(cos(params.tilt), sin(params.tilt));

  // The turn only mixes x and w, so the sixteen vertices share four (x, w) pairs. In the names
  // below the bits are the signs of x, y, z, w before the turn.
  let d4 = params.depth4;
  let k00 = d4 / (d4 + s + c);
  let k10 = d4 / (d4 - s + c);
  let k01 = d4 / (d4 + s - c);
  let k11 = d4 / (d4 - s - c);
  let r00 = vec2f((s - c) * k00, k00);
  let r10 = vec2f((s + c) * k10, k10);
  let r01 = vec2f((-c - s) * k01, k01);
  let r11 = vec2f((c - s) * k11, k11);
  let v0000 = vertex(r00, -1.0, -1.0, tc);
  let v0001 = vertex(r01, -1.0, -1.0, tc);
  let v0010 = vertex(r00, -1.0, 1.0, tc);
  let v0011 = vertex(r01, -1.0, 1.0, tc);
  let v0100 = vertex(r00, 1.0, -1.0, tc);
  let v0101 = vertex(r01, 1.0, -1.0, tc);
  let v0110 = vertex(r00, 1.0, 1.0, tc);
  let v0111 = vertex(r01, 1.0, 1.0, tc);
  let v1000 = vertex(r10, -1.0, -1.0, tc);
  let v1001 = vertex(r11, -1.0, -1.0, tc);
  let v1010 = vertex(r10, -1.0, 1.0, tc);
  let v1011 = vertex(r11, -1.0, 1.0, tc);
  let v1100 = vertex(r10, 1.0, -1.0, tc);
  let v1101 = vertex(r11, 1.0, -1.0, tc);
  let v1110 = vertex(r10, 1.0, 1.0, tc);
  let v1111 = vertex(r11, 1.0, 1.0, tc);

  var out_color = params.base + params.far * 0.07 * exp(-4.0 * dot(p, p));
  // No edge lights a pixel more than 0.244 from it (see edge), so pixels outside the padded
  // bounding box of the vertices skip all 32 edges. That is about half of a 16:9 frame.
  let lo = min(min(min(min(v0000.xy, v0001.xy), min(v0010.xy, v0011.xy)), min(min(v0100.xy, v0101.xy), min(v0110.xy, v0111.xy))),
    min(min(min(v1000.xy, v1001.xy), min(v1010.xy, v1011.xy)), min(min(v1100.xy, v1101.xy), min(v1110.xy, v1111.xy))));
  let hi = max(max(max(max(v0000.xy, v0001.xy), max(v0010.xy, v0011.xy)), max(max(v0100.xy, v0101.xy), max(v0110.xy, v0111.xy))),
    max(max(max(v1000.xy, v1001.xy), max(v1010.xy, v1011.xy)), max(max(v1100.xy, v1101.xy), max(v1110.xy, v1111.xy))));
  if (any(p < lo - 0.244) || any(p > hi + 0.244)) {
    return vec4f(out_color + (ign(px) - 0.5) / 128.0, 1.0);
  }

  var t = vec4f(0.0);
  t = over(t, edge(p, v0000, v1000, pixel, true));
  t = over(t, edge(p, v0001, v1001, pixel, true));
  t = over(t, edge(p, v0010, v1010, pixel, true));
  t = over(t, edge(p, v0011, v1011, pixel, true));
  t = over(t, edge(p, v0100, v1100, pixel, true));
  t = over(t, edge(p, v0101, v1101, pixel, true));
  t = over(t, edge(p, v0110, v1110, pixel, true));
  t = over(t, edge(p, v0111, v1111, pixel, true));
  t = over(t, edge(p, v0000, v0100, pixel, false));
  t = over(t, edge(p, v0001, v0101, pixel, false));
  t = over(t, edge(p, v0010, v0110, pixel, false));
  t = over(t, edge(p, v0011, v0111, pixel, false));
  t = over(t, edge(p, v1000, v1100, pixel, false));
  t = over(t, edge(p, v1001, v1101, pixel, false));
  t = over(t, edge(p, v1010, v1110, pixel, false));
  t = over(t, edge(p, v1011, v1111, pixel, false));
  t = over(t, edge(p, v0000, v0010, pixel, false));
  t = over(t, edge(p, v0001, v0011, pixel, false));
  t = over(t, edge(p, v0100, v0110, pixel, false));
  t = over(t, edge(p, v0101, v0111, pixel, false));
  t = over(t, edge(p, v1000, v1010, pixel, false));
  t = over(t, edge(p, v1001, v1011, pixel, false));
  t = over(t, edge(p, v1100, v1110, pixel, false));
  t = over(t, edge(p, v1101, v1111, pixel, false));
  t = over(t, edge(p, v0000, v0001, pixel, false));
  t = over(t, edge(p, v0010, v0011, pixel, false));
  t = over(t, edge(p, v0100, v0101, pixel, false));
  t = over(t, edge(p, v0110, v0111, pixel, false));
  t = over(t, edge(p, v1000, v1001, pixel, false));
  t = over(t, edge(p, v1010, v1011, pixel, false));
  t = over(t, edge(p, v1100, v1101, pixel, false));
  t = over(t, edge(p, v1110, v1111, pixel, false));

  out_color += (params.far * t.x + (params.near - params.far) * t.y) * params.glow;
  let core = mix(mix(params.far, params.near, t.w), vec3f(1.0), 0.55 * t.w);
  out_color = mix(out_color, core, t.z);
  return vec4f(out_color + (ign(px) - 0.5) / 128.0, 1.0);
}
