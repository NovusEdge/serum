// @shader name("Julia Morph") tags(animated)
// @about("A Julia set whose parameter circles the Mandelbrot cardioid, folding and unfolding in colour.")
// @serum tier(showpiece) category(showpiece) period(12)
struct Params {
  // @color default(#070a1c) label("Deep")
  deep: vec3f,
  // @color default(#2a5ea8) label("Field")
  field: vec3f,
  // @color default(#f08a4b) label("Edge")
  edge: vec3f,
  // @color default(#ffe9c2) label("Spark")
  spark: vec3f,
  // @range(0.6, 2.5) default(1) label("Zoom")
  zoom: f32,
  // Distance of the parameter's path from the cardioid; 1 is exactly on the boundary.
  // @range(0.97, 1.12) default(1.025) label("Path")
  path: f32,
  // @range(32, 200) default(96) step(1) label("Detail")
  detail: f32,
  // @range(0, 1) default(0.5) label("Banding")
  bands: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let a = TAU * fract(frame.time / 12.0) + 2.3;
  let c = params.path * (0.5 * vec2f(cos(a), sin(a)) - 0.25 * vec2f(cos(2.0 * a), sin(2.0 * a)));
  let scale = 3.0 / (params.zoom * 1.12);
  var z = rot2(aspect_uv(px), -0.18) * scale;
  var dz = vec2f(1.0, 0.0);
  let limit = i32(params.detail);
  var n = 0;
  var m2 = dot(z, z);
  var trap = 10.0;
  for (var i = 0; i < limit; i++) {
    if (m2 > 256.0) { break; }
    dz = 2.0 * vec2f(z.x * dz.x - z.y * dz.y, z.x * dz.y + z.y * dz.x);
    z = vec2f(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + c;
    m2 = dot(z, z);
    trap = min(trap, m2);
    n = i + 1;
  }

  let outline = mix(params.edge, params.spark, 0.5);
  let inside = mix(params.deep, params.field, 0.45 * smoothstep(0.0, 0.5, sqrt(trap)));
  var col = inside;
  if (m2 > 256.0) {
    // Distance to the set, in pixels: colouring by it keeps the filaments from aliasing.
    let dist = 0.25 * sqrt(m2 / max(dot(dz, dz), 1e-12)) * log(m2);
    let dpx = dist * min(frame.resolution.x, frame.resolution.y) / scale;
    let smooth_n = f32(n) - log2(log2(m2) * 0.5) + 3.0;
    let ring = 0.5 + 0.5 * cos(smooth_n * 0.75);
    // Bands fade where they would be finer than a pixel.
    let calm = smoothstep(1.0, 6.0, dpx);
    col = mix(params.deep, params.field, exp(-dpx * 0.028));
    col = mix(col, params.edge, exp(-dpx * 0.2));
    col = mix(col, params.spark, 0.9 * exp(-dpx * 1.1));
    col *= 1.0 + params.bands * calm * (ring - 0.5) * 0.45;
    // Unresolved boundary pixels share one tone so the outline stays crisp.
    col = mix(outline, col, smoothstep(0.0, 0.5, dpx));
    // Slow escapers shade into the interior tone. Without this a dust set flickers
    // between outline and interior from one pixel to the next.
    col = mix(col, inside, smoothstep(0.35, 1.0, smooth_n / params.detail));
  }
  col += grain(px, 0.012);
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
