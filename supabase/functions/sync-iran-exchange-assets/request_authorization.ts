import { isSuperAdminRpcAuthorized } from "./authorization.ts";
import { isCronSecretAuthorized } from "./cron_authorization.ts";

export type SyncAuthorizationMode = "scheduled_three_provider" | "super_admin_full_catalog";

export type SyncAuthorizationResult =
  | { authorized: true; mode: SyncAuthorizationMode }
  | { authorized: false; response: Response };

export interface SyncAuthorizationOptions {
  supabaseUrl: string;
  anonKey: string;
  cronSecret: string;
  fetcher?: typeof fetch;
}

/** Authorize the HTTP request before any provider fetch or database upsert. */
export async function authorizeSyncRequest(
  req: Request,
  options: SyncAuthorizationOptions,
): Promise<SyncAuthorizationResult> {
  const cronAuthorized = isCronSecretAuthorized(
    req.headers.get("x-digiarz-cron-secret"),
    options.cronSecret,
  );
  if (cronAuthorized) {
    return { authorized: true, mode: "scheduled_three_provider" };
  }

  const authorization = req.headers.get("Authorization") ?? "";
  if (!authorization.startsWith("Bearer ") || authorization.slice(7).trim().length === 0) {
    return {
      authorized: false,
      response: Response.json({ error: "Authentication required" }, { status: 401 }),
    };
  }

  let adminCheck: Response;
  try {
    adminCheck = await (options.fetcher ?? fetch)(
      `${options.supabaseUrl}/rest/v1/rpc/is_current_user_super_admin`,
      {
        method: "POST",
        headers: {
          apikey: options.anonKey,
          Authorization: authorization,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({}),
      },
    );
  } catch {
    return {
      authorized: false,
      response: Response.json({ error: "Authorization service unavailable" }, { status: 503 }),
    };
  }

  let adminCheckBody: unknown = null;
  try {
    adminCheckBody = await adminCheck.json();
  } catch {
    // Invalid or empty RPC responses fail closed.
  }

  if (!isSuperAdminRpcAuthorized(adminCheck.ok, adminCheckBody)) {
    return {
      authorized: false,
      response: Response.json({ error: "Super administrator access required" }, { status: 403 }),
    };
  }

  return { authorized: true, mode: "super_admin_full_catalog" };
}
