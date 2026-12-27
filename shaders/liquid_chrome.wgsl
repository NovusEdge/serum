// @shader name("Liquid Chrome") tags(animated)
// @about("A wobbling drop of mirror-polished metal that dents where the pointer presses it.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#101218) label("Backdrop")
  backdrop: vec3f,
  // @color default(#dfe5ee) label("Metal")
  metal: vec3f,
  // @color default(#ff9a62) label("Warm reflection")
  warm: vec3f,
  // @color default(#5d8cff) label("Cool reflection")
  cool: vec3f,
  // @range(0.2, 0.42) default(0.34) label("Size")
  size: f32,
  // @range(0, 1) default(0.55) label("Wobble")
  wobble: f32,
  // @range(0, 1) default(0.5) label("Ripples")
  ripples: f32,
  // @range(0, 1) default(0.65) label("Push")
  push: f32,
}

// Surface height at `p`, and how far `p` lies outside the silhouette (negative inside).
fn surface(p: vec2f, m: vec2f, lap: vec2f) -> vec2f {
  let away = p - m;
  let press = exp(-dot(away, away) / (0.34 * params.size * params.size));
  // Sampling closer to the pointer moves the metal away from it; below 1 the map never folds.
  let q = p - away * 0.45 * params.push * press;
  let swell = gnoise3(vec3f(q * 3.2 + 0.7 * lap, 0.4));
  let lobe = gnoise3(vec3f(q * 5.5 - 0.6 * lap.yx, 3.7));
  let radius = params.size * (1.0 + params.wobble * (0.55 * swell + 0.22 * lobe));
  let f = length(q) / radius;
  let dome = sqrt(max(1.0 - f * f, 0.0));
  let ripple = gnoise3(vec3f(q * 7.0 + 0.55 * lap, 8.2));
  var z = dome * radius * 0.8 + ripple * 0.06 * params.ripples * min(dome * 2.0, 1.0);
  z -= params.push * 0.42 * params.size * press * dome;
  return vec2f(z, length(q) - radius);
}

// A studio seen in a mirror: softbox above, dark horizon, lit warm floor.
// `soft` widens every edge where the surface turns fast, or thin bands alias.
fn studio(r: vec3f, soft: f32) -> vec3f {
  let y = r.y + 0.08 * r.x * r.x;
  let sky = mix(vec3f(0.95), params.cool * 0.45, smoothstep(0.2, 0.85, y));
  var ground = mix(params.warm * 0.3, params.warm * 1.15, smoothstep(0.08, 0.4, -y));
  ground = mix(ground, params.warm * 0.35, smoothstep(0.6, 0.95, -y));
  let bounce = smoothstep(0.38 - soft, 0.46 + soft, -y) * (1.0 - smoothstep(0.54 - soft, 0.62 + soft, -y))
    * (1.0 - smoothstep(0.3, 0.6 + soft, abs(r.x - 0.2)));
  ground = mix(ground, mix(params.warm, vec3f(1.0), 0.7), bounce);
  var c = mix(ground, sky, smoothstep(-soft, soft, y));
  let horizon = smoothstep(-0.1 - soft, 0.02, y) * (1.0 - smoothstep(0.06, 0.2 + soft, y));
  c = mix(c, params.warm * 0.08, horizon * 0.92);
  let box = smoothstep(0.44 - soft, 0.44 + soft, y) * (1.0 - smoothstep(0.64 - soft, 0.64 + soft, y))
    * (1.0 - smoothstep(0.5 - soft, 0.5 + soft, abs(r.x + 0.15)));
  c = mix(c, vec3f(1.15), box);
  let strip = smoothstep(0.68 - soft, 0.68 + soft, r.x) * (1.0 - smoothstep(0.82 - soft, 0.82 + soft, r.x));
  c += params.cool * strip * 0.6;
  c += params.warm * (1.0 - smoothstep(-0.86 - soft, -0.64 + soft, r.x)) * 0.45;
  return c;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let p = aspect_uv(px);
  let m = aspect_uv(frame.pointer * frame.resolution);
  let phase = fract(frame.time / 8.0);
  let lap = vec2f(cos(TAU * phase), sin(TAU * phase));
  let pixel = 1.0 / min(frame.resolution.x, frame.resolution.y);

  let here = surface(p, m, lap);
  var back = params.backdrop * (1.35 - 1.1 * dot(p, p));
  let shade_at = vec2f(p.x * 0.8, (p.y + params.size * 1.15) * 3.5);
  back *= 1.0 - 0.6 * exp(-dot(shade_at, shade_at) / (params.size * params.size));
  back += params.cool * 0.06 * exp(-max(here.y, 0.0) * 9.0);

  var c = back;
  let cover = 1.0 - smoothstep(-pixel, pixel, here.y);
  if (cover > 0.0) {
    let e = 1.5 * pixel;
    let dx = surface(p + vec2f(e, 0.0), m, lap).x - surface(p - vec2f(e, 0.0), m, lap).x;
    let dy = surface(p + vec2f(0.0, e), m, lap).x - surface(p - vec2f(0.0, e), m, lap).x;
    let n = normalize(vec3f(-dx, -dy, 2.0 * e));
    let r = reflect(vec3f(0.0, 0.0, -1.0), n);
    var chrome = studio(r, 0.05 + 0.14 * (1.0 - clamp(n.z, 0.0, 1.0))) * params.metal;
    let fresnel = pow(1.0 - clamp(n.z, 0.0, 1.0), 3.0);
    chrome += params.metal * fresnel * 0.3;
    let key = max(dot(r, normalize(vec3f(-0.5, 0.7, 0.55))), 0.0);
    chrome += vec3f(pow(key, 60.0));
    let fill = max(dot(r, normalize(vec3f(0.55, -0.55, 0.6))), 0.0);
    chrome += mix(params.warm, vec3f(1.0), 0.6) * pow(fill, 40.0) * 0.8;
    c = mix(back, chrome, cover);
  }
  c += (ign(px) - 0.5) / 255.0;
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
