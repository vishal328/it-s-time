const {chromium}=require('playwright');const fs=require('fs');const path=require('path');const O='/mnt/project-files/assets/';
(async()=>{const b=await chromium.launch();const p=await b.newPage();
for(const [svg,out,w,h] of JSON.parse(fs.readFileSync('jobs2.json'))){let s=fs.readFileSync(O+svg,'utf8').replace('<svg ',`<svg width="${w}" height="${h}" `);
await p.setViewportSize({width:w,height:h});await p.setContent(`<body style="margin:0;background:transparent">${s}</body>`);
fs.mkdirSync(path.dirname(O+out),{recursive:true});await p.screenshot({path:O+out,omitBackground:true,clip:{x:0,y:0,width:w,height:h}});}
await b.close();console.log('ok')})();
