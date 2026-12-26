import { test } from "node:test";
import assert from "node:assert/strict";
import { canvasPointer } from "./pointer.ts";

// A canvas laid out 100 px from the left and 40 px from the top, 400x225 CSS pixels.
const RECT = { left: 100, top: 40, width: 400, height: 225 };

test("the pointer is a 0..1 fraction from the canvas top-left, y down, like uv", () => {
  assert.deepEqual(canvasPointer(200, 96.25, RECT), [0.25, 0.25]);
  assert.deepEqual(canvasPointer(400, 208.75, RECT), [0.75, 0.75]);
});

test("a captured finger dragged past the canvas edge stays on the edge", () => {
  assert.deepEqual(canvasPointer(50, 400, RECT), [0, 1]);
});
