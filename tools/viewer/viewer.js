(function(){'use strict';
const T=window.THREE,$=i=>document.getElementById(i),M=window.MODEL,C=window.CLIPS,FPS=60;
const bytes=s=>{const b=atob(s),a=new Uint8Array(b.length);for(let i=0;i<a.length;i++)a[i]=b.charCodeAt(i);return a.buffer;};
const view=$('view'),R=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});R.setPixelRatio(Math.min(2,devicePixelRatio||1));view.prepend(R.domElement);
const S=new T.Scene();S.background=new T.Color(0x24272c);S.add(new T.HemisphereLight(0xffffff,0x6a6578,3.4));const sun=new T.DirectionalLight(0xffffff,2.2);sun.position.set(2,4,3);S.add(sun);const rim=new T.DirectionalLight(0xb9a8ff,1.2);rim.position.set(-3,2,-3);S.add(rim);
const grid=new T.GridHelper(20,40,0x6f62a8,0x3b3f47);S.add(grid);
const cam=new T.PerspectiveCamera(38,1,.05,200),orbit=new T.OrbitControls(cam,R.domElement);orbit.enableDamping=false;
// V
const bones=M.names.map((n,i)=>{const b=new T.Bone();b.name=n;b.position.fromArray(M.lt[i]);b.quaternion.fromArray(M.lq[i]);return b;}),V=new T.Group();M.par.forEach((p,i)=>(p<0?V:bones[p]).add(bones[i]));V.updateMatrixWorld(true);const skeleton=new T.Skeleton(bones);
for(const m of M.meshes){const g=new T.BufferGeometry();g.setAttribute('position',new T.BufferAttribute(new Float32Array(bytes(m.pos)),3));g.setIndex(new T.BufferAttribute(new Uint32Array(bytes(m.tri)),1));g.setAttribute('color',new T.BufferAttribute(Uint8Array.from(new Uint8Array(bytes(m.col)),x=>Math.round(255*Math.pow(x/255,2.2))),3,true));
 g.setAttribute('skinIndex',new T.BufferAttribute(new Uint16Array(bytes(m.bi)),4));g.setAttribute('skinWeight',new T.BufferAttribute(new Uint16Array(bytes(m.bw)),4,true));g.computeVertexNormals();
 const s=new T.SkinnedMesh(g,new T.MeshStandardMaterial({vertexColors:true,roughness:.75,side:T.DoubleSide}));s.frustumCulled=false;V.add(s);s.bind(skeleton,new T.Matrix4());}
S.add(V);
const cg=new T.BufferGeometry();cg.setAttribute('position',new T.BufferAttribute(new Float32Array(bytes(M.cane.pos)),3));cg.setIndex(new T.BufferAttribute(new Uint32Array(bytes(M.cane.tri)),1));cg.computeVertexNormals();const cane=new T.Mesh(cg,new T.MeshStandardMaterial({color:0xe4e2ee,roughness:.35,side:T.DoubleSide}));S.add(cane);
const book=new T.Mesh(new T.BoxGeometry(.17,.24,.035),new T.MeshStandardMaterial({color:0x6b4a34}));S.add(book);
// skeletons
const lineMat=new T.LineBasicMaterial({color:0xc9b8ff,depthTest:false}),dotMat=new T.PointsMaterial({color:0xffffff,size:4,sizeAttenuation:false,depthTest:false});let lines=null,dots=null;
let cur=null,f=0,playing=true,last=0,prev=new T.Vector3();
function load(c){cur=c;if(!c.SK){c.SK=new Int16Array(bytes(c.sk));if(c.v){c.HIP=new Float32Array(bytes(c.hip));c.Q=new Int16Array(bytes(c.q));c.CN=new Float32Array(bytes(c.cane));c.BK=new Float32Array(bytes(c.book));}}
 for(const o of [lines,dots])if(o){S.remove(o);o.geometry.dispose();}
 const p=[];const part=i=>/^(Bip001 |Bone)/.test(c.bones[i]);c.par.forEach((a,i)=>{if(a>1&&part(a)&&part(i))p.push(a,i);});c.pairs=p;c.dots=[...new Set(p)];const g=new T.BufferGeometry();g.setAttribute('position',new T.BufferAttribute(new Float32Array(p.length*3),3));lines=new T.LineSegments(g,lineMat);lines.frustumCulled=false;lines.renderOrder=2;S.add(lines);
 const d=new T.BufferGeometry();d.setAttribute('position',new T.BufferAttribute(new Float32Array(c.dots.length*3),3));dots=new T.Points(d,dotMat);dots.frustumCulled=false;dots.renderOrder=3;S.add(dots);
 f=0;$('scrub').max=c.n-1;$('frame').max=c.n-1;$('of').textContent='of '+(c.n-1)+' ('+((c.n-1)/FPS).toFixed(2)+' s)';$('title').innerHTML='';$('title').append(c.name+' ');const s=document.createElement('small');s.textContent=c.file+(c.v?'':' · skeleton only');$('title').append(s);
 document.querySelectorAll('.c').forEach(e=>e.classList.toggle('on',e.clip===c));pose();centre(prev);const e=orbit.target.clone();orbit.target.copy(prev);cam.position.add(prev).sub(e);orbit.update();}
const q1=new T.Quaternion(),q2=new T.Quaternion();
function track(o,A,i,j,w){o.position.set(A[i*7]+(A[j*7]-A[i*7])*w,A[i*7+1]+(A[j*7+1]-A[i*7+1])*w,A[i*7+2]+(A[j*7+2]-A[i*7+2])*w);q1.fromArray(A,i*7+3);q2.fromArray(A,j*7+3);o.quaternion.copy(q1.slerp(q2,w));}
function pose(){const c=cur,i=Math.min(c.n-1,Math.floor(f)),j=Math.min(c.n-1,i+1),w=f-i,K=c.par.length,at=(k,x)=>{const a=c.SK[(i*K+k)*3+x],b=c.SK[(j*K+k)*3+x];return (a+(b-a)*w)/1000;};
 const L=lines.geometry.attributes.position,D=dots.geometry.attributes.position;c.pairs.forEach((k,n)=>L.setXYZ(n,at(k,0),at(k,1),at(k,2)));c.dots.forEach((k,n)=>D.setXYZ(n,at(k,0),at(k,1),at(k,2)));L.needsUpdate=D.needsUpdate=true;
 if(c.v){const N=C.driven.length;for(let k=0;k<N;k++){const o=k*4;q1.set(c.Q[i*N*4+o],c.Q[i*N*4+o+1],c.Q[i*N*4+o+2],c.Q[i*N*4+o+3]).normalize();q2.set(c.Q[j*N*4+o],c.Q[j*N*4+o+1],c.Q[j*N*4+o+2],c.Q[j*N*4+o+3]).normalize();bones[C.driven[k]].quaternion.copy(q1.slerp(q2,w));}
  const h=c.HIP,b=bones[C.hip];b.position.set(h[i*3]+(h[j*3]-h[i*3])*w,h[i*3+1]+(h[j*3+1]-h[i*3+1])*w,h[i*3+2]+(h[j*3+2]-h[i*3+2])*w);track(cane,c.CN,i,j,w);track(book,c.BK,i,j,w);}
 const on=c.v&&$('model').checked;V.visible=on;cane.visible=c.v&&$('cane').checked;book.visible=c.v&&$('book').checked;lines.visible=dots.visible=!c.v||$('skel').checked;$('scrub').value=Math.round(f);if(document.activeElement!==$('frame'))$('frame').value=Math.round(f);}
function centre(o){const c=cur;if(c.v)return o.set(bones[C.hip].position.x,Math.max(.95,bones[C.hip].position.y-.1),bones[C.hip].position.z);const D=dots.geometry.attributes.position,b=new T.Box3().setFromBufferAttribute(D);return b.getCenter(o);}
function follow(){if(!$('follow').checked)return;const n=centre(new T.Vector3()),d=n.clone().sub(orbit.target);orbit.target.copy(n);cam.position.add(d);}
function look(deg){const a=deg*Math.PI/180,t=centre(new T.Vector3()),game=deg===205;let far=3.9;if(!cur.v){const D=dots.geometry.attributes.position,b=new T.Box3().setFromBufferAttribute(D);far=Math.max(2.5,b.getSize(new T.Vector3()).length()*1.6);}orbit.target.copy(t);const p=game?.45:.12;cam.position.set(t.x+Math.sin(a)*Math.cos(p)*far,t.y+Math.sin(p)*far,t.z+Math.cos(a)*Math.cos(p)*far);orbit.update();}
function size(){const w=view.clientWidth,h=view.clientHeight;R.setSize(w,h);cam.aspect=w/h;cam.updateProjectionMatrix();}
function play(x){playing=x;$('play').textContent=x?'Pause':'Play';if(x&&f>=cur.n-1)f=0;}
function step(d){play(false);f=Math.max(0,Math.min(cur.n-1,Math.round(f)+d));pose();follow();}
function list(){const t=$('find').value.toLowerCase(),w=$('who').value,L=$('list');L.textContent='';let g='';for(const c of C.clips){if(t&&!(c.file+' '+c.name).toLowerCase().includes(t)||w==='v'&&!c.v||w==='s'&&c.v)continue;if(c.file!==g){g=c.file;const e=document.createElement('div');e.className='g';e.textContent=g;L.append(e);}
 const e=document.createElement('div'),s=document.createElement('span'),i=document.createElement('i');e.className='c'+(c===cur?' on':'');e.clip=c;s.textContent=c.name;i.textContent=c.n-1;e.append(s,i);e.onclick=()=>{const was=cur;load(c);play(true);if(was.v!==c.v||!c.v)look(30);};L.append(e);}}
$('find').oninput=$('who').onchange=list;$('play').onclick=()=>play(!playing);$('back').onclick=()=>step(-1);$('fwd').onclick=()=>step(1);$('scrub').oninput=e=>{play(false);f=+e.target.value;pose();follow();};$('frame').onchange=e=>{play(false);f=Math.max(0,Math.min(cur.n-1,+e.target.value||0));pose();follow();};
for(const i of ['model','skel','cane','book'])$(i).onchange=pose;document.querySelectorAll('[data-cam]').forEach(b=>b.onclick=()=>look(+b.dataset.cam));
addEventListener('keydown',e=>{if(/INPUT|SELECT/.test(e.target.tagName)&&e.target.type!=='range'&&e.target.type!=='checkbox')return;if(e.code==='Space'){e.preventDefault();play(!playing);}else if(e.code==='ArrowLeft'){e.preventDefault();step(e.shiftKey?-10:-1);}else if(e.code==='ArrowRight'){e.preventDefault();step(e.shiftKey?10:1);}
 else if(e.code==='ArrowDown'||e.code==='ArrowUp'){e.preventDefault();const r=[...document.querySelectorAll('.c')],i=r.findIndex(x=>x.clip===cur),n=r[i+(e.code==='ArrowDown'?1:-1)];if(n){n.click();n.scrollIntoView({block:'nearest'});}}});
addEventListener('resize',size);size();list();load(C.clips.find(c=>c.name==='taunt_2')||C.clips[0]);look(30);
function tick(t){const d=Math.min(.1,(t-last)/1000);last=t;if(playing&&!window.HOLD){f+=d*FPS*+$('speed').value;if(f>=cur.n-1){if($('loop').checked)f%=Math.max(1,cur.n-1);else{f=cur.n-1;play(false);}}pose();follow();}orbit.update();if(!window.HOLD)R.render(S,cam);requestAnimationFrame(tick);}
requestAnimationFrame(tick);
window.SHOT=(name,fr,deg,file)=>{window.HOLD=true;playing=false;const c=C.clips.find(x=>x.name===name&&(!file||x.file===file));load(c);f=fr;pose();look(deg);R.render(S,cam);};
})();
