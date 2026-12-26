import { Clock } from "./clock.ts";
import { dataUrl } from "./data.ts";
import { mount, MountError, type Mounted } from "./host.ts";
import { CENTRE, PointerFeed, trackPointer } from "./pointer.ts";
import { Trail, trailOffsets } from "./trail.ts";
import type { IndexEntry, Runtime } from "./types.ts";

const MAX_CANVAS_WIDTH = 1920;
const NO_WEBGPU = "sliders need WebGPU. this browser plays the pre-rendered loop.";
const BROKEN = "this shader could not start on your GPU. showing the pre-rendered loop.";
const LOST = "WebGPU stopped. showing the pre-rendered loop.";

interface Shown {
  entry: IndexEntry;
  trail: number[] | null;
}

export class Stage {
  readonly clock = new Clock();
  private readonly still: HTMLImageElement;
  private readonly canvas: HTMLCanvasElement;
  private readonly loop: HTMLVideoElement;
  private readonly mode: HTMLElement;
  private readonly device: GPUDevice | null;
  private readonly onFallback: (message: string) => void;
  private readonly context: GPUCanvasContext | null = null;
  private readonly format: GPUTextureFormat = "bgra8unorm";
  private readonly feed = new PointerFeed(!matchMedia("(prefers-reduced-motion: reduce)").matches);
  private readonly trail = new Trail();
  private stopPointer: (() => void) | null = null;
  private shown: Shown | null = null;
  private mounted: Mounted | null = null;
  // The packed params, kept so the trail lanes can be rewritten every frame.
  private params = new ArrayBuffer(0);
  private onScreen = true;
  private needsDraw = false;
  private frameRequest = 0;

  constructor(root: HTMLElement, device: GPUDevice | null, onFallback: (message: string) => void) {
    this.device = device;
    this.onFallback = onFallback;
    this.still = new Image();
    this.still.alt = "";
    root.prepend(this.still);
    this.canvas = root.querySelector(".stage-canvas")!;
    this.loop = root.querySelector(".stage-loop")!;
    this.mode = root.querySelector(".mode")!;
    this.still.addEventListener("error", () => (this.still.hidden = true));
    if (device) {
      this.context = this.canvas.getContext("webgpu");
      this.format = navigator.gpu.getPreferredCanvasFormat();
      this.context?.configure({ device, format: this.format, alphaMode: "opaque" });
      void device.lost.then((info) => {
        if (info.reason !== "destroyed") this.fallBack(LOST);
      });
    }
    new ResizeObserver(() => this.resize()).observe(root);
    new IntersectionObserver(([e]) => {
      this.onScreen = e?.isIntersecting ?? true;
      if (!this.onScreen) this.clock.stop();
      this.schedule();
    }).observe(root);
  }

  get live(): boolean {
    return this.mounted !== null;
  }

  async show(entry: IndexEntry, runtime: Runtime, params: ArrayBuffer): Promise<boolean> {
    const shown: Shown = { entry, trail: trailOffsets(runtime.layout) };
    this.shown = shown;
    this.unmount();
    this.still.src = dataUrl(entry.id, "still.png");
    this.still.hidden = false;
    this.canvas.hidden = true;
    this.loop.hidden = true;
    this.loop.pause();
    this.mode.textContent = "";
    if (!this.device || !this.context) return this.fallBack(NO_WEBGPU);
    let m: Mounted;
    try {
      m = await mount(this.device, runtime, this.format);
    } catch (err) {
      if (!(err instanceof MountError)) throw err;
      console.error(`${entry.id}: ${err.message}`);
      return this.shown === shown ? this.fallBack(BROKEN) : false;
    }
    if (this.shown !== shown) {
      m.destroy();
      return false;
    }
    this.mounted = m;
    this.clock.restart();
    this.trail.reset();
    if (entry.interactive) {
      this.stopPointer = trackPointer(this.canvas, (p) => this.feed.move(p), () => this.feed.leave(performance.now()));
    }
    this.canvas.hidden = false;
    this.mode.textContent = "live · webgpu";
    this.setParams(params);
    return true;
  }

  setParams(params: ArrayBuffer): void {
    this.params = params;
    this.mounted?.setParams(params);
    this.redraw();
  }

  redraw(): void {
    this.needsDraw = true;
    this.schedule();
  }

  private unmount(): void {
    this.stopPointer?.();
    this.stopPointer = null;
    this.feed.leave(performance.now());
    this.mounted?.destroy();
    this.mounted = null;
  }

  private fallBack(message: string): false {
    this.unmount();
    const e = this.shown?.entry;
    this.canvas.hidden = true;
    if (e && e.frames > 0) {
      this.loop.poster = dataUrl(e.id, "still.png");
      this.loop.src = dataUrl(e.id, "loop.mp4");
      this.loop.hidden = false;
      this.still.hidden = true;
      // A refused autoplay leaves the poster, which is the still.
      void this.loop.play().catch(() => {});
      this.mode.textContent = "pre-rendered loop";
    }
    this.onFallback(message);
    return false;
  }

  private resize(): void {
    const width = Math.min(MAX_CANVAS_WIDTH, Math.round(this.canvas.parentElement!.clientWidth * devicePixelRatio));
    this.canvas.width = width;
    this.canvas.height = Math.round((width * 9) / 16);
    this.redraw();
  }

  private schedule(): void {
    if (this.frameRequest || !this.onScreen || !this.mounted || !this.shown) return;
    const { period, interactive } = this.shown.entry;
    if (!this.needsDraw && period === null && !interactive) return;
    this.frameRequest = requestAnimationFrame((now) => this.tick(now));
  }

  private tick(now: number): void {
    this.frameRequest = 0;
    const m = this.mounted;
    if (!m || !this.shown || !this.context) return;
    const { entry, trail } = this.shown;
    const pointer = entry.interactive ? this.feed.step(now) : CENTRE;
    if (trail) {
      this.trail.sample(this.feed.hovered, now, this.canvas.width, this.canvas.height);
      this.trail.write(this.params, trail, now);
      m.setParams(this.params);
    }
    m.draw(this.context, {
      width: this.canvas.width, height: this.canvas.height,
      time: entry.period === null ? 0 : this.clock.tick(now, entry.period),
      dpr: devicePixelRatio, pointerX: pointer[0], pointerY: pointer[1], seed: 0,
    });
    // The still stays under the canvas until there is a frame to cover it.
    this.still.hidden = true;
    this.needsDraw = false;
    this.schedule();
  }
}
