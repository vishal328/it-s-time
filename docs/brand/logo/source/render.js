const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const O='/mnt/project-files/logo/';
(async()=>{const b=await chromium.launch();const p=await b.newPage();
for(const [svg,out,size,tr] of JSON.parse(fs.readFileSync('jobs.json'))){
  let src=fs.readFileSync(O+'svg/'+svg,'utf8');
  const vb=src.match(/viewBox="([^"]+)"/)[1].split(/\s+/).map(Number);
  let W,H; if(size){W=size;H=size}else{H=400;W=Math.round(vb[2]/vb[3]*H)}
  src=src.replace(/<svg ([^>]*?)( width="\d+" height="\d+")?>/,`<svg $1 width="${W}" height="${H}">`).replace(/<svg (.*?) width="\d+" height="\d+" width/,'<svg $1 width');
  await p.setViewportSize({width:W,height:H});
  await p.setContent(`<html><body style="margin:0;background:transparent">${src}</body></html>`);
  fs.mkdirSync(path.dirname(O+out),{recursive:true});
  await p.screenshot({path:O+out,omitBackground:tr,clip:{x:0,y:0,width:W,height:H}});
}
await b.close();console.log('rendered')})();
