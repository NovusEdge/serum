<p align="center">
  <img src="docs/readme/banner.gif" alt="serum: WGSL shaders for Blood" width="100%">
</p>

<p align="center">
  <b>Original, looping WGSL shaders for <a href="https://blood-lang.org">Blood</a>'s <code>pkg/shader</code>.</b><br>
  Backgrounds, textures, patterns, UI effects and showpieces. Every one has labelled controls, loops seamlessly and runs on the GPU and the CPU.
</p>

<p align="center">
  <img alt="license" src="https://img.shields.io/badge/license-MIT-dc1f3a?style=flat-square&labelColor=0a0a0a">
  <img alt="blood" src="https://img.shields.io/badge/blood-0.0.24-dc1f3a?style=flat-square&labelColor=0a0a0a">
  <img alt="wgsl" src="https://img.shields.io/badge/wgsl-webgpu-dc1f3a?style=flat-square&labelColor=0a0a0a">
</p>

<p align="center">
  <a href="https://blshaders.khimani.dev"><b>Try all 83 live in the browser →</b></a>
  &nbsp;·&nbsp;
  <a href="CONTRIBUTING.md"><b>Add your own →</b></a>
</p>

## Shaders

<!-- shader-grid:start -->
<table>
  <tr>
    <td align="center"><img src="docs/readme/ripple_water.webp" width="280"><br><sub><b>Ripple Water</b> · interactive</sub></td>
    <td align="center"><img src="docs/readme/lightning_arc.webp" width="280"><br><sub><b>Lightning Arc</b> · interactive</sub></td>
    <td align="center"><img src="docs/readme/grass_ball.webp" width="280"><br><sub><b>Grass Ball</b> · interactive</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/readme/gravity_lens.webp" width="280"><br><sub><b>Gravity Lens</b> · interactive</sub></td>
    <td align="center"><img src="docs/readme/liquid_chrome.webp" width="280"><br><sub><b>Liquid Chrome</b> · interactive</sub></td>
    <td align="center"><img src="docs/readme/ink_bloom.webp" width="280"><br><sub><b>Ink Bloom</b> · showpiece</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/readme/mesh_gradient.webp" width="280"><br><sub><b>Mesh Drift</b> · background</sub></td>
    <td align="center"><img src="docs/readme/jellyfish_drift.webp" width="280"><br><sub><b>Jellyfish Drift</b> · showpiece</sub></td>
    <td align="center"><img src="docs/readme/dither_landscape.webp" width="280"><br><sub><b>Pixel Journey</b> · showpiece</sub></td>
  </tr>
</table>

<p align="center"><sub>Interactive shaders follow the pointer in the <a href="https://blshaders.khimani.dev">live gallery</a>; these loops show their resting state. 74 more there, from backgrounds and dither to UI effects.</sub></p>
<!-- shader-grid:end -->

## Install

serum hands you `pkg/shader` shaders, so a project needs both. `pkg/shader` ships with Blood; list it in your `package.blood`:

```blood
Dep { name: "shader", source: .Blood }
```

then add serum:

```sh
blood pkg add https://github.com/NovusEdge/serum --path=serum --tag=v0.2.0
```

## Use

```blood
let sh = serum.load("soft_bands")?   // a pkg/shader Shader, ready to draw
let ids = serum.list()               // every shader id
```

Each shader's controls (colours, ranges, toggles) come from annotations in its source, so `pkg/shader` builds the slider panel for you.

## Contribute

Got a shader? Add it. New shaders go in `shaders/<id>.wgsl` and must pass the gates:

```sh
blood run serum_build.main --release -- check <id>
```

`check` runs the shader on the CPU at every control's extremes and refuses load errors, unannotated controls and a static shader that moves; it prints the loop's seam score for you to read. CI renders every loop. [CONTRIBUTING.md](CONTRIBUTING.md) walks through writing one, from the header to the pull request.

<p align="center"><sub>MIT · made by <a href="https://github.com/NovusEdge">NovusEdge</a></sub></p>
