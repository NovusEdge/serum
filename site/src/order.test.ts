import { test } from "node:test";
import assert from "node:assert/strict";
import { featuredId, railGroups } from "./order.ts";
import type { Index, IndexEntry } from "./types.ts";

const e = (id: string, category: string, interactive = false): IndexEntry => ({
  id, name: id, about: "", tier: category === "showpiece" ? "showpiece" : "useful", category, period: 8, frames: 192, interactive,
});
const INDEX: Index = { fps: 24, width: 320, height: 180, shaders: [e("bg", "background"), e("water", "showpiece", true), e("show", "showpiece"), e("odd", "shiny")] };

const sections = (featured: string[]) =>
  railGroups(INDEX, featured).filter((g) => g.entries.length).map((g) => [g.label, g.entries.map((x) => x.id)]);

test("an interactive shader is listed once, in its own section after any featured ones", () => {
  assert.deepEqual(sections([]), [["interactive", ["water"]], ["showpieces", ["show"]], ["backgrounds", ["bg"]], ["other", ["odd"]]]);
});

test("featured shaders lead in list order, leave their usual section, and unknown ids are skipped", () => {
  assert.deepEqual(sections(["bg", "gone", "water"]), [["featured", ["bg", "water"]], ["showpieces", ["show"]], ["other", ["odd"]]]);
});

test("the featured showpiece changes by UTC day, not by local hour", () => {
  const late = featuredId(INDEX, new Date("2026-12-26T23:59:00Z"));
  assert.equal(featuredId(INDEX, new Date("2026-12-26T00:01:00Z")), late);
  assert.notEqual(featuredId(INDEX, new Date("2026-12-27T00:01:00Z")), late);
});
