import { test } from "node:test";
import assert from "node:assert/strict";
import { encodeCommands, loopRate } from "./encode-loops.ts";
import type { IndexEntry } from "../src/types.ts";

const entry = (period: number | null, frames: number): IndexEntry =>
  ({ id: "x", name: "X", about: "", tier: "useful", category: "background", period, frames, interactive: false });

test("the loop rate makes the clip last exactly one period", () => {
  // 0.3 s rounds to 7 frames; at a fixed 24 fps the clip would last 0.29 s.
  assert.ok(Math.abs(7 / Number(loopRate(7, 0.3)) - 0.3) < 1e-12);
});

test("an animated shader gets an MP4 and a WebP at its loop rate, read from frame 0", () => {
  const cmds = encodeCommands("data", entry(0.3, 7));
  assert.equal(cmds.length, 2);
  for (const args of cmds) {
    assert.equal(args[args.indexOf("-framerate") + 1], loopRate(7, 0.3));
    assert.equal(args[args.indexOf("-start_number") + 1], "0");
    assert.equal(args[args.indexOf("-i") + 1], "data/x/frames/%04d.png");
  }
  assert.deepEqual(cmds.map((a) => a.at(-1)), ["data/x/loop.mp4", "data/x/loop.webp"]);
});

test("a static shader is not encoded", () => {
  assert.deepEqual(encodeCommands("data", entry(null, 0)), []);
});
