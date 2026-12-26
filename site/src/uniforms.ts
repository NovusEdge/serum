import type { Controls, LayoutField, Runtime } from "./types.ts";
import { laneCount, laneKind, lanesOf, type Texts } from "./values.ts";

export interface FrameInput {
  width: number;
  height: number;
  time: number;
  dpr: number;
  pointerX: number;
  pointerY: number;
  seed: number;
}

export function cpuFrame(width: number, height: number, time: number): FrameInput {
  return { width, height, time, dpr: 1, pointerX: 0.5, pointerY: 0.5, seed: 0 };
}

export function packFrame(f: FrameInput): ArrayBuffer {
  return new Float32Array([f.width, f.height, f.time, f.dpr, f.pointerX, f.pointerY, f.seed, 0]).buffer;
}

export function paramsBufferSize(size: number): number {
  return Math.max(16, Math.ceil(size / 16) * 16);
}

export function packParams(size: number, layout: LayoutField[], lanes: ReadonlyMap<string, number[]>): ArrayBuffer {
  const buf = new ArrayBuffer(paramsBufferSize(size));
  const view = new DataView(buf);
  for (const field of layout) {
    const values = lanes.get(field.key) ?? [];
    const kind = laneKind(field.type);
    for (let i = 0; i < laneCount(field.type); i++) {
      const x = values[i] ?? 0;
      const at = field.offset + i * 4;
      if (kind === "f32") view.setFloat32(at, x, true);
      else if (kind === "i32") view.setInt32(at, Math.trunc(x), true);
      else view.setUint32(at, x < 0 ? 0 : Math.trunc(x), true);
    }
  }
  return buf;
}

export function paramBytes(runtime: Runtime, controls: Controls, texts: Texts): ArrayBuffer {
  const lanes = new Map(controls.params.map((p) => [p.key, lanesOf(p, texts.get(p.key) ?? "")]));
  return packParams(runtime.size, runtime.layout, lanes);
}
