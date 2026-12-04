const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');

const root = path.resolve(__dirname, '..');
const archiveDir = path.join(root, 'supabase', 'recovered_migrations');
const migrationDir = path.join(root, 'supabase', 'migrations');

const appliedVersions = [
  '20261113153808','20261113154323','20261113154736','20261113154750',
  '20261113154844','20261113154926','20261113161641','20261113162051',
  '20261113162130','20261113162154','20261113162233','20261113163743',
  '20261113163947','20261113164521','20261113165725','20261113165747',
  '20261113165806','20261113170056','20261113170216','20261113170328',
  '20261113173506','20261113175312','20261113181827','20261114143035',
  '20261115101709','20261115102729','20261115102927','20261115103227',
  '20261115103507','20261115105721','20261115105956','20261115125926',
  '20261115130430','20261115134357','20261115134855','20261115135818',
  '20261115140035','20261115142131','20261115142357','20261115142521',
  '20261115142620','20261115143015','20261115143050','20261115143223',
  '20261115143450','20261115143827','20261116195749','20261116195814',
  '20261116200009','20261116201639','20261116203709','20261116205451',
  '20261121045434','20261121045531','20261121050216',
  '20261203120000','20261203121500','20261204103000','20261204110000'
];

const timestampMappings = [
  ['20261113162202_record_conditional_reservation_consumption.sql','20261113162154_record_conditional_reservation_consumption.sql'],
  ['20261113162244_index_conditional_execution_order_reference.sql','20261113162233_index_conditional_execution_order_reference.sql'],
  ['20261113170000_recover_stalled_crypto_asset_sync.sql','20261113163743_recover_stalled_crypto_asset_sync.sql'],
  ['20261113171000_add_admin_curated_market_assets.sql','20261113163947_add_admin_curated_market_assets.sql'],
  ['20261113172000_harden_admin_market_listing_access.sql','20261113164521_harden_admin_market_listing_access.sql'],
  ['20261113180000_add_admin_pair_activation_engine.sql','20261113165725_add_admin_pair_activation_engine.sql'],
  ['20261113180500_fix_market_price_decimal_parser.sql','20261113165747_fix_market_price_decimal_parser.sql'],
  ['20261113181000_show_live_prices_for_curated_assets.sql','20261113165806_show_live_prices_for_curated_assets.sql'],
  ['20261113182000_rate_limit_manual_market_refresh.sql','20261113170056_rate_limit_manual_market_refresh.sql'],
  ['20261113183000_index_market_pair_admin_audit.sql','20261113170216_index_market_pair_admin_audit.sql'],
  ['20261113184000_prevent_curated_ticker_collisions.sql','20261113170328_prevent_curated_ticker_collisions.sql'],
  ['20261113190000_admin_on_demand_crypto_asset_refresh.sql','20261113173506_admin_on_demand_crypto_asset_refresh.sql'],
  ['20261115134500_add_kifpool_to_scheduled_exchange_asset_sync.sql','20261115134357_add_kifpool_to_scheduled_exchange_asset_sync.sql'],
  ['20261115134600_avoid_relisting_unchanged_exchange_asset_matches.sql','20261115134855_avoid_relisting_unchanged_exchange_asset_matches.sql'],
  ['20261115143000_allow_verified_kifpool_cfg_jup_exact_id_aliases.sql','20261115142521_allow_verified_kifpool_cfg_jup_exact_id_aliases.sql'],
  ['20261115143200_prioritize_exact_name_matches_for_kifpool_assets.sql','20261115142620_prioritize_exact_name_matches_for_kifpool_assets.sql'],
  ['20261115145000_allow_verified_kifpool_rebrand_aliases.sql','20261115143015_allow_verified_kifpool_rebrand_aliases.sql'],
  ['20261115145500_allow_verified_kifpool_additional_name_aliases.sql','20261115143050_allow_verified_kifpool_additional_name_aliases.sql'],
  ['20261115150000_allow_verified_kifpool_exact_id_name_aliases_batch.sql','20261115143223_allow_verified_kifpool_exact_id_name_aliases_batch.sql'],
  ['20261117130000_stagger_market_price_overflow_and_refresh_exchange_discovery.sql','20261116205451_stagger_market_price_overflow_and_refresh_exchange_discovery.sql']
];

function normalizedSql(source) {
  return source
    .replace(/\r\n/g, '\n')
    .split('\n')
    .filter(line => !line.trim().startsWith('--'))
    .join('\n')
    .replace(/\s+/g, ' ')
    .trim()
    .replace(/;$/, '')
    .trim();
}

test('the evidence archive contains the 55 recovered ledger sources plus four Toman rollout source snapshots', () => {
  const manifest = JSON.parse(fs.readFileSync(path.join(archiveDir, 'ledger-manifest.json'), 'utf8'));
  assert.equal(manifest.production_mutations, false);
  assert.equal(manifest.count, 59);
  assert.equal(manifest.entries.length, 59);
  const manifestPaths = manifest.entries.map(entry => entry.archive_path);
  assert.equal(new Set(manifestPaths).size, 59, 'manifest archive paths must be unique');
  const files = fs.readdirSync(archiveDir).filter(name => name.endsWith('.sql')).sort();
  const versions = files.map(name => name.slice(0, 14)).sort();
  assert.equal(files.length, 59);
  assert.deepEqual(versions, [...appliedVersions].sort());
  assert.deepEqual(
    manifestPaths.map(file => path.basename(file)).sort(),
    files,
    'manifest must describe every archived SQL file and no other file'
  );
  for (const entry of manifest.entries) {
    assert.match(entry.version, /^\d{14}$/);
    assert.ok(entry.ledger_name, 'each ledger entry must retain its source name');
    const archivePath = path.join(root, entry.archive_path);
    assert.ok(fs.existsSync(archivePath), `missing manifest archive path: ${entry.archive_path}`);
    const sql = fs.readFileSync(archivePath);
    const gitBlobSha = crypto.createHash('sha1')
      .update(`blob ${sql.length}\0`)
      .update(sql)
      .digest('hex');
    assert.equal(gitBlobSha, entry.git_blob_sha,
      `recovered SQL blob differs from ledger evidence: ${entry.archive_path}`);
    assert.equal(path.basename(entry.archive_path).slice(0, 14), entry.version,
      'archive filename timestamp must match the applied ledger version');
  }
  for (const entry of manifest.entries.filter(item => item.version >= '20261203120000')) {
    assert.match(entry.source_note || '', /exact deployed statement parity is unverified/i);
  }
  for (const file of files) {
    const sql = fs.readFileSync(path.join(archiveDir, file), 'utf8');
    assert.match(sql, /^-- RECOVERED /);
    assert.match(sql, /DO NOT (?:PLACE|REPLAY)/);
  }
  const readme = fs.readFileSync(path.join(archiveDir, 'README.md'), 'utf8');
  assert.match(readme, /59 applied ledger versions/);
  assert.match(readme, /never replay/i);
});

test('timestamp-mismatched local filenames map to the recovered applied SQL', () => {
  assert.equal(timestampMappings.length, 20);
  for (const [localName, appliedName] of timestampMappings) {
    const localPath = path.join(migrationDir, localName);
    const archivedPath = path.join(archiveDir, appliedName);
    assert.ok(fs.existsSync(localPath), `missing local candidate: ${localName}`);
    assert.ok(fs.existsSync(archivedPath), `missing recovered source: ${appliedName}`);
    const localSql = normalizedSql(fs.readFileSync(localPath, 'utf8'));
    const appliedSql = normalizedSql(fs.readFileSync(archivedPath, 'utf8'));
    if (localName.startsWith('20261115134500_')) {
      assert.notEqual(localSql, appliedSql,
        'the Kifpool local file is known to contain a substantive post-applied change');
    } else {
      assert.equal(localSql, appliedSql, `SQL body drift: ${localName} vs ${appliedName}`);
    }
  }
});

test('the two local-only market refresh migrations are not misrepresented as applied', () => {
  const applied = new Set(appliedVersions);
  const localOnly = [
    '20261116203000_add_kucoin_to_scheduled_market_price_refresh.sql',
    '20261116203100_add_gateio_to_scheduled_market_price_refresh.sql'
  ];
  for (const name of localOnly) {
    assert.ok(fs.existsSync(path.join(migrationDir, name)));
    assert.ok(!applied.has(name.slice(0, 14)));
    assert.ok(!fs.existsSync(path.join(archiveDir, name)));
  }
});

test('same-timestamp precision migration remains explicitly flagged for content review', () => {
  const local = fs.readFileSync(path.join(migrationDir,
    '20261115125926_expand_market_price_precision_for_micro_assets.sql'), 'utf8');
  const applied = fs.readFileSync(path.join(archiveDir,
    '20261115125926_expand_market_price_precision_for_micro_assets.sql'), 'utf8');
  assert.notEqual(normalizedSql(local), normalizedSql(applied));
});
