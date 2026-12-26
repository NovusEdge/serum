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
    // The mesh is a grid turned away from the view axis so its rows do not read as stripes.
    // The ray walks it cell by cell and intersects the two triangles of each.
    let turn = 0.5;
    let o = vec2f(0.37, 0.61);
    let d = rot2(rd.xz, turn) / params.facet;
    let top = 1.45 * params.height;
    let start = max((eye - top) / -rd.y, 0.0);
    var cell = floor(o + d * start);
    let dir = select(vec2f(-1.0), vec2f(1.0), d >= vec2f(0.0));
    let inv = 1.0 / max(abs(d), vec2f(0.00001));
    var next = (cell + max(dir, vec2f(0.0)) - o) * dir * inv;
    var enter = start;
    var t = eye / -rd.y;
    var normal = vec3f(0.0, 1.0, 0.0);
    var crest = 0.0;
    for (var i = 0; i < 72; i++) {
      if (enter > 55.0) { break; }
      let leave = min(next.x, next.y);
      let h00 = vertex_height(cell, time);
      let h10 = vertex_height(cell + vec2f(1.0, 0.0), time);
      let h01 = vertex_height(cell + vec2f(0.0, 1.0), time);
      let h11 = vertex_height(cell + vec2f(1.0, 1.0), time);
      let local = o - cell;
      var found = false;
      for (var k = 0; k < 2; k++) {
        // Height over this half of the cell is base + slope . local.
        var base = h00;
        var slope = vec2f(h10 - h00, h01 - h00);
        if (k == 1) {
          slope = vec2f(h11 - h01, h11 - h10);
          base = h11 - slope.x - slope.y;
        }
        let hit = (base + dot(slope, local) - eye) / (rd.y - dot(slope, d));
        if (hit < enter - 0.001 || hit > leave + 0.001 || (found && hit > t)) { continue; }
        let at = local + d * hit;
        if ((at.x + at.y > 1.0) != (k == 1)) { continue; }
        found = true;
        t = hit;
        let g = rot2(slope / params.facet, -turn);
        normal = normalize(vec3f(-g.x, 1.0, -g.y));
        crest = (h00 + h10 + h01 + h11) * 0.25;
      }
      if (found) { break; }
      enter = leave;
      if (next.x < next.y) { next.x += inv.x; cell.x += dir.x; }
      else { next.y += inv.y; cell.y += dir.y; }
    }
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
    let haze = smoothstep(9.0, 46.0, t);
    let far = sky(normalize(vec3f(rd.x, 0.004, rd.z)), sun_dir);
    col = mix(water, far, haze);
  }
  col += vec3f(grain(px, 0.012));
  return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
