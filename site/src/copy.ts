export interface CopyBox {
  set(blood: string, wgsl: string): void;
}

function highlighted(blood: string): (Node | string)[] {
  return blood.split(/("(?:[^"\\]|\\.)*"|\blet\b)/).map((part) => {
    if (part !== "let" && !part.startsWith('"')) return part;
    const span = document.createElement("span");
    span.className = part === "let" ? "kw" : "str";
    span.textContent = part;
    return span;
  });
}

export function copyBox(root: HTMLElement): CopyBox {
  const code = root.querySelector("code")!;
  const button = root.querySelector<HTMLButtonElement>("[data-copy]")!;
  const tabs = root.querySelectorAll<HTMLButtonElement>("[role=tab]");
  const sources = { blood: "", wgsl: "" };
  let selected: keyof typeof sources = "blood";
  const show = () => {
    code.replaceChildren(...(selected === "blood" ? highlighted(sources.blood) : [sources.wgsl]));
    for (const t of tabs) t.setAttribute("aria-selected", String(t.dataset.tab === selected));
  };
  for (const t of tabs) {
    t.addEventListener("click", () => {
      selected = t.dataset.tab as keyof typeof sources;
      show();
    });
  }
  button.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(sources[selected]);
      button.textContent = "copied";
      button.dataset.done = "";
    } catch {
      getSelection()?.selectAllChildren(code);
      button.textContent = "press ctrl+c";
    }
    setTimeout(() => {
      button.textContent = "copy";
      delete button.dataset.done;
    }, 1200);
  });
  return {
    set(blood, wgsl) {
      Object.assign(sources, { blood, wgsl });
      show();
    },
  };
}
