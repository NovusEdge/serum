import { test } from "node:test";
import assert from "node:assert/strict";
import { Trail, trailOffsets } from "./trail.ts";
import type { LayoutField } from "./types.ts";

// Where ripple_water's runtime.json puts its trail: vec4f slots from byte 64.
const LAYOUT: LayoutField[] = [{ key: "wake", type: "f32", offset: 44 }, ...Array.from({ length: 12 }, (_, i) => ({ key: `trail${i}`, type: "vec4f", offset: 64 + 16 * i }))];
const OFFSETS = trailOffsets(LAYOUT)!;

function slot(trail: Trail, i: number, now: number): number[] {
  const params = new ArrayBuffer(256);
  trail.write(params, OFFSETS, now);
  return [...new Float32Array(params, 64 + 16 * i, 4)].map((v) => Number(v.toFixed(4)));
}

test("only a shader with all twelve trail params gets one", () => {
  assert.equal(OFFSETS.length, 12);
  assert.equal(trailOffsets(LAYOUT.slice(0, -1)), null);
});

test("samples are 80 ms apart, newest first, with age in seconds and speed in short sides per second", () => {
  const t = new Trail();
  t.sample([0.1, 0.5], 1000, 1600, 900);
  t.sample([0.9, 0.5], 1040, 1600, 900);
  assert.equal(slot(t, 0, 1040)[2], 1e9);
  t.sample([0.19, 0.5], 1100, 1600, 900);
  t.sample([0.19, 0.7], 1200, 1600, 900);
  // 0.2 of 900 px is 0.2 short sides in 0.1 s.
  assert.deepEqual(slot(t, 0, 1700), [0.19, 0.7, 0.5, 2]);
  // 0.09 of 1600 px is 0.16 short sides in 0.1 s.
  assert.deepEqual(slot(t, 1, 1700), [0.19, 0.5, 0.6, 1.6]);
});

test("re-entering elsewhere is not one fast stroke, and a reset forgets the last shader's path", () => {
  const t = new Trail();
  t.sample([0, 0], 0, 100, 100);
  t.sample(null, 500, 100, 100);
  t.sample([1, 1], 1000, 100, 100);
  assert.equal(slot(t, 0, 1000)[2], 1e9);
  t.sample([0.5, 0.5], 1100, 100, 100);
  assert.notEqual(slot(t, 0, 1100)[2], 1e9);
  t.reset();
  assert.equal(slot(t, 0, 1100)[2], 1e9);
});

test("a thirteenth sample pushes the oldest off instead of overrunning the buffer", () => {
  const t = new Trail();
  for (let i = 0; i <= 20; i++) t.sample([i / 20, 0], i * 80, 100, 100);
  assert.equal(slot(t, 0, 1600)[0], 1);
  assert.equal(slot(t, 11, 1600)[0], 0.45);
});
