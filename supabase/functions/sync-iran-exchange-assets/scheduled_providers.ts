export const SCHEDULED_EXCHANGE_IDS = ["bit24", "kifpool", "tabdeal"] as const;

export function selectScheduledExchanges<T extends { id: string }>(exchanges: readonly T[]): T[] {
  const allowed = new Set<string>(SCHEDULED_EXCHANGE_IDS);
  return exchanges.filter(exchange => allowed.has(exchange.id));
}
