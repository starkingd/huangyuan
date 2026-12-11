const fs = require('node:fs');
const path = require('node:path');
const { gzipSync, gunzipSync } = require('node:zlib');
const { makeProfile } = require('./make_web_clip.cjs');
const base = path.resolve(__dirname, '../build');
const source = path.join(base, 'web');
const out = fs.mkdtempSync(path.join(base, 'pages-demo-'));
const config = JSON.parse(fs.readFileSync(path.join(source, 'index.manifest.json'), 'utf8'));
const files = ['index.html','index.js','index.wasm','index.pck','index.service.worker.js','index.offline.html',
  'index.audio.worklet.js','index.audio.position.worklet.js','index.png','index.apple-touch-icon.png','index.icon.png',
  ...config.icons.map(icon => icon.src)];
for (const name of new Set(files)) {
  if (path.basename(name) !== name) throw Error('Invalid export filename: ' + name);
  let bytes = fs.readFileSync(path.join(source, name));
  if (name === 'index.wasm') {
    const compressed = gzipSync(bytes, { level: 9 });
    if (!gunzipSync(compressed).equals(bytes)) throw Error('WASM compression failed');
    bytes = compressed;
  } else if (name === 'index.service.worker.js') {
    // Pages canonicalizes index.html to /. Cache the canonical URL for offline launch.
    const original = bytes.toString('utf8');
    bytes = original.replace('const CACHED_FILES = ["index.html",','const CACHED_FILES = ["./",');
    if (bytes === original) throw Error('Unexpected Godot offline cache layout');
  }
  if (bytes.length > 25 * 1024 ** 2) throw Error(name + ' exceeds Pages asset limit');
  fs.writeFileSync(path.join(out, name === 'index.wasm' ? 'engine.bin' : name), bytes);
}
config.start_url = './';
config.name = '五行边境';
fs.writeFileSync(path.join(out, 'index.manifest.json'), JSON.stringify(config));
fs.writeFileSync(path.join(out, '_routes.json'), JSON.stringify({ version:1, include:['/install.mobileconfig','/index.wasm','/coop/*'], exclude:[] }));
fs.writeFileSync(path.join(out, '_worker.js'), makeProfile.toString() + `
export default { async fetch(request, env) {
  const url = new URL(request.url);
  if (url.pathname.startsWith('/coop/')) {
    const path = url.pathname.slice(5);
    if (!['/login','/register','/inbox','/ack'].includes(path) && !(path.startsWith('/room/') && /^[A-F0-9]{8}$/.test(path.slice(6)))) return new Response(null,{status:404});
    const upstream = new Request('https://wuxing-expedition-coop.starkingd.workers.dev' + path, request);
    upstream.headers.delete('Cookie');
    upstream.headers.delete('Authorization');
    return fetch(upstream);
  }
  if (url.pathname === '/index.wasm') {
    if (!['GET','HEAD'].includes(request.method)) return new Response(null, {status:405});
    const asset = await env.ASSETS.fetch(new Request(new URL('/engine.bin', url), { method:request.method, headers:{'Accept-Encoding':'identity'} }));
    if (!asset.ok) return new Response(null, {status:asset.status});
    return new Response(asset.body, {
      encodeBody:'manual', headers:{'Content-Type':'application/wasm','Content-Encoding':'gzip','Vary':'Accept-Encoding'}
    });
  }
  if (url.pathname !== '/install.mobileconfig') return env.ASSETS.fetch(request);
  if (request.method !== 'GET' && request.method !== 'HEAD') return new Response(null, {status:405});
  return new Response(request.method === 'HEAD' ? null : makeProfile(new URL('/', request.url).href, '${fs.readFileSync(path.join(source,'index.apple-touch-icon.png')).toString('base64')}'), {
    headers:{'Content-Type':'application/x-apple-aspen-config','Content-Disposition':'attachment; filename="ElementalExpanse.mobileconfig"','Cache-Control':'no-store'}
  });
} };
`);
console.log(out);
