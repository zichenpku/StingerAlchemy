// Read the packed files independently. Verify geometry, texture mipmaps,
// animation names and swaps. Decode the actual BC3 icons for visual QA.
const fs=require("fs"),zlib=require("zlib"),{execFileSync:run}=require("child_process"),assert=require('assert');
const mod="stinger_alchemy/", base=mod+"images/inventoryimages/";
function reader(b){
 let offset=0;
 function take(n){const d=b.subarray(offset,offset+n);offset+=n;assert.equal(d.length,n);return d}
 function u(){return take(4).readUInt32LE()}
 function val(){return take(4).readFloatLE()}
 function str(){return take(u()).toString()}
 function names(){
  const t={};for(let i=u();i;i--){const id=u(),s=str();let h=0;for(const c of s)h=(65599*h+c.charCodeAt(0))>>>0;assert.equal(id,h);t[id]=s}
  assert.equal(offset,b.length);return t
 }
 return {take,u,val,str,names}
}
function checkTex(b,N){
 const {take,u}=reader(b);
 assert.equal(take(4).toString(),'KTEX');
 const flags=u(),levels=(flags>>>13)&31;
 assert.equal((flags>>>4)&31,2);assert.equal(levels,Math.log2(N)+1);
 let size=0;
 for(let j=0;j<levels;j++){
  const h=take(10),w=N>>j;
  assert.equal(h.readUInt16LE(0),w);assert.equal(h.readUInt16LE(2),w);
  const length=h.readUInt32LE(6);assert.equal(length,Math.ceil(w/4)**2*16);
  size+=length;
 }
 assert.equal(b.length,8+levels*10+size);
 return take(N*N)
}
function checkBuild(buf,id){
 const {take,u,val,str,names}=reader(buf);
 assert.equal(take(4).toString(),"BILD");assert.equal(u(),6);
 const syms=u(),frames=u();assert.equal(str(),id);assert.equal(u(),1);assert.equal(str(),'atlas-0.tex');
 let count=0;const lookup={};
 for(let i=0;i<syms;i++){
  const k=u(),n=u();let seq=0;
  for(let j=0;j<n;j++){
   assert.equal(u(),seq);seq+=u();val();val();assert(val()>0);assert(val()>0);assert.equal(u(),count*6);assert.equal(u(),6);count++
  }
  lookup[k]=seq
 }
 assert.equal(count,frames);assert.equal(u(),frames*6);
 for(let i=0;i<frames*6;i++){val();val();assert.equal(val(),0);for(let j=0;j<2;j++){const v=val();assert(v>=0&&v<=1)}assert.equal(val(),0)}
 const dict=names(),framesByName={};
 for(const key in lookup)framesByName[dict[key]]=lookup[key];
 assert.equal(framesByName.item,1);
 if(id.endsWith('helm'))assert.equal(framesByName.swap_hat,4);
 if(id.endsWith('armor'))assert.equal(framesByName.swap_body,14);
 if(id.endsWith('gun'))assert.equal(framesByName.swap_object,3)
}
function checkAnim(buf,id){
 const {take,u,val,str,names}=reader(buf);
 assert.equal(take(4).toString(),'ANIM');assert.equal(u(),4);
 const e=u(),fr=u();assert.equal(u(),0);let count=0,sy,bank;
 const labels=[];
 for(let j=u();j;j--){
  labels.push(str());assert.equal(take(1)[0],255);bank=u();assert(val()>0);
  for(let t=u();t;t--){
   take(16);assert.equal(u(),0);assert.equal(u(),1);sy=u();assert.equal(u(),0);assert.equal(u(),sy);take(28);count++
  }
 }
 const dict=names();assert.equal(dict[bank],id);assert.equal(dict[sy],"item");assert.equal(e,count);assert.equal(fr,count);
 assert.deepEqual(labels,id.endsWith('recomposer')?['idle','hit_idle','honey1','hit_honey1']:['anim','idle_water'])
}
const rgb=v=>[(v>>11)*255/31,((v>>5)&63)*255/63,(v&31)*255/31];
function decode(bytes,n){
 const out=Buffer.alloc(4*n*n);let j=0;
 for(let y=0;y<n;y+=4)for(let x=0;x<n;x+=4,j+=16){
  let alphas=bytes.readUIntLE(j+2,6),bits=bytes.readUInt32LE(j+12);
  const colors=[rgb(bytes.readUInt16LE(j+8)),rgb(bytes.readUInt16LE(j+10))];
  for(let i=0;i<16;i++){
   const ai=alphas%8;alphas=Math.floor(alphas/8);const ci=bits&3;bits>>>=2;
   let alpha=ai<2?bytes[j+ai]:((8-ai)*bytes[j]+(ai-1)*bytes[j+1])/7;
   let k=((n-1-y-(i>>2))*n+x+(i%4))*4;
   for(let c=0;c<3;c++)out[k+c]=Math.min(255,Math.round((ci<2?colors[ci][c]:((4-ci)*colors[0][c]+(ci-1)*colors[1][c])/3)*255/Math.max(1,alpha)));
   out[k+3]=alpha;
  }
 }
 return out
}
function png(file,w,h,data){
 const num=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n>>>0);return b};
 function chunk(name,b){
  const payload=Buffer.concat([Buffer.from(name),b]);let c=-1;
  for(const x of payload){c^=x;for(let i=0;i<8;i++)c=(c>>>1)^((c&1)?0xedb88320:0)}
  return Buffer.concat([num(b.length),payload,num(~c)])
 }
 const rows=[];
 for(let i=0;i<h;i++)rows.push(Buffer.from([0]),data.subarray(i*w*4,(i+1)*w*4));
 fs.writeFileSync(file,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([num(w),num(h),Buffer.from([8,6,0,0,0])])),chunk('IDAT',zlib.deflateSync(Buffer.concat(rows))),chunk('IEND',Buffer.alloc(0))]))
}
const icons=[], tile=64;
for(const type of ['honey_recomposer','stinger_armor','stinger_helm','stinger_gun']){
 const id='ws_'+type;
 const fetch=part=>run('/usr/bin/unzip',['-p',mod+'anim/'+id+'.zip',part],{maxBuffer:2048000});
 checkAnim(fetch('anim.bin'),id);checkBuild(fetch('build.bin'),id);
 const tex=checkTex(fetch('atlas-0.tex'),512);
 const xml=fs.readFileSync(base+id+'.xml','utf8');
 assert(xml.includes('name="'+id+'.tex"'));
 for(const axis of ['u','v']){
  const edge=k=>Number(xml.match(new RegExp(axis+k+'="([0-9.]+)"'))[1]);
  assert.equal(edge(1)*tile,.5);
  assert.equal(edge(2)*tile,63.5);
 }
 const pixels=decode(checkTex(fs.readFileSync(base+id+'.tex'),tile),tile);
 let opaque=0;
 for(let y=0;y<tile;y++)for(let x=0;x<tile;x++){
  const alpha=pixels[(y*tile+x)*4+3];
  if(x===0||y===0||x===tile-1||y===tile-1)assert.equal(alpha,0,id+' clipped');
  if(alpha>127)opaque++;
 }
 assert(opaque>100,id+' empty');
 icons.push(pixels);
 if(process.argv[2])png(process.argv[2]+'/'+id+'.png',512,512,decode(tex,512));
 console.log(id+' atlas, animation, texture and icon OK')
}
const rows=[];
for(let y=0;y<tile;y++)for(const i of icons)rows.push(i.subarray(y*tile*4,(y+1)*tile*4));
png('icons.png',tile*icons.length,tile,Buffer.concat(rows));
