# Contributing a shader

serum takes original WGSL shaders for Blood's `pkg/shader`. A shader you add ships in the `serum` package, gets a card and a live view in the [gallery](https://blshaders.khimani.dev), and is MIT licensed with the rest of the repo.

You need [Blood](https://blood-lang.org) 0.0.24. CI renders every loop, so you never render frames yourself.

## 1. Write `shaders/<id>.wgsl`

The id is lowercase `snake_case` and becomes the file name, the gallery URL (`?s=<id>`) and the name in `serum.load("<id>")`.

```wgsl
// @shader name("Ember Drift") tags(animated)
// @about("Warm embers rising slowly through dark haze.")
// @serum tier(useful) category(background) period(8)
struct Params {
  // @color default(#1a0f0a) label("Haze")
  haze: vec3f,
  // @range(1, 4) default(2) label("Speed")
  speed: u32,
  ...
}

fn shade(uv: vec2f, px: vec2f) -> vec4f {
  let phase = fract(frame.time / 8.0);
  ...
  return vec4f(c, 1.0);
}
```

- **Header:** `name` is two or three words in Title Case; `about` is one sentence of at most 90 characters. `tags(animated)` only if the image changes with `frame.time`.
- **`@serum` line:** `category` is `background`, `texture`, `pattern`, `ui` or `showpiece`. `tier` is `showpiece` for showpieces and `useful` for everything else. Animated shaders give `period(T)`, the loop length in seconds, where `T * 24` is a whole number. Shaders that read `frame.pointer` add the bare word `interactive`.
- **Language:** the WGSL subset and the prelude (hashes, noise, `fbm`, `rot2`, colour helpers) are documented in `pkg/shader`'s README. There are no matrices, arrays or textures. Use the prelude's hashes and noise, never `fract(sin(x) * k)`.
- **Controls:** 3 to 9 fields in `Params`, every one annotated (`@range`, `@color`, `@enum`, `@bool`, ...). The defaults are the look that appears everywhere, so make them your best settings. Colours first, so apps can match their theme.
- **Alpha:** return 1.0 everywhere.

Read two or three shaders in `shaders/` before you start: `soft_bands.wgsl` for a simple loop, `gravity_lens.wgsl` for the pointer.

## 2. Make it loop and fit the budget

**Loops must close.** The frame at t = T must match t = 0. Build every phase from `fract(frame.time / T)` with T from your header, move noise around a circle instead of along a line, and make a speed control a `u32` count of whole cycles per period. `check` prints the seam PSNR; under about 40 dB, some term is not periodic.

**Count your loop iterations.** Each pixel gets 256 loop iterations in total, shared by every loop, nested loops and prelude loops included (`fbm(p, n)` costs `n`). When the budget runs out, the loop stops early without an error and the shader renders wrong. Count the worst case over every value a control can take (a loop bound like `300 - params.detail` peaks at the slider's min, not its max) and stay at or below 200.

**Pointer shaders** must look complete with the pointer at the centre (every offline render uses it), react visibly at the defaults, and change smoothly as the pointer moves. Never let the pointer change a loop count, a hash input or the loop period.

## 3. Check

From the repo root:

```sh
blood run serum_build.main --release -- check <id>
```

It must print `ok   <id> (N controls seam P dB)` for an animated shader, or `ok   <id> (N controls)` for a static one. A `FAIL` line names the gate. `check` runs your shader on the CPU at the defaults and at every control's min and max, and refuses a load error, an unannotated control, `fract(sin(..))`, a bad header, or a static shader that moves.

Two things it reports but does not refuse, so check them yourself:

- **The seam.** Read the seam PSNR it prints. Around 99 dB means the loop closes exactly; under about 40 dB, something is not periodic.
- **The pointer.** Nothing tests an `interactive` shader's response. Open it in the gallery's dev server (`npm ci && npx vite` in `site/`, with `site/data` from CI or from `blood run serum_build.main --release -- preview <id> site/data`) and move the pointer across it, corners included.

Then regenerate the package sources and your golden image, and commit them with the shader:

```sh
blood run serum_build.main --release -- gen
blood run serum_build.main --release -- golden --update
```

## 4. Open a pull request

One shader per PR is easiest to review; a small themed set is fine. CI checks and renders it, and the PR shows the result. Before merge, a maintainer compares its GPU render with CI's CPU render on real hardware, then grades it. Not every shader is kept: serum is a curated set, and the review note says why.

Every shader must be your own work. Ports of other people's shaders are out of scope, even under open licences. Ideas are welcome too: open a [shader idea](https://github.com/NovusEdge/serum/issues/new?template=shader-idea.yml) issue.
