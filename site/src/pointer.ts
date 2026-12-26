export type Pointer = readonly [x: number, y: number];

/** `render_cpu`'s pointer (shader.blood:162-166), which every offline render uses. */
export const CENTRE: Pointer = [0.5, 0.5];

const clamp01 = (v: number) => Math.min(1, Math.max(0, v));

export function canvasPointer(clientX: number, clientY: number, rect: { left: number; top: number; width: number; height: number }): Pointer {
  return [clamp01((clientX - rect.left) / rect.width), clamp01((clientY - rect.top) / rect.height)];
}

export function trackPointer(canvas: HTMLCanvasElement, onChange: (p: Pointer) => void): () => void {
  const listening = new AbortController();
  const opts = { signal: listening.signal };
  const follow = (e: PointerEvent) => onChange(canvasPointer(e.clientX, e.clientY, canvas.getBoundingClientRect()));
  const recentre = () => onChange(CENTRE);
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
  canvas.addEventListener("pointerup", (e) => { if (e.pointerType === "touch") recentre(); }, opts);
  canvas.addEventListener("pointercancel", recentre, opts);
  canvas.addEventListener("pointerleave", recentre, opts);
  canvas.style.touchAction = "none";
  return () => {
    listening.abort();
    canvas.style.touchAction = "";
  };
}
