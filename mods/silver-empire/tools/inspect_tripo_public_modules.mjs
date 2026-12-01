import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const dir = process.env.TSOD_WORKSPACE
  ? path.join(process.env.TSOD_WORKSPACE, 'TSODSilverEmpire/models/star-temple/inspection/bridge-diagnostics')
  : path.resolve(here, '../../../../TSODSilverEmpire/models/star-temple/inspection/bridge-diagnostics');
const urls=JSON.parse(await fs.readFile(path.join(dir,'public-modules.json'),'utf8'));
let checked=0;
for(let i=0;i<urls.length;i+=12){
 const rows=await Promise.allSettled(urls.slice(i,i+12).map(async url=>{
  const response=await fetch(url,{signal:AbortSignal.timeout(20000)});
  if(!response.ok) throw new Error(`${response.status} ${url}`);
  const source=await response.text();
  checked++;
  if(/60600|handshake_ack|DCC Bridge/.test(source)){
   await fs.writeFile(path.join(dir,path.basename(new URL(url).pathname)),source);
   return {url,bytes:source.length,matches:[...source.matchAll(/.{0,250}(60600|handshake_ack|DCC Bridge).{0,700}/g)].map(m=>m[0])};
  }
 }));
 const hits=rows.filter(x=>x.status==='fulfilled'&&x.value).map(x=>x.value);
 for(const r of rows) if(r.status==='rejected') console.log('read_error',String(r.reason));
 if(hits.length){console.log(JSON.stringify({checked,hits},null,2));break;}
}
console.log(JSON.stringify({checked}));
