# Upstream issues (drafts)

Drafts for the Blood repository. None is filed until the owner approves it.

## pkg/shader: report loop budget exhaustion from the CPU renderer

Status: draft, not filed.

**Title:** pkg/shader: let a caller learn that a render ran out of the loop budget

**Body:**

At v0.0.23 a pixel that uses up the shared budget of 256 loop iterations leaves the loop and keeps rendering. In `pkg/shader/interp.blood`, the `S_LOOP` arm of `exec` has:

```blood
.SharedBreak => {
    if vm.loop_iters >= GPU_LOOP_BUDGET { break }
    vm.loop_iters += 1
},
```

`render_cpu` succeeds, and no public API says it happened. This matches the GPU guard, so comparing CPU and GPU images cannot find it either.

We check a library of shaders automatically and want to refuse one that silently truncates a loop at its defaults or at a slider extreme.

Suggested API, keeping `render_cpu` as it is:

```blood
pub struct RenderStats { pub budget_exhausted_pixels: u64 }
pub fn Shader.render_cpu_stats(sh: Shader, vals: Vec<V>, w: u64, h: u64, time: f32, mut out: Vec<u8>) -> RenderStats fails { Error }
```
