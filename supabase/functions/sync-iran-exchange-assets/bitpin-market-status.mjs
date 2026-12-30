// Bitpin public market status contract. Keep this pure module runnable in Node tests and Deno.
export function isBitpinMarketActive(market) {
  return market?.tradable === true && market?.suspended === false;
}
