import { test } from "node:test";
import assert from "node:assert/strict";
import { param } from "./fixtures.ts";
import type { Controls } from "./types.ts";
import { defaultTexts } from "./values.ts";
import { applyRaw, decodeId, encodeState, rawValues } from "./url-state.ts";

const C: Controls = {
  shader: "ribbons", animated: true, size: 64,
  params: [
    param({ key: "tint", type: "vec3f", control: "color", lanes: [1, 0, 0] }),
    param({ key: "width", min: 0.05, max: 1, lanes: [0.5] }),
    param({ key: "count", type: "u32", control: "int", min: 1, max: 9, step: 1, lanes: [3] }),
    param({ key: "style", type: "u32", control: "choice", options: ["ribbon", "silk thread"], min: 0, max: 1, step: 1, lanes: [0] }),
    param({ key: "glow", type: "u32", control: "toggle", min: 0, max: 1, step: 1, lanes: [1] }),
    param({ key: "focus", type: "vec2f", control: "point", lanes: [0.5, 0.5] }),
  ],
};
const IDS = ["ribbons", "soft_bands"];

test("every kind of value survives a round trip through the URL", () => {
  const texts = defaultTexts(C);
  texts.set("tint", "#e8a87c");
  texts.set("width", "0.35");
  texts.set("count", "7");
  texts.set("style", "silk thread");
  texts.set("glow", "false");
  texts.set("focus", "0.25,0.75");
  const url = encodeState("ribbons", C, texts);
  assert.equal(decodeId(url, IDS), "ribbons");
  assert.deepEqual(applyRaw(C, rawValues(url)), texts);
});

test("defaults are left out of the URL", () => {
  assert.equal(encodeState("ribbons", C, defaultTexts(C)), "?s=ribbons");
  const texts = defaultTexts(C);
  texts.set("width", "0.35");
  assert.equal(encodeState("ribbons", C, texts), "?s=ribbons&width=0.35");
});

test("an unknown or malicious shader id is refused", () => {
  for (const s of ["?s=nope", "?s=../index", "?s=", "", "?s=__proto__"]) assert.equal(decodeId(s, IDS), null, s);
  assert.equal(decodeId("?s=soft_bands&s=ribbons", IDS), "soft_bands");
});

test("garbage in a pasted URL falls back field by field", () => {
  const raw = rawValues("?s=ribbons&tint=zzz&width=NaN&count=99&style=rope&glow=maybe&focus=0.1&__proto__=1&extra=2&width=0.2");
  const texts = applyRaw(C, raw);
  const d = defaultTexts(C);
  assert.deepEqual([...texts.keys()], C.params.map((p) => p.key));
  assert.equal(texts.get("tint"), d.get("tint"));
  assert.equal(texts.get("width"), d.get("width"));
  assert.equal(texts.get("count"), "9");
  assert.equal(texts.get("style"), "ribbon");
  assert.equal(texts.get("glow"), "true");
  assert.equal(texts.get("focus"), "0.5,0.5");
});
