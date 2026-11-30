import { assertEquals } from "jsr:@std/assert";
import { isCronSecretAuthorized } from "./cron_authorization.ts";

Deno.test("accepts only an exact configured scheduler secret", () => {
  const strongSecret = "0123456789abcdef0123456789abcdef";
  assertEquals(isCronSecretAuthorized(strongSecret, strongSecret), true);
  assertEquals(isCronSecretAuthorized(strongSecret + " ", strongSecret), false);
  assertEquals(isCronSecretAuthorized("0123456789ABCDEF0123456789abcdef", strongSecret), false);
  assertEquals(isCronSecretAuthorized("short-secret", strongSecret), false);
  assertEquals(isCronSecretAuthorized(null, strongSecret), false);
  assertEquals(isCronSecretAuthorized(strongSecret, ""), false);
});

Deno.test("requires at least 32 UTF-8 bytes for both configured and supplied secrets", () => {
  const strongSecret = "0123456789abcdef0123456789abcdef";
  assertEquals(isCronSecretAuthorized(strongSecret, strongSecret), true);
  assertEquals(isCronSecretAuthorized("short-secret", "short-secret"), false);
  assertEquals(isCronSecretAuthorized(strongSecret, "short"), false);
  assertEquals(isCronSecretAuthorized("", ""), false);
  assertEquals(isCronSecretAuthorized("", strongSecret), false);
  assertEquals(isCronSecretAuthorized("é".repeat(16), "é".repeat(16)), true);
  assertEquals(isCronSecretAuthorized("é".repeat(15), "é".repeat(15)), false);
});
