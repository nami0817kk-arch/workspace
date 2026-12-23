// 勝負どころの3D。Scene3D.make(canvas) で用意し、play({type:'attack'|'lead'|'follow',...}) で1場面を流す
(function(){'use strict';
window.Scene3D={make(canvas){if(!window.THREE)return null;
const V=(x,y,z)=>new THREE.Vector3(x,y,z),{sin,cos,sqrt,PI,min,max}=Math;
const clamp=(v,a,b)=>min(b,max(a,v)),ease=t=>{t=clamp(t,0,1);return t*t*(3-2*t)},mix=(a,b,t)=>a+(b-a)*t;
const keys=(k,t)=>{for(let i=1;i<k.length;i++)if(t<k[i][0])return mix(k[i-1][1],k[i][1],ease((t-k[i-1][0])/(k[i][0]-k[i-1][0])));return k[k.length-1][1]};
let seed=7;const rnd=()=>(seed=(seed*16807)%2147483647)/2147483647;
const calm=matchMedia('(prefers-reduced-motion:reduce)').matches;

/* ---------- 画面 ---------- */
let R;try{R=new THREE.WebGLRenderer({canvas,antialias:true,powerPreference:'high-performance'})}catch(e){return null}
R.setPixelRatio(min(devicePixelRatio||1,2));R.shadowMap.enabled=true;R.shadowMap.type=THREE.PCFShadowMap;
const S=new THREE.Scene(),HAZE=0xb9e2f3;S.fog=new THREE.Fog(HAZE,70,420);
const cam=new THREE.PerspectiveCamera(55,1,.1,3000);
S.add(new THREE.HemisphereLight(0xdff3ff,0x7fa06a,.62));
const sun=new THREE.DirectionalLight(0xfff2d6,.72);S.add(sun,sun.target);
sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);
Object.assign(sun.shadow.camera,{left:-13,right:13,top:13,bottom:-13,near:1,far:70});sun.shadow.bias=-.002;
const tex=(w,h,f)=>{const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);return new THREE.CanvasTexture(c)};
const steps=tex(4,1,g=>['#777','#b4b4b4','#fff','#fff'].forEach((c,i)=>{g.fillStyle=c;g.fillRect(i,0,1,1)}));
steps.minFilter=steps.magFilter=THREE.NearestFilter;steps.generateMipmaps=false;
const toon=o=>new THREE.MeshToonMaterial(Object.assign({gradientMap:steps},o));

/* ---------- 道：s＝進んだ距離、u＝道の中央からの横のずれ（右が＋） ---------- */
const LEN=1300,RX=s=>30*sin(s/60)+5*sin(s/27+1),RD=s=>.5*cos(s/60)+5/27*cos(s/27+1),RY=s=>.085*s+1.4*sin(s/70);
const P=(s,u,h=0)=>{const d=RD(s);return V(RX(s)+u*sqrt(1+d*d),RY(s)+h,-s)};
const hills=(s,u)=>sin(s*.031+u*.05)*3+sin(s*.083-u*.11)*1.3;
function ground(s,u){const a=Math.abs(u);if(a<4.6)return a<3.3?-.02:-.06;const d=a-4.6,k=ease(d/14);
  return u<0?-.06+d*.62+hills(s,u)*k:-.06-d*.6*ease(d/5)+hills(s,u)*k*.8}
function strip(us,ds,h,mat,colf,uv){const n=Math.floor((LEN+300)/ds),p=[],c=[],t=[],ix=[],m=us.length;
  for(let i=0;i<=n;i++){const s=i*ds-120;us.forEach((u,j)=>{const v=P(s,u,h(s,u));p.push(v.x,v.y,v.z);if(colf){const q=colf(s,u);c.push(q.r,q.g,q.b)}if(uv)t.push(j/(m-1),s/uv);
    if(i<n&&j<m-1){const a=i*m+j;ix.push(a,a+1,a+m,a+1,a+m+1,a+m)}})}
  const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));
  if(colf)g.setAttribute('color',new THREE.Float32BufferAttribute(c,3));if(uv)g.setAttribute('uv',new THREE.Float32BufferAttribute(t,2));
  g.setIndex(ix);g.computeVertexNormals();const o=new THREE.Mesh(g,mat);S.add(o);return o}
const G1=new THREE.Color(0x7cc052),G2=new THREE.Color(0x4d9a45),G3=new THREE.Color(0xa8b184);
strip([-120,-80,-55,-38,-26,-18,-12,-8,-5.6,-4.6,-3.3],4,ground,toon({vertexColors:true}),(s,u)=>u>-4.7?G3:G1.clone().lerp(G2,.5+.5*sin(s*.07+u*.3)));
strip([3.3,4.6,5.6,8,12,18,26,38,55,80,130],4,ground,toon({vertexColors:true}),(s,u)=>u<4.7?G3:G1.clone().lerp(G2,.5+.5*sin(s*.06+u*.25)));
const road=tex(256,512,(g,w,h)=>{g.fillStyle='#737b88';g.fillRect(0,0,w,h);for(let i=0;i<900;i++){g.fillStyle=i%2?'rgba(255,255,255,.06)':'rgba(0,0,0,.07)';g.fillRect(rnd()*w,rnd()*h,3,7)}
  g.fillStyle='#fff';g.fillRect(12,0,6,h);g.fillRect(w-18,0,6,h);g.fillRect(w/2-3,0,6,h*.5)});
road.wrapT=THREE.RepeatWrapping;road.anisotropy=8;
strip([-3.4,-1.7,0,1.7,3.4],2,()=>0,toon({map:road}),null,10).receiveShadow=true;
/* ガードレール */
const railM=toon({color:0xf6f8f7,side:THREE.DoubleSide});
{const n=[];for(let s=-120;s<LEN+170;s+=4)n.push(s);const posts=new THREE.InstancedMesh(new THREE.BoxGeometry(.1,.8,.1),toon({color:0xdfe5e6}),n.length),m=new THREE.Matrix4();
 n.forEach((s,i)=>posts.setMatrixAt(i,m.setPosition(P(s,4.3,.36))));posts.frustumCulled=false;S.add(posts);
 const p=[],ix=[];n.forEach((s,i)=>{for(const h of[.5,.8]){const v=P(s,4.22,h);p.push(v.x,v.y,v.z)}if(i<n.length-1){const a=i*2;ix.push(a,a+1,a+2,a+1,a+3,a+2)}});
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));g.setIndex(ix);g.computeVertexNormals();S.add(new THREE.Mesh(g,railM))}
/* 木：杉と広葉樹 */
{const N=1500,m=new THREE.Matrix4(),q=new THREE.Quaternion(),c=new THREE.Color();
 const mk=(g,col)=>{const o=new THREE.InstancedMesh(g,toon({color:0xffffff}),N);o.frustumCulled=false;S.add(o);o.col=col;return o};
 const cone=(y,r,h)=>{const g=new THREE.ConeGeometry(r,h,7);g.translate(0,y,0);return g};
 const a=mk(cone(3.2,1.5,4.4),[0x2f7f55,0x3b8f57]),b=mk(cone(5.6,1.05,3.8),[0x3b8f57,0x4aa05e]),e=mk((()=>{const g=new THREE.IcosahedronGeometry(1.9,1);g.scale(1,.85,1);g.translate(0,3.2,0);return g})(),[0x5cb04a,0x7cc250]),t=mk((()=>{const g=new THREE.CylinderGeometry(.16,.24,2.4,6);g.translate(0,1,0);return g})(),[0x80604a,0x6d5140]);
 const none=new THREE.Matrix4().makeScale(0,0,0);
 for(let i=0;i<N;i++){const s=rnd()*(LEN+280)-110,left=rnd()<.62,u=left?-(8.5+rnd()**1.6*70):(14+rnd()**1.3*70),k=.8+rnd()*.75,cedar=rnd()<.55;
  m.compose(P(s,u,ground(s,u)-.3),q,V(k,k*(.9+rnd()*.3),k));const h=rnd();
  [[a,cedar],[b,cedar],[e,!cedar],[t,true]].forEach(([o,on])=>{o.setMatrixAt(i,on?m:none);o.setColorAt(i,c.set(o.col[0]).lerp(new THREE.Color(o.col[1]),h))})}}
/* 空・雲・遠い山（カメラについて動く） */
const far=new THREE.Group();S.add(far);
far.add(new THREE.Mesh(new THREE.SphereGeometry(2000,24,16),new THREE.ShaderMaterial({side:THREE.BackSide,depthWrite:false,vertexShader:'varying float h;void main(){h=normalize(position).y;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
 fragmentShader:'varying float h;void main(){vec3 a=vec3(.80,.94,.98),b=vec3(.36,.74,.95),c=vec3(.08,.42,.82);gl_FragColor=vec4(mix(mix(a,b,smoothstep(-.02,.22,h)),c,smoothstep(.2,.75,h)),1.);}'})));
for(let i=0;i<9;i++){const w=512,h=384,T=tex(w,h,g=>{const bl=[];for(let k=0;k<46;k++){const y=rnd(),x=(rnd()-.5)*(1-y*.62);bl.push([w/2+x*w*.76,h*.8-y*h*.56,26+rnd()*40*(1-y*.4)])}
   for(const[dx,dy,cl]of[[0,9,'#a9cfe8'],[0,0,'#dcecf6'],[7,-9,'#ffffff']]){g.fillStyle=cl;for(const[x,y,r]of bl){g.beginPath();g.arc(x+dx,y+dy,r*(cl==='#ffffff'?.8:1),0,7);g.fill()}}
   g.globalCompositeOperation='destination-out';const q=g.createLinearGradient(0,h*.72,0,h*.95);q.addColorStop(0,'rgba(0,0,0,0)');q.addColorStop(1,'#000');g.fillStyle=q;g.fillRect(0,h*.6,w,h)});
 const sp=new THREE.Sprite(new THREE.SpriteMaterial({map:T,fog:false,depthWrite:false})),a=i/9*2*PI+.2,z=520+rnd()*380;sp.scale.set(z*1.33,z,1);sp.position.set(sin(a)*1500,190+rnd()*140,-cos(a)*1500);far.add(sp)}
[[1150,150,0xa3cfe6],[850,95,0x7fb8d0],[620,45,0x67a89f]].forEach(([r,hh,c],k)=>{const p=[],ix=[],n=150;for(let i=0;i<=n;i++){const a=i/n*2*PI,y=hh*(.55+.28*sin(a*5+k*2)+.2*sin(a*11+k)+.09*sin(a*27+k*3)+.04*sin(a*60));p.push(sin(a)*r,-260,cos(a)*r,sin(a)*r,y,cos(a)*r);if(i<n){const b=i*2;ix.push(b,b+1,b+2,b+1,b+3,b+2)}}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));g.setIndex(ix);far.add(new THREE.Mesh(g,new THREE.MeshBasicMaterial({color:c,side:THREE.DoubleSide,fog:false})))});

/* ---------- 選手：部品ごとにまとめて描く（人数が増えても描く回数は同じ） ---------- */
const N=16,Y0=V(0,1,0),X0=V(1,0,0);
const outline=new THREE.ShaderMaterial({side:THREE.BackSide,vertexShader:'void main(){vec4 p=instanceMatrix*vec4(position,1.);vec3 n=normalize(mat3(instanceMatrix)*normal);float d=length((viewMatrix*p).xyz);p.xyz+=n*(.0035+.0011*d);gl_Position=projectionMatrix*viewMatrix*p;}',fragmentShader:'void main(){gl_FragColor=vec4(.07,.14,.18,1.);}'});
const parts=[];
function part(geo,n=N,line=true){const o=new THREE.InstancedMesh(geo,toon({color:0xffffff}),n);o.frustumCulled=false;o.castShadow=true;S.add(o);
  if(line){const l=new THREE.InstancedMesh(geo,outline,n);l.instanceMatrix=o.instanceMatrix;l.frustumCulled=false;S.add(l)}parts.push(o);return o}
const limbG=(r0,r1,seg=9)=>new THREE.LatheGeometry([[.001,-.05],[r0*.72,-.025],[r0,.06],[(r0+r1)/2,.5],[r1,.94],[r1*.72,1.025],[.001,1.05]].map(p=>new THREE.Vector2(p[0],p[1])),seg);
const two=N*2,F={
 frame:part(limbG(1,1,6),N*8),wheel:part(new THREE.TorusGeometry(.325,.017,6,28).rotateY(PI/2),two),spoke:part(new THREE.BoxGeometry(.006,.63,.012),N*8,false),
 bar:part(limbG(1,1,6),N*3),saddle:part(new THREE.BoxGeometry(.11,.045,.27)),crank:part(limbG(1,1,5),two,false),
 thigh:part(limbG(1,.74),two),knee:part(limbG(1,.82),two),shin:part(limbG(1,.66),two),sock:part(limbG(1,.95),two),shoe:part(new THREE.BoxGeometry(.085,.08,.25),two),
 torso:part(limbG(.8,1,12)),band:part(new THREE.CylinderGeometry(1,1,1,14,1,true),N,false),bib:part(new THREE.BoxGeometry(.17,.15,.012),N,false),
 sleeve:part(limbG(1,.85),two),arm:part(limbG(1,.8),two),fore:part(limbG(1,.7),two),hand:part(new THREE.SphereGeometry(1,8,6),two),
 neck:part(limbG(1,1,8)),head:part(new THREE.SphereGeometry(1,14,10)),hair:part(new THREE.SphereGeometry(1,12,8),N,false),helmet:part(new THREE.SphereGeometry(1,16,9,0,2*PI,0,PI*.56)),vent:part(new THREE.BoxGeometry(1,1,1),N*3,false),shade:part(new THREE.BoxGeometry(.15,.045,.05),N,false)};
const TEAMS=[[0x1b9c86,0xffffff,0xf7f7f2],[0x55357a,0xff8a1f,0x2b2f38],[0xd95f7e,0xffffff,0xffffff],[0x8aa63a,0x25323a,0x2b2f38],[0x9fb3bd,0xb23c3c,0xffffff],[0x7a4a30,0xf0d7a8,0xf7f7f2]];
/* 0＝主人公 1＝ライバル。[前後のずれ, 横のずれ, チーム] */
const FORM=[[0,.7,0],[1.6,-.25,1],[3.4,.35,1],[3.0,-1.1,2],[-.3,-1.3,3],[-1.9,.1,0],[-2.4,2.7,4],[-2.3,-1.7,2],[-3.9,-.7,5],[-4.3,2.4,3],[-5.8,.2,1],[-6.0,1.9,5],[-6.2,-1.6,4],[-7.9,.9,0],[-8.2,-.8,2],[-10,.1,3]];
const riders=FORM.map(([o,u,t],i)=>({i,o,u,t,s:0,uu:u,ph:rnd()*6,st:0,win:0,roll:0,v:5.5}));
const dyeC=new THREE.Color(),set=(p,i,k,h)=>{for(let j=0;j<k;j++)p.setColorAt(i*k+j,dyeC.set(h));p.instanceColor.needsUpdate=true};
function dress(i,t){const[a,b,h]=TEAMS[t],skin=[0xf6c9a2,0xefbb92,0xe3a77c][i%3];
  set(F.frame,i,8,i===0?0xf7f7f2:i===1?0x23262e:b);set(F.wheel,i,2,0x23262e);set(F.spoke,i,8,0x9aa5ad);set(F.bar,i,3,0x23262e);set(F.saddle,i,1,0x23262e);set(F.crank,i,2,0x3a4048);
  set(F.thigh,i,2,0x252b36);set(F.knee,i,2,skin);set(F.shin,i,2,skin);set(F.sock,i,2,0xffffff);set(F.shoe,i,2,b);set(F.torso,i,1,a);set(F.band,i,1,b);set(F.bib,i,1,0xffffff);
  set(F.sleeve,i,2,a);set(F.arm,i,2,skin);set(F.fore,i,2,skin);set(F.hand,i,2,0x2b2f38);set(F.neck,i,1,skin);set(F.head,i,1,skin);set(F.hair,i,1,i===1?0x5b3320:0x20222a);set(F.helmet,i,1,h);set(F.vent,i,3,h===0x2b2f38?0x59606e:0x3b4250);set(F.shade,i,1,0x1d2630)}
riders.forEach(r=>dress(r.i,r.t));
const M=new THREE.Matrix4(),B=new THREE.Matrix4(),L=new THREE.Matrix4(),RO=new THREE.Matrix4();
const ax=V(),ay=V(),az=V();
function limb(p,i,a,b,r,rz=r,base=B){ay.subVectors(b,a);const l=ay.length()||1e-4;ay.divideScalar(l);ax.copy(X0).addScaledVector(ay,-ay.x);if(ax.lengthSq()<1e-3)ax.set(0,0,1);ax.normalize();az.crossVectors(ax,ay);
  L.makeBasis(ax.multiplyScalar(r),ay.multiplyScalar(l),az.multiplyScalar(rz)).setPosition(a);p.setMatrixAt(i,M.multiplyMatrices(base,L))}
const qq=new THREE.Quaternion(),ee=new THREE.Euler();
function put(p,i,v,rx=0,sx=1,sy=sx,sz=sx,rz=0){L.compose(v,qq.setFromEuler(ee.set(rx,0,rz)),V(sx,sy,sz));p.setMatrixAt(i,M.multiplyMatrices(B,L))}
function bend(a,b,l1,l2,pole){const d=V().subVectors(b,a),D=clamp(d.length(),.05,l1+l2-.002);d.normalize();const k=(l1*l1-l2*l2+D*D)/(2*D),h=sqrt(max(0,l1*l1-k*k)),o=pole.clone().addScaledVector(d,-pole.dot(d)).normalize();return a.clone().addScaledVector(d,k).addScaledVector(o,h)}
const BB=V(0,.27,0),SC=V(0,.8,-.17),HT=V(0,.86,.38),HB=V(0,.73,.43),RH=V(0,.34,-.42),FH=V(0,.34,.57);
function pose(r){const{i}=r,p=P(r.s,r.uu),f=P(r.s+.6,r.uu).sub(P(r.s-.6,r.uu)).normalize();
  const side=V().crossVectors(Y0,f).normalize(),up=V().crossVectors(f,side);
  const base=new THREE.Matrix4().makeBasis(side,up,f).setPosition(p);
  const st=r.st,w=r.win,th=r.ph,phi=st*.17*sin(th)*(1-w),lean=clamp(-(RD(r.s+4)-RD(r.s-4))*r.v*.05,-.16,.16);
  base.multiply(RO.makeRotationZ(lean));B.copy(base).multiply(RO.makeRotationZ(phi));
  /* 自転車 */
  const k=i*8;[[BB,SC,.021],[SC,HT,.019],[BB,HB,.026],[BB,RH,.012],[SC,RH,.011],[HB,FH,.017],[HB,HT,.024],[SC,V(0,.95,-.215),.014]].forEach(([a,b,q],j)=>limb(F.frame,k+j,a,b,q));
  put(F.saddle,i,V(0,.965,-.2));limb(F.bar,i*3,V(-.21,.9,.47),V(.21,.9,.47),.014);
  for(const[j,x]of[[1,-.21],[2,.21]])limb(F.bar,i*3+j,V(x,.9,.46),V(x,.92,.58),.02);
  [RH,FH].forEach((h,j)=>{put(F.wheel,i*2+j,h,r.s/.34);for(let q=0;q<4;q++)put(F.spoke,i*8+j*4+q,h,r.s/.34+q*PI/4)});
  /* 体：腰と肩は自転車ほど傾かない */
  const inv=RO.makeRotationZ(-phi*.75),bob=.018*sin(th*2)*st;
  const hip=V(0,mix(.99,1.04,st)+bob,mix(-.17,-.01,st)).applyMatrix4(inv),sh=V(0,mix(mix(1.3,1.38,st),1.55,w)+bob,mix(mix(.28,.4,st),-.02,w)).applyMatrix4(inv);
  if(!st&&!w)sh.x+=.012*sin(th);
  for(let j=0;j<2;j++){const x=j?1:-1,a=th+j*PI,q=i*2+j,ped=V(x*.13,.27+.17*cos(a),.17*sin(a)),ank=ped.clone().add(V(0,.1,-.065)),h=hip.clone().add(V(x*.085,0,0));
   limb(F.crank,q,V(x*.08,.27,0),V(x*.09,ped.y,ped.z),.014);
   const kn=bend(h,ank,.445,.44,V(x*.08,.1,1)),t=V().lerpVectors(h,kn,.66);limb(F.thigh,q,h,t,.083);limb(F.knee,q,t,kn,.063);
   const sk=V().lerpVectors(kn,ank,.68);limb(F.shin,q,kn,ank,.054);limb(F.sock,q,sk,ank,.043);put(F.shoe,q,ped.clone().add(V(0,.035,.015)),.12*sin(a)+.08);
   const s=sh.clone().add(V(x*.165,-.02,0)),hd=V(x*.21,.955,.56).lerp(V(x*.52,1.98,.05),w),el=bend(s,hd,.29,.28,V(x*(.7+w),-.7+w,-.2)),sl=V().lerpVectors(s,el,.68);
   limb(F.sleeve,q,s,sl,.058);limb(F.arm,q,s,el,.043);limb(F.fore,q,el,hd,.041);put(F.hand,q,hd,0,.042,.04,.055)}
  const lo=hip.clone().add(V(0,-.04,-.02)),hi=sh.clone().add(V(0,.035,0));limb(F.torso,i,lo,hi,.178,.118);
  const b0=V().lerpVectors(lo,hi,.6),b1=V().lerpVectors(lo,hi,.74);limb(F.band,i,b0,b1,.172,.115);
  const tilt=Math.atan2(hi.z-lo.z,hi.y-lo.y),bk=V(0,sin(tilt),-cos(tilt));put(F.bib,i,V().lerpVectors(lo,hi,.27).addScaledVector(bk,.112),tilt);
  const he=sh.clone().add(V(0,.215,mix(.14,.03,w)));limb(F.neck,i,sh,he,.055);put(F.head,i,he,0,.092,.112,.1);put(F.hair,i,he.clone().add(V(0,.018,-.022)),0,.096,.1,.092);
  const hx=mix(-.05,-.2,w),ho=he.clone().add(V(0,.035,-.012));put(F.helmet,i,ho,hx,.114,.103,.15);
  for(let j=0;j<3;j++)put(F.vent,i*3+j,ho.clone().add(V((j-1)*.052,j===1?.096:.082,-.01)),hx,.017,.018,.15,-(j-1)*.45);
  put(F.shade,i,he.clone().add(V(0,.008,.078)))}

/* ---------- ゴールと観客（仕掛けたときに置く） ---------- */
const goal=new THREE.Group();goal.visible=false;S.add(goal);
{const ban=tex(1024,160,(g,w,h)=>{g.fillStyle='#12806f';g.fillRect(0,0,w,h);g.fillStyle='#fff';g.font='900 104px "Hiragino Sans","Yu Gothic",sans-serif';g.textAlign='center';g.textBaseline='middle';g.fillText('山 頂　ゴ ー ル',w/2,h/2+6)});
 const b=new THREE.Mesh(new THREE.BoxGeometry(8.2,1.28,.3),[0,0,0,0,1,1].map(f=>f?new THREE.MeshBasicMaterial({map:ban}):toon({color:0x0d6355})));b.position.y=4.5;goal.add(b);
 for(const x of[-3.95,3.95]){const p=new THREE.Mesh(new THREE.BoxGeometry(.4,5.1,.4),toon({color:0xffffff}));p.position.set(x,2.5,0);goal.add(p)}
 const chk=tex(256,32,g=>{for(let x=0;x<16;x++)for(let y=0;y<2;y++){g.fillStyle=(x+y)%2?'#fff':'#222';g.fillRect(x*16,y*16,16,16)}}),l=new THREE.Mesh(new THREE.PlaneGeometry(6.6,.8),new THREE.MeshBasicMaterial({map:chk,polygonOffset:true,polygonOffsetFactor:-4,polygonOffsetUnits:-4}));l.rotation.x=-PI/2;l.position.y=.03;goal.add(l)}
const CN=150,cb=part(limbG(1,.8,8),CN),ch=part(new THREE.SphereGeometry(1,9,7),CN),ca=part(limbG(1,.8,5),CN*2,false),cg=part(limbG(1,.8,6),CN*2,false);cg.castShadow=false;cb.castShadow=ch.castShadow=ca.castShadow=false;
const crowd=[];{const c=new THREE.Color(),cs=[0xffffff,0xf4a259,0x5fa8d3,0xe76f7a,0xf2d16b,0x84b86b,0xb79ad6];for(let i=0;i<CN;i++){const l=rnd()<.62;crowd.push({d:6-rnd()**1.5*140,u:l?-(4.9+rnd()*1.8):3.75+rnd()*.3,h:.92+rnd()*.16,p:rnd()*6,up:rnd()<.55});cb.setColorAt(i,c.set(cs[i%7]));ch.setColorAt(i,c.set(rnd()<.35?0xf5ead0:0x2a2526));ca.setColorAt(i*2,c.set(0xf0bd95));ca.setColorAt(i*2+1,c);c.set([0x34455e,0x5a5048,0x7d8791][i%3]);cg.setColorAt(i*2,c);cg.setColorAt(i*2+1,c)}}
[cb,ch,ca,cg].forEach(o=>o.visible=false);const crowdLines=S.children.filter(o=>o.material===outline&&[cb,ch].some(q=>q.instanceMatrix===o.instanceMatrix));
function cheer(t){B.identity();crowd.forEach((q,i)=>{const s=finish+q.d,p=P(s,q.u,(Math.abs(q.u)>4.6?ground(s,q.u):-.05)+Math.abs(sin(t*6+q.p))*.1),h=q.h;
  limb(cb,i,p.clone().add(V(0,.72*h,0)),p.clone().add(V(0,1.38*h,0)),.2,.13);put(ch,i,p.clone().add(V(0,1.56*h,0)),0,.115,.14,.12);
  for(const j of[0,1]){const x=j?.22:-.22;limb(cg,i*2+j,p.clone().add(V(x*.6,0,0)),p.clone().add(V(x*.4,.8*h,0)),.085);const a=p.clone().add(V(x,1.28*h,0)),w=sin(t*9+q.p+j)*.12;limb(ca,i*2+j,a,a.clone().add(q.up?V(x*.7+w,.55,.1):V(x*.3,-.5,.12)),.05)}});
  [cb,ch,ca,cg].forEach(o=>o.instanceMatrix.needsUpdate=true)}


/* ---------- 場面：時刻ごとの、基準からの前後のずれ（m）と横の位置 ---------- */
const K=(...a)=>a;
function script(o){const w=o.win,ok=o.ok,R=o.rivalName,A=o.aceName,col=o.rivalTeam===1?'紫':'黄緑';
 if(o.type==='attack')return{end:20,goal:1,hv:K([0,5.5],[2.2,9.2],[8,8.4],[14,7.8],[17,9.3],[20,10.2]),win:w?0:1,focus:()=>0,
  act:{0:[K([0,0]),K([0,.7],[1.4,1.2],[5,.4],[20,.55])],
   1:[w?K([0,1.6],[1.6,-.4],[5,-9],[8,-11.5],[12,-8.5],[16,-3.2],[20,-.9],[24,-1.4]):K([0,1.6],[1.6,-.4],[5,-8],[8,-9.5],[12,-6],[16,-2],[18.4,.1],[20,1.4],[24,3]),K([0,-.25],[12,-.3],[16,-.6],[20,-.75])]},
  cuts:[[0,1.05,'H','行くぞ！'],[6.2,7.3,'R','逃がすか']],shots:[[0,'back'],[5.2,'side'],[9.6,'air'],[13.2,'chase'],[16.2,'front']],
  talk:[[0,'行った！ 緑のジャージが、集団から飛び出した！'],[3,'立ちこぎでぐんぐん離す。後ろはついて行けない！'],[6.2,'いや、'+col+'が動いた。'+R+'が追ってくる！'],[10,'つづら折りの先に、山頂の旗が見えてきた。'],[14,'差が詰まる！ 残りの脚は、もうわずか！'],[17.6,w?'並ぶか、逃げ切るか！':'並んだ！ '+col+'が横に並んだ！'],[20,w?'逃げ切ったぁー！ '+o.meName+'が、峠を制した！':'ゴール直前、'+col+'がかわした…！']]};
 if(o.type==='lead')return{end:20,goal:1,hv:K([0,6],[7,7.6],[9,9.6],[14,8.3],[20,10.2]),win:w?5:1,focus:t=>t<8.2?0:5,
  act:{0:[K([0,0],[7.5,0],[12,-10],[20,-34],[24,-46]),K([0,.3],[7,.3],[9,-.5])],
   5:[K([0,-1.75],[7,-1.75],[9.2,1.5],[12,1],[20,0]),K([0,.3],[6.6,.35],[8,1.3],[11,.6],[20,.55])],
   1:[w?K([0,-4],[7.5,-3.6],[10,-5.5],[14,-5],[17,-2],[20,-.9],[24,-1.4]):K([0,-4],[7.5,-3.6],[10,-5],[14,-3.6],[18,-.2],[20,1.4],[24,3]),K([0,-.5],[7,-.5],[20,-.75])]},
  cuts:[[0,1.05,'H',o.senior?'先輩、乗って！':'乗れ！'],[8,9.1,'A','あとは任せろ']],shots:[[0,'back'],[3.6,'side'],[6.4,'front'],[9.1,'back'],[11.5,'air'],[14.5,'front']],
  talk:[[0,'緑が動いた！ '+o.meName+'が、'+A+'を引いて上がっていく！'],[3.6,'全部使い切るつもりだ。後ろは一列に伸びた！'],[8,'出た！ '+A+'が発射された！'],[11.5,col+'の'+R+'が追う。残り200メートル！'],[15,'並ぶ、並ぶ、どっちだ！'],[20,w?A+'だぁー！ 緑のジャージが、山頂で両手を上げた！':'届かない…！ 先に越えたのは'+col+'！']]};
 return{end:9.5,goal:0,hv:K([0,5.6],[1.6,8.8],[6,8.1],[10,7.8]),win:-1,focus:()=>0,
  act:{1:[K([0,0]),K([0,-.3],[3,-.1])],
   0:[ok?K([0,-1.8],[1.5,-5],[5.5,-1.9],[10,-1.6]):K([0,-1.8],[1.5,-5],[5,-7],[10,-16]),K([0,.7],[2,.5],[6,.15])],
   ...(o.withAce?{5:[ok?K([0,-3.6],[1.5,-6.8],[5.5,-3.7],[10,-3.4]):K([0,-3.6],[1.5,-6.8],[5,-8.8],[10,-17.8]),K([0,.5],[6,.35])]}:{})},
  cuts:[[.2,1.3,'R','ついて来られるか']],shots:[[0,'back'],[3.8,'side'],[6.6,'front']],
  talk:[[0,R+'が仕掛けた！ 集団が、一瞬で割れる！'],[2.2,'緑の'+o.meName+'が反応した。腰を上げて追う！'],[6,ok?'届くか…届いた！ '+col+'の後ろに、ぴたりと入った！':'開いていく。1メートル、また1メートル…！']]}}
let D=null,on=false,done=null,t=0,clock=0,s0=30,lead=0,run=1,finish=1e9,pick='auto',snap=true,mode='',last=0,said='',opt={};
const stat=[],says=x=>{if(x!==said)opt.say(said=x)};
const vis=v=>{goal.visible=v;[cb,ch,ca,cg,...crowdLines].forEach(o=>o.visible=v)};
const hv=x=>x<D.end||!D.goal?keys(D.hv,x):keys([[D.end,10.2],[24,4]],x);
function step(dt){clock+=dt;const E=D.end;if(D.goal&&t>E-.25&&t<E+1.1&&!calm)dt*=.4;t+=dt;const v=hv(t);lead+=v*dt;
  riders.forEach(r=>{const a=D.act[r.i];
   if(a){r.s=s0+lead+keys(a[0],t);r.uu=keys(a[1],t);r.v=v;const w=D.goal&&D.win===r.i;
     const push=r.i===0&&D.focus(9)===5&&t>8.2?0:r.i===1?(t>2.6?1:D.goal?0:ease(t/.5)):t<6.5?ease(t/.6):ease((sin(t*.9+r.i)+.3)*1.5);
     r.st=D.goal?push*(1-ease((t-E)/.4)):push;r.win=w?ease((t-E-.05)/.6):0;r.ph+=dt*(r.win>.5?0:D.goal&&t>E?5:r.st>.5?9.8:9)}
   else{const k=.55*(r.i%5)/4;r.uu=r.u;r.v=5.6-k;r.s=s0+min(r.o,-1.2)-(r.i<5?1.5:0)+(5.6-k)*t+.2*sin(clock*.5+r.i*2);r.win=0;r.st=ease(sin(clock*.35+r.i*2.1)*3-1.4);r.ph+=dt*8.6}});
  opt.cut(D.cuts.find(c=>t>=c[0]&&t<c[1])||null);opt.lines(t<3.6||D.goal&&t>17&&t<E);
  let q='';for(const[a,b]of D.talk)if(t>=a)q=b;says(q);
  riders.forEach(pose);parts.forEach(p=>{if(p!==cb&&p!==ch&&p!==ca&&p!==cg)p.instanceMatrix.needsUpdate=true});if(D.goal)cheer(clock)}
const cp=V(),cl=V();
function camera(dt){const fi=D.focus(t),h=riders[fi],e=riders[1];let m=pick;if(m==='auto')for(const[a,b]of D.shots)if(t>=a)m=b;
  if(m+fi!==mode){mode=m+fi;snap=true}
  const tall=cam.aspect<1,s=m==='air'?mix(h.s,e.s,.45):h.s,u=h.uu;let p,l,f=tall?60:42;
  if(m==='back'){p=P(s-4.9,u+.55,1.95);l=P(s+5,u-.1,1.15)}
  else if(m==='chase'){p=P(e.s-3.6,e.uu+.95,1.75);l=P(h.s+2,h.uu-.35,.95)}
  else if(m==='side'){const two=!D.goal,x=two?s+clamp((e.s-s)/2,0,1.1):s;p=P(x+1.1,two?-5.2:-4,1.15);l=P(x+.05,u,.95);f=tall?(two?70:56):44} // 追う場面は2人を画面に入れる
  else if(m==='air'){p=P(s-13,-3,13);l=P(s+3,.6,0)}
  else{const x=max(s,e.s);p=P(x+4.6,u-.75,1.25);l=P(x-1.5,u-.25,1.12)}
  if(!calm&&m!=='air'){const a=t<3?.022:.009;p.x+=sin(clock*31)*a;p.y+=sin(clock*37)*a}
  if(snap){cp.copy(p);cl.copy(l);snap=false}else{const q=1-Math.exp(-dt*14),d=V().subVectors(P(h.s+.5,0),P(h.s-.5,0)).multiplyScalar(h.v*dt);cp.add(d);cl.add(d);cp.lerp(p,q);cl.lerp(l,q)}
  cam.fov=f+(t<3&&m==='back'?7*ease(t/.5)*(1-ease(t-2)):0);cam.position.copy(cp);cam.lookAt(cl);
  const W=innerWidth,H=innerHeight;cam.setViewOffset(W,H,0,H*(tall?.09:.06),W,H);
  far.position.set(cp.x,cp.y-8,cp.z);const c=P(s,0);sun.target.position.copy(c);sun.position.copy(c).add(V(16,30,12))}
function size(){R.setSize(innerWidth,innerHeight,false);cam.aspect=innerWidth/innerHeight;cam.updateProjectionMatrix()}
function draw(dt){step(dt);camera(dt);R.render(S,cam);opt.hud({left:D.goal?max(0,1-lead/run):null,gap:riders[D.focus(t)].s-riders[1].s,v:riders[0].v,over:t>=D.end})}
function stop(){if(!on)return;on=false;opt.cut(null);opt.lines(false);const d=done;done=null;d()}
function loop(now){if(!on)return;const raw=(now-last)/1000;last=now;if(raw>0&&raw<.5)stat.push(raw);draw(clamp(raw,0,.05));if(t>=(D.goal?23.6:D.end))return stop();requestAnimationFrame(loop)}
addEventListener('resize',()=>{if(on)size()});
return{
 play(o){opt=o;D=script(o);t=lead=0;said='';pick='auto';mode='';snap=true;s0=30+Math.floor(Math.random()*8)*90;run=0;for(let x=0;x<D.end;x+=1/120)run+=hv(x)/120;finish=s0+run;
  dress(1,o.rivalTeam);vis(!!D.goal);if(D.goal){goal.position.copy(P(finish,0));goal.rotation.y=Math.atan(-RD(finish))}
  size();on=true;return new Promise(f=>{done=f;requestAnimationFrame(n=>{last=n;loop(n)})})},
 stop,camera(k){pick=k},
 seek(x){while(on&&t<x-1e-6)step(1/60);snap=true;draw(1e-4)},
 fps(){if(stat.length<30)return null;const a=[...stat].sort((x,y)=>y-x);return{avg:Math.round(a.length/a.reduce((x,y)=>x+y,0)),low:Math.round(1/a[Math.floor(a.length*.05)])}},
};
}};
})();
