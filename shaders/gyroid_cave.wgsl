// @shader name("Gyroid Cave") tags(animated)
// @about("Gliding through a glowing gyroid lattice in fog.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#1b2a4a) label("Rock")
  rock: vec3f,
  // @color default(#3ff2d0) label("Glow")
  glow: vec3f,
  // @color default(#070b1a) label("Fog")
  fog: vec3f,
  // Capped so the camera at full sway never enters a wall.
  // @range(-0.4, 0.6) default(-0.3) label("Wall thickness")
  thickness: f32,
  // @range(0.05, 0.4) default(0.11) label("Fog density")
  density: f32,
  // @range(0.02, 0.3) default(0.09) label("Vein width")
  vein: f32,
  // @range(0, 2) default(1) label("Glow strength")
  strength: f32,
  // @range(0, 1) default(0.5) label("Camera sway")
  sway: f32,
}

fn gyroid(p: vec3f) -> f32 {
  return dot(sin(p), cos(p.yzx));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  // The gyroid is exactly 1 along (PI/2, 0, z), so this line stays in open space,
  // and one TAU of travel in z is one lattice period.
  let wobble = 0.15 * params.sway * vec2f(sin(TAU * t), sin(2.0 * TAU * t));
  let ro = vec3f(0.5 * PI + wobble.x, wobble.y, TAU * t);
  let turned = rot2(p, 0.5 * params.sway * sin(TAU * t));
  let rd = normalize(vec3f(turned + 0.3 * wobble, 0.75));

  var dist = 0.05;
  var halo = 0.0;
  var hit = false;
  var steps = 0.0;
  for (var i = 0; i < 60; i++) {
    let q = ro + rd * dist;
    // The field's gradient reaches about 1.7, so scale it down to a safe step.
    let d = (gyroid(q) - params.thickness) * 0.65;
    if (d < 0.004 * dist) {
      hit = true;
      break;
    }
    halo += exp(-6.0 * d) * exp(-params.density * dist);
    dist += d;
    steps += 1.0;
    if (dist > 24.0) {
      break;
    }
  }

  let haze = exp(-params.density * dist);
  var col = params.fog;
  if (hit) {
    let q = ro + rd * dist;
    let s = sin(q);
    let c = cos(q);
    let n = normalize(c * c.yzx - s * s.zxy);
    let facing = max(dot(n, -rd), 0.0);
    let seam = abs(dot(c, s.yzx));
    let line = 1.0 - smoothstep(params.vein * 0.5, params.vein * 1.8, seam);
    // Integer multiples of z and t keep the travelling pulse periodic.
    let pulse = 0.65 + 0.35 * cos(q.z * 2.0 + q.x + q.y - 3.0 * TAU * t);
    // A fixed key light from above models the tubes; the headlight term alone lit every
    // wall the same flat tone.
    let key = 0.5 + 0.5 * dot(n, normalize(vec3f(0.35, 0.8, -0.45)));
    // Rays that crawled along a wall took many steps, which marks creases and grazing rims.
    let crease = 1.0 - steps / 60.0;
    let lit = (0.12 + 0.55 * facing * facing + 1.1 * key * key) * crease;
    let surface = params.rock * lit
      + params.glow * (0.3 * pow(1.0 - facing, 3.0) + params.strength * line * pulse);
    col = mix(params.fog, surface, haze);
  }
  col += params.glow * params.strength * halo * 0.018;
  col *= 1.0 - 0.35 * dot(p, p);
  col += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
