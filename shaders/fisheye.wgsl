// @shader name("Fisheye") tags(animated)
// @about("A glass lens with coloured fringes that follows the pointer over a busy street map.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @range(0, 0.75) default(0.55) label("Strength")
  strength: f32,
  // @range(0.15, 0.8) default(0.36) label("Lens size")
  size: f32,
  // @range(0, 2) default(1) label("Fringe")
  fringe: f32,
  // @range(5, 18) default(10) label("Street density")
  density: f32,
  // @color default(#efe3c8) label("Paper")
  paper: vec3f,
  // @color default(#343a4f) label("Roads")
  road: vec3f,
  // @color default(#2f9fc4) label("River")
  river: vec3f,
  // @color default(#e4674b) label("Accent")
  accent: vec3f,
}

// The map at q (aspect_uv space); aa is one screen pixel measured on the map.
fn street_map(q: vec2f, aa: f32, t: f32) -> vec3f {
  let g = q * params.density;
  let blur = aa * params.density;
  let id = floor(g);
  let f = fract(g);
  let rnd = hash32(id);

  // Each block is two buildings, split along either axis.
  var lot = f;
  if rnd.y > 0.5 {
    lot = f.yx;
  }
  let part = step(0.5, lot.x);
  let tone = hash12(id * 2.0 + vec2f(part, 11.0));
  var c = params.paper * (0.84 + 0.2 * tone);
  if tone > 0.8 {
    c = mix(params.paper, params.accent, 0.8);
  }
  c = mix(c, params.paper * 0.62, 1.0 - smoothstep(0.012, 0.012 + blur, abs(lot.x - 0.5)));
  if rnd.x > 0.82 {
    let tree = length(fract(g * 4.0) - 0.5);
    c = mix(vec3f(0.36, 0.55, 0.33), vec3f(0.56, 0.72, 0.43),
      1.0 - smoothstep(0.26, 0.26 + 4.0 * blur, tree));
  }

  // Every fourth street is an avenue with a centre line.
  let line = floor(g + 0.5);
  let off = abs(g - line);
  let avenue = vec2f(
    select(0.0, 1.0, (i32(line.x) & 3) == 0),
    select(0.0, 1.0, (i32(line.y) & 3) == 0),
  );
  let width = vec2f(0.075) + 0.07 * avenue;
  let street = 1.0 - smoothstep(width - blur, width + blur, off);
  c = mix(c, params.road, max(street.x, street.y));
  // Dashes fill the second half of each fifth of a block, with ends a pixel soft.
  let end_blur = 5.0 * blur;
  let along = abs(fract(g.yx * 5.0) - 0.75);
  let dash = avenue * (1.0 - smoothstep(vec2f(0.25 - end_blur), vec2f(0.25 + end_blur), along))
    * (1.0 - smoothstep(vec2f(0.012), vec2f(0.012 + blur), off));
  c = mix(c, params.paper, max(dash.x * (1.0 - street.y), dash.y * (1.0 - street.x)));

  let bank = q.y - 0.17 * sin(q.x * 3.3 + 0.6) + 0.24 * q.x + 0.08;
  let wet = 1.0 - smoothstep(0.055 - aa, 0.055 + aa, abs(bank));
  let ripple = 0.08 * smoothstep(0.6, 1.0, sin(bank * 190.0 + 2.0 * sin(q.x * 25.0 + TAU * t)));
  let shore = 1.0 - smoothstep(0.07 - aa, 0.07 + aa, abs(bank));
  c = mix(c, params.paper * 0.95, shore);
  c = mix(c, params.river + ripple, wet);
  // Bridges carry the north-south avenues over the river.
  c = mix(c, params.road * 1.3, wet * avenue.x * street.x);

  // Cars move 4 cells per period and repeat every 4 cells, so the loop closes.
  let way = select(-1.0, 1.0, (i32(line.y) & 1) == 0);
  let lane = (g.x - way * 4.0 * t) / 4.0 + hash12(vec2f(line.y, 3.0));
  let car = vec2f((fract(lane) - 0.5) * 4.0, g.y - line.y - way * 0.028);
  let body = 1.0 - smoothstep(-blur, blur, sd_round_box(car, vec2f(0.12, 0.035), 0.02));
  return mix(c, mix(params.accent, vec3f(1.0, 0.92, 0.45), step(0.0, way)), body);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  let center = aspect_uv(frame.pointer * frame.resolution);
  let aa = 1.0 / min(frame.resolution.x, frame.resolution.y);

  let from_center = p - center;
  let r = length(from_center);
  let u = r / params.size;
  var c = vec3f(0.0);
  if u < 1.0 {
    // Sample radius u * (1 - k(1 - u^2)) is monotonic for k < 1 and meets the flat map at the rim.
    let bend = 1.0 - params.strength * (1.0 - u * u);
    let split = 0.028 * params.fringe * smoothstep(0.45, 0.9, u) * (1.0 - smoothstep(0.96, 1.0, u));
    let green = street_map(center + from_center * bend, aa * bend, t);
    c = green;
    if split > 0.0 {
      c.r = street_map(center + from_center * (bend + split), aa * bend, t).r;
      c.b = street_map(center + from_center * (bend - split), aa * bend, t).b;
    }
    c *= 1.04 - 0.3 * pow(u, 6.0);
    let glint = length(from_center / params.size - vec2f(-0.38, 0.42));
    c += vec3f(0.2 * exp(-18.0 * glint * glint));
  } else {
    c = street_map(p, aa, t);
    let shadow = length(p - center - vec2f(0.018, -0.028)) - params.size;
    c *= 1.0 - 0.4 * exp(-18.0 * max(shadow, 0.0)) * smoothstep(0.0, 2.0 * aa, r - params.size);
  }

  let rim = 1.0 - smoothstep(0.006, 0.006 + 1.5 * aa, abs(r - params.size));
  let metal = 0.55 + 0.4 * dot(from_center / max(r, 0.0001), vec2f(-0.6, 0.8));
  c = mix(c, vec3f(metal), rim);
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
