import type { Group } from "./order.ts";
import type { IndexEntry } from "./types.ts";

export function renderRail(root: HTMLElement, groups: Group[], onPick: (id: string) => void, onRow: (row: HTMLElement, entry: IndexEntry) => void): void {
  root.replaceChildren();
  for (const g of groups) {
    const h = document.createElement("h2");
    h.className = "label";
    const count = document.createElement("small");
    count.textContent = String(g.entries.length);
    h.append(g.label, count);
    root.append(h);
    if (!g.entries.length) {
      const none = document.createElement("p");
      none.className = "empty";
      none.textContent = "none yet";
      root.append(none);
    }
    for (const e of g.entries) {
      const a = document.createElement("a");
      a.className = "rail-row";
      a.href = `?s=${e.id}`;
      a.dataset.id = e.id;
      const name = document.createElement("span");
      name.textContent = e.name.toLowerCase();
      a.append(name);
      a.addEventListener("click", (ev) => {
        if (ev.metaKey || ev.ctrlKey || ev.shiftKey || ev.button !== 0) return;
        ev.preventDefault();
        onPick(e.id);
      });
      onRow(a, e);
      root.append(a);
    }
  }
}

export function markSelected(root: HTMLElement, id: string): void {
  for (const a of root.querySelectorAll<HTMLElement>(".rail-row")) {
    const selected = a.dataset.id === id;
    a.setAttribute("aria-current", String(selected));
    if (!selected) continue;
    // Not scrollIntoView, which would also scroll the page under a reader who is further down.
    const row = a.getBoundingClientRect();
    const box = root.getBoundingClientRect();
    if (row.top < box.top + 40) root.scrollTop += row.top - box.top - 40;
    else if (row.bottom > box.bottom - 30) root.scrollTop += row.bottom - box.bottom + 30;
  }
}
