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
  <a href="https://blshaders.khimani.dev"><b>Try all 70 live in the browser →</b></a>
</p>

## Shaders

<!-- shader-grid:start -->
<table>
  <tr>
    <td align="center"><img src="docs/readme/soft_bands.webp" width="260"><br><sub><b>Soft Bands</b> · background</sub></td>
    <td align="center"><img src="docs/readme/dot_grid.png" width="260"><br><sub><b>Dot Grid</b> · pattern</sub></td>
  </tr>
</table>
<!-- shader-grid:end -->

## Use

```blood
let sh = serum.load("soft_bands")?   // a pkg/shader Shader, ready to draw
let ids = serum.list()               // every shader id
```

Each shader's controls (colours, ranges, toggles) come from annotations in its source, so `pkg/shader` builds the slider panel for you.

## Contribute

New shaders go in `shaders/<id>.wgsl` and must pass the gates:

```sh
blood run serum_build.main --release -- check <id>
```

`check` refuses a shader that breaks its loop seam, exceeds the iteration budget, or ships unlabelled controls. CI renders every loop.

<p align="center"><sub>MIT · made by <a href="https://github.com/NovusEdge">NovusEdge</a></sub></p>
