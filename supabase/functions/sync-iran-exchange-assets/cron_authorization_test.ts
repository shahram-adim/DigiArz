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

Deno.test("requires at least 32 UTF-8 bytes for both configured and supplied secrets", () => {
  const strongSecret = "0123456789abcdef0123456789abcdef";
  assertEquals(isCronSecretAuthorized(strongSecret, strongSecret), true);
  assertEquals(isCronSecretAuthorized("secret-value", "secret-value"), false);
  assertEquals(isCronSecretAuthorized(strongSecret, "short"), false);
  assertEquals(isCronSecretAuthorized("", ""), false);
  assertEquals(isCronSecretAuthorized("", strongSecret), false);
});
