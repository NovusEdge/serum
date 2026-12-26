import type { Controls } from "./types.ts";
import { defaultTexts, type Texts } from "./values.ts";

// Blood writes a literal `$` as `$$`; it has no `\$` escape.
export function bloodString(s: string): string {
  return '"' + s.replaceAll("\\", "\\\\").replaceAll('"', '\\"').replaceAll("$", "$$$$").replaceAll("\r", "\\r") + '"';
}

export function bloodSnippet(id: string, controls: Controls, texts: Texts): string {
  const load = `let sh = serum.load(${bloodString(id)})?`;
  const defaults = defaultTexts(controls);
  const settings = controls.params
    .filter((p) => p.control !== "hidden" && texts.get(p.key) !== defaults.get(p.key))
    .map((p) => `shader.Setting { name: ${bloodString(p.key)}, value: ${bloodString(texts.get(p.key)!)} }`);
  if (settings.length === 0) return `${load}\nlet vals = shader.default_values(sh.schema())`;
  return `${load}\nlet vals = shader.bind_values(sh.schema(), [${settings.join(", ")}], [])?`;
}
