const{chromium}=require('playwright'),fs=require('fs'),{spawn}=require('child_process'),D=__dirname;
const[,,mode,...a]=process.argv,b64=f=>fs.readFileSync(D+'/fonts/'+f).toString('base64');
const font=(n,p)=>`@font-face{font-family:"${n}";src:url(data:font/woff2;base64,${b64(`${p}/package/files/${p}-latin-400-normal.woff2`)})}`;
const html=`<style>${font('Shrikhand','shrikhand')}${font('Bungee','bungee')}${font('Patrick Hand','patrick-hand')}</style><canvas id=c width=1920 height=1080></canvas><script>const LINES=${fs.readFileSync(D+'/lines.json')};const C=document.getElementById('c').getContext('2d',{willReadFrequently:true});const ENV=${fs.readFileSync(D+'/env.json')},HIT=90.36;${fs.readFileSync(D+'/kit.js')}\n${fs.readFileSync(D+'/rig.js')}\n${fs.readFileSync(D+'/scenes.js')}\n${fs.readFileSync(D+'/sets.js')}
${fs.readFileSync(D+'/lives.js')}
${fs.readFileSync(D+'/shots.js')}
async function ready(){for(const f of['Shrikhand','Bungee','"Patrick Hand"'])await document.fonts.load('40px '+f)}
async function shot(t,q){draw(t);const b=await new Promise(r=>c.toBlob(r,'image/jpeg',q));const u=new Uint8Array(await b.arrayBuffer());let s='';for(let i=0;i<u.length;i+=32768)s+=String.fromCharCode.apply(null,u.subarray(i,i+32768));return btoa(s)}</script>`;
process.on('unhandledRejection',e=>{console.error('ERR',e.message);process.exit(1)});(async()=>{const br=await chromium.launch(),p=await br.newPage();p.on('pageerror',e=>{console.error('ERR',e.stack);process.exit(1)});await p.setContent(html);await p.evaluate(()=>ready());
 if(mode=='stills'){for(const t of a)fs.writeFileSync(`${D}/${process.env.STDIR||"st"}/${(+t).toFixed(2).padStart(6,'0')}.jpg`,Buffer.from(await p.evaluate(t=>shot(t,.9),+t),'base64'))}
 else{const[f0,f1,out]=[+a[0],+a[1],a[2]];const ff=spawn('ffmpeg',['-y','-loglevel','error','-f','image2pipe','-c:v','mjpeg','-r','24','-i','-','-c:v','libx264','-preset','veryfast','-crf','12','-threads','1','-pix_fmt','yuv420p',out],{stdio:['pipe','inherit','inherit']});
  for(let f=f0;f<f1;f++){const b=Buffer.from(await p.evaluate(t=>shot(t,.95),f/24),'base64');if(!ff.stdin.write(b))await new Promise(r=>ff.stdin.once('drain',r))}ff.stdin.end();await new Promise(r=>ff.on('close',r))}
 await br.close()})();
