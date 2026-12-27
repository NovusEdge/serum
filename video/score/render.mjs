// Renders score/track.mjs to a WAV through Strudel's OfflineAudioContext export in headless Chromium.
// Usage: node score/render.mjs out/score-raw.wav   (then score/master.sh to -14 LUFS)
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { chromium } from "playwright";
import { createServer } from "vite";
import { B, BPM, CUES, FPS } from "../src/timeline.ts";

const scoreDir = dirname(fileURLToPath(import.meta.url));
const toBeat = (frame) => Math.round((frame * BPM) / (60 * FPS));
const cue = { bpm: BPM, B, words: CUES.words.map(toBeat), thumps: CUES.thumps.map(toBeat) };

const server = await createServer({
  configFile: false,
  root: scoreDir,
  server: { port: 5182, strictPort: true, hmr: false, watch: null },
  logLevel: "warn",
});
await server.listen();
const browser = await chromium.launch();
try {
  const page = await browser.newPage();
  page.on("pageerror", (e) => console.error(`[page error] ${e.message}`));
  page.on("console", (m) => m.type() === "error" && console.error(`[page] ${m.text()}`));
  await page.goto("http://localhost:5182/render.html");
  await page.waitForFunction(() => window.scoreReady === true);
  const [download] = await Promise.all([
    page.waitForEvent("download", { timeout: 300_000 }),
    page.evaluate((c) => window.renderScore(c), cue),
  ]);
  await download.saveAs(process.argv[2]);
  console.log(`${process.argv[2]}: ${B.out} beats at ${BPM} BPM, words on beats ${cue.words.join(",")}, thumps on ${cue.thumps.join(",")}`);
} finally {
  await browser.close();
  await server.close();
}
