/** Fail closed on the PostgREST boolean RPC response used for super-admin authorization. */
export function isSuperAdminRpcAuthorized(httpOk: boolean, responseBody: unknown): boolean {
  return httpOk && responseBody === true;
}
