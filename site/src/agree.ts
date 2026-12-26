import { dataUrl, fetchControls, fetchIndex, fetchRuntime } from "./data.ts";
import { mount, requestDevice } from "./host.ts";
import { CENTRE, type Pointer } from "./pointer.ts";
import { psnr } from "./psnr.ts";
import { cpuFrame, paramBytes } from "./uniforms.ts";
import { applyRaw, rawValues } from "./url-state.ts";
import { defaultTexts } from "./values.ts";

// Starting value; set from batch 1's run (plan Task 7, step 7).
const AGREE_MIN_PSNR = 30;
// The pointer at which `serum-build render` writes still_pointer.png (authoring plan Task 1A).
const AGREE_POINTER: Pointer = [0.25, 0.25];

interface Result { id: string; t: number; pointer: Pointer; psnr: number; ok: boolean; error?: string }
interface Report { ok: boolean; adapter: string; results: Result[]; error?: string }
interface Check { t: number; url: string; pointer: Pointer }

async function decodePng(url: string): Promise<{ pixels: Uint8Array; width: number; height: number }> {
  const r = await fetch(url);
  if (!r.ok) throw new Error(`${url}: HTTP ${r.status}`);
  const bitmap = await createImageBitmap(await r.blob(), { colorSpaceConversion: "none", premultiplyAlpha: "none" });
  const canvas = new OffscreenCanvas(bitmap.width, bitmap.height);
  const g = canvas.getContext("2d")!;
  g.drawImage(bitmap, 0, 0);
  const pixels = new Uint8Array(g.getImageData(0, 0, bitmap.width, bitmap.height).data.buffer);
  return { pixels, width: bitmap.width, height: bitmap.height };
}

const frameFile = (i: number) => `frames/${String(i).padStart(4, "0")}.png`;

async function run(): Promise<Report> {
  const device = await requestDevice();
  if (!device) return { ok: false, adapter: "none", results: [], error: "no WebGPU adapter" };
  const adapter = `${device.adapterInfo.vendor} ${device.adapterInfo.architecture}`;
  const index = await fetchIndex();
  const query = new URLSearchParams(location.search);
  const wanted = query.get("ids")?.split(",").filter(Boolean) ?? [];
  // Custom mode: one id, a CPU PNG rendered at time `t` with the given param values.
  const customPng = query.get("png");
  const customT = Number(query.get("t") ?? 0);
  const entries = wanted.length ? index.shaders.filter((e) => wanted.includes(e.id)) : index.shaders;
  const missing = wanted.filter((id) => !index.shaders.some((e) => e.id === id));
  const failed = (id: string, error: string): Result => ({ id, t: 0, pointer: CENTRE, psnr: 0, ok: false, error });
  const results: Result[] = missing.map((id) => failed(id, "not in index.json"));
  if (customPng !== null && entries.length !== 1) return { ok: false, adapter, results: [failed("", "png= needs exactly one id")] };
  // `ids`, `t`, `png` and `run` (agree.sh's tag) belong to this page, so a shader param of the same name cannot be set here.
  const raw = rawValues(location.search);
  for (const key of ["ids", "t", "png", "run"]) raw.delete(key);
  for (const e of entries) {
    const checks: Check[] = [];
    if (customPng !== null) checks.push({ t: Math.fround(customT), url: customPng, pointer: CENTRE });
    else {
      checks.push({ t: 0, url: dataUrl(e.id, "still.png"), pointer: CENTRE });
      if (e.period !== null) {
        const mid = Math.floor(e.frames / 2);
        checks.push({ t: Math.fround((mid * e.period) / e.frames), url: dataUrl(e.id, frameFile(mid)), pointer: CENTRE });
      }
      if (e.interactive) checks.push({ t: 0, url: dataUrl(e.id, "still_pointer.png"), pointer: AGREE_POINTER });
    }
    try {
      const [controls, runtime] = await Promise.all([fetchControls(e.id), fetchRuntime(e.id)]);
      const texts = customPng !== null ? applyRaw(controls, raw) : defaultTexts(controls);
      const m = await mount(device, runtime, "rgba8unorm");
      try {
        m.setParams(paramBytes(runtime, controls, texts));
        for (const { t, url, pointer } of checks) {
          const cpu = await decodePng(url);
          const frame = { ...cpuFrame(cpu.width, cpu.height, t), pointerX: pointer[0], pointerY: pointer[1] };
          const p = psnr(await m.readPixels(frame), cpu.pixels);
          results.push({ id: e.id, t, pointer, psnr: Number(p.toFixed(2)), ok: p >= AGREE_MIN_PSNR });
        }
      } finally {
        m.destroy();
      }
    } catch (err) {
      results.push(failed(e.id, String(err)));
    }
  }
  return { ok: results.length > 0 && results.every((r) => r.ok), adapter, results };
}

// A throw must still produce a report, or agree.sh waits out its whole timeout.
const out = await run().catch((err): Report => ({ ok: false, adapter: "unknown", results: [], error: String(err) }));
const table = document.getElementById("results") as HTMLTableElement;
for (const r of out.results) {
  const row = table.insertRow();
  for (const cell of [r.id, `t=${r.t}`, `pointer=${r.pointer.join(",")}`, `${r.psnr} dB`, r.ok ? "ok" : `FAIL ${r.error ?? ""}`]) row.insertCell().textContent = cell;
}
if (out.error) table.insertRow().insertCell().textContent = `FAIL ${out.error}`;
// scripts/agree.sh waits for this title, then reads __agree over the DevTools protocol.
// The report does not fit in the title: Chromium truncates titles at 4096 characters.
Object.assign(window, { __agree: out });
document.title = "agree:done";
