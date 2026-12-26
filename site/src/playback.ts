import type { Stage } from "./stage.ts";

/** The speed panel. Speed belongs to the page, so it survives switching shaders. */
export function playback(root: HTMLElement, stage: Stage): void {
  const out = root.querySelector("output")!;
  const fine = root.querySelector("input")!;
  const buttons = root.querySelectorAll<HTMLButtonElement>("button");
  const set = (speed: number) => {
    stage.clock.speed = speed;
    fine.value = String(speed);
    fine.style.setProperty("--fill", `${(100 * speed) / Number(fine.max)}%`);
    out.textContent = speed === 0 ? "paused" : `${Number(speed.toFixed(2))}×`;
    for (const b of buttons) b.setAttribute("aria-pressed", String(Number(b.dataset.speed) === speed));
    stage.redraw();
  };
  for (const b of buttons) b.addEventListener("click", () => set(Number(b.dataset.speed)));
  fine.addEventListener("input", () => set(Number(fine.value)));
  addEventListener("keydown", (e) => {
    // Space already means something on a focused control.
    if (e.key !== " " || root.hidden || (e.target as HTMLElement).closest("input, button, a")) return;
    e.preventDefault();
    set(stage.clock.speed === 0 ? 1 : 0);
  });
  set(1);
}
