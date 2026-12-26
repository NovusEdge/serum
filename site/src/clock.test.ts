import { test } from "node:test";
import assert from "node:assert/strict";
import { Clock } from "./clock.ts";

const close = (a: number, b: number) => assert.ok(Math.abs(a - b) < 1e-9, `${a} != ${b}`);

test("a speed change carries on from the same frame, and time wraps at the period", () => {
  const c = new Clock();
  c.tick(10_000, 8);
  close(c.tick(13_000, 8), 3);
  c.speed = 4;
  close(c.tick(13_000, 8), 3);
  close(c.tick(14_000, 8), 7);
  close(c.tick(14_500, 8), 1);
  c.speed = 0;
  close(c.tick(60_000, 8), 1);
});

test("time spent off screen is not added when the loop resumes", () => {
  const c = new Clock();
  c.tick(0, 8);
  c.tick(2000, 8);
  c.stop();
  close(c.tick(7000, 8), 2);
});
