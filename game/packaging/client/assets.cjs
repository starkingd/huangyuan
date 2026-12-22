const fs=require('node:fs'), path=require('node:path'), crypto=require('node:crypto'), zlib=require('node:zlib');
const [enginePath,pack,dir,version,channel]=process.argv.slice(2);
const assets=path.join(dir,'assets');
fs.mkdirSync(assets,{recursive:true});
function bundle(file){
  const raw=fs.readFileSync(file), sha256=crypto.createHash('sha256').update(raw).digest('hex');
  const compressed=zlib.gzipSync(raw,{level:9}), part=8*1024*1024;
  for(let at=0;at<compressed.length;at+=part){
    fs.writeFileSync(path.join(assets,sha256+'-'+(at/part)+'.bin'),compressed.subarray(at,at+part));
  }
  return {sha256,bytes:raw.length,compressedBytes:compressed.length};
}
const manifest={revision:Date.now(),version,channel,engine:bundle(enginePath),game:bundle(pack)};
process.stdout.write(JSON.stringify(manifest));
