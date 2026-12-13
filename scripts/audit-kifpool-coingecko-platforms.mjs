#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { buildCrosscheckReport } from './lib/kifpool-coingecko-crosscheck.mjs';

const input = process.argv[2] ?? 'assets/kifpool-candidates-2026-12-06.json';
const output = process.argv[3] ?? 'artifacts/kifpool-coingecko-platform-crosscheck.json';
const candidates = JSON.parse(fs.readFileSync(input, 'utf8'));
if (!Array.isArray(candidates)) throw new Error('Candidate input must be a JSON array');

const controller = new AbortController();
const timeout = setTimeout(() => controller.abort(), 20000);
let response;
try {
  response = await fetch('https://api.coingecko.com/api/v3/coins/list?include_platform=true', {
    headers: { accept: 'application/json', 'user-agent': 'DigiArz-readonly-identity-audit/1.0' },
    signal: controller.signal,
  });
} finally {
  clearTimeout(timeout);
}
if (!response.ok) throw new Error(`CoinGecko public endpoint returned HTTP ${response.status}`);
const coinList = await response.json();
if (!Array.isArray(coinList)) throw new Error('CoinGecko response was not an array');
const report = buildCrosscheckReport(candidates, coinList);
fs.mkdirSync(path.dirname(output), { recursive: true });
fs.writeFileSync(output, JSON.stringify(report, null, 2) + '\n');
console.log(JSON.stringify({
  total_candidates: report.total_candidates,
  matched_by_id: report.matched_by_id,
  symbol_mismatches: report.symbol_mismatches,
  with_platform_contracts: report.with_platform_contracts,
  without_platform_contracts: report.without_platform_contracts,
  output,
}, null, 2));
