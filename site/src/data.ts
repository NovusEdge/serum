import type { Controls, Gates, Index, IndexEntry, LayoutField, Param, Runtime } from "./types.ts";

export class DataError extends Error {}

type Obj = Record<string, unknown>;

function obj(x: unknown, path: string): Obj {
  if (typeof x !== "object" || x === null || Array.isArray(x)) throw new DataError(`${path}: expected an object`);
  return x as Obj;
}
function arr(x: unknown, path: string): unknown[] {
  if (!Array.isArray(x)) throw new DataError(`${path}: expected an array`);
  return x;
}
function str(o: Obj, k: string, path: string): string {
  const v = o[k];
  if (typeof v !== "string") throw new DataError(`${path}.${k}: expected a string`);
  return v;
}
function num(o: Obj, k: string, path: string): number {
  const v = o[k];
  if (typeof v !== "number" || !Number.isFinite(v)) throw new DataError(`${path}.${k}: expected a number`);
  return v;
}

function parseEntry(x: unknown, path: string): IndexEntry {
  const o = obj(x, path);
  const tier = str(o, "tier", path);
  if (tier !== "useful" && tier !== "showpiece") throw new DataError(`${path}.tier: unknown tier ${tier}`);
  const period = o.period === null ? null : num(o, "period", path);
  const frames = num(o, "frames", path);
  if ((period === null) !== (frames === 0)) throw new DataError(`${path}: period and frames disagree`);
  // Absent in renders from before the authoring plan adds the `interactive` header item.
  if (o.interactive !== undefined && typeof o.interactive !== "boolean") throw new DataError(`${path}.interactive: expected a boolean`);
  const interactive = o.interactive === true;
  return { id: str(o, "id", path), name: str(o, "name", path), about: str(o, "about", path), tier, category: str(o, "category", path), period, frames, interactive };
}

export function parseIndex(x: unknown): Index {
  const o = obj(x, "index");
  const shaders = arr(o.shaders, "index.shaders").map((e, i) => parseEntry(e, `index.shaders[${i}]`));
  return { fps: num(o, "fps", "index"), width: num(o, "width", "index"), height: num(o, "height", "index"), shaders };
}

function parseParam(x: unknown, path: string): Param {
  const o = obj(x, path);
  const lanes = arr(o.lanes, `${path}.lanes`).map((v, i) => {
    if (typeof v !== "number") throw new DataError(`${path}.lanes[${i}]: expected a number`);
    return v;
  });
  const options = o.options === undefined ? [] : arr(o.options, `${path}.options`).map(String);
  return {
    key: str(o, "key", path), type: str(o, "type", path), offset: num(o, "offset", path),
    control: str(o, "control", path), label: str(o, "label", path), folder: str(o, "folder", path),
    min: num(o, "min", path), max: num(o, "max", path), step: num(o, "step", path),
    lanes, options, hint: typeof o.hint === "string" ? o.hint : "",
  };
}

export function parseControls(x: unknown): Controls {
  const o = obj(x, "controls");
  if (o.v !== 1) throw new DataError(`controls.v: expected 1, got ${String(o.v)}`);
  const params = arr(o.params, "controls.params").map((p, i) => parseParam(p, `controls.params[${i}]`));
  return { shader: str(o, "shader", "controls"), animated: o.animated === true, size: num(o, "size", "controls"), params };
}

export function parseRuntime(x: unknown): Runtime {
  const o = obj(x, "runtime");
  const layout: LayoutField[] = arr(o.layout, "runtime.layout").map((f, i) => {
    const p = `runtime.layout[${i}]`;
    const fo = obj(f, p);
    return { key: str(fo, "key", p), type: str(fo, "type", p), offset: num(fo, "offset", p) };
  });
  return { shader: str(o, "shader", "runtime"), size: num(o, "size", "runtime"), layout, wgsl: str(o, "wgsl", "runtime") };
}

export function parseGates(x: unknown): Gates {
  const first = obj(arr(x, "gates")[0], "gates[0]");
  return {
    controls: num(first, "controls", "gates[0]"),
    seamPsnr: first.seam_psnr === null ? null : num(first, "seam_psnr", "gates[0]"),
    errors: arr(first.errors, "gates[0].errors").map(String),
  };
}

export function dataUrl(id: string, file: string): string {
  return `data/${id}/${file}`;
}

async function getJson(url: string): Promise<unknown> {
  const r = await fetch(url);
  if (!r.ok) throw new DataError(`${url}: HTTP ${r.status}`);
  return r.json();
}

export const fetchIndex = async (): Promise<Index> => parseIndex(await getJson("data/index.json"));
export const fetchControls = async (id: string): Promise<Controls> => parseControls(await getJson(dataUrl(id, "controls.json")));
export const fetchRuntime = async (id: string): Promise<Runtime> => parseRuntime(await getJson(dataUrl(id, "runtime.json")));

// Optional: renders made before the authoring plan's `check --report` have no gates.json. A
// missing or unreadable file means "no stamp" and must never stop the stage from going live.
export async function fetchGates(id: string): Promise<Gates | null> {
  try {
    const r = await fetch(dataUrl(id, "gates.json"));
    if (!r.ok || !r.headers.get("content-type")?.includes("json")) return null;
    return parseGates(await r.json());
  } catch {
    return null;
  }
}
