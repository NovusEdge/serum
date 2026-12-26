import type { Controls, Param } from "./types.ts";
import { laneCount, normalizeText, stepDecimals, tickLabels, type Texts } from "./values.ts";

type OnChange = (key: string, text: string) => void;

function element<K extends keyof HTMLElementTagNameMap>(tag: K, className = "", text = ""): HTMLElementTagNameMap[K] {
  const e = document.createElement(tag);
  e.className = className;
  e.textContent = text;
  return e;
}

function tabs(p: Param, options: [text: string, label: string][], text: string, enabled: boolean, emit: (raw: string) => void): HTMLElement {
  const group = element("div", "tabs");
  group.setAttribute("role", "group");
  group.setAttribute("aria-label", p.label);
  for (const [value, label] of options) {
    const b = element("button", "", label);
    b.type = "button";
    b.disabled = !enabled;
    b.setAttribute("aria-pressed", String(value === text));
    b.addEventListener("click", () => {
      for (const other of group.children) other.setAttribute("aria-pressed", String(other === b));
      emit(value);
    });
    group.append(b);
  }
  return group;
}

function swatch(p: Param, text: string, enabled: boolean, emit: (raw: string) => void): HTMLElement {
  const label = element("label", "swatch");
  const chip = element("i");
  chip.style.background = text;
  const code = element("code", "", text);
  const input = element("input");
  input.type = "color";
  input.value = text.slice(0, 7);
  input.disabled = !enabled;
  input.setAttribute("aria-label", p.label);
  // The native picker has no alpha, so the current alpha byte is carried over.
  let alpha = text.slice(7);
  input.addEventListener("input", () => {
    const next = input.value + alpha;
    chip.style.background = next;
    code.textContent = next;
    emit(next);
  });
  label.append(chip, code, input);
  return label;
}

function sliders(p: Param, text: string, enabled: boolean, out: HTMLOutputElement, emit: (raw: string) => void): HTMLElement[] {
  const decimals = p.step >= 1 ? 0 : stepDecimals(p.step);
  const show = (t: string) => t.split(",").map((v) => Number(v).toFixed(decimals)).join(", ");
  out.textContent = show(text);
  const lanes = text.split(",");
  const inputs: HTMLInputElement[] = [];
  const count = laneCount(p.type);
  for (let i = 0; i < count; i++) {
    const input = element("input");
    input.type = "range";
    input.id = count === 1 ? `k-${p.key}` : `k-${p.key}-${i}`;
    if (count > 1) input.setAttribute("aria-label", `${p.label} ${i + 1}`);
    input.min = String(p.min);
    input.max = String(p.max);
    input.step = p.step > 0 ? String(p.step) : "any";
    input.value = lanes[i] ?? String(p.min);
    input.disabled = !enabled;
    const fill = () => input.style.setProperty("--fill", `${(100 * (Number(input.value) - p.min)) / (p.max - p.min)}%`);
    fill();
    input.addEventListener("input", () => {
      fill();
      const raw = inputs.map((x) => x.value).join(",");
      out.textContent = show(raw);
      emit(raw);
    });
    inputs.push(input);
  }
  const ticks = tickLabels(p);
  if (!ticks.length) return inputs;
  const row = element("div", "ticks");
  row.append(...ticks.map((t) => element("span", "", t)));
  return [...inputs, row];
}

function control(p: Param, text: string, enabled: boolean, onChange: OnChange): HTMLElement {
  const box = element("div", "ctl");
  const head = element("div", "row");
  const name = element("label", "", p.label.toLowerCase());
  head.append(name);
  box.append(head);
  if (p.hint) box.title = p.hint;
  const emit = (raw: string) => {
    const t = normalizeText(p, raw);
    if (t !== null) onChange(p.key, t);
  };
  switch (p.control) {
    case "color":
      box.append(swatch(p, text, enabled, emit));
      break;
    case "choice":
      box.append(tabs(p, p.options.map((o) => [o, o.toUpperCase()]), text, enabled, emit));
      break;
    case "toggle":
      box.append(tabs(p, [["false", "OFF"], ["true", "ON"]], text, enabled, emit));
      break;
    default: {
      const out = element("output");
      head.append(out);
      name.htmlFor = `k-${p.key}`;
      box.append(...sliders(p, text, enabled, out, emit));
    }
  }
  return box;
}

export function renderControls(root: HTMLElement, controls: Controls, texts: Texts, enabled: boolean, onChange: OnChange): void {
  root.replaceChildren();
  let group = root;
  let folder = "";
  for (const p of controls.params) {
    if (p.control === "monitor" || p.control === "hidden") continue;
    if (p.folder !== folder) {
      folder = p.folder;
      group = root;
      if (folder) {
        group = element("fieldset");
        group.append(element("legend", "label", folder));
        root.append(group);
      }
    }
    group.append(control(p, texts.get(p.key) ?? "", enabled, onChange));
  }
}
