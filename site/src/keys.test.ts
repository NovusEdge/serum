import { test } from "node:test";
import assert from "node:assert/strict";
import { nextId, stepFor, type KeyLike } from "./keys.ts";

const key = (k: string, target: KeyLike["target"] = { tagName: "BODY" }, mods: Partial<KeyLike> = {}): KeyLike =>
  ({ key: k, ctrlKey: false, metaKey: false, altKey: false, target, ...mods });

test("keys meant for a slider, a field or the browser do not switch shaders", () => {
  assert.equal(stepFor(key("ArrowUp", { tagName: "INPUT" })), 0);
  assert.equal(stepFor(key("j", { tagName: "DIV", isContentEditable: true })), 0);
  assert.equal(stepFor(key("k", undefined, { metaKey: true })), 0);
  assert.equal(stepFor(key("ArrowDown")), 1);
});

test("stepping wraps at both ends", () => {
  const order = ["a", "b", "c"];
  assert.equal(nextId(order, "c", 1), "a");
  assert.equal(nextId(order, "a", -1), "c");
});
