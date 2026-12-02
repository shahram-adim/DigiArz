'use strict';

// Raastin public market-catalog adapter.
// Discovery only: this endpoint exposes market symbols and enable state, but
// does not provide a verified project identifier or canonical asset name.
// Never infer a CoinGecko identity from a ticker in this adapter.

const MARKET_SYMBOL = /^[A-Z0-9]{2,24}$/;
const ASSET_SYMBOL = /^[A-Z0-9]{1,20}$/;

function marketRows(payload) {
  if (Array.isArray(payload)) return payload;
  if (!payload || typeof payload !== 'object') {
    throw new TypeError('Raastin market payload must be an object or array');
  }
  if (Array.isArray(payload.results)) return payload.results;
  if (Array.isArray(payload.data)) return payload.data;
  if (typeof payload.name === 'string') return [payload];
  throw new TypeError('Unsupported Raastin market-list response shape');
}

function normalizeRaastinMarkets(payload) {
  const byMarket = new Map();

  for (const row of marketRows(payload)) {
    if (!row || typeof row !== 'object' || Array.isArray(row)) {
      throw new TypeError('Raastin market row must be an object');
    }

    const marketSymbol = String(row.name || '').trim().toUpperCase();
    const baseSymbol = String(row.asset || '').trim().toUpperCase();
    const quoteSymbol = String(row.base_asset || '').trim().toUpperCase();

    if (!MARKET_SYMBOL.test(marketSymbol)
        || !ASSET_SYMBOL.test(baseSymbol)
        || !ASSET_SYMBOL.test(quoteSymbol)
        || marketSymbol !== baseSymbol + quoteSymbol
        || typeof row.enable !== 'boolean') {
      throw new TypeError('Invalid or ambiguous Raastin market row');
    }

    const normalized = {
      exchange: 'raastin',
      market_symbol: marketSymbol,
      base_symbol: baseSymbol,
      quote_symbol: quoteSymbol,
      // Raastin's public catalog sample supplies a ticker, not a canonical
      // project name or contract identifier. Keep this null until verified.
      asset_name: null,
      is_active: row.enable,
      source_payload: row
    };

    const prior = byMarket.get(marketSymbol);
    if (prior && (
      prior.base_symbol !== normalized.base_symbol
      || prior.quote_symbol !== normalized.quote_symbol
      || prior.is_active !== normalized.is_active
    )) {
      throw new TypeError('Conflicting duplicate Raastin market symbol');
    }
    if (!prior) byMarket.set(marketSymbol, normalized);
  }

  return [...byMarket.values()].sort((a, b) =>
    a.market_symbol.localeCompare(b.market_symbol)
  );
}

module.exports = { normalizeRaastinMarkets };
