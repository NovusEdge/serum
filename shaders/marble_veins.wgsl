// @shader name("Marble Veins")
// @about("Polished white marble with branching grey and gold veins and a soft translucent depth.")
// @serum tier(useful) category(texture)
struct Params {
  // @color default(#e8e6e1) label("Stone")
  stone: vec3f,
  // @color default(#6f7580) label("Grey vein")
  vein: vec3f,
  // @color default(#b8903f) label("Gold vein")
  gold: vec3f,
  // @range(1, 6) default(2.4) label("Vein scale")
  scale: f32,
  // @range(0, 1) default(0.6) label("Turbulence")
  turbulence: f32,
  // @range(0, 1) default(0.8) label("Gold")
  gilding: f32,
  // @range(0, 1) default(0.5) label("Translucency")
  depth: f32,
  // @range(0, 64) default(20) @int label("Quarry block")
  block: f32,
}

fn warp(q: vec2f) -> vec2f {
  let a = vec2f(fbm(q * 0.9, 4), fbm(q * 0.9 + vec2f(5.2, 1.3), 4)) - 0.5;
  let b = vec2f(vnoise(q * 4.0 + 9.0), vnoise(q * 4.0 + 23.0)) - 0.5;
  let jag = vec2f(gnoise(q * 11.0 + 3.0), gnoise(q * 11.0 + 67.0));
  return q + params.turbulence * (1.3 * a + 0.22 * b + 0.045 * jag);
}

// x = main diagonal veins, y = the finer network that branches between them.
// Both are zero along a vein.
fn fields(q: vec2f) -> vec2f {
  let w = warp(q);
  let main_vein = sin(dot(w, vec2f(0.55, 0.84)) * 2.3 + 1.6 * gnoise(w * 0.7 + 3.0));
  // Stretched along the main veins so branches leave them at a shallow angle.
  let along = dot(w, vec2f(0.84, -0.55));
  let across = dot(w, vec2f(0.55, 0.84));
  let branch = gnoise(vec2f(along * 0.8 + across * 0.5, across * 2.4 - along * 0.5) + 31.0);
  return vec2f(main_vein, branch);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let unit = params.scale / frame.resolution.y;
  let q = aspect_uv(px) * params.scale + vec2f(params.block * 7.31, params.block * 3.77);

  // Dividing each field by its own slope gives vein widths in q units, however the warp stretches it.
  let e = 0.75 * unit;
  let f = fields(q);
  let fx = fields(q + vec2f(e, 0.0));
  let fy = fields(q + vec2f(0.0, e));
  let d_main = abs(f.x) / max(length(vec2f(fx.x - f.x, fy.x - f.x)) / e, 0.3);
  let d_branch = abs(f.y) / max(length(vec2f(fx.y - f.y, fy.y - f.y)) / e, 0.3);

  let w = warp(q);
  let cloud = fbm(w * 1.4 + 11.0, 4);
  var c = params.stone * (1.0 - params.depth * 0.22 * (cloud - 0.45));
  // Deeper veins show through the surface as broad soft shadows.
  let under = abs(gnoise(w * 1.1 + 61.0));
  c = mix(c, params.vein, params.depth * 0.22 * (1.0 - smoothstep(0.0, 0.3, under)));
  let lit = fbm(q * 0.6 + 47.0, 3);
  c += params.depth * 0.12 * (lit - 0.5);

  let swell = vnoise(q * 1.7 + 13.0);
  let halo = exp(-d_main / (0.05 + 0.09 * swell));
  c = mix(c, params.vein, halo * 0.3);
  let core_width = 0.002 + 0.06 * swell * swell * swell;
  let core = 1.0 - smoothstep(core_width * 0.4 - unit, core_width * 1.6 + unit, d_main);
  c = mix(c, params.vein * 0.85, core * (0.35 + 0.55 * vnoise(q * 9.0)));

  let present = smoothstep(0.5, 0.85, vnoise(q * 1.3 + 71.0) + 0.4 * halo);
  let hair = 1.0 - smoothstep(0.0, 0.004 + 0.8 * unit, d_branch);
  c = mix(c, params.vein, hair * present * 0.6);

  // Gold follows stretches of the main veins, offset slightly to one side.
  let seam = smoothstep(0.5, 0.68, vnoise(q * 0.9 + 91.0));
  let off = abs(d_main - core_width - 0.008);
  let thread_width = 0.006 + 0.007 * vnoise(q * 6.0 + 5.0);
  let thread = 1.0 - smoothstep(thread_width - unit, thread_width + unit, off);
  let sheen = 0.8 + 0.5 * vnoise(q * 14.0);
  c = mix(c, params.gold * sheen, thread * seam * params.gilding);

  c += grain(px, 0.012);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
