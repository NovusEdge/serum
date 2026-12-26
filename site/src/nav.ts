const REPO_API = "https://api.github.com/repos/NovusEdge/serum";
const FIRST_VIEW = 160;

/** Hidden over the first viewport, where the rail carries the mark; then shown while scrolling up. */
export function floatingNav(nav: HTMLElement): void {
  let lastY = scrollY;
  const show = (on: boolean) => {
    nav.classList.toggle("on", on);
    // An invisible bar must not take focus.
    nav.inert = !on;
  };
  show(false);
  addEventListener("scroll", () => {
    const y = scrollY;
    if (y !== lastY) show(y > FIRST_VIEW && y < lastY);
    lastY = y;
  }, { passive: true });
}

/** Fills every `.starcount`; the star links work without it. */
export async function starCount(): Promise<void> {
  try {
    const r = await fetch(REPO_API);
    if (!r.ok) return;
    const stars = ((await r.json()) as { stargazers_count?: unknown }).stargazers_count;
    if (typeof stars !== "number") return;
    for (const el of document.querySelectorAll<HTMLElement>(".starcount")) {
      el.textContent = String(stars);
      el.hidden = false;
    }
  } catch {
    // Offline or blocked: no count.
  }
}
