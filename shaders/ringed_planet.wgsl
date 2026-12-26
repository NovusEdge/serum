// @shader name("Ringed Planet") tags(animated)
// @about("A banded gas giant turning under a tilted ring system, lit from one side.")
// @serum tier(showpiece) category(showpiece) period(16)
struct Params {
  // @color default(#ecd9b4) label("Pale bands")
  pale: vec3f,
  // @color default(#a9683f) label("Dark bands")
  dark: vec3f,
  // @color default(#cdbb9c) label("Rings")
  ring: vec3f,
  // @range(3, 14) default(8) label("Band count")
  bands: f32,
  // @range(0.12, 0.7) default(0.36) label("Ring opening")
  opening: f32,
  // @range(-0.8, 0.8) default(0.28) label("Roll")
  roll: f32,
  // @range(-1.3, 1.3) default(-0.95) label("Sun angle")
  sun: f32,
  // @range(0, 1) default(0.35) label("Stars")
  stars: f32,
}

const RADIUS: f32 = 0.25;

// Ring opacity at a radius given in planet radii. `blur` is one pixel in the same units.
fn ring_density(r: f32, blur: f32) -> f32 {
  let inside = smoothstep(1.28 - blur, 1.36 + blur, r) * (1.0 - smoothstep(2.3 - blur, 2.36 + blur, r));
  if (inside <= 0.0) {
    return 0.0;
  }
  let ringlets = 0.65 * vnoise(vec2f(r * 9.0, 0.5)) + 0.35 * vnoise(vec2f(r * 23.0, 7.5));
  let division = smoothstep(0.025, 0.025 + blur, abs(r - 1.95));
  let inner = mix(0.35, 1.0, smoothstep(1.45, 1.65, r));
  return inside * inner * (0.15 + 0.85 * division) * clamp(0.3 + 0.9 * ringlets, 0.0, 1.0);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = rot2(aspect_uv(px), -params.roll);
  let e = 1.0 / min(frame.resolution.x, frame.resolution.y);
  let t = fract(frame.time / 16.0);
  let light = normalize(vec3f(sin(params.sun), 0.32, cos(params.sun)));
  let si = params.opening;
  let ci = sqrt(1.0 - si * si);
  let axis = vec3f(0.0, ci, si);

  var c = vec3f(0.0);
  let star_cell = floor(px / 3.0);
  let star = hash32(star_cell);
  if (star.x > 0.985) {
    let at = (star_cell + 0.5) * 3.0;
    c = vec3f(params.stars * star.y * star.y * max(1.0 - 0.6 * length(px - at), 0.0));
  }

  let rr = length(p);
  let disc = clamp((RADIUS - rr) / e + 0.5, 0.0, 1.0);
  let z = sqrt(max(RADIUS * RADIUS - rr * rr, 0.0));
  if (disc > 0.0) {
    let s = vec3f(p, z);
    let normal = s / length(s);
    let lat = dot(normal, axis);
    let flat_z = dot(normal, vec3f(0.0, -si, ci));
    // Turning the sample point about the axis spins the surface once per loop.
    let spun = rot2(vec2f(normal.x, flat_z), TAU * t);
    let q = vec3f(spun.x, lat, spun.y);
    let warp = gnoise3(q * vec3f(3.0, 9.0, 3.0));
    let storm = gnoise3(q * vec3f(7.0, 18.0, 7.0) + vec3f(11.0));
    let y = lat * params.bands + 0.35 * warp + 0.1 * storm;
    let wave = 0.5 + 0.3 * sin(y * 3.1) + 0.2 * sin(y * 7.3 + 1.7);
    var surface = mix_oklab(params.dark, params.pale, smoothstep(0.2, 0.8, wave));
    surface *= 0.94 + 0.18 * storm;
    surface = mix(surface, params.dark * 0.6, smoothstep(0.65, 1.0, abs(lat)));
    let day = smoothstep(-0.08, 0.75, dot(normal, light));
    var shadow = 1.0;
    let rise = dot(light, axis);
    let travel = -lat * RADIUS / rise;
    if (travel > 0.0) {
      let hit = s + travel * light;
      shadow = 1.0 - 0.8 * ring_density(length(hit) / RADIUS, 0.05);
    }
    let limb = 0.55 + 0.45 * sqrt(z / RADIUS);
    let body = surface * (0.025 + day * shadow * limb);
    c = mix(c, body, disc);
  }

  // The ring lies in the plane through the centre with normal `axis`.
  let ring_z = -p.y * ci / si;
  let r = length(vec2f(p.x, p.y / si)) / RADIUS;
  if (r > 1.2 && r < 2.45 && (ring_z > z || disc < 1.0)) {
    // One pixel in ring radii is e * |grad r|: widest along the foreshortened axis and
    // narrowest at the tips of the ellipse, which a single worst-case blur left soft.
    let footprint = e * length(vec2f(p.x, p.y / (si * si))) / (RADIUS * RADIUS * r);
    var density = ring_density(r, footprint);
    // Behind the planet only the part outside the disc shows.
    if (ring_z <= z) {
      density *= 1.0 - disc;
    }
    let q = vec3f(p, ring_z);
    let along = dot(q, light);
    var shadow = 1.0;
    if (along < 0.0) {
      shadow = 0.08 + 0.92 * smoothstep(RADIUS - 0.006, RADIUS + 0.006, length(q - along * light));
    }
    let tint = mix(params.ring * vec3f(0.72, 0.62, 0.55), params.ring * 1.08, smoothstep(1.45, 1.9, r));
    c = mix(c, tint * shadow, density * 0.95);
  }

  c += vec3f((ign(px) - 0.5) / 255.0);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
