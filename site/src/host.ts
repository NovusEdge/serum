import type { Runtime } from "./types.ts";
import { packFrame, paramsBufferSize, type FrameInput } from "./uniforms.ts";

export class MountError extends Error {}

export async function requestDevice(): Promise<GPUDevice | null> {
  if (!("gpu" in navigator)) return null;
  const adapter = await navigator.gpu.requestAdapter();
  return adapter ? adapter.requestDevice() : null;
}

export interface Mounted {
  setParams(bytes: ArrayBuffer): void;
  draw(context: GPUCanvasContext, frame: FrameInput): void;
  readPixels(frame: FrameInput): Promise<Uint8Array>;
  destroy(): void;
}

interface Target {
  pipeline: GPURenderPipeline;
  bind: GPUBindGroup;
}

export async function mount(device: GPUDevice, runtime: Runtime, canvasFormat: GPUTextureFormat): Promise<Mounted> {
  const module = device.createShaderModule({ label: runtime.shader, code: runtime.wgsl });
  const errors = (await module.getCompilationInfo()).messages.filter((m) => m.type === "error");
  if (errors.length > 0) throw new MountError(errors.map((m) => `line ${m.lineNum}: ${m.message}`).join("\n"));

  const frameBuffer = device.createBuffer({ size: 32, usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST });
  const paramsBuffer = device.createBuffer({ size: paramsBufferSize(runtime.size), usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST });
  const targets = new Map<GPUTextureFormat, Target>();

  async function target(format: GPUTextureFormat): Promise<Target> {
    const known = targets.get(format);
    if (known) return known;
    let pipeline: GPURenderPipeline;
    try {
      pipeline = await device.createRenderPipelineAsync({
        layout: "auto",
        vertex: { module, entryPoint: "shader_vs" },
        fragment: { module, entryPoint: "shader_fs", targets: [{ format }] },
      });
    } catch (e) {
      throw new MountError(String(e));
    }
    // An "auto" layout belongs to its pipeline, so each target gets its own bind group.
    const bind = device.createBindGroup({
      layout: pipeline.getBindGroupLayout(0),
      entries: [
        { binding: 0, resource: { buffer: frameBuffer } },
        { binding: 1, resource: { buffer: paramsBuffer } },
      ],
    });
    const t = { pipeline, bind };
    targets.set(format, t);
    return t;
  }

  function encode(view: GPUTextureView, t: Target, frame: FrameInput): GPUCommandEncoder {
    device.queue.writeBuffer(frameBuffer, 0, packFrame(frame));
    const enc = device.createCommandEncoder();
    const pass = enc.beginRenderPass({ colorAttachments: [{ view, loadOp: "clear", storeOp: "store", clearValue: [0, 0, 0, 1] }] });
    pass.setPipeline(t.pipeline);
    pass.setBindGroup(0, t.bind);
    pass.draw(3);
    pass.end();
    return enc;
  }

  const canvasTarget = await target(canvasFormat);

  return {
    setParams(bytes) {
      device.queue.writeBuffer(paramsBuffer, 0, bytes);
    },
    draw(context, frame) {
      const enc = encode(context.getCurrentTexture().createView(), canvasTarget, frame);
      device.queue.submit([enc.finish()]);
    },
    async readPixels(frame) {
      const t = await target("rgba8unorm");
      const { width: w, height: h } = frame;
      const texture = device.createTexture({ size: [w, h], format: "rgba8unorm", usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC });
      const rowBytes = w * 4;
      const paddedRow = Math.ceil(rowBytes / 256) * 256;
      const out = device.createBuffer({ size: paddedRow * h, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ });
      const enc = encode(texture.createView(), t, frame);
      enc.copyTextureToBuffer({ texture }, { buffer: out, bytesPerRow: paddedRow }, [w, h]);
      device.queue.submit([enc.finish()]);
      await out.mapAsync(GPUMapMode.READ);
      const padded = new Uint8Array(out.getMappedRange());
      const pixels = new Uint8Array(rowBytes * h);
      for (let y = 0; y < h; y++) pixels.set(padded.subarray(y * paddedRow, y * paddedRow + rowBytes), y * rowBytes);
      out.unmap();
      out.destroy();
      texture.destroy();
      return pixels;
    },
    destroy() {
      frameBuffer.destroy();
      paramsBuffer.destroy();
    },
  };
}
