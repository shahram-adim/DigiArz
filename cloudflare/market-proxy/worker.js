const UPSTREAM = "https://gfoaubfilhttnwjykaox.supabase.co/functions/v1/market-data";
const ALLOWED_ORIGINS = new Set([
  "https://shahram-adim.github.io",
  "https://digiarz-market.ir",
  "https://www.digiarz-market.ir",
]);

function cors(origin) {
  const allowed = ALLOWED_ORIGINS.has(origin) ? origin : "https://digiarz-market.ir";
  return {
    "Access-Control-Allow-Origin": allowed,
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
    "Access-Control-Max-Age": "86400",
    "Vary": "Origin",
  };
}

export default {
  async fetch(request) {
    const url = new URL(request.url);
    const origin = request.headers.get("Origin") || "";
    const headers = cors(origin);

    if (url.pathname !== "/market-data") {
      return new Response("Not found", { status: 404, headers });
    }
    if (origin && !ALLOWED_ORIGINS.has(origin)) {
      return Response.json({ success: false, error: "Origin not allowed" }, { status: 403, headers });
    }
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers });
    }
    if (request.method !== "POST") {
      return Response.json({ success: false, error: "Method not allowed" }, { status: 405, headers });
    }

    const contentType = request.headers.get("Content-Type") || "";
    if (!contentType.toLowerCase().includes("application/json")) {
      return Response.json({ success: false, error: "JSON required" }, { status: 415, headers });
    }

    const body = await request.arrayBuffer();
    if (body.byteLength === 0 || body.byteLength > 16 * 1024) {
      return Response.json({ success: false, error: "Invalid request size" }, { status: 413, headers });
    }

    const auth = request.headers.get("Authorization");
    const apikey = request.headers.get("apikey");
    if (!auth || !apikey) {
      return Response.json({ success: false, error: "Supabase session and publishable key required" }, { status: 401, headers });
    }

    try {
      const upstream = await fetch(UPSTREAM, {
        method: "POST",
        headers: {
          "Authorization": auth,
          "apikey": apikey,
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body,
        signal: AbortSignal.timeout(12000),
      });
      const responseHeaders = new Headers(headers);
      responseHeaders.set("Content-Type", upstream.headers.get("Content-Type") || "application/json");
      responseHeaders.set("Cache-Control", "no-store");
      return new Response(upstream.body, { status: upstream.status, headers: responseHeaders });
    } catch {
      return Response.json({ success: false, error: "Market gateway temporarily unavailable" }, { status: 502, headers });
    }
  },
};
