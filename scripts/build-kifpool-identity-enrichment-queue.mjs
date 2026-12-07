#!/usr/bin/env node
import fs from 'node:fs';

const input = process.argv[2] ?? 'assets/kifpool-candidates-2026-12-06.json';
const output = process.argv[3] ?? 'artifacts/kifpool-identity-enrichment-queue.json';
const candidates = JSON.parse(fs.readFileSync(input, 'utf8'));
if (!Array.isArray(candidates)) throw new Error('Candidate input must be a JSON array');

const seen = new Set();
const queue = [];
for (const [index, row] of candidates.entries()) {
  const symbol = typeof row.base_symbol === 'string' ? row.base_symbol.trim().toUpperCase() : '';
  const id = typeof row.coingecko_id === 'string' ? row.coingecko_id.trim().toLowerCase() : '';
  const chain = typeof row.chain === 'string' ? row.chain.trim().toLowerCase() : '';
  const contract = typeof row.contract_address === 'string' ? row.contract_address.trim() : '';
  if (!symbol) throw new Error(`Candidate ${index} has no base_symbol`);
  if (Boolean(chain) !== Boolean(contract)) throw new Error(`Candidate ${index} has an incomplete chain/contract pair`);
  const key = chain && contract ? `${chain}:${contract}` : id ? `coingecko:${id}` : `symbol:${symbol}`;
  if (seen.has(key)) throw new Error(`Duplicate canonical candidate identity at row ${index}: ${key}`);
  seen.add(key);
  if (chain && contract) continue;
  queue.push({
    candidate_index: index,
    base_symbol: symbol,
    coingecko_id: id || null,
    identity_status: 'awaiting_official_source_review',
    required_evidence: ['chain_or_network', 'contract_or_mint', 'https_source_url', 'verified_at_utc_date'],
    source_priority: ['official_project_token_registry', 'official_issuer_or_foundation_documentation', 'official_exchange_asset_network_registry', 'CoinGecko_as_secondary_cross_check'],
    evidence: null,
    activation_status: 'not_eligible_from_identity_queue',
  });
}
const report = {
  generated_at: new Date().toISOString(),
  input_file: input,
  total_candidates: candidates.length,
  already_complete: candidates.length - queue.length,
  awaiting_source_review: queue.length,
  policy: 'Never infer chain or contract from ticker alone. Keep each deployment distinct. Venue market symbols do not establish token contract or deposit network. This queue does not approve or activate trading pairs.',
  candidates: queue,
};
fs.mkdirSync(new URL('../' + output.split('/').slice(0,-1).join('/') + '/', import.meta.url), { recursive: true });
fs.writeFileSync(output, JSON.stringify(report, null, 2) + '\\n');
console.log(JSON.stringify({total_candidates:report.total_candidates, already_complete:report.already_complete, awaiting_source_review:report.awaiting_source_review, output}, null, 2));
