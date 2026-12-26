// @shader name("Grass Ball") tags(animated)
// @about("A turning ball of grass combed by the pointer, with the cowlick the hairy ball theorem demands.")
// @serum tier(showpiece) category(showpiece) period(12) interactive
struct Params {
  // @color default(#1c6b24) label("Grass")
  grass: vec3f,
  // @color default(#b0e254) label("Tips")
  tips: vec3f,
  // @color default(#141a22) label("Backdrop")
  backdrop: vec3f,
  // @range(0.03, 0.11) default(0.08) label("Blade length")
  blade_length: f32,
  // @range(18, 40) default(30) step(2) label("Density")
  density: f32,
  // @range(0, 1) default(0.8) label("Comb strength")
  comb: f32,
  // @range(-1.5, 1.5) default(0.7) label("Swirl")
  swirl: f32,
  // @range(0, 1) default(0.45) label("Sway")
  sway: f32,
}

const RADIUS = 0.29;
const EYE = 4.0;
const SAMPLES = 14;

// World to the ball's own frame: a fixed tilt, then one whole turn per period.
fn to_ball(v: vec3f, spin: vec2f) -> vec3f {
  let y = 0.921 * v.y - 0.389 * v.z;
  let z = 0.389 * v.y + 0.921 * v.z;
  return vec3f(spin.x * v.x - spin.y * z, y, spin.y * v.x + spin.x * z);
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let t = fract(frame.time / 12.0);
  let p = aspect_uv(px);
  let pix = 1.0 / frame.resolution.y;
  let bob = 0.008 * sin(TAU * t);
  let reach = RADIUS + params.blade_length * 1.3;

  // Backdrop: a soft glow behind the ball and its shadow on nothing below.
  var back = srgb_to_linear(params.backdrop);
  let halo = length(p - vec2f(0.0, 0.03));
  back = back * (0.55 + 1.5 * exp(-halo * halo * 4.0));
  let under = (p - vec2f(0.0, -0.43)) / vec2f(0.27 - bob * 2.0, 0.035);
  back *= 1.0 - 0.6 * exp(-dot(under, under) * 1.5);

  var col = vec3f(0.0);
  var open = 1.0;

  let ro = vec3f(0.0, -bob, -EYE);
  let rd = normalize(vec3f(p.x, p.y, EYE));
  let b = dot(ro, rd);
  let off_axis = dot(ro, ro) - b * b;

  if off_axis < reach * reach {
    let spin = vec2f(cos(TAU * t), sin(TAU * t));

    // The pointer picks the point under it on a sphere at mid-blade height, found along the
    // pointer's own view ray so the tuft sits exactly under the cursor. Past the edge the ray's
    // closest point is pulled in, so the tuft stays near the limb.
    let tuft_radius = RADIUS + 0.5 * params.blade_length;
    let pointer_rd = normalize(vec3f(aspect_uv(frame.pointer * frame.resolution), EYE));
    var nearest = ro - pointer_rd * dot(ro, pointer_rd);
    let miss = length(nearest);
    let limb = 0.95 * tuft_radius;
    if miss > limb {
      nearest *= limb / miss;
    }
    let aim = (nearest - pointer_rd * sqrt(tuft_radius * tuft_radius - dot(nearest, nearest))) / tuft_radius;
    // The field vanishes at this direction and at its antipode: the two cowlicks.
    let pole = to_ball(aim, spin);

    let key = normalize(vec3f(-0.6, 0.65, -0.45));
    let cells = params.density;
    let cell_size = RADIUS * 0.5 * PI / cells;
    let ball_key = to_ball(key, spin);
    let root_colour = srgb_to_linear(params.grass);
    let tip_colour = srgb_to_linear(params.tips);

    // Samples are even along the ray from the fur's outer surface to the soil (or, past the
    // soil's edge, to closest approach). Even steps in radius leave dashes on the silhouette.
    let enter = -b - sqrt(reach * reach - off_axis);
    let leave = -b - sqrt(max(RADIUS * RADIUS - off_axis, 0.0));
    let stride = (leave - enter) / f32(SAMPLES);
    // Offsetting the samples per pixel turns their banding into fine grain.
    let jitter = ign(px);

    for (var i = 0; i < SAMPLES; i++) {
      let pos = ro + rd * (enter + stride * (f32(i) + jitter));
      let r = length(pos);
      let n = pos / r;
      let level = clamp((r - RADIUS) / (reach - RADIUS), 0.0, 1.0);
      let q = to_ball(n, spin);
      // Blades at the cowlicks grow longer, so the tuft stands proud.
      let tuft = 0.25 * smoothstep(0.93, 1.0, abs(dot(q, pole)));
      // No blade reaches this high: skip before the costly lookup.
      if level > 0.85 + tuft {
        continue;
      }

      // Hair flows away from the pole and twists round it.
      let toward = pole - q * dot(pole, q);
      var flow = params.swirl * cross(pole, q) - toward;
      let speed = length(flow);
      flow = flow / max(speed, 0.0001);
      let lean = params.comb * smoothstep(0.0, 0.75, length(toward));

      let wave = vec3f(
        sin(TAU * 3.0 * t + 9.0 * q.y),
        sin(TAU * 2.0 * t + 8.0 * q.z + 2.0),
        sin(TAU * 3.0 * t + 7.0 * q.x + 4.0)
      );
      let breeze = params.sway * 0.35 * (wave - q * dot(wave, q));
      // Walking back down the blade from this height finds its root.
      let shift = (flow * lean * 1.7 + breeze) * params.blade_length * level * (0.4 + 0.6 * level);
      let root = normalize(q - shift / r);

      // Equiangular cube map, so blades are spread nearly evenly with no polar pinch.
      let a = abs(root);
      var face = 0.0;
      var major = root.x;
      var plane = root.yz;
      var flow_major = flow.x;
      var flow_plane = flow.yz;
      if a.y > a.x && a.y >= a.z {
        face = 2.0;
        major = root.y;
        plane = root.zx;
        flow_major = flow.y;
        flow_plane = flow.zx;
      } else if a.z > a.x && a.z > a.y {
        face = 4.0;
        major = root.z;
        plane = root.xy;
        flow_major = flow.z;
        flow_plane = flow.xy;
      }
      if major < 0.0 {
        face += 1.0;
      }
      // Position and flow direction on the face, in blade cells.
      let g = vec2f(atan(plane.x / abs(major)), atan(plane.y / abs(major))) * (2.0 * cells / PI);
      let first = floor(g - 0.5);
      let slope = (flow_plane * major - plane * flow_major) * sign(major) / (plane * plane + major * major);
      let comb_dir = slope / max(length(slope), 0.0001);
      let scale = cell_size * r / RADIUS;

      var cover = 0.0;
      var height = 0.0;
      var seed = vec3f(0.0);
      for (var k = 0; k < 4; k++) {
        let cell = first + vec2f(f32(k % 2), f32(k / 2));
        let h = hash32(cell + vec2f(face * 97.0 + 131.0, face * 53.0 + 71.0));
        let top = 0.55 + 0.3 * h.z + tuft;
        if level > top {
          continue;
        }
        let up = level / top;
        let gap = g - (cell + 0.15 + 0.7 * h.xy);
        let along = dot(gap, comb_dir);
        let side = gap.x * comb_dir.y - gap.y * comb_dir.x;
        // Combed blades read as strands: footprints stretch along the flow.
        let d = length(vec2f(along / (1.0 + 0.9 * lean), side));
        let width = 0.68 * (1.0 - 0.8 * up * up);
        let c = clamp((width - d) * scale / pix + 0.5, 0.0, 1.0);
        if c > cover {
          cover = c;
          height = up;
          seed = h;
        }
      }
      if cover <= 0.0 {
        continue;
      }

      let vary = fract(seed.z * 13.7);
      let tipness = clamp(height * height * height * (0.65 + 0.7 * vary), 0.0, 1.0);
      let albedo = mix(root_colour, tip_colour, tipness) * (0.7 + 0.6 * fract(seed.x * 7.3));

      let sun = smoothstep(-0.45, 0.95, dot(n, key));
      // Sheen across the blade's own direction shows which way the hair lies.
      let strand = normalize(q + flow * lean * 1.6);
      let across = dot(strand, ball_key);
      let sheen = pow(max(1.0 - across * across, 0.0), 6.0) * sun * height;

      let ao = 0.1 + 0.9 * height * sqrt(height);
      let fill = vec3f(0.16, 0.22, 0.32) * (0.7 + 0.3 * n.y);
      var lit = albedo * ao * (fill + vec3f(1.55, 1.25, 0.85) * sun);
      lit += vec3f(1.0, 0.85, 0.5) * sheen * 0.12;
      let graze = 1.0 + dot(n, rd);
      let rim = clamp(graze * graze * graze, 0.0, 1.0) * smoothstep(-0.2, 0.8, n.x - 0.3 * n.y);
      lit += vec3f(0.25, 0.55, 0.75) * rim * height * 0.3;

      col += open * cover * lit;
      open *= 1.0 - cover;
      if open < 0.04 {
        break;
      }
    }

    // Soil between the roots.
    let core = RADIUS * RADIUS - off_axis;
    if core > 0.0 && open > 0.0 {
      let n = (ro + rd * (-b - sqrt(core))) / RADIUS;
      let soil = srgb_to_linear(params.grass) * (0.05 + 0.22 * max(dot(n, key), 0.0));
      let edge = clamp((RADIUS - sqrt(off_axis)) / pix, 0.0, 1.0);
      col += open * edge * soil;
      open *= 1.0 - edge;
    }
  }

  col += open * back;
  let srgb = linear_to_srgb(clamp(col, vec3f(0.0), vec3f(1.0)));
  return vec4f(srgb + (ign(px) - 0.5) / 255.0, 1.0);
}
