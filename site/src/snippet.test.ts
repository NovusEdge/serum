import { test } from "node:test";
import assert from "node:assert/strict";
import { param, SOFT_BANDS } from "./fixtures.ts";
import { bloodSnippet, bloodString } from "./snippet.ts";
import type { Controls } from "./types.ts";
import { applyRaw, encodeState, rawValues } from "./url-state.ts";
import { defaultTexts } from "./values.ts";

test("at defaults the snippet uses default_values", () => {
  assert.equal(bloodSnippet("soft_bands", SOFT_BANDS, defaultTexts(SOFT_BANDS)), 'let sh = serum.load("soft_bands")?\nlet vals = shader.default_values(sh.schema())');
});

test("changed sliders become Settings in schema order", () => {
  const texts = defaultTexts(SOFT_BANDS);
  texts.set("speed", "2");
  texts.set("band", "#ff0000");
  assert.equal(
    bloodSnippet("soft_bands", SOFT_BANDS, texts),
    'let sh = serum.load("soft_bands")?\nlet vals = shader.bind_values(sh.schema(), [shader.Setting { name: "band", value: "#ff0000" }, shader.Setting { name: "speed", value: "2" }], [])?',
  );
});

test("a hidden param reaches neither the link nor the copy box, even from a pasted link", () => {
  const trail = param({ key: "trail0", type: "vec4f", control: "hidden", lanes: [0.5, 0.5, 1e9, 0] });
  const c: Controls = { shader: "water", animated: true, size: 32, params: [param({ key: "wake", lanes: [1] }), trail] };
  const texts = applyRaw(c, rawValues("?s=water&trail0=0,0,0,9&wake=0.5"));
  assert.equal(texts.get("trail0"), defaultTexts(c).get("trail0"));
  texts.set("trail0", "0,0,0,9");
  assert.equal(encodeState("water", c, texts), "?s=water&wake=0.5");
  assert.doesNotMatch(bloodSnippet("water", c, texts), /trail0/);
});

test("quotes, backslashes and dollars are escaped the way Blood reads them", () => {
  assert.equal(bloodString('a "b" \\ $c'), '"a \\"b\\" \\\\ $$c"');
});
