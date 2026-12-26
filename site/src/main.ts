import "./styles.css";
import { hoverCard } from "./card.ts";
import { renderControls } from "./controls.ts";
import { copyBox } from "./copy.ts";
import { dataUrl, fetchControls, fetchGates, fetchIndex, fetchRuntime } from "./data.ts";
import { requestDevice } from "./host.ts";
import { renderInfo } from "./info.ts";
import { nextId, stepFor } from "./keys.ts";
import { floatingNav, starCount } from "./nav.ts";
import { featuredId, railGroups } from "./order.ts";
import { playback } from "./playback.ts";
import { renderPlates } from "./plates.ts";
import { markSelected, renderRail } from "./rail.ts";
import { bloodSnippet } from "./snippet.ts";
import { Stage } from "./stage.ts";
import { thumbnails } from "./thumbs.ts";
import type { Controls, IndexEntry, Runtime } from "./types.ts";
import { paramBytes } from "./uniforms.ts";
import { applyRaw, decodeId, encodeState, rawValues } from "./url-state.ts";
import { defaultTexts, type Texts } from "./values.ts";

interface Current { entry: IndexEntry; controls: Controls; runtime: Runtime; texts: Texts; wgsl: string }

const $ = (id: string) => document.getElementById(id)!;

floatingNav($("floatnav"));
void starCount();

const index = await fetchIndex();
$("navcount").textContent = String(index.shaders.length);
const groups = railGroups(index);
const order = groups.flatMap((g) => g.entries.map((e) => e.id));
const ids = index.shaders.map((e) => e.id);
const device = await requestDevice().catch(() => null);
const thumb = thumbnails(device);
const railList = $("rail-list");
const controlsBox = $("controls");
const notice = $("notice");
const speedPanel = $("playback");
const copy = copyBox($("copy"));

let current: Current | null = null;
let selectToken = 0;

const stage = new Stage($("stage"), device, (message) => {
  notice.textContent = message;
  notice.hidden = false;
  speedPanel.hidden = true;
  for (const el of controlsBox.querySelectorAll<HTMLInputElement>("input, button")) el.disabled = true;
});
playback(speedPanel, stage);

function writeUrl(history: "push" | "replace"): void {
  if (!current) return;
  const url = encodeState(current.entry.id, current.controls, current.texts);
  if (url === location.search) return;
  if (history === "push") window.history.pushState(null, "", url);
  else window.history.replaceState(null, "", url);
}

function showControls(c: Current): void {
  renderControls(controlsBox, c.controls, c.texts, stage.live, (key, text) => {
    c.texts.set(key, text);
    apply(c);
  });
}

function apply(c: Current): void {
  stage.setParams(paramBytes(c.runtime, c.controls, c.texts));
  copy.set(bloodSnippet(c.entry.id, c.controls, c.texts), c.wgsl);
  writeUrl("replace");
}

async function select(id: string, raw: ReadonlyMap<string, string>, history: "push" | "replace"): Promise<void> {
  // Each call outdates the ones still loading, so five quick key presses show only the last.
  const token = ++selectToken;
  const entry = index.shaders.find((e) => e.id === id)!;
  const [controls, runtime, gates, wgsl] = await Promise.all([
    fetchControls(id), fetchRuntime(id), fetchGates(id), fetch(dataUrl(id, "source.wgsl")).then((r) => (r.ok ? r.text() : "")),
  ]);
  if (token !== selectToken) return;
  const c = { entry, controls, runtime, texts: applyRaw(controls, raw), wgsl };
  current = c;
  markSelected(railList, id);
  renderInfo($("info"), entry, controls, gates);
  writeUrl(history);
  notice.hidden = true;
  speedPanel.hidden = entry.period === null || !device;
  copy.set(bloodSnippet(id, controls, c.texts), wgsl);
  await stage.show(entry, runtime, paramBytes(runtime, controls, c.texts));
  if (token === selectToken) showControls(c);
}

const smooth = (): ScrollBehavior => (matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth");
const pick = (id: string) => void select(id, new Map(), "push");

renderRail(railList, groups, pick, hoverCard(railList, thumb));
renderPlates($("plates"), index.shaders, thumb, (id) => {
  pick(id);
  scrollTo({ top: 0, behavior: smooth() });
});

$("reset").addEventListener("click", () => {
  if (!current) return;
  current.texts = defaultTexts(current.controls);
  showControls(current);
  apply(current);
});

for (const a of document.querySelectorAll("[data-top]")) {
  a.addEventListener("click", (e) => {
    e.preventDefault();
    scrollTo({ top: 0, behavior: smooth() });
  });
}

addEventListener("keydown", (e) => {
  const step = stepFor({ key: e.key, ctrlKey: e.ctrlKey, metaKey: e.metaKey, altKey: e.altKey, target: e.target as HTMLElement | null });
  if (step === 0 || !current) return;
  e.preventDefault();
  pick(nextId(order, current.entry.id, step));
});

function fromUrl(): Promise<void> {
  return select(decodeId(location.search, ids) ?? featuredId(index, new Date()), rawValues(location.search), "replace");
}

addEventListener("popstate", () => {
  // An in-page anchor (#install) fires popstate too and must not reload the shader.
  if (current && encodeState(current.entry.id, current.controls, current.texts) !== location.search) void fromUrl();
});

await fromUrl();
