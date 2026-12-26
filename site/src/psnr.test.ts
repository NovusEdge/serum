import { test } from "node:test";
import assert from "node:assert/strict";
import { psnr } from "./psnr.ts";

test("identical images score 99, like serum-build's PSNR_IDENTICAL", () => {
  const a = new Uint8Array([10, 20, 30, 255, 40, 50, 60, 255]);
  assert.equal(psnr(a, a.slice()), 99);
});

test("alpha is ignored and a one-level RGB error scores 48.13 dB", () => {
  const a = new Uint8Array([10, 20, 30, 255, 40, 50, 60, 255]);
  const b = new Uint8Array([11, 21, 31, 0, 41, 51, 61, 0]);
  assert.equal(psnr(a, b).toFixed(2), "48.13");
});
