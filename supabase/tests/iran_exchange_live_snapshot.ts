const candidates = [
  "https://api-v2.arzinja.app/api/v1/services/market/all-market?provider_type=p2p&page=1&per_page=10",
  "https://api-v2.arzinja.app/api/v1/market/all-market?provider_type=p2p&page=1&per_page=10",
  "https://api-v2.arzinja.app/api/v1/services/public/currencies?page=1&per_page=10",
  "https://api-v2.arzinja.app/v1/services/market/all-market?provider_type=p2p&page=1&per_page=10",
];
for (const url of candidates) {
  try {
    const response = await fetch(url, { headers: { accept: "application/json" }, signal: AbortSignal.timeout(12000) });
    const body = await response.text();
    console.log(JSON.stringify({
      url,
      status: response.status,
      content_type: response.headers.get("content-type"),
      body_preview: body.slice(0, 700),
    }));
  } catch (error) {
    console.log(JSON.stringify({ url, error: String(error) }));
  }
}
