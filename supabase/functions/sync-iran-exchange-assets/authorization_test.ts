import { assertEquals } from "jsr:@std/assert";
import { isSuperAdminRpcAuthorized } from "./authorization.ts";

Deno.test("accepts only an HTTP-success literal true RPC response", () => {
  assertEquals(isSuperAdminRpcAuthorized(true, true), true);
  assertEquals(isSuperAdminRpcAuthorized(false, true), false);
  assertEquals(isSuperAdminRpcAuthorized(true, false), false);
  assertEquals(isSuperAdminRpcAuthorized(true, "true"), false);
  assertEquals(isSuperAdminRpcAuthorized(true, 1), false);
  assertEquals(isSuperAdminRpcAuthorized(true, { success: true }), false);
  assertEquals(isSuperAdminRpcAuthorized(true, null), false);
  assertEquals(isSuperAdminRpcAuthorized(true, undefined), false);
});
