// Captures the shader clips in public/clips/ from the gallery's WebGPU host at 1920x1080.
// Usage: node scripts/capture.mjs [clip-name ...]   (all clips when none)
// Laptop only, like site/scripts/agree.sh: Chromium on GitHub runners gets no WebGPU adapter.
import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { chromium } from "playwright";
import { createServer } from "vite";
import { CLIPS } from "../src/timeline.ts";

const videoDir = join(dirname(fileURLToPath(import.meta.url)), "..");
const clipsDir = join(videoDir, "public", "clips");
mkdirSync(clipsDir, { recursive: true });

const encoders = new Map();

function encoder(clip) {
  if (!encoders.has(clip)) {
    // Near-lossless intra-heavy H.264: Remotion decodes these again, so generation loss compounds.
    const ff = spawn("ffmpeg", ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", "1920x1080", "-r", "30", "-i", "-",
      "-c:v", "libx264", "-preset", "slow", "-crf", "10", "-g", "30", "-pix_fmt", "yuv420p", join(clipsDir, `${clip}.mp4`)], { stdio: ["pipe", "inherit", "inherit"] });
    const done = new Promise((resolve, reject) => ff.on("exit", (code) => (code === 0 ? resolve() : reject(new Error(`ffmpeg ${clip} exited ${code}`)))));
    encoders.set(clip, { ff, done });
  }
  return encoders.get(clip);
}

const frameSink = {
  name: "frame-sink",
  configureServer(server) {
    server.middlewares.use("/__frame", (req, res) => {
      const q = new URL(req.url, "http://x").searchParams;
      const clip = q.get("clip");
      const { ff } = encoder(clip);
      const chunks = [];
      req.on("data", (c) => chunks.push(c));
      req.on("end", () => {
        const last = Number(q.get("frame")) === Number(q.get("of")) - 1;
        const reply = () => {
          if (last) ff.stdin.end();
          res.end("ok");
        };
        if (ff.stdin.write(Buffer.concat(chunks))) reply();
        else ff.stdin.once("drain", reply);
      });
    });
  },
};

const server = await createServer({
  configFile: false,
  root: join(videoDir, "capture"),
  // Serves site/data/ at /data/, where the gallery's data.ts looks for it.
  publicDir: join(videoDir, "..", "site"),
  // No HMR or watching: a file change mid-run would reload the page and kill the capture.
  server: { port: 5181, strictPort: true, hmr: false, watch: null, fs: { allow: [join(videoDir, "..")] } },
  plugins: [frameSink],
  logLevel: "warn",
});
await server.listen();

// Headed, with the flags agree.sh uses: headless Chromium gets no WebGPU adapter on this laptop.
const browser = await chromium.launch({
  executablePath: "/usr/bin/chromium",
  headless: false,
  args: ["--enable-unsafe-webgpu", "--enable-features=Vulkan", "--no-first-run"],
});
// The tab's memory grows with every frame and Chromium kills it after 100 to 200 1080p frames on
// this laptop, so each chunk gets a fresh page; the clip's ffmpeg stream stays open across pages.
// Heavy shaders (liquid_chrome) crash a 60-frame page too: CHUNK=30 node scripts/capture.mjs ...
const CHUNK = Number(process.env.CHUNK ?? 60);
const wanted = process.argv.slice(2);
const clips = wanted.length ? CLIPS.filter((c) => wanted.includes(c.name)) : CLIPS;
try {
  const started = Date.now();
  let adapter = "";
  for (const clip of clips) {
    for (let from = 0; from < clip.frames; from += CHUNK) {
      const page = await browser.newPage();
      page.on("pageerror", (e) => console.error(`[page error] ${e.message}`));
      page.on("crash", () => console.error(`[page crashed] ${clip.name} from ${from}`));
      await page.goto("http://localhost:5181/capture.html");
      await page.waitForFunction(() => "capture" in window);
      const to = Math.min(clip.frames, from + CHUNK);
      adapter = await page.evaluate(([n, a, b]) => window.capture(n, a, b), [clip.name, from, to]);
      await page.close();
    }
    await encoder(clip.name).done;
    console.log(`${clip.name}: ${clip.frames} frames`);
  }
  console.log(`${adapter}: ${clips.length} clips in ${((Date.now() - started) / 1000).toFixed(0)} s -> ${clipsDir}`);
} finally {
  await browser.close();
  await server.close();
}
