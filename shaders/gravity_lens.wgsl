// @shader name("Gravity Lens") tags(animated)
// @about("A black hole bending glowing rings and a checker floor; the pointer drags it across the scene.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#070817) label("Sky")
  sky: vec3f,
  // @color default(#ffb45e) label("Rings")
  rings: vec3f,
  // @color default(#35507f) label("Floor")
  floor_tint: vec3f,
  // @range(0.06, 0.2) default(0.12) label("Mass")
  mass: f32,
  // @range(3, 12) default(7) label("Ring density")
  density: f32,
  // @range(0, 2) default(1) label("Disc glow")
  glow: f32,
  // Whole steps per 8 s period, so rings, floor and disc all loop without a seam.
  // @range(0, 3) default(1) label("Speed") @int
  speed: u32,
}

// Where the rings are centred. Off the middle of the view, so the hole bends them even
// when the pointer rests at the centre.
const RING_CENTRE = vec2f(0.3, 0.1);

// The undistorted scene: what a ray would see at `s` with no hole in the way. `squeeze` is
// how many times the lens has shrunk the scene here; detail fades as it nears pixel size.
fn scene(s: vec2f, t: f32, squeeze: f32) -> vec3f {
  let horizon = -0.08;
  var col = params.sky * (1.0 + 0.8 * exp(-9.0 * abs(s.y - horizon)));

  if (s.y < horizon) {
    let depth = 0.55 / (horizon - s.y);
    // The checker repeats every 2 cells, so an even shift per period is seamless.
    let cell = vec2f(s.x * depth * 3.0, depth * 3.0 + 2.0 * t);
    // Fade to the mean tone before cells get smaller than pixels.
    let footprint = squeeze * 3.0 * depth * depth / (0.55 * min(frame.resolution.x, frame.resolution.y));
    let contrast = 1.0 - smoothstep(0.15, 0.7, footprint);
    let wave = sin(PI * cell.x) * sin(PI * cell.y);
    let check = 0.5 + 0.5 * contrast * clamp(wave * 6.0, -1.0, 1.0);
    let ground = params.floor_tint * (0.2 + 0.95 * check);
    col = mix(col, ground, exp(-0.16 * depth));
  } else {
    let id = floor(s * 38.0);
    let h = hash22(id);
    let at = fract(s * 38.0) - 0.2 - 0.6 * h;
    let star = step(0.93, hash12(id + 71.0)) * (1.0 - smoothstep(0.04, 0.16, length(at)));
    col += vec3f(0.8, 0.85, 1.0) * star * (0.35 + 0.65 * h.x) / squeeze;
  }

  let r = length(s - RING_CENTRE);
  let phase = fract(r * params.density - t);
  let off = abs(phase - 0.5) / params.density;
  // A squeezed line widens to stay a pixel across and dims to match, then melts into an
  // even glow of the same mean brightness once neighbouring rings would touch.
  let blur = (squeeze - 1.0) / min(frame.resolution.x, frame.resolution.y);
  let line = (1.0 - smoothstep(0.004, 0.011 + blur, off)) * 0.011 / (0.011 + blur);
  let bloom = exp(-off * 90.0);
  let crowded = smoothstep(0.15, 0.5, blur * params.density);
  let fade = smoothstep(0.04, 0.14, r) * exp(-1.1 * r);
  col += params.rings * mix(1.1 * line + 0.3 * bloom, 0.023 * params.density, crowded) * fade;
  return col;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0) * f32(params.speed);
  let p = aspect_uv(px);
  let hole = aspect_uv(frame.pointer * frame.resolution);
  let d = p - hole;
  let r = max(length(d), 0.001);
  let einstein = params.mass;
  let shadow = 0.18 * einstein;
  let pixel = 1.0 / min(frame.resolution.x, frame.resolution.y);

  // Point-mass pull of einstein^2 / r, faded with distance so the far scene stays straight.
  let reach = 3.0 * einstein;
  let pull = einstein * einstein / (r * r) / (1.0 + r * r / (reach * reach));
  // Radial stretch of the lens map r -> r * (1 - pull), the most it shrinks the scene.
  let span = reach * reach + r * r;
  let squeeze = 1.0 + einstein * einstein * reach * reach * (reach * reach + 3.0 * r * r) / (r * r * span * span);
  var col = scene(p - d * pull, t, squeeze);
  // Light piles up near the Einstein radius and is swallowed close to the hole, which also
  // hides the aliasing where the image is compressed hardest.
  col *= 1.0 + 0.3 * exp(-abs(r - einstein) * 28.0);
  col *= smoothstep(shadow, shadow * 3.0, r);

  // A small accretion disc seen nearly edge on, brighter on the approaching side.
  let q = rot2(d, -0.22);
  let e = vec2f(q.x, q.y * 4.2);
  let er = length(e) / shadow;
  let angle = atan2(e.y, e.x);
  let band = smoothstep(1.3, 1.9, er) * (1.0 - smoothstep(2.2, 4.8, er));
  let swirl = 0.7 + 0.3 * sin(3.0 * angle + 4.0 * er - TAU * t) * sin(5.0 * angle - 2.0 * er - TAU * t);
  // The far half of the disc is hidden by the shadow; the near half crosses in front.
  let outside = smoothstep(shadow - pixel, shadow + pixel, r);
  let in_front = max(1.0 - step(0.0, q.y), outside);
  let doppler = 1.0 - 0.6 * q.x / max(length(q), 0.001);
  let hot = mix(params.rings, vec3f(1.0, 0.96, 0.9), exp(-1.2 * abs(er - 1.8)));
  col += hot * band * swirl * doppler * in_front * params.glow * 0.6;

  let rim = (r - shadow - 1.5 * pixel) / (0.0015 + pixel);
  let photon = 1.6 * exp(-rim * rim) + 0.25 * exp(-abs(r - shadow) * 70.0);
  col += mix(params.rings, vec3f(1.0), 0.7) * photon * params.glow * outside;

  col = col / (1.0 + 0.18 * col);
  col *= 1.0 - 0.3 * dot(p, p);
  col += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
