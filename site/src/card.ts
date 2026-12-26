// The preview card that trails the pointer over the rail.
import { dataUrl } from "./data.ts";
import type { Thumbnail } from "./thumbs.ts";
import type { IndexEntry } from "./types.ts";

type Point = readonly [x: number, y: number];

const GAP = 48;
const EDGE = 8;

/** Right of the pointer and of the rail, so the card never covers the list; flipped at the window edge. */
export function cardPosition(pointer: Point, card: { width: number; height: number }, railRight: number, view: { width: number; height: number }): Point {
  let x = Math.max(pointer[0] + GAP, railRight + 16);
  if (x + card.width > view.width - EDGE) x = pointer[0] - GAP - card.width;
  const y = Math.min(Math.max(EDGE, pointer[1] - card.height / 2), view.height - EDGE - card.height);
  return [x, y];
}

export function hoverCard(rail: HTMLElement, thumb: Thumbnail): (row: HTMLElement, entry: IndexEntry) => void {
  if (matchMedia("(hover: none)").matches) return () => {};
  const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const card = document.createElement("div");
  card.className = "tipcard";
  card.setAttribute("aria-hidden", "true");
  card.innerHTML = `<div class="tipmedia"><video muted loop playsinline hidden></video></div><b></b><p></p><span class="stamp"></span>`;
  document.body.append(card);
  const video = card.querySelector("video")!;
  video.muted = true;
  const img = new Image();
  img.alt = "";
  video.before(img);
  let shown: IndexEntry | null = null;
  let target: Point = [0, 0];
  let at: Point = [0, 0];
  let steppedAt = 0;
  let frame = 0;

  video.addEventListener("playing", () => (video.hidden = false));
  img.addEventListener("error", () => {
    const entry = shown;
    if (!entry || img.src.startsWith("data:")) return;
    void thumb(entry.id).then((url) => {
      if (shown !== entry) return;
      if (url) img.src = url;
      else card.classList.add("textonly");
    });
  });

  const follow = (now: number) => {
    const k = still ? 1 : 1 - Math.exp(-(Math.min(100, now - steppedAt) / 1000) * 12);
    steppedAt = now;
    at = [at[0] + (target[0] - at[0]) * k, at[1] + (target[1] - at[1]) * k];
    const [x, y] = cardPosition(at, { width: card.offsetWidth, height: card.offsetHeight }, rail.getBoundingClientRect().right, { width: innerWidth, height: innerHeight });
    card.style.transform = `translate(${x}px, ${y}px)`;
    frame = requestAnimationFrame(follow);
  };

  const hide = () => {
    shown = null;
    cancelAnimationFrame(frame);
    frame = 0;
    card.classList.remove("on");
    video.pause();
  };
  rail.addEventListener("scroll", hide);

  const show = (entry: IndexEntry, e: PointerEvent) => {
    shown = entry;
    target = [e.clientX, e.clientY];
    card.querySelector("b")!.textContent = entry.name.toLowerCase();
    card.querySelector("p")!.textContent = entry.about;
    card.querySelector(".stamp")!.textContent = [
      ...(entry.interactive ? ["interactive"] : []),
      entry.category,
      entry.period === null ? "static" : `${entry.period}s loop`,
    ].join(" · ");
    card.classList.remove("textonly");
    img.src = dataUrl(entry.id, "still.png");
    video.hidden = true;
    if (entry.frames > 0 && !still) {
      video.src = dataUrl(entry.id, "loop.mp4");
      void video.play().catch(() => {});
    } else {
      video.removeAttribute("src");
    }
    card.classList.add("on");
    if (!frame) {
      at = target;
      steppedAt = performance.now();
      frame = requestAnimationFrame(follow);
    }
  };

  return (row, entry) => {
    row.addEventListener("pointerenter", (e) => show(entry, e));
    row.addEventListener("pointermove", (e) => (target = [e.clientX, e.clientY]));
    row.addEventListener("pointerleave", hide);
    row.addEventListener("click", hide);
  };
}
