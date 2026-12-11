#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';

const input = process.argv[2] ?? 'assets/kifpool-candidates-2026-12-06.json';
const outDir = process.argv[3] ?? 'artifacts/kifpool-identity-audit';
const rows = JSON.parse(fs.readFileSync(input, 'utf8'));
if (!Array.isArray(rows)) throw new Error('Candidate input must be a JSON array');

const seenIds = new Map();
const seenContracts = new Map();
const issues = [];
let complete = 0, missing = 0, partial = 0, sourceBacked = 0, withCoinGecko = 0;
const normalized = rows.map((row, index) => {
  const chain = typeof row.chain === 'string' ? row.chain.trim().toLowerCase() : '';
  const contract = typeof row.contract_address === 'string' ? row.contract_address.trim() : '';
  const hasChain = Boolean(chain), hasContract = Boolean(contract);
  const id = typeof row.coingecko_id === 'string' ? row.coingecko_id.trim().toLowerCase() : '';
  if (id) {
    withCoinGecko++;
    if (seenIds.has(id)) issues.push({index, code:'duplicate_coingecko_id', other_index:seenIds.get(id), value:id});
    else seenIds.set(id,index);
  }
  if (hasChain !== hasContract) {
    partial++;
    issues.push({index, code:'incomplete_chain_contract_pair'});
  } else if (hasChain && hasContract) {
    complete++;
    const key = chain + ':' + contract;
    if (seenContracts.has(key)) issues.push({index, code:'duplicate_chain_contract', other_index:seenContracts.get(key), value:key});
    else seenContracts.set(key,index);
  } else missing++;
  const source = typeof row.identity_source_url === 'string' ? row.identity_source_url.trim() : '';
  const verifiedAt = typeof row.identity_verified_at === 'string' ? row.identity_verified_at.trim() : '';
  const sourceType = typeof row.identity_source_type === 'string' ? row.identity_source_type.trim() : '';
  const allowedSourceTypes = new Set(['official_project_token_registry', 'official_issuer_documentation', 'official_exchange_asset_network_registry']);
  const validOfficialSourceType = allowedSourceTypes.has(sourceType);
  let sourceHost = '';
  try { sourceHost = new URL(source).hostname.toLowerCase(); } catch {}
  const secondaryOnlySource = sourceHost === 'coingecko.com' || sourceHost.endsWith('.coingecko.com');
  let validVerifiedDate = false;
  if (/^[0-9]{4}-[0-9]{2}-[0-9]{2}$/.test(verifiedAt)) {
    try { validVerifiedDate = new Date(`${verifiedAt}T00:00:00.000Z`).toISOString().slice(0, 10) === verifiedAt; } catch {}
  }
  if (hasChain && hasContract) {
    if (!source.toLowerCase().startsWith('https://')) issues.push({index, code:'missing_or_non_https_identity_source'});
    if (secondaryOnlySource) issues.push({index, code:'secondary_source_cannot_verify_identity'});
    if (!validOfficialSourceType) issues.push({index, code:'missing_or_unsupported_official_source_type'});
    if (!validVerifiedDate) issues.push({index, code:'missing_or_invalid_identity_verified_at'});
    if (source.toLowerCase().startsWith('https://') && !secondaryOnlySource && validOfficialSourceType && validVerifiedDate) sourceBacked++;
  }
  return {index, symbol: row.base_symbol ?? null, coingecko_id: id || null,
    chain: chain || null, contract_address: contract || null,
    identity_status: hasChain && hasContract ? 'chain_contract_present' : hasChain || hasContract ? 'partial' : 'coingecko_fallback_only',
    identity_source_url: source || null, identity_verified_at: verifiedAt || null};
});
const report = {
  generated_at: new Date().toISOString(),
  input_file: input,
  total_candidates: rows.length,
  identity_coverage: {chain_contract_complete:complete, coingecko_fallback_only:missing,
    partial_chain_contract:partial, source_and_date_backed:sourceBacked,
    complete_identity_percent: rows.length ? Number((complete*100/rows.length).toFixed(2)) : 0},
  coingecko_id_count: withCoinGecko,
  duplicate_or_metadata_issues: issues.length,
  issues,
  candidates: normalized
};
fs.mkdirSync(outDir, {recursive:true});
fs.writeFileSync(path.join(outDir,'identity-audit.json'), JSON.stringify(report,null,2)+'\n');
const md = [
  '# Kifpool candidate identity audit',
  '',
  '- Generated: '+report.generated_at,
  '- Input: `'+input+'`',
  '- Candidates: '+rows.length,
  '- Complete chain + contract/mint: '+complete,
  '- CoinGecko fallback only: '+missing,
  '- Partial chain/contract: '+partial,
  '- Complete identity with HTTPS source + verification date: '+sourceBacked,
  '- Duplicate/metadata issues: '+issues.length,
  '',
  'Missing chain/contract is reported as a coverage gap, not silently inferred. This audit does not admit or activate trading pairs.',
  ''
].join('\n');
fs.writeFileSync(path.join(outDir,'identity-audit.md'),md);
console.log(JSON.stringify({total_candidates:rows.length,complete,missing,partial,sourceBacked,issues:issues.length,output:outDir},null,2));
const blockingIssueCodes = new Set(['duplicate_coingecko_id', 'duplicate_chain_contract', 'incomplete_chain_contract_pair']);
if (partial || issues.some(issue => blockingIssueCodes.has(issue.code))) process.exitCode = 1;
