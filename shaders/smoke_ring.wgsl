// @shader name("Smoke Ring") tags(animated)
// @about("A turbulent ring of smoke rolling in place, lit from inside against the dark.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#07070c) label("Ground")
  ground: vec3f,
  // @color default(#a3aecd) label("Smoke")
  smoke: vec3f,
  // @color default(#ff8a47) label("Inner light")
  glow: vec3f,
  // @range(0.18, 0.38) default(0.32) label("Radius")
  radius: f32,
  // @range(0.045, 0.1) default(0.07) label("Thickness")
  thickness: f32,
  // @range(0, 1) default(0.6) label("Turbulence")
  turbulence: f32,
  // @range(0, 1) default(0.4) label("Tilt")
  tilt: f32,
  // @range(0.5, 2) default(1) label("Density")
  density: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let phase = fract(frame.time / 8.0);
  let lap = vec2f(cos(TAU * phase), sin(TAU * phase));
  let thick = params.thickness;
  let flat_at = vec2f(p.x, p.y / cos(params.tilt));
  // One full turn per period.
  let spun = rot2(flat_at, -TAU * phase);
  let off_ring = length(flat_at) - params.radius;

  var c = params.ground * (1.2 - 0.7 * dot(p, p));
  c += params.glow * 0.13 * exp(-off_ring * off_ring / (7.0 * thick * thick));

  var lit = vec3f(0.0);
  var through = 1.0;
  if (abs(off_ring) < 5.0 * thick) {
    let side = 0.6 + 0.4 * dot(flat_at, vec2f(-0.6, 0.8)) / max(length(flat_at), 0.0001);
    // Three sheets of smoke at slightly different radii stand in for a volume.
    for (var i = 0; i < 3; i++) {
      let layer = f32(i);
      let warp = vec2f(
        gnoise3(vec3f(spun * 6.0 + 0.45 * lap, layer * 7.0 + 0.3)),
        gnoise3(vec3f(spun * 6.0 + 0.45 * vec2f(-lap.y, lap.x), layer * 7.0 + 3.6)));
      let at = spun + warp * thick * 1.5 * params.turbulence;
      let len = max(length(at), 0.0001);
      let d = (len - params.radius - (layer - 1.0) * thick * 0.3) / thick;
      // Sampled by direction and depth, so the filaments stretch along the ring.
      let strand = gnoise3(vec3f(at / len * 3.2 + warp.yx * 1.2 + 0.35 * lap, d * 1.6 + layer * 5.0));
      let body = exp(-1.25 * d * d) * clamp(0.7 + strand * 2.2 * params.turbulence, 0.2, 1.5);
      let a = 1.0 - exp(-body * params.density * 1.1);
      let heat = exp(-1.6 * (d + 0.6) * (d + 0.6));
      var tone = params.smoke * side * clamp(0.75 + strand * 1.4, 0.25, 1.3);
      tone += params.glow * heat * (1.15 + strand * 1.6);
      lit += tone * a * through;
      through *= 1.0 - a;
    }
  }
  c = c * through + lit;
  c = c / (1.0 + 0.15 * c);
  c += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
