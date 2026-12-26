import type { Controls, Param } from "./types.ts";

export type Texts = Map<string, string>;

export function laneCount(type: string): number {
  const m = /^vec([234])/.exec(type);
  return m ? Number(m[1]) : 1;
}

// No bool case: pkg/shader rejects bool in a uniform (toggles are u32).
export function laneKind(type: string): "f32" | "i32" | "u32" {
  if (type === "f32" || /^vec[234]f$/.test(type)) return "f32";
  if (type === "i32" || /^vec[234]i$/.test(type)) return "i32";
  if (type === "u32" || /^vec[234]u$/.test(type)) return "u32";
  throw new Error(`unknown uniform type ${type}`);
}

export function stepDecimals(step: number): number {
  const s = String(step);
  const exp = /e-(\d+)$/.exec(s);
  if (exp) return Math.min(6, Number(exp[1]));
  const dot = s.indexOf(".");
  return dot < 0 ? 0 : Math.min(6, s.length - dot - 1);
}

function snap(x: number, p: Param): string {
  let v = Math.min(p.max, Math.max(p.min, x));
  if (p.step > 0) v = Math.min(p.max, p.min + Math.round((v - p.min) / p.step) * p.step);
  if (laneKind(p.type) !== "f32") return String(Math.round(v));
  return String(Number(v.toFixed(stepDecimals(p.step))));
}

function hexOf(lanes: number[]): string {
  const bytes = lanes.map((v) => Math.round(Math.min(1, Math.max(0, v)) * 255));
  // pkg/shader writes an opaque RGBA colour as #rrggbb (color.blood hex_of).
  if (bytes.length === 4 && bytes[3] === 255) bytes.pop();
  return "#" + bytes.map((b) => b.toString(16).padStart(2, "0")).join("");
}

export function normalizeText(p: Param, raw: string): string | null {
  const t = raw.trim();
  switch (p.control) {
    case "color": {
      const m = /^#?([0-9a-f]{6}|[0-9a-f]{8})$/i.exec(t);
      if (!m || (m[1]!.length === 8 && laneCount(p.type) !== 4)) return null;
      return hexOf(lanesOf(p, "#" + m[1]!.toLowerCase()));
    }
    case "choice":
      return p.options.includes(t) ? t : null;
    case "toggle":
      return t === "true" || t === "1" ? "true" : t === "false" || t === "0" ? "false" : null;
    case "monitor":
    case "hidden":
      return null;
    default: {
      const parts = t.split(",").map((s) => s.trim());
      if (parts.length !== laneCount(p.type) || parts.some((s) => s === "")) return null;
      const xs = parts.map(Number);
      if (xs.some((x) => !Number.isFinite(x))) return null;
      return xs.map((x) => snap(x, p)).join(",");
    }
  }
}

export function lanesOf(p: Param, text: string): number[] {
  switch (p.control) {
    case "color": {
      const hex = text.slice(1);
      const lanes = [0, 2, 4, 6].filter((i) => i < hex.length).map((i) => parseInt(hex.slice(i, i + 2), 16) / 255);
      if (laneCount(p.type) === 4 && lanes.length === 3) lanes.push(1);
      return lanes;
    }
    case "choice":
      return [p.options.indexOf(text)];
    case "toggle":
      return [text === "true" ? 1 : 0];
    default:
      return text.split(",").map(Number);
  }
}

export function defaultText(p: Param): string {
  switch (p.control) {
    case "color":
      return hexOf(p.lanes);
    case "choice":
      return p.options[p.lanes[0] ?? 0] ?? "";
    case "toggle":
      return p.lanes[0] ? "true" : "false";
    default:
      // Not snapped: a default off the step grid must reach the GPU exactly as the CPU used it.
      return p.lanes.map((v) => String(Number(v.toFixed(6)))).join(",");
  }
}

export function defaultTexts(c: Controls): Texts {
  return new Map(c.params.map((p) => [p.key, defaultText(p)]));
}

/** Labels under a whole-number slider; none when more than 12 steps would crowd the track. */
export function tickLabels(p: Param): string[] {
  if (p.step < 1) return [];
  const steps = Math.floor((p.max - p.min) / p.step);
  return steps > 12 ? [] : Array.from({ length: steps + 1 }, (_, i) => String(p.min + i * p.step));
}
