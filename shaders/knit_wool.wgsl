// @shader name("Knit Wool")
// @about("Close-up stockinette knit: columns of soft V stitches with twisted yarn and stray fibres.")
// @serum tier(useful) category(texture)
struct Params {
  // @color default(#a8574a) label("Wool")
  wool: vec3f,
  // @range(14, 64) default(30) unit("px") label("Stitch size")
  stitch: f32,
  // @range(0, 1) default(0.5) label("Ply twist")
  twist: f32,
  // @range(0, 1) default(0.5) label("Fuzz")
  fuzz: f32,
  // @range(0, 1) default(0.4) label("Tension variation")
  tension: f32,
  // @range(0, 1) default(0.6) label("Depth")
  depth: f32,
  // @range(0, 1) default(0.35) label("Heather")
  heather: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let size = params.stitch * frame.dpr;
  var u = px / size;
  u += (vec2f(vnoise(u * 0.45), vnoise(u * 0.45 + 19.0)) - 0.5) * 0.22 * params.tension;
  // Fibres break up the yarn outline.
  u += (vec2f(vnoise(u * 17.0), vnoise(u * 17.0 + 7.0)) - 0.5) * 0.07 * params.fuzz;
  let row_h = 0.74;
  let base = floor(u / vec2f(1.0, row_h));

  var best = -1.0;
  var under = -1.0;
  var height = 0.0;
  var across = 0.0;
  var along = 0.0;
  var yarn = vec2f(0.0);
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      let cell = base + vec2f(f32(i), f32(j));
      let jit = (hash32(cell) - 0.5) * params.tension;
      let d = u - (cell + 0.5) * vec2f(1.0, row_h) - jit.xy * 0.09;
      let side = select(1.0, -1.0, d.x < 0.0);
      // Folding x onto one side mirrors a single leg into the V.
      let m = vec2f(abs(d.x) - 0.235, d.y);
      // y is down here, so negative y points each leg up and outward: a V, not an inverted one.
      let axis = normalize(vec2f(0.42 + 0.08 * jit.z, -1.0));
      let a = dot(m, axis);
      let b = dot(m, vec2f(-axis.y, axis.x));
      let e = vec2f(a / 0.64, b / (0.235 + 0.04 * jit.x));
      let r2 = dot(e, e);
      if (r2 < 1.0) {
        let h = sqrt(1.0 - r2);
        // The upper end of each leg tucks under the stitch above.
        let z = h - 0.45 * a;
        if (z > best) {
          under = best;
          best = z;
          height = h;
          across = e.y;
          along = a;
          yarn = cell * 2.0 + vec2f(side, 0.0);
        } else {
          under = max(under, z);
        }
      }
    }
  }

  let gap = params.wool * 0.3;
  // Where one strand barely clears the one beneath it the two meet in a crease; shading it
  // is what separates the legs of a stitch, since overlapping strands leave no gap there.
  let crease = 1.0 - smoothstep(0.0, 0.42, best - under);
  let lit = 0.84 + params.depth * (0.55 * height - 0.33 - 0.2 * across - 0.22 * along - 0.4 * crease);
  let ply = sin(along * 17.0 + across * 3.4) * 0.11 * params.twist;
  let fleck = (vnoise(u * 9.0 + yarn * 3.7) - 0.5) * 0.45 * params.heather;
  let hair = (vnoise(vec2f(u.x * 21.0 + u.y * 9.0, u.y * 6.0)) - 0.5) * 0.2 * params.fuzz;
  let dye = (hash12(yarn) - 0.5) * 0.07 * params.tension;
  var c = params.wool * (lit + ply + dye + hair) + fleck * (params.wool * 0.5 + 0.12);
  c = mix(gap, c, smoothstep(0.0, 0.45, height));
  c += grain(px, 0.025);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
