import { test } from "node:test";
import assert from "node:assert/strict";
import { param, SOFT_BANDS } from "./fixtures.ts";
import { defaultTexts, lanesOf, normalizeText, tickLabels } from "./values.ts";

test("a number is clamped, snapped to the step and printed without float noise", () => {
  const p = param({ min: 0.05, max: 1, step: 0.01 });
  assert.equal(normalizeText(p, "0.30000000000000004"), "0.3");
  assert.equal(normalizeText(p, "0.3049"), "0.3");
  assert.equal(normalizeText(p, "7"), "1");
  assert.equal(normalizeText(p, "-3"), "0.05");
  for (const bad of ["", "abc", "NaN", "1e400", "0.3,0.4"]) assert.equal(normalizeText(p, bad), null, bad);
});

test("an integer param rounds to a whole number", () => {
  const p = param({ type: "u32", control: "int", min: 0, max: 4, step: 1 });
  assert.equal(normalizeText(p, "2.6"), "3");
  assert.deepEqual(lanesOf(p, "3"), [3]);
});

test("colours are canonical lowercase hex and keep the lane count of their type", () => {
  const rgb = param({ type: "vec3f", control: "color", lanes: [0, 0, 0] });
  assert.equal(normalizeText(rgb, "E8A87C"), "#e8a87c");
  assert.equal(normalizeText(rgb, "#e8a87c80"), null);
  assert.equal(normalizeText(rgb, "#e8a87"), null);
  const rgba = param({ type: "vec4f", control: "color", lanes: [0, 0, 0, 1] });
  assert.equal(normalizeText(rgba, "#e8a87cff"), "#e8a87c");
  assert.deepEqual(lanesOf(rgba, "#e8a87c"), [232 / 255, 168 / 255, 124 / 255, 1]);
  assert.deepEqual(lanesOf(rgba, "#e8a87c80"), [232 / 255, 168 / 255, 124 / 255, 128 / 255]);
});

test("enum values are option labels and pack as their index", () => {
  const p = param({ type: "u32", control: "choice", options: ["ribbon", "silk thread"], min: 0, max: 1, step: 1 });
  assert.equal(normalizeText(p, "silk thread"), "silk thread");
  assert.equal(normalizeText(p, "rope"), null);
  assert.deepEqual(lanesOf(p, "silk thread"), [1]);
});

test("a vec param takes one number per lane", () => {
  const p = param({ type: "vec2f", control: "point", lanes: [0.5, 0.5] });
  assert.equal(normalizeText(p, "0.25, 2"), "0.25,1");
  assert.equal(normalizeText(p, "0.25"), null);
});

test("tick labels appear only when a whole-number range has at most 12 steps", () => {
  const range = (min: number, max: number, step = 1) => tickLabels(param({ type: "u32", control: "int", min, max, step }));
  assert.equal(range(0, 12).length, 13);
  assert.deepEqual(range(0, 13), []);
  assert.deepEqual(range(2, 8, 2), ["2", "4", "6", "8"]);
  assert.deepEqual(range(0, 1, 0.25), []);
});

test("a toggle packs as 0 or 1, from either spelling in a link", () => {
  const p = param({ type: "u32", control: "toggle", min: 0, max: 1, step: 1 });
  assert.deepEqual(["0", "1", "false", "true"].map((raw) => lanesOf(p, normalizeText(p, raw)!)), [[0], [1], [0], [1]]);
});

test("defaults come from the resolved lanes in controls.json", () => {
  assert.deepEqual([...defaultTexts(SOFT_BANDS)], [
    ["base", "#16213e"], ["band", "#e8a87c"], ["bands", "4"], ["softness", "0.6"], ["speed", "1"],
  ]);
});
