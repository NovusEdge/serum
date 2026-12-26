import type { Controls } from "./types.ts";
import { defaultTexts, normalizeText, type Texts } from "./values.ts";

export function decodeId(search: string, ids: readonly string[]): string | null {
  const id = new URLSearchParams(search).get("s");
  return id !== null && ids.includes(id) ? id : null;
}

export function rawValues(search: string): Map<string, string> {
  const raw = new Map<string, string>();
  for (const [k, v] of new URLSearchParams(search)) {
    if (k !== "s" && !raw.has(k)) raw.set(k, v);
  }
  return raw;
}

export function applyRaw(controls: Controls, raw: ReadonlyMap<string, string>): Texts {
  const texts = defaultTexts(controls);
  for (const p of controls.params) {
    const given = raw.get(p.key);
    if (given === undefined) continue;
    const text = normalizeText(p, given);
    if (text !== null) texts.set(p.key, text);
  }
  return texts;
}

export function encodeState(id: string, controls: Controls, texts: Texts): string {
  const q = new URLSearchParams({ s: id });
  const defaults = defaultTexts(controls);
  for (const p of controls.params) {
    // Hidden params belong to the host (the pointer trail), never to a link.
    if (p.control === "hidden") continue;
    const text = texts.get(p.key);
    if (text === undefined || text === defaults.get(p.key)) continue;
    q.set(p.key, p.control === "color" ? text.slice(1) : text);
  }
  return "?" + q.toString().replaceAll("%2C", ",");
}
