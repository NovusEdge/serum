// @shader name("Pixel Lens") tags(animated)
// @about("A dusk city skyline in chunky dithered pixels that sharpens around the pointer.")
// @serum tier(showpiece) category(showpiece) period(8) interactive
struct Params {
  // @color default(#241a52) label("Sky")
  sky: vec3f,
  // @color default(#ff7a59) label("Horizon")
  glow: vec3f,
  // @color default(#ffd27a) label("Windows")
  window: vec3f,
  // @range(1, 5) default(3) @int label("Coarseness")
  coarseness: u32,
  // @range(0.1, 0.8) default(0.26) label("Focus size")
  focus: f32,
  // @range(3, 16) default(8) @int label("Brightness steps")
  steps: u32,
  // @range(0, 1) default(0.6) label("Dither")
  dither: f32,
}

// Sky and buildings above the waterline; p is in aspect_uv space.
fn skyline(p: vec2f, t: f32) -> vec3f {
  let up = p.y + 0.2;
  var c = mix(params.glow, params.sky, smoothstep(0.0, 0.55, up));
  c = mix(c, params.sky * 0.45, smoothstep(0.4, 0.75, up));

  let star_cell = floor(p * 45.0);
  let star = hash22(star_cell);
  if star.x > 0.93 && up > 0.3 {
    let twinkle = 0.6 + 0.4 * sin(TAU * (2.0 * t + star.y));
    c += vec3f(twinkle * (1.0 - smoothstep(0.1, 0.3, length(fract(p * 45.0) - 0.5))));
  }

  let sun = length(p - vec2f(0.28, 0.06));
  c += params.glow * 0.35 * exp(-sun * 9.0);
  // The gaps widen toward the bottom of the disc.
  let slat = step(0.35 * (1.0 - smoothstep(-0.08, 0.1, p.y)), fract(p.y * 34.0));
  c = mix(c, mix(params.glow, vec3f(1.0, 0.93, 0.62), smoothstep(-0.02, 0.18, p.y)),
    (1.0 - smoothstep(0.138, 0.144, sun)) * slat);

  let drift = 0.25 * vec2f(cos(TAU * t), sin(TAU * t));
  let cloud = smoothstep(0.12, 0.4, gnoise(p * vec2f(2.6, 11.0) + drift));
  c = mix(c, mix(params.glow, params.sky, 0.35), 0.55 * cloud * smoothstep(0.05, 0.25, up));

  // Three rows of towers, far to near.
  for (var i = 0; i < 3; i++) {
    let depth = f32(i);
    let across = p.x * (13.0 - 3.0 * depth) + 7.3 * depth;
    let id = floor(across);
    let rnd = hash32(vec2f(id, depth));
    let fx = fract(across) - 0.5;
    let half_width = 0.34 + 0.15 * rnd.y;
    let top = 0.34 - 0.09 * depth + (rnd.x - 0.5) * 0.24;
    let spire = rnd.z > 0.7 && abs(fx) < 0.035 && up < top + 0.06;
    if (up < top && abs(fx) < half_width) || spire {
      var wall = mix(params.sky, params.glow, 0.34 - 0.15 * depth) * (0.85 - 0.25 * depth);
      wall *= 1.0 - 0.18 * step(0.0, fx);
      let pane = vec2f((fx / half_width + 1.0) * 2.0, up * (55.0 - 9.0 * depth));
      let key = hash32(floor(pane) + vec2f(id * 17.0, depth * 91.0));
      let f = fract(pane);
      var lit = key.x > 0.62;
      if key.y > 0.94 {
        lit = sin(TAU * (t + key.z)) > 0.0;
      }
      if lit && up < top - 0.015 && f.x > 0.25 && f.x < 0.75 && f.y > 0.25 && f.y < 0.7 {
        wall = mix(wall, params.window, 0.55 + 0.45 * key.z - 0.1 * (2.0 - depth));
      }
      c = wall;
      if spire && up > top + 0.045 && fract(2.0 * t + rnd.y) < 0.5 {
        c = vec3f(1.0, 0.25, 0.3);
      }
    }
  }
  return c;
}

fn scene(p: vec2f, t: f32) -> vec3f {
  if p.y >= -0.2 {
    return skyline(p, t);
  }
  let below = -0.2 - p.y;
  let wobble = (0.004 + 0.03 * below) * sin(below * 190.0 - TAU * 4.0 * t + p.x * 9.0);
  var c = skyline(vec2f(p.x + wobble, -0.2 + below * 1.25), t) * 0.6;
  c = mix(c, params.sky * 0.4, smoothstep(0.0, 0.33, below));
  let streak = smoothstep(0.55, 0.9, sin(below * 260.0 + TAU * 2.0 * t)
    * gnoise(vec2f(p.x * 14.0, below * 60.0)) * 2.5);
  return c + params.glow * 0.3 * streak * exp(-5.0 * abs(p.x - 0.28));
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 8.0);
  let pointer = aspect_uv(frame.pointer * frame.resolution);
  let short_side = min(frame.resolution.x, frame.resolution.y);

  // Quadtree from the coarsest block down, so block sizes never cut across each other.
  var level = params.coarseness;
  var size = 1.0;
  var sample_px = px;
  for (var i = 0u; i <= params.coarseness; i++) {
    if level == 0u {
      sample_px = px;
      break;
    }
    size = short_side / 180.0 * f32(1u << level);
    sample_px = (floor(px / size) + 0.5) * size;
    let away = length(aspect_uv(sample_px) - pointer) - params.focus;
    let wanted = clamp(ceil(away / 0.11), 0.0, f32(params.coarseness));
    if f32(level) <= wanted {
      break;
    }
    level -= 1u;
  }

  var c = vec3f(0.0);
  if level == 0u {
    c = scene(aspect_uv(sample_px), t);
  } else {
    // A block takes the mean of four taps; one tap at its centre makes lit windows flicker
    // in and out as whole blocks.
    for (var k = 0; k < 4; k++) {
      let tap = vec2f(f32(k % 2), f32(k / 2)) - 0.5;
      c += 0.25 * scene(aspect_uv(sample_px + tap * 0.5 * size), t);
    }
    let n = f32(params.steps - 1u);
    let bias = (bayer4(px / size) - 0.5) * params.dither;
    // Only the brightest channel is stepped and the others follow it, which keeps the hue.
    // Stepping each channel alone turns the dark sky into grey and green blocks.
    c = clamp(c, vec3f(0.0), vec3f(1.0));
    let peak = max(max(c.r, c.g), max(c.b, 0.001));
    // Steps are even in the square root, so the dark water keeps more of them than black.
    let stepped = floor(sqrt(peak) * n + 0.5 + bias) / n;
    c *= stepped * stepped / peak;
  }
  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}
