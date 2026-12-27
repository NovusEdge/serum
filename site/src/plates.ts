import { dataUrl } from "./data.ts";
import type { Thumbnail } from "./thumbs.ts";
import type { IndexEntry } from "./types.ts";

export function renderPlates(root: HTMLElement, shaders: IndexEntry[], thumb: Thumbnail, onPick: (id: string) => void): void {
  root.replaceChildren();
  for (const e of shaders) {
    const plate = document.createElement("button");
    plate.type = "button";
    plate.className = "plate";
    const img = document.createElement("img");
    img.alt = "";
    img.loading = "lazy";
    img.addEventListener("error", () => void thumb(e.id).then((url) => {
      if (url) img.src = url;
      // No WebGPU either: an empty plate beats the browser's broken-image icon.
      else img.style.visibility = "hidden";
    }), { once: true });
    img.src = dataUrl(e.id, "still.png");
    const caption = document.createElement("div");
    const name = document.createElement("b");
    name.textContent = e.name.toLowerCase();
    caption.append(name, ` · ${e.category} · ${e.period === null ? "static" : `${e.period}s loop`}`);
    plate.append(img, caption);
    plate.addEventListener("click", () => onPick(e.id));
    root.append(plate);
  }
}
