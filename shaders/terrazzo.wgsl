// @shader name("Terrazzo")
// @about("Chips of coloured stone set in pale cement, for empty states and section fills.")
// @serum tier(useful) category(texture)
struct Params {
  // @color default(#e8e2d8) label("Cement")
  cement: vec3f,
  // @color default(#b9674f) label("Stone one")
  first: vec3f,
  // @color default(#5f7d78) label("Stone two")
  second: vec3f,
  // @color default(#d2a755) label("Stone three")
  third: vec3f,
  // @color default(#46423f) label("Dark stone")
  dark: vec3f,
  // @range(20, 120) default(46) unit("px") label("Chip size")
  size: f32,
  // @range(0, 1) default(0.7) label("Chip density")
  density: f32,
  // @range(0, 1) default(0.5) label("Stone mottling")
  mottle: f32,
  // @int @range(0, 100) default(7) label("Seed")
  seed: u32,
}

// The two nearest chips at q (cell units): x = nearest signed distance, y = runner-up,
// z = the nearest chip's random number.
fn chips(q: vec2f, salt: f32, fill: f32) -> vec3f {
  let cell = floor(q);
  var best = vec3f(9.0, 9.0, 0.0);
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      let id = cell + vec2f(f32(i), f32(j));
      let k = hash32(id + vec2f(salt + 91.0, 13.0));
      if (k.x > fill) { continue; }
      let h = hash32(id + vec2f(salt, salt * 1.7));
      let d = rot2(q - id - 0.2 - 0.6 * h.xy, h.z * TAU);
      // Radius stays under one cell so a 3x3 search finds every chip.
      let r = 0.18 + 0.4 * k.y * k.y;
      let e = d * vec2f(1.0, 1.0 + 0.6 * k.z);
      var sd = -9.0;
      // Unevenly set facets make each chip a broken, angular shard.
      for (var n = 0; n < 5; n++) {
        let a = f32(n) * TAU / 5.0 + 0.9 * (fract(k.z * f32(n + 3) * 7.31) - 0.5);
        let reach = r * (0.62 + 0.38 * fract(k.y * f32(n + 2) * 5.17));
        sd = max(sd, dot(e, vec2f(cos(a), sin(a))) - reach);
      }
      if (sd < best.x) {
        best = vec3f(sd, best.x, fract(h.x * 13.1 + k.z * 7.7));
      } else if (sd < best.y) {
        best.y = sd;
      }
    }
  }
  return best;
}

fn stone(r: f32) -> vec3f {
  var c = params.dark;
  if (r < 0.3) { c = params.first; }
  else if (r < 0.55) { c = params.second; }
  else if (r < 0.75) { c = params.third; }
  else if (r < 0.87) { c = mix(params.cement, params.dark, 0.35); }
  return c * (0.86 + 0.28 * fract(r * 4.0));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = (px - 0.5 * frame.resolution) / frame.dpr;
  let s = f32(params.seed) * 17.0;
  var c = params.cement * (1.0 + 0.05 * gnoise(p / 60.0));
  let grit = vnoise(p / 2.2 + s);
  c = mix(c, params.dark, 0.35 * smoothstep(0.72, 0.9, grit) * params.density);
  // Warped lookup so the colour cells do not show as squares.
  let jumble = p + 9.0 * vec2f(gnoise(p / 7.0), gnoise(p / 7.0 + 23.0));
  let speck = stone(hash12(floor(jumble / 9.0) + s));
  c = mix(c, speck, 0.35 * smoothstep(0.7, 0.85, vnoise(p / 3.5 + 40.0 + s)) * params.density);
  let tone = 1.0 + params.mottle * (0.22 * gnoise(p / 4.0) + 0.12 * gnoise(p / 13.0 + 7.0));
  // Small chips first, large ones over them.
  for (var layer = 0; layer < 2; layer++) {
    let big = f32(layer);
    let cells = params.size * (0.38 + 0.62 * big);
    let hit = chips(p / cells + 0.37 * big, s + 53.0 * big, 0.25 + 0.7 * params.density);
    // Where two chips would overlap, keep a seam of cement between them.
    let sd = max(hit.x, 0.05 - 0.5 * (hit.y - hit.x)) * cells;
    let cover = 1.0 - smoothstep(-0.7, 0.7, sd);
    c = mix(c, stone(hit.z) * tone, cover);
  }
  c += vec3f(grain(px, 0.02));
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
