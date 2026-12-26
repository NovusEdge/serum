// Interim pointer history until pkg/shader has frame.trail: hidden params trail0..trail11, each
// (x, y, age_seconds, speed) with speed in canvas short sides per second (shaders/ripple_water.wgsl).
import type { Pointer } from "./pointer.ts";
import type { LayoutField } from "./types.ts";

const SLOTS = 12;
// Twelve slots at this spacing span about a second of motion.
const STEP_MS = 80;
// Past any shader's fade-out, so an unused slot draws nothing.
const NEVER = 1e9;

interface Sample { x: number; y: number; at: number; speed: number }

/** Byte offsets of trail0..trail11, or null for a shader that has no trail. */
export function trailOffsets(layout: LayoutField[]): number[] | null {
  const offsets = Array.from({ length: SLOTS }, (_, i) => layout.find((f) => f.key === `trail${i}`)?.offset);
  return offsets.every((o) => o !== undefined) ? offsets : null;
}

export class Trail {
  private samples: Sample[] = [];
  private from: { p: Pointer; at: number } | null = null;

  reset(): void {
    this.samples = [];
    this.from = null;
  }

  /** `p` is the real pointer while it hovers the canvas, never the idle wander; null otherwise. */
  sample(p: Pointer | null, now: number, width: number, height: number): void {
    if (!p) {
      // Re-entering elsewhere must not read as one fast stroke across the gap.
      this.from = null;
      return;
    }
    if (!this.from) {
      this.from = { p, at: now };
      return;
    }
    if (now - this.from.at < STEP_MS) return;
    const moved = Math.hypot((p[0] - this.from.p[0]) * width, (p[1] - this.from.p[1]) * height) / Math.min(width, height);
    if (moved > 0.003) {
      // After a rest the elapsed time is mostly stillness, so it is capped.
      const dt = Math.min(now - this.from.at, 2 * STEP_MS) / 1000;
      this.samples.unshift({ x: p[0], y: p[1], at: now, speed: moved / dt });
      this.samples.length = Math.min(this.samples.length, SLOTS);
    }
    this.from = { p, at: now };
  }

  write(params: ArrayBuffer, offsets: number[], now: number): void {
    offsets.forEach((offset, i) => {
      const s = this.samples[i];
      new Float32Array(params, offset, 4).set(s ? [s.x, s.y, Math.max(0, (now - s.at) / 1000), s.speed] : [0.5, 0.5, NEVER, 0]);
    });
  }
}
