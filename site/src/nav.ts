const REPO_API = "https://api.github.com/repos/NovusEdge/serum";

/** One pill sits under the hovered link, and otherwise under the link for the section in view. */
export function floatingNav(nav: HTMLElement): void {
  const box = nav.querySelector<HTMLElement>(".navlinks")!;
  const pill = box.querySelector<HTMLElement>(".navpill")!;
  const links = [...box.querySelectorAll("a")];
  let active: HTMLAnchorElement | null = null;

  const pillTo = (a: HTMLElement | null) => {
    pill.style.opacity = a ? "1" : "0";
    if (!a) return;
    pill.style.left = `${a.offsetLeft}px`;
    pill.style.width = `${a.offsetWidth}px`;
  };
  const activate = (next: HTMLAnchorElement | null) => {
    active = next;
    for (const a of links) {
      a.classList.toggle("active", a === next);
      a.toggleAttribute("aria-current", a === next);
    }
    if (!box.matches(":hover")) pillTo(next);
  };
  for (const a of links) a.addEventListener("pointerenter", () => pillTo(a));
  box.addEventListener("pointerleave", () => pillTo(active));

  // The thin band just above the middle of the window decides which section is being read.
  const spy = new IntersectionObserver((entries) => {
    for (const e of entries) if (e.isIntersecting) activate(links.find((a) => a.hash === `#${e.target.id}`) ?? null);
  }, { rootMargin: "-45% 0px -50% 0px" });
  for (const a of links) spy.observe(document.querySelector(a.hash)!);

  const onScroll = () => {
    nav.classList.toggle("scrolled", scrollY > 60);
    // Back over the workbench no section is in the band, so the observer never clears the last one.
    if (scrollY < 200) activate(null);
  };
  addEventListener("scroll", onScroll, { passive: true });
  onScroll();
}

/** Fills every `.starcount` and reveals its wrapper; the star links work without it. */
export async function starCount(): Promise<void> {
  try {
    const r = await fetch(REPO_API);
    if (!r.ok) return;
    const stars = ((await r.json()) as { stargazers_count?: unknown }).stargazers_count;
    if (typeof stars !== "number") return;
    for (const el of document.querySelectorAll<HTMLElement>(".starcount")) {
      el.textContent = String(stars);
      el.parentElement!.hidden = false;
    }
  } catch {
    // Offline or blocked: no count.
  }
}
