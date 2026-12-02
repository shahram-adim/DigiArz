const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const crypto=require('node:crypto');

const root=path.join(__dirname,'..');
const manifest=JSON.parse(fs.readFileSync(path.join(root,'supabase','recovered_migrations','ledger-manifest.json'),'utf8'));

test('recovered migration archive matches the read-only 55-version ledger manifest',()=>{
 assert.equal(manifest.count,55);
 assert.equal(manifest.entries.length,55);
 assert.equal(manifest.production_mutations,false);
 assert.match(manifest.warning,/do not move into supabase\\/migrations/i);
 const versions=manifest.entries.map(x=>x.version);
 assert.equal(new Set(versions).size,55,'ledger versions must be unique');
 assert.deepEqual(versions,[...versions].sort(),'ledger versions must be ordered');
 for(const entry of manifest.entries){
  assert.match(entry.version,/^\\d{14}$/);
  assert.ok(entry.ledger_name.length>0);
  assert.ok(entry.archive_path.startsWith('supabase/recovered_migrations/'));
  assert.equal(path.basename(entry.archive_path).slice(0,14),entry.version);
  const file=path.join(root,entry.archive_path);
  assert.ok(fs.existsSync(file),'missing recovered SQL '+entry.version);
  const bytes=fs.readFileSync(file);
  const gitBlob=crypto.createHash('sha1').update(Buffer.from('blob '+bytes.length+'\\0')).update(bytes).digest('hex');
  assert.equal(gitBlob,entry.git_blob_sha,'recovered SQL changed after manifest capture: '+entry.version);
 }
 const recoveredDir=path.join(root,'supabase','recovered_migrations');
 const sqlFiles=fs.readdirSync(recoveredDir).filter(x=>/^\\d{14}_.*\\.sql$/.test(x));
 assert.equal(sqlFiles.length,55,'archive must contain exactly the 55 captured applied SQL files');
});
