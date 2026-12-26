import { test } from "node:test";
import assert from "node:assert/strict";
import { cardPosition } from "./card.ts";

const CARD = { width: 300, height: 260 };
const VIEW = { width: 1200, height: 800 };

test("the card clears the rail, centres on the pointer and stays in the window", () => {
  assert.deepEqual(cardPosition([100, 400], CARD, 298, VIEW), [314, 270]);
  assert.deepEqual(cardPosition([100, 20], CARD, 298, VIEW), [314, 8]);
  assert.deepEqual(cardPosition([100, 790], CARD, 298, VIEW), [314, 532]);
  assert.deepEqual(cardPosition([1100, 400], CARD, 298, VIEW), [752, 270]);
});
