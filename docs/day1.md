# Day-1 checks

Measured 2026-12-26 with Blood 0.0.23.

Laptop: Intel i7-1165G7 (4 cores, 8 threads), Iris Xe, Arch Linux, KDE on Wayland.

## 1. Custom-shader view in `pkg/ui`

`pkg/ui` at `v0.0.23` has no view that draws a custom WGSL shader. `Window.replace_image` exists.

Decides: the native preview renders on the CPU with `render_cpu` and uploads the image.

## 2. CPU render speed

`spikes/speed`, run with `blood run speed.main --release`. Other sessions were using the laptop (load average 3.9 at start, 7.2 at end, on 8 threads), so these numbers are on the slow side.

| Shader | One frame, 320x180 | One frame, 1920x1080 | 8 frames in parallel, 320x180 |
|---|---|---|---|
| `plasma` | 907 ms | 25.3 s | 1.05 s |
| `liquid_metal` | 15.4 s | 587 s | 34.1 s |
| `god_rays` | 9.61 s | 340 s | 17.6 s |

As frames per second:

| Shader | 320x180, one thread | 1920x1080, one thread | 320x180, 8 threads |
|---|---|---|---|
| `plasma` | 1.1 | 0.039 | 7.6 |
| `liquid_metal` | 0.065 | 0.0017 | 0.23 |
| `god_rays` | 0.10 | 0.0029 | 0.46 |

An earlier run, cut off after `plasma`, gave 717 ms, 22.4 s and 0.99 s, so expect about 25 % variation.

`render_cpu` uses one thread per frame. The 8-thread column is throughput over independent frames, not the latency of one frame.

Decides: the CPU preview cannot animate live, even at 320x180. It can show still frames, or play frames rendered in advance. 1920x1080 on the CPU is not usable for loops.

Native preview size: 320x180. Live preview is not viable, so the app plays loop frames rendered in advance and re-renders a 320x180 still only when a slider is released, which takes about 0.9 s for `plasma` and 15 s for the slowest measured shader, `liquid_metal`.

### Loop rendering in CI

One loop is 8 s at 24 fps, 192 frames. 40 loops at 320x180 are 7680 frames. The estimate uses the laptop's 8-thread throughput.

| All 40 shaders cost the same as | One loop | 40 loops in one job |
|---|---|---|
| `plasma` | 25 s | 17 min |
| `god_rays` | 7.0 min | 4.7 h |
| `liquid_metal` | 13.7 min | 9.1 h |

A public-repository `ubuntu-latest` runner has [4 vCPUs](https://docs.github.com/en/actions/reference/runners/github-hosted-runners). Its speed was not measured. If it has half the laptop's throughput, double every number above.

The [limits](https://docs.github.com/en/actions/reference/limits) are 6 h per job, 256 jobs per matrix and 20 concurrent jobs on the Free plan.

Decides: CI can render the loops, as a matrix with one job per shader. The longest job is then 14 min (28 min at half speed). A single job does not fit when most shaders cost as much as `liquid_metal`.

## 3. `pkg/ui` on the Iris Xe

The `ui.smoke` example from the `v0.0.23` source, built with wgpu-native v29.0.1.1 through a `BLOOD_CC` wrapper (see the `pkg/ui` README).

- A window opens on Wayland: title "Blood UI smoke", 640x400 points.
- wgpu uses the Intel adapter: the process maps `/usr/lib/libvulkan_intel.so` and holds `/dev/dri/renderD128`.
- `--headless-render out.png --frames 2` exits 0 and writes a correct PNG. GPU submit time was 240 us at p50 and 4.4 ms at p99 over 18 submits.
- No errors or warnings. One of the three example icons renders as a missing-glyph box.
- wgpu-native is not installed on this laptop. The check used a temporary copy, so building the gallery app needs a permanent install first.

Decides: the native gallery app can be built on `pkg/ui` on this laptop.

## 4. WebGPU in headless Chrome

`spikes/webgpu-probe`, [run 51981276299](https://github.com/NovusEdge/serum/actions/runs/51981276299): Chrome for Testing 159.0.8154.112, `--headless=new`, `ubuntu-latest` (image `ubuntu-26.04`).

| Flags | `navigator.gpu` | Adapter |
|---|---|---|
| `--enable-unsafe-webgpu --enable-features=Vulkan` | yes | no |
| `--enable-unsafe-webgpu --use-webgpu-adapter=swiftshader` | yes | no |
| `--enable-unsafe-webgpu --enable-features=Vulkan --use-angle=vulkan --disable-vulkan-surface` | yes | no |
| `--enable-unsafe-webgpu --enable-features=Vulkan --use-webgpu-adapter=swiftshader` | yes | no |

On the laptop, headless Chromium 158 also returned no adapter with the first three flag sets. Headed Chromium on the same machine, with the first flag set, returned an adapter (vendor `intel`, architecture `gen-12lp`), so the probe page itself works.

Decides: there is no known way yet to get WebGPU on a runner, so CI cannot gate the web gallery's live rendering. Not tried: headed Chrome under `xvfb-run`, which is the next thing to test.

## 5. WebGPU in Chrome on lavapipe

[run 51994091743](https://github.com/NovusEdge/serum/actions/runs/51994091743): Chrome for Testing 159.0.8154.112, `ubuntu-latest`, Mesa lavapipe (LLVM 22.1.2). `VK_ICD_FILENAMES` is set to the lavapipe ICD, and `vulkaninfo` reports `llvmpipe` as the device in every job.

| Mode | Flags | `navigator.gpu` | Adapter |
|---|---|---|---|
| `--headless=new` | `--enable-unsafe-webgpu --enable-features=Vulkan` | yes | no |
| `--headless=new` | `--enable-unsafe-webgpu --enable-features=Vulkan --use-vulkan=native --use-angle=vulkan` | yes | no |
| `--headless=new` | `--enable-unsafe-webgpu --enable-features=Vulkan,VulkanFromANGLE --use-angle=vulkan --ignore-gpu-blocklist` | yes | no |
| headed, `xvfb-run` | `--enable-unsafe-webgpu --enable-features=Vulkan` | yes | no |
| headed, `xvfb-run` | `--enable-unsafe-webgpu --enable-features=Vulkan --use-vulkan=native --use-angle=vulkan` | yes | no |
| headed, `xvfb-run` | `--enable-unsafe-webgpu --enable-features=Vulkan,VulkanFromANGLE --use-angle=vulkan --ignore-gpu-blocklist` | yes | no |

Decides: the CPU and GPU agreement check runs on the laptop in headed Chromium, which returned an adapter in check 4, before a shader batch merges.
