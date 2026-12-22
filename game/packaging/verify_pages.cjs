// Usage: node packaging/verify_pages.cjs https://PROJECT.pages.dev
const { readFile } = require('node:fs/promises');
const path = require('node:path');
const assert = require('node:assert/strict');
const { makeProfile } = require('./make_web_clip.cjs');

async function verify(origin) {
  const base = new URL('/', origin);
  const root = path.resolve(__dirname, '../build/web');
  async function get(name) {
    const res = await fetch(new URL(name, base), { signal:AbortSignal.timeout(60000) });
    assert.equal(res.status, 200, name);
    return res;
  }
  const clip = await get('install.mobileconfig');
  assert.match(clip.headers.get('content-type') || '', /application\/x-apple-aspen-config/);
  const icon = await readFile(path.join(root,'index.apple-touch-icon.png'));
  assert.ok(Buffer.from(await (await get('index.apple-touch-icon.png')).arrayBuffer()).equals(icon));
  assert.equal(await clip.text(), makeProfile(base.href, icon.toString('base64')));
  for (const file of ['index.wasm', 'index.pck']) {
    const r = await get(file);
    if (file.endsWith('.wasm')) assert.match(r.headers.get('content-type') || '', /application\/wasm/);
    const bytes = Buffer.from(await r.arrayBuffer());
    assert.ok(bytes.equals(await readFile(path.join(root, file))), 'Mismatch: ' + file);
    console.log(file + ': verified ' + bytes.length + ' bytes');
  }
  assert.match(await (await get('')).text(), /elementalStorageLocked/);
  const manifest=await (await get('index.manifest.json')).json();
  assert.equal(manifest.start_url, './');
  assert.equal(manifest.orientation, 'landscape');
  console.log('Production homepage, engine, data and install profile verified: ' + base.href);
}
verify(process.argv[2]).catch(e => { console.error(e.message); process.exitCode = 1; });
