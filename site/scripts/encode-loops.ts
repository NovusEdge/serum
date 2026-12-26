import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { parseIndex } from "../src/data.ts";
import type { IndexEntry } from "../src/types.ts";

export function loopRate(frames: number, period: number): string {
  return String(frames / period);
}

export function encodeCommands(dataDir: string, entry: IndexEntry): string[][] {
  if (entry.period === null || entry.frames === 0) return [];
  const dir = join(dataDir, entry.id);
  const input = ["-y", "-v", "error", "-framerate", loopRate(entry.frames, entry.period), "-start_number", "0", "-i", join(dir, "frames/%04d.png"), "-an"];
  return [
    // yuv420p for Safari; faststart so playback starts before the whole file arrives.
    [...input, "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", join(dir, "loop.mp4")],
    [...input, "-c:v", "libwebp_anim", "-quality", "80", "-loop", "0", join(dir, "loop.webp")],
  ];
}

function main(dataDir: string): void {
  const index = parseIndex(JSON.parse(readFileSync(join(dataDir, "index.json"), "utf8")));
  for (const entry of index.shaders) {
    for (const args of encodeCommands(dataDir, entry)) execFileSync("ffmpeg", args, { stdio: "inherit" });
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main(process.argv[2] ?? "site/data");
