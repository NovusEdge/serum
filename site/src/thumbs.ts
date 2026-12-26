// Frame 0 at default values, rendered on the visitor's GPU for a shader whose image is missing.
import { fetchControls, fetchRuntime } from "./data.ts";
import { mount } from "./host.ts";
import { cpuFrame, paramBytes } from "./uniforms.ts";
import { defaultTexts } from "./values.ts";

const WIDTH = 320;
const HEIGHT = 180;

/** Resolves to a data URL, or null when this browser or shader cannot render one. */
export type Thumbnail = (id: string) => Promise<string | null>;

async function render(device: GPUDevice, id: string): Promise<string> {
  const [controls, runtime] = await Promise.all([fetchControls(id), fetchRuntime(id)]);
  const m = await mount(device, runtime, "rgba8unorm");
  try {
    m.setParams(paramBytes(runtime, controls, defaultTexts(controls)));
    const pixels = await m.readPixels(cpuFrame(WIDTH, HEIGHT, 0));
    const canvas = document.createElement("canvas");
    canvas.width = WIDTH;
    canvas.height = HEIGHT;
    canvas.getContext("2d")!.putImageData(new ImageData(new Uint8ClampedArray(pixels), WIDTH, HEIGHT), 0, 0);
    return canvas.toDataURL();
  } finally {
    m.destroy();
  }
}

export function thumbnails(device: GPUDevice | null): Thumbnail {
  const cache = new Map<string, Promise<string | null>>();
  return (id) => {
    let url = cache.get(id);
    if (!url) {
      url = device ? render(device, id).catch(() => null) : Promise.resolve(null);
      cache.set(id, url);
    }
    return url;
  };
}
