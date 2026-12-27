// @shader name("Smoke Ring") tags(animated)
// @about("A turbulent ring of smoke rolling in place, lit from inside against the dark.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#07070c) label("Ground")
  ground: vec3f,
  // @color default(#8d97b8) label("Smoke")
  smoke: vec3f,
  // @color default(#ff7a3d) label("Inner light")
  glow: vec3f,
  // @range(0.2, 0.36) default(0.29) label("Radius")
  radius: f32,
  // @range(0.05, 0.13) default(0.085) label("Thickness")
  thickness: f32,
  // @range(0, 1) default(0.7) label("Turbulence")
  turbulence: f32,
  // @range(0, 1.1) default(0.55) label("Tilt")
  tilt: f32,
  // @range(0.4, 2) default(1) label("Density")
  density: f32,
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let phase = fract(frame.time / 8.0);
  let thick = params.thickness;
  // How far off the circle the turbulence can carry smoke.
  let shell = thick * (1.7 + 0.9 * params.turbulence);

  var c = params.ground * (1.2 - 0.7 * dot(p, p));
  let off_ring = length(p) - params.radius;
  c += params.glow * 0.09 * exp(-off_ring * off_ring / (6.0 * thick * thick));

  // The slab the tilted ring lives in, along the view ray.
  let cos_t = cos(params.tilt);
  let sin_t = sin(params.tilt);
  let mid = -p.y * sin_t / cos_t;
  let half_depth = min(shell / cos_t, params.radius * sin_t + shell);
  let depth = 2.0 * half_depth;
  let step_len = depth / 22.0;
  let jitter = ign(px);

  var through = 1.0;
  var lit = vec3f(0.0);
  if (length(p) < params.radius + shell + 0.05) {
    for (var i = 0; i < 22; i++) {
      let z = mid - half_depth +(f32(i) + jitter) * step_len;
      // Ring space: the circle lies in xy, `out_of` is its axis.
      let flat_at = vec2f(p.x, p.y * cos_t + z * sin_t);
      let out_of = z * cos_t - p.y * sin_t;
      let r = length(flat_at);
      let cross_at = vec2f(r - params.radius, out_of);
      let core = length(cross_at);
      if (core > shell) { continue; }
      let around = atan2(flat_at.y, flat_at.x);
      // Whole turns per period: the ring spins while its cross-section rolls inward.
      let spin = around - TAU * phase;
      let roll = rot2(cross_at / thick, TAU * phase + 2.0 * spin);
      let seed = vec3f(cos(spin), sin(spin), 0.0) * (params.radius / thick * 0.75) + vec3f(roll.x * 0.8, 0.0, roll.y * 0.8);
      let big = gnoise3(seed);
      let small = vnoise(roll * 2.3 + seed.xy * 1.7 + big * 2.0) - 0.5;
      let churn = big * 0.9 + small * 0.6;
      let dense = smoothstep(0.0, 0.85, 1.0 - core / thick + churn * 2.0 * params.turbulence);
      if (dense <= 0.0) { continue; }
      let a = 1.0 - exp(-dense * params.density * 26.0 * step_len);
      // Lit from the inner edge of the tube outward, with thin smoke catching more.
      let heat = exp(-length(cross_at + vec2f(thick * 0.55, 0.0)) / (thick * 0.75));
      let side = 0.55 + 0.45 * sin(around + 2.2);
      var tone = params.smoke * (0.12 + 0.55 * side * clamp(0.6 + small * 1.8, 0.0, 1.2));
      tone += params.glow * heat * (1.6 + small * 2.0);
      lit += tone * a * through;
      through *= 1.0 - a;
      if (through < 0.03) { break; }
    }
  }
  c = c * through + lit;
  c = c / (1.0 + 0.15 * c);
  c += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
