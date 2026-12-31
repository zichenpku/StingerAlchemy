// Build original PNG artwork into DS inventory and animation data.
// macOS: node tools/assets.js from the project root.
const fs=require('fs'), {execFileSync:run}=require('child_process'),path=require('path');
const tmp=fs.mkdtempSync('/tmp/ws-stingers-'),bin=tmp+'/readpng';
run('clang',['tools/png.c','-framework','CoreGraphics','-framework','CoreFoundation','-o',bin]);
const base=path.resolve('stinger_alchemy');
for(const dir of ['anim','images/inventoryimages'])fs.mkdirSync(base+'/'+dir,{recursive:true});
const join=(...items)=>Buffer.concat(items.flat(Infinity).map(b=>typeof b==='string'?Buffer.from(b):b));
function u(n){let b=Buffer.alloc(4);b.writeUInt32LE(n>>>0);return b}
function f(...nums){const b=Buffer.alloc(nums.length*4);nums.forEach((n,i)=>b.writeFloatLE(n,i*4));return b}
function str(s){return join(u(s.length),s)}
const hash=s=>[...s].reduce((h,c)=>(Math.imul(65599,h)+c.charCodeAt(0))>>>0,0);
const names=ss=>join(u(ss.length),ss.map(s=>join(u(hash(s)),str(s))));
const cache={};
function sprite(name,quad=-1){
 const b=cache[name]??=run(bin,['art/'+name+'.png'],{maxBuffer:16*1024*1024});
 const w=b.readUInt32LE(0),h=b.readUInt32LE(4),px=b.subarray(8);
 const step=quad<0?1:2,x0=quad<0?0:(quad%2)*Math.floor(w/2),y0=quad<2?0:Math.floor(h/2);
 let l=w,t=h,r=0,d=0;
 for(let y=y0;y<y0+Math.floor(h/step);y++)for(let x=x0;x<x0+Math.floor(w/step);x++)
 if(px[4*(y*w+x)+3]>40){l=Math.min(x,l);t=Math.min(y,t);r=Math.max(x,r);d=Math.max(y,d)}
 return {w,h,px,l,t,W:r-l+1,H:d-t+1}
}
function draw(buf,n,source,x0,y0,w,h,angle=0){
 const {px,w:stride,l,t,W,H}=source,c=Math.cos(angle),s=Math.sin(angle);
 const scale=Math.min((w-4)/(Math.abs(c)*W+Math.abs(s)*H),(h-4)/(Math.abs(c)*H+Math.abs(s)*W));
 // Supersample the atlas, preserving premultiplication across the alpha edge.
 const samples=Math.min(6,Math.max(2,Math.ceil(1/scale))),inv=1/(samples*samples);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){
  let R=0,G=0,B=0,A=0;
  for(let j=0;j<samples;j++)for(let i=0;i<samples;i++){
   const ax=(x+(i+.5)/samples-w/2)/scale,ay=(y+(j+.5)/samples-h/2)/scale;
   const a=Math.floor(ax*c+ay*s+W/2),b=Math.floor(-ax*s+ay*c+H/2);
   if(a<0||a>=W||b<0||b>=H)continue;
   const k=4*((t+b)*stride+l+a);R+=px[k];G+=px[k+1];B+=px[k+2];A+=px[k+3];
  }
  const k=4*((y+y0)*n+x+x0);buf[k]=Math.round(R*inv);buf[k+1]=Math.round(G*inv);buf[k+2]=Math.round(B*inv);buf[k+3]=Math.round(A*inv)
 }
 const X=scale*(Math.abs(c)*W+Math.abs(s)*H),Y=scale*(Math.abs(s)*W+Math.abs(c)*H);
 return [(x0+(w-X)/2)/n,1-(y0+(h-Y)/2)/n,(x0+(w+X)/2)/n,1-(y0+(h+Y)/2)/n]
}
const rgb565=(p,i)=>((p[i]&248)<<8)|((p[i+1]&252)<<3)|(p[i+2]>>3);
const unpack=v=>[(v>>11)*255/31,((v>>5)&63)*255/63,(v&31)*255/31];
function bc3(px,n){
 const blocks=Math.ceil(n/4),out=Buffer.alloc(blocks*blocks*16);
 let k=0;
 for(let y=0;y<n;y+=4)for(let x=0;x<n;x+=4){
  const idx=[];let a0=0,a1=255,lo=1e9,hi=-1,c0=0,c1=0;
  for(let j=0;j<4;j++)for(let i=0;i<4;i++){
   const o=4*((n-1-Math.min(y+j,n-1))*n+Math.min(x+i,n-1));idx.push(o);
   a0=Math.max(px[o+3],a0);a1=Math.min(px[o+3],a1);
   const v=px[o]*3+px[o+1]*6+px[o+2];
   if(v>hi){hi=v;c0=rgb565(px,o)} if(v<lo){lo=v;c1=rgb565(px,o)}
  }
  if(c1>c0)[c0,c1]=[c1,c0];
  const col=[unpack(c0),unpack(c1)];
  for(let j of [1,2])col.push(col[0].map((v,i)=>((3-j)*v+j*col[1][i])/3));
  let ab=0,cb=0;
  idx.forEach((o,i)=>{
   const a=a0===a1?0:Math.round(7*(a0-px[o+3])/(a0-a1));
   ab+=(a===0?0:a===7?1:a+1)*2**(3*i);
   let best=Infinity,id=0;
   for(let j=0;j<4;j++){
    const v=col[j],err=(px[o]-v[0])**2+2*(px[o+1]-v[1])**2+(px[o+2]-v[2])**2;
    if(err<best){best=err;id=j}
   }cb|=id<<(i*2);
  });
  out[k]=a0;out[k+1]=a1;out.writeUIntLE(ab,k+2,6);out.writeUInt16LE(c0,k+8);out.writeUInt16LE(c1,k+10);out.writeUInt32LE(cb>>>0,k+12);k+=16;
 }
 return out
}
function tex(px,n){
 const headers=[],data=[];
 for(;n>=1;n>>=1){
  let b=bc3(px,n),h=Buffer.alloc(10);h.writeUInt16LE(n,0);h.writeUInt16LE(n,2);
  h.writeUInt16LE(Math.ceil(n/4)*16,4);h.writeUInt32LE(b.length,6);
  headers.push(h);data.push(b);
  const p=Buffer.alloc(n*n);
  for(let y=0;y<n-1;y+=2)for(let x=0;x<n;x+=2)for(let i=0;i<4;i++){
   const k=4*(y*n+x)+i;p[y*n+x*2+i]=(px[k]+px[k+4]+px[k+4*n]+px[k+4*n+4]+2)>>2
  }
  px=p
 }
 return join('KTEX',u(0xfffc0220|(headers.length<<13)),headers,data)
}
function build(name,symbols){
 const vertices=[],data=[];let num=0;
 for(const [sym,frames] of Object.entries(symbols).sort((a,b)=>hash(a[0])-hash(b[0]))){
  data.push(u(hash(sym)),u(frames.length));num+=frames.length;
  frames.forEach(([id,dur,x,y,w,h,[l,t,r,b]])=>{
   data.push(u(id),u(dur),f(x,y,w,h),u(vertices.length),u(6));
   for(const [a,c] of [[0,0],[1,0],[0,1],[1,0],[1,1],[0,1]])
    vertices.push(f(x+(a-.5)*w,y+(c-.5)*h,0,a?r:l,c?b:t,0))
  })
 }
 return join('BILD',u(6),u(Object.keys(symbols).length),u(num),str(name),u(1),str('atlas-0.tex'),data,u(vertices.length),vertices,names(Object.keys(symbols)))
}
function anim(name,w,h,states){
 let count=0;const rows=[];
 for(const [label,poses] of Object.entries(states)){
  rows.push(str(label),Buffer.from([255]),u(hash(name)),f(30),u(poses.length));
  for(const [x,y,sx,sy] of poses){
   rows.push(f(x,y-h*sy*.44,w*sx,h*sy),u(0),u(1),u(hash('item')),u(0),u(hash('item')),f(sx,0,0,sy,x,y,-5));
   count++
  }
 }
 return join('ANIM',u(4),u(count),u(count),u(0),u(Object.keys(states).length),rows,names([name,'item']))
}
// The single-player UI uses the atlas region's pixel size directly.
// A 64 px tile, inset half a texel per side, matches the vanilla atlas.
const iconSize=64, inset=0.5/iconSize;
const still=[[0,0,1,1]],bounce=Array.from({length:12},(_,i)=>{let a=Math.sin(i*Math.PI*2/11)*(1-i/11);return [5*a,-4*a,1+.04*a,1-.06*a]});
for(const id of ['honey_recomposer','stinger_armor','stinger_helm','stinger_gun']){
 const name='ws_'+id,src=sprite(name),gun=id.endsWith('gun'),helm=id.endsWith('helm'),armor=id.endsWith('armor'),machine=id.startsWith('honey');
 const icon=Buffer.alloc(iconSize*iconSize*4),file=base+'/images/inventoryimages/'+name;
 draw(icon,iconSize,src,0,0,iconSize,iconSize,gun?-Math.PI/4:0);
 fs.writeFileSync(file+'.tex',tex(icon,iconSize));
 fs.writeFileSync(file+'.xml','<Atlas><Texture filename="'+name+'.tex" /><Elements><Element name="'+name+'.tex" u1="'+inset+'" u2="'+(1-inset)+'" v1="'+inset+'" v2="'+(1-inset)+'" /></Elements></Atlas>\n');
 if(process.argv.includes('--icons-only'))continue;
 const n=512,buf=Buffer.alloc(n*n*4);
 const front=draw(buf,n,src,0,0,n,machine?n:n/2);
 const w=machine?318:gun?190:helm?160:146,h=w*src.H/src.W;
 const syms={item:[[0,1,0,-h*.44,w,h,front]]};
 if(helm||armor){
  const side=draw(buf,n,sprite('directions',helm?0:2),0,256,256,256);
  const back=draw(buf,n,sprite('directions',helm?1:3),256,256,256,256);
  if(helm) syms.swap_hat=[[0,1,0,-132,248,240,front],[1,1,-33,-122,204,246,side],[2,1,0,-112,242,235,back],[3,1,0,-60,204,200,front]];
  else syms.swap_body=Array.from({length:14},(_,i)=>{
   const j=i>=9?i-9:i,dir=j<3?0:j<6?1:2;
   const view=i===10||i===11||i===12?1:i===13?0:dir;
   return [i,1,view===1?-3:1,-43,view===1?91:119,126,[front,side,back][view]]
  })
 }
 if(gun){
  // Hand attachment has the long axis pointing upward, muzzle first.
  const upright=draw(buf,n,src,0,256,256,256,-Math.PI/2);
  syms.swap_object=[[0,2,3,-43,42,214,upright],[2,1,1,-27,35,132,upright]];
 }
 const states=machine?{idle:still,hit_idle:bounce,honey1:[[0,-3,1,1.025]],hit_honey1:bounce}:{anim:still,idle_water:still};
 const b=build(name,syms);
 fs.writeFileSync(tmp+'/anim.bin',anim(name,w,h,states));fs.writeFileSync(tmp+'/build.bin',b);
 fs.writeFileSync(tmp+'/atlas-0.tex',tex(buf,n));
 run('/usr/bin/zip',['-Xq',base+'/anim/'+name+'.zip','anim.bin','build.bin','atlas-0.tex'],{cwd:tmp});
 console.log(name,Math.round(w),Math.round(h),Object.keys(syms))
}
