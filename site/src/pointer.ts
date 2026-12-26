export type Pointer = readonly [x: number, y: number];

/** `render_cpu`'s pointer (shader.blood:162-166), which every offline render uses. */
export const CENTRE: Pointer = [0.5, 0.5];

const clamp01 = (v: number) => Math.min(1, Math.max(0, v));

export function canvasPointer(clientX: number, clientY: number, rect: { left: number; top: number; width: number; height: number }): Pointer {
  return [clamp01((clientX - rect.left) / rect.width), clamp01((clientY - rect.top) / rect.height)];
}

const IDLE_MS = 2500;

// What the shader sees: the real pointer, held where it left for IDLE_MS, then a slow wander so an
// interactive demo keeps moving. Every change of target is eased, so the output never jumps.
export class PointerFeed {
  private last: Pointer | null = null;
  private inside = false;
  private leftAt = -Infinity;
  private eased: Pointer = CENTRE;
  private steppedAt: number | null = null;
  private readonly wanders: boolean;

  constructor(wanders: boolean) {
    this.wanders = wanders;
  }

  move(p: Pointer): void {
    this.last = p;
    this.inside = true;
  }

  leave(now: number): void {
    if (this.inside) this.leftAt = now;
    this.inside = false;
  }

  /** The unsmoothed pointer while it is over the canvas. */
  get hovered(): Pointer | null {
    return this.inside ? this.last : null;
  }

  step(now: number): Pointer {
    const idle: Pointer = this.wanders ? [0.5 + 0.28 * Math.sin(now / 3100), 0.5 + 0.2 * Math.sin(now / 2300 + 1.3)] : CENTRE;
    const target = this.last && (this.inside || now - this.leftAt < IDLE_MS) ? this.last : idle;
    const dt = this.steppedAt === null ? 0 : Math.min(0.1, (now - this.steppedAt) / 1000);
    this.steppedAt = now;
    const k = 1 - Math.exp(-dt * (this.inside ? 30 : 2.5));
    this.eased = [this.eased[0] + (target[0] - this.eased[0]) * k, this.eased[1] + (target[1] - this.eased[1]) * k];
    return this.eased;
  }
}

export function trackPointer(canvas: HTMLCanvasElement, onMove: (p: Pointer) => void, onLeave: () => void): () => void {
  const listening = new AbortController();
  const opts = { signal: listening.signal };
  const follow = (e: PointerEvent) => onMove(canvasPointer(e.clientX, e.clientY, canvas.getBoundingClientRect()));
  canvas.addEventListener("pointerdown", (e) => {
    if (e.pointerType !== "touch") return;
    canvas.setPointerCapture(e.pointerId);
    follow(e);
  }, opts);
  canvas.addEventListener("pointermove", (e) => {
    // A touch that started off the canvas is a scroll, not a drag.
    if (e.pointerType === "touch" && !canvas.hasPointerCapture(e.pointerId)) return;
    follow(e);
  }, opts);
  canvas.addEventListener("pointerup", (e) => { if (e.pointerType === "touch") onLeave(); }, opts);
  canvas.addEventListener("pointercancel", onLeave, opts);
  canvas.addEventListener("pointerleave", onLeave, opts);
  canvas.style.touchAction = "none";
  return () => {
    listening.abort();
    canvas.style.touchAction = "";
  };
}
