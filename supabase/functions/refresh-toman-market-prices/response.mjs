export function buildTomanRefreshSuccessResponse({
  cached = false,
  pricesSaved = 0,
  duplicateRowsDropped = 0,
  historySaved = 0,
  historyWarning = null,
  updatedAt = null,
  sources = {},
  note = "Prices are read-only market references in Toman. They are not used to execute demo trades.",
} = {}) {
  if (cached) {
    return {
      success: true,
      saved: 0,
      prices_saved: 0,
      history_saved: 0,
      history_status: "skipped_cached",
      history_complete: false,
      cached: true,
      updated_at: updatedAt,
      sources: { cache: { ok: true, count: 0 } },
    };
  }

  const historyFailed = Boolean(historyWarning);
  return {
    success: true,
    saved: pricesSaved,
    prices_saved: pricesSaved,
    duplicate_rows_dropped: duplicateRowsDropped,
    history_saved: historySaved,
    history_status: historyFailed ? "failed" : "saved",
    history_complete: !historyFailed,
    updated_at: updatedAt,
    sources,
    ...(historyFailed ? { history_warning: String(historyWarning).slice(0, 220) } : {}),
    note,
  };
}
