import { fetchControls, fetchRuntime } from "../../site/src/data.ts";
import { mount, requestDevice } from "../../site/src/host.ts";
import { paramBytes } from "../../site/src/uniforms.ts";
import { defaultTexts } from "../../site/src/values.ts";
import { CLIPS, FPS, HEIGHT, WIDTH } from "../src/timeline.ts";

// Renders frames [from, to) of one clip through the gallery's own WebGPU host at default params
// and POSTs raw RGBA frames to the capture server, which pipes them into ffmpeg. Awaiting each
// POST is the backpressure: a 1080p frame is 8 MB, and queued frames would exhaust the tab.
async function run(name: string, from: number, to: number): Promise<string> {
  const device = await requestDevice();
  if (!device) throw new Error("no WebGPU adapter");
  const clip = CLIPS.find((c) => c.name === name);
  if (!clip) throw new Error(`no clip ${name}`);
  const [controls, runtime] = await Promise.all([fetchControls(clip.shader), fetchRuntime(clip.shader)]);
  const m = await mount(device, runtime, "rgba8unorm");
  try {
    m.setParams(paramBytes(runtime, controls, defaultTexts(controls)));
    for (let f = from; f < to; f++) {
      const [pointerX, pointerY] = clip.pointer?.(f) ?? [0.5, 0.5];
      const time = Math.fround(clip.start + f / FPS);
      const pixels = await m.readPixels({ width: WIDTH, height: HEIGHT, time, dpr: 1, pointerX, pointerY, seed: 0 });
      const r = await fetch(`/__frame?clip=${clip.name}&frame=${f}&of=${clip.frames}`, { method: "POST", body: pixels });
      if (!r.ok) throw new Error(`${clip.name} frame ${f}: ${await r.text()}`);
    }
  } finally {
    m.destroy();
    device.destroy();
  }
  return `${device.adapterInfo.vendor} ${device.adapterInfo.architecture}`;
}

Object.assign(window, { capture: run });
