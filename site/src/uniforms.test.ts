import { test } from "node:test";
import assert from "node:assert/strict";
import { SOFT_BANDS, SOFT_BANDS_RUNTIME } from "./fixtures.ts";
import { cpuFrame, packFrame, packParams, paramBytes, paramsBufferSize } from "./uniforms.ts";
import { defaultTexts } from "./values.ts";

test("soft_bands packs into its real layout: vec3 does not spill, u32 is an integer", () => {
  const v = new DataView(paramBytes(SOFT_BANDS_RUNTIME, SOFT_BANDS, defaultTexts(SOFT_BANDS)));
  assert.equal(v.byteLength, 48);
  assert.equal(v.getFloat32(0, true), Math.fround(0x16 / 255));
  assert.equal(v.getFloat32(24, true), Math.fround(0x7c / 255));
  // bands sits in band's fourth slot; a four-lane write would overwrite it.
  assert.equal(v.getFloat32(28, true), 4);
  assert.equal(v.getFloat32(32, true), Math.fround(0.6));
  assert.equal(v.getUint32(36, true), 1);
});

test("negative lanes: u32 packs as 0 as pack_params does, i32 keeps its sign", () => {
  const layout = [{ key: "n", type: "u32", offset: 4 }, { key: "s", type: "vec2i", offset: 8 }];
  const v = new DataView(packParams(16, layout, new Map([["n", [-2]], ["s", [-2, 3]]])));
  assert.equal(v.getUint32(4, true), 0);
  assert.equal(v.getInt32(8, true), -2);
  assert.equal(v.getInt32(12, true), 3);
});

test("the frame uniform follows FRAME_FIELDS order", () => {
  const v = new DataView(packFrame({ width: 320, height: 180, time: 1.5, dpr: 2, pointerX: 0.25, pointerY: 0.75, seed: 7 }));
  assert.deepEqual([0, 4, 8, 12, 16, 20, 24, 28].map((o) => v.getFloat32(o, true)), [320, 180, 1.5, 2, 0.25, 0.75, 7, 0]);
});

test("the params buffer is at least 16 bytes and a multiple of 16", () => {
  assert.deepEqual([4, 16, 48, 52].map(paramsBufferSize), [16, 16, 48, 64]);
});
