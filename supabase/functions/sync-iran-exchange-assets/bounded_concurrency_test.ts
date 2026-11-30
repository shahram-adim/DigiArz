import { assertEquals, assertRejects } from "jsr:@std/assert";
import { mapWithConcurrency } from "./bounded_concurrency.ts";

Deno.test("mapWithConcurrency enforces the ceiling and preserves input order", async () => {
  let active = 0;
  let maximumActive = 0;
  const output = await mapWithConcurrency([0, 1, 2, 3, 4, 5, 6], 3, async (value) => {
    active += 1;
    maximumActive = Math.max(maximumActive, active);
    await new Promise((resolve) => setTimeout(resolve, (6 - value) * 2));
    active -= 1;
    return value * 10;
  });

  assertEquals(maximumActive, 3);
  assertEquals(output, [0, 10, 20, 30, 40, 50, 60]);
});

Deno.test("mapWithConcurrency handles empty input without invoking the mapper", async () => {
  let called = false;
  const output = await mapWithConcurrency([], 4, async () => {
    called = true;
    return "unexpected";
  });
  assertEquals(output, []);
  assertEquals(called, false);
});

Deno.test("mapWithConcurrency rejects invalid concurrency", async () => {
  await assertRejects(
    () => mapWithConcurrency([1], 0, async (value) => value),
    RangeError,
    "concurrency must be a positive integer",
  );
});
