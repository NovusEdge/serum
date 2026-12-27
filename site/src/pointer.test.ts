import { test } from "node:test";
import assert from "node:assert/strict";
import { canvasPointer, PointerFeed } from "./pointer.ts";

// A canvas laid out 100 px from the left and 40 px from the top, 400x225 CSS pixels.
const RECT = { left: 100, top: 40, width: 400, height: 225 };

test("the pointer is a 0..1 fraction from the canvas top-left, y down, like uv", () => {
  assert.deepEqual(canvasPointer(200, 96.25, RECT), [0.25, 0.25]);
  assert.deepEqual(canvasPointer(400, 208.75, RECT), [0.75, 0.75]);
});

test("a captured finger dragged past the canvas edge stays on the edge", () => {
  assert.deepEqual(canvasPointer(50, 400, RECT), [0, 1]);
});

test("after leaving, the pointer holds for 2.5 s and then eases into the wander without a jump", () => {
  const feed = new PointerFeed(true);
  feed.move([0.9, 0.9]);
  for (let t = 0; t <= 1000; t += 16) feed.step(t);
  feed.leave(1000);
  let at = feed.step(1016);
  for (let t = 1032; t < 3500; t += 16) at = feed.step(t);
  assert.ok(Math.hypot(at[0] - 0.9, at[1] - 0.9) < 0.01, `held at ${at}`);
  let largest = 0;
  for (let t = 3500; t < 6000; t += 16) {
    const next = feed.step(t);
    largest = Math.max(largest, Math.hypot(next[0] - at[0], next[1] - at[1]));
    at = next;
  }
  assert.ok(largest < 0.05, `jumped ${largest}`);
  assert.ok(Math.hypot(at[0] - 0.9, at[1] - 0.9) > 0.1, `never left ${at}`);
});

test("with reduced motion an idle pointer settles on the centre", () => {
  const feed = new PointerFeed(false);
  feed.move([0.9, 0.9]);
  feed.leave(0);
  let at = feed.step(0);
  for (let t = 16; t < 8000; t += 16) at = feed.step(t);
  assert.ok(Math.hypot(at[0] - 0.5, at[1] - 0.5) < 0.01, `at ${at}`);
});
