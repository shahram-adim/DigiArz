import { assertEquals } from "jsr:@std/assert";
import { SCHEDULED_EXCHANGE_IDS, selectScheduledExchanges } from "./scheduled_providers.ts";

Deno.test("scheduler mode is restricted to the exact three approved providers", () => {
  assertEquals([...SCHEDULED_EXCHANGE_IDS], ["bit24", "kifpool", "tabdeal"]);
  const all = ["nobitex", "bit24", "kifpool", "tabdeal", "raastin"].map(id => ({ id }));
  assertEquals(selectScheduledExchanges(all).map(x => x.id), ["bit24", "kifpool", "tabdeal"]);
});
