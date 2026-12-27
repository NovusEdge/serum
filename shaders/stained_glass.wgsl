// @shader name("Stained Glass") tags(animated)
// @about("Jewel-coloured glass panes in dark lead came, with light slowly passing through them.")
// @serum tier(useful) category(pattern) period(8)
struct Params {
  // @color default(#8e1f33) label("Ruby")
  ruby: vec3f,
  // @color default(#1d3f8f) label("Sapphire")
  sapphire: vec3f,
  // @color default(#1b6b52) label("Emerald")
  emerald: vec3f,
  // @color default(#c98a24) label("Amber")
  amber: vec3f,
  // @color default(#17161a) label("Lead")
  lead: vec3f,
  // @range(2, 9) default(4.5) label("Panes")
  panes: f32,
  // @range(0.02, 0.16) default(0.06) label("Came width")
  came: f32,
  // @range(0, 1) default(0.5) label("Light swing")
  swing: f32,
  // @seed default(3) label("Seed")
  seed: u32,
}

fn random3(cell: vec2f) -> vec3f {
  let h = pcg3d(vec3u(u32(i32(cell.x) + 4096), u32(i32(cell.y) + 4096), params.seed));
  return vec3f(h >> vec3u(8u)) / 16777216.0;
}

fn site(cell: vec2f) -> vec2f {
  return cell + 0.12 + 0.76 * random3(cell).xy;
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let p = aspect_uv(px);
  let q = p * params.panes;
  let base = floor(q);

  var best = 8.0;
  var own = base;
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      let cell = base + vec2f(f32(i), f32(j));
      let v = site(cell) - q;
      let d = dot(v, v);
      if (d < best) { best = d; own = cell; }
    }
  }
  // Distance to the nearest bisector, so the came has one width everywhere.
  let near = site(own) - q;
  var edge = 8.0;
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      let cell = own + vec2f(f32(i), f32(j));
      if (cell.x == own.x && cell.y == own.y) { continue; }
      let other = site(cell) - q;
      edge = min(edge, dot(0.5 * (near + other), normalize(other - near)));
    }
  }

  let r = random3(own + 71.0);
  var glass = params.ruby;
  if (r.x > 0.27) { glass = params.sapphire; }
  if (r.x > 0.57) { glass = params.emerald; }
  if (r.x > 0.79) { glass = params.amber; }

  // Hand-blown glass: uneven thickness shows as soft streaks at a per-pane angle.
  let streak = rot2(q - site(own), r.y * TAU);
  let ripple = fbm(streak * vec2f(2.0, 6.0) + r.z * 20.0, 3);
  let seeds = smoothstep(0.62, 0.9, vnoise(q * 14.0));

  // A wide patch of light crosses the window while each pane breathes on its own phase.
  let pass_wave = 0.5 + 0.5 * cos(TAU * (t - dot(site(own), vec2f(0.6, 0.35)) / params.panes * 0.7));
  let breath = 0.5 + 0.5 * cos(TAU * (t + r.z));
  let lit = 1.0 + params.swing * (0.75 * pass_wave + 0.45 * breath - 0.62);

  let sun = 1.0 - smoothstep(0.0, 1.1, length(p - vec2f(0.15, 0.12)));
  var c = glass * (0.75 + 0.25 * r.y) * lit * (1.0 + 0.4 * ripple + 0.12 * seeds);
  c *= 0.82 + 0.38 * sun;
  // Thicker glass at the rim of each pane reads darker.
  c *= 0.68 + 0.32 * smoothstep(0.0, 0.2, edge);
  c += vec3f(1.0, 0.95, 0.85) * sun * lit * 0.07;

  let unit = frame.resolution.y / params.panes;
  let half = 0.5 * params.came;
  let d = (edge - half) * unit;
  let cover = 1.0 - smoothstep(-0.7, 0.7, d);
  // Rounded lead profile: brightest along the spine of the came.
  let spine = clamp(1.0 - edge / half, 0.0, 1.0);
  let metal = params.lead * (0.7 + 0.9 * spine * spine) + vnoise(q * 30.0) * 0.025;
  c = mix(c, metal, cover);
  return vec4f(c + grain(px, 0.012), 1.0);
}
