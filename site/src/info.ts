import type { Controls, Gates, IndexEntry } from "./types.ts";

export function renderInfo(root: HTMLElement, entry: IndexEntry, controls: Controls, gates: Gates | null): void {
  const h1 = document.createElement("h1");
  h1.textContent = entry.name.toLowerCase();
  const about = document.createElement("p");
  about.className = "about";
  about.textContent = entry.about;
  const stamps = document.createElement("div");
  stamps.className = "stamps";
  const visible = controls.params.filter((p) => p.control !== "hidden" && p.control !== "monitor").length;
  const items = [entry.category.toUpperCase(), entry.period === null ? "static" : `${entry.period}s loop`, `${visible} controls`];
  if (entry.interactive) items.push("interactive");
  if (gates && gates.errors.length === 0) items.push(gates.seamPsnr === null ? "gates passed" : `gates passed · seam ${gates.seamPsnr.toFixed(1)} dB`);
  items.forEach((text, i) => {
    const s = document.createElement("span");
    s.className = i === 0 ? "stamp" : "dim";
    s.textContent = text;
    stamps.append(s);
  });
  root.replaceChildren(h1, about, stamps);
}
