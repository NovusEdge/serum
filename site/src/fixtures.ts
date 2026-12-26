import type { Controls, Param, Runtime } from "./types.ts";

export const param = (over: Partial<Param>): Param => ({
  key: "k", type: "f32", offset: 0, control: "knob", label: "K", folder: "",
  min: 0, max: 1, step: 0.01, lanes: [0], options: [], hint: "", ...over,
});

// controls.json of soft_bands as serum-build wrote it (fields the gallery reads).
export const SOFT_BANDS: Controls = {
  shader: "soft_bands", animated: true, size: 48,
  params: [
    param({ key: "base", type: "vec3f", offset: 0, control: "color", lanes: [0.086275, 0.129412, 0.243137] }),
    param({ key: "band", type: "vec3f", offset: 16, control: "color", lanes: [0.909804, 0.658824, 0.486275] }),
    param({ key: "bands", type: "f32", offset: 28, min: 1, max: 12, lanes: [4] }),
    param({ key: "softness", type: "f32", offset: 32, min: 0.05, max: 1, lanes: [0.6] }),
    param({ key: "speed", type: "u32", offset: 36, control: "int", min: 0, max: 4, step: 1, lanes: [1] }),
  ],
};

// runtime.json layout of soft_bands as serum-build wrote it.
export const SOFT_BANDS_RUNTIME: Runtime = {
  shader: "soft_bands", size: 48, wgsl: "",
  layout: [
    { key: "base", type: "vec3f", offset: 0 },
    { key: "band", type: "vec3f", offset: 16 },
    { key: "bands", type: "f32", offset: 28 },
    { key: "softness", type: "f32", offset: 32 },
    { key: "speed", type: "u32", offset: 36 },
  ],
};
