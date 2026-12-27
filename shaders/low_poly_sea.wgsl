// @shader name("Low Poly Sea") tags(animated)
// @about("A faceted sea rolling under a low sun, each triangle catching the light as the swell passes.")
// @serum tier(showpiece) category(showpiece) period(8)
struct Params {
  // @color default(#0d3550) label("Sea")
  sea: vec3f,
  // @color default(#2a3566) label("High sky")
  zenith: vec3f,
  // @color default(#f08a6a) label("Horizon")
  horizon: vec3f,
  // @color default(#ffd59a) label("Sun")
  sun: vec3f,
  // @range(0, 1) default(0.55) label("Swell height")
  height: f32,
  // @range(0.5, 2) default(1.15) label("Facet size")
  facet: f32,
  // @range(0.02, 0.4) default(0.11) label("Sun height")
  elevation: f32,
  // @int @range(0, 3) default(1) label("Speed")
  speed: u32,
}

// The mesh is a grid turned away from the view axis so its rows do not read as stripes.
const TURN: f32 = 0.5;
// Distance at which the sea has fully faded into the horizon haze.
const FAR: f32 = 46.0;

// Height of one mesh vertex. Every wave turns a whole number of cycles per period.
fn vertex_height(g: vec2f, time: f32) -> f32 {
  let w = g * params.facet;
  let a = TAU * time;
  let h = hash12(g);
  let y = 0.45 * sin(dot(w, vec2f(0.21, 0.55)) + a)
    + 0.28 * sin(dot(w, vec2f(-0.62, 0.48)) + a)
    + 0.2 * sin(dot(w, vec2f(0.9, 0.73)) - 2.0 * a)
    + 0.22 * sin(TAU * h + a * select(1.0, 2.0, h > 0.5));
  return y * params.height;
}

fn sky(d: vec3f, sun_dir: vec3f) -> vec3f {
  let up = clamp(d.y, 0.0, 1.0);
  var c = mix(params.horizon, params.zenith, smoothstep(0.0, 0.32, up));
  let s = max(dot(d, sun_dir), 0.0);
  c += params.sun * (0.35 * pow(s, 24.0) + 0.3 * pow(s, 250.0));
  return c;
}

// A facet with this normal, seen along rd at distance t, with the far sea fading into haze.
fn facet_colour(normal: vec3f, crest: f32, t: f32, rd: vec3f, sun_dir: vec3f) -> vec3f {
  // Facets smaller than a few pixels flatten out so the far sea does not sparkle.
  let flatten = smoothstep(8.0, 28.0, t);
  let n = normalize(mix(normal, vec3f(0.0, 1.0, 0.0), flatten));
  var r = reflect(rd, n);
  r.y = abs(r.y);
  let fresnel = 0.05 + 0.75 * pow(1.0 - clamp(dot(n, -rd), 0.0, 1.0), 4.0);
  let body = params.sea * (0.55 + 0.7 * max(dot(n, sun_dir), 0.0) + 0.5 * max(crest, 0.0));
  var water = mix(body, sky(r, sun_dir), fresnel);
  // The glitter path: facets whose mirror direction lies near the sun.
  let toward = max(dot(normalize(r.xz), normalize(sun_dir.xz)), 0.0);
  let lift = 1.0 - smoothstep(0.02, 0.3, abs(r.y - sun_dir.y));
  water += params.sun * (0.6 * pow(toward, 90.0) * lift + 0.4 * pow(max(dot(r, sun_dir), 0.0), 40.0));
  let far = sky(normalize(vec3f(rd.x, 0.004, rd.z)), sun_dir);
  return mix(water, far, smoothstep(9.0, FAR, t));
}

// Normal of a facet from its height slope per cell, turned back from the mesh frame.
fn facet_normal(slope: vec2f) -> vec3f {
  let g = rot2(slope / params.facet, -TURN);
  return normalize(vec3f(-g.x, 1.0, -g.y));
}

// How much of a pixel a facet edge covers when the ray clears it by `gap` at distance t.
// `ray` and `edge` are in the mesh frame; the result is 1 on the edge and 0 a pixel away.
fn edge_cover(gap: f32, t: f32, ray: vec3f, edge: vec3f, pixel: f32) -> f32 {
  let c = cross(ray, edge);
  // The floor stops an edge that runs almost along the ray from reaching past its own ends.
  return clamp(1.0 - gap * max(abs(c.y) / length(c), 0.3) / (t * pixel), 0.0, 1.0);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let time = fract(frame.time / 8.0 * f32(params.speed));
  let p = aspect_uv(px);
  let eye = 2.6;
  let rd = normalize(vec3f(p.x, p.y - 0.13, 1.05));
  let sun_dir = normalize(vec3f(0.12, params.elevation, 1.0));
  let pixel = 1.0 / (1.05 * min(frame.resolution.x, frame.resolution.y));
  var col = sky(rd, sun_dir);
  let disc = 1.0 - smoothstep(-1.0, 1.0, (length(rd - sun_dir) - 0.06) / pixel);
  col = mix(col, mix(params.sun, vec3f(1.0), 0.5), disc);

  if (rd.y < 0.0) {
    // The ray walks the mesh cell by cell. Each cell is two triangles split along the diagonal
    // from (1, 0) to (0, 1); `gap` is the ray's height above the mesh at the last edge it crossed.
    let o = vec2f(0.37, 0.61);
    let turned = rot2(rd.xz, TURN);
    let d = turned / params.facet;
    let ray = vec3f(turned.x, rd.y, turned.y);
    let size = params.facet;
    let start = (eye - 1.15 * params.height) / -rd.y;
    var cell = floor(o + d * start);
    let dir = select(vec2f(-1.0), vec2f(1.0), d >= vec2f(0.0));
    let inv = 1.0 / max(abs(d), vec2f(0.00001));
    var next = (cell + max(dir, vec2f(0.0)) - o) * dir * inv;
    var enter = start;
    var t = max(eye / -rd.y, start);
    var normal = vec3f(0.0, 1.0, 0.0);
    var crest = 0.0;
    // The nearest miss: the facet whose far edge the ray cleared by the smallest share of a pixel.
    var near_cover = 0.0;
    var near_normal = vec3f(0.0, 1.0, 0.0);
    var near_crest = 0.0;
    var near_t = 1.0;
    var h00 = vertex_height(cell, time);
    var h10 = vertex_height(cell + vec2f(1.0, 0.0), time);
    var h01 = vertex_height(cell + vec2f(0.0, 1.0), time);
    var h11 = vertex_height(cell + vec2f(1.0, 1.0), time);
    var gap = -1.0;
    for (var i = 0; i < 72; i++) {
      if (enter > FAR) { break; }
      let leave = min(next.x, next.y);
      let local = o - cell;
      let lower = vec2f(h10 - h00, h01 - h00);
      let upper = vec2f(h11 - h01, h11 - h10);
      let lower_base = h00;
      let upper_base = h11 - upper.x - upper.y;
      let mean = (h00 + h10 + h01 + h11) * 0.25;

      // The triangle the ray enters first, and where it crosses the diagonal into the other.
      let at = local + d * enter;
      let starts_upper = at.x + at.y > 1.0;
      var slope = select(lower, upper, starts_upper);
      var base = select(lower_base, upper_base, starts_upper);
      if (gap < 0.0) {
        gap = eye + rd.y * enter - base - dot(slope, at);
      }
      let along = d.x + d.y;
      var split = leave;
      if (abs(along) > 0.00001) {
        let s = (1.0 - local.x - local.y) / along;
        if (s > enter && s < leave) { split = s; }
      }
      let crosses = split < leave;
      var after = eye + rd.y * split - base - dot(slope, local + d * split);
      if (after < 0.0) {
        t = mix(enter, split, gap / (gap - after));
        normal = facet_normal(slope);
        crest = mean;
        break;
      }

      // Leaving through the left or right side crosses an edge that runs along the mesh's y.
      let side = next.x < next.y;
      var rim = vec3f(size, select(h10 - h00, h11 - h01, dir.y > 0.0), 0.0);
      if (side) {
        rim = vec3f(0.0, select(h01 - h00, h11 - h10, dir.x > 0.0), size);
      }
      if (crosses) {
        let cover = edge_cover(after, split, ray, vec3f(-size, h01 - h10, size), pixel);
        if (cover > near_cover) {
          near_cover = cover;
          near_normal = facet_normal(slope);
          near_crest = mean;
          near_t = split;
        }
        gap = after;
        slope = select(upper, lower, starts_upper);
        base = select(upper_base, lower_base, starts_upper);
        after = eye + rd.y * leave - base - dot(slope, local + d * leave);
        if (after < 0.0) {
          t = mix(split, leave, gap / (gap - after));
          normal = facet_normal(slope);
          crest = mean;
          break;
        }
      }
      let cover = edge_cover(after, leave, ray, rim, pixel);
      if (cover > near_cover) {
        near_cover = cover;
        near_normal = facet_normal(slope);
        near_crest = mean;
        near_t = leave;
      }
      gap = after;
      enter = leave;

      // Neighbouring cells share two corners, so each step computes only the two new ones.
      if (side) {
        next.x += inv.x;
        cell.x += dir.x;
        if (dir.x > 0.0) {
          h00 = h10;
          h01 = h11;
          h10 = vertex_height(cell + vec2f(1.0, 0.0), time);
          h11 = vertex_height(cell + vec2f(1.0, 1.0), time);
        } else {
          h10 = h00;
          h11 = h01;
          h00 = vertex_height(cell, time);
          h01 = vertex_height(cell + vec2f(0.0, 1.0), time);
        }
      } else {
        next.y += inv.y;
        cell.y += dir.y;
        if (dir.y > 0.0) {
          h00 = h01;
          h10 = h11;
          h01 = vertex_height(cell + vec2f(0.0, 1.0), time);
          h11 = vertex_height(cell + vec2f(1.0, 1.0), time);
        } else {
          h01 = h00;
          h11 = h10;
          h00 = vertex_height(cell, time);
          h10 = vertex_height(cell + vec2f(1.0, 0.0), time);
        }
      }
    }
    col = facet_colour(normal, crest, t, rd, sun_dir);
    if (near_cover > 0.0) {
      col = mix(col, facet_colour(near_normal, near_crest, near_t, rd, sun_dir), near_cover);
    }  }
  col += vec3f(grain(px, 0.012));
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
