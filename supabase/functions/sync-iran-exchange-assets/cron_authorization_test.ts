import { assertEquals } from "jsr:@std/assert";
import { isCronSecretAuthorized } from "./cron_authorization.ts";

Deno.test("accepts only an exact configured scheduler secret", () => {
  assertEquals(isCronSecretAuthorized("secret-value", "secret-value"), true);
  assertEquals(isCronSecretAuthorized("secret-value ", "secret-value"), false);
  assertEquals(isCronSecretAuthorized("Secret-value", "secret-value"), false);
  assertEquals(isCronSecretAuthorized("secret", "secret-value"), false);
  assertEquals(isCronSecretAuthorized(null, "secret-value"), false);
  assertEquals(isCronSecretAuthorized("secret-value", ""), false);
});

Deno.test("never authorizes an unconfigured or empty scheduler secret", () => {
  assertEquals(isCronSecretAuthorized("", ""), false);
  assertEquals(isCronSecretAuthorized("", "secret-value"), false);
});
