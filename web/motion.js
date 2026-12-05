'use strict';
const stage=document.querySelector('.stage'),sequence=document.getElementById('sequence'),scenes=[...document.querySelectorAll('.scene')],links=[...document.querySelectorAll('[data-nav]')],toggle=document.getElementById('motionToggle'),label=document.getElementById('motionLabel'),pref=matchMedia('(prefers-reduced-motion: reduce)'),large=matchMedia('(min-width: 700px) and (min-height: 570px)');
const meter=document.getElementById('meter'),number=document.getElementById('sceneNumber'),identity=document.querySelector('.identity-inner'),anchors=[document.getElementById('home'),document.getElementById('about'),document.getElementById('development')];
document.querySelectorAll('.word>span,.word>i').forEach((el,i)=>el.style.setProperty('--i',i));
let override=null,on=false,frame=0,last=0,position=0,target=0,active=-1,px=0,py=0,mx=0,my=0;
const clamp=(v,a=0,b=1)=>Math.max(a,Math.min(b,v)),smooth=t=>t*t*(3-2*t);
function bounds(){const head=document.querySelector('header').offsetHeight;return {start:sequence.getBoundingClientRect().top+scrollY,span:Math.max(1,sequence.offsetHeight-stage.offsetHeight-head)}}
function readScroll(){const b=bounds();target=clamp((scrollY-b.start)/b.span)*2}
function setActive(i){if(i===active)return;active=i;number.textContent='0'+(i+1)+' — 03';links.forEach((l,j)=>{l.classList.toggle('active',i===j);if(i===j)l.setAttribute('aria-current','location');else l.removeAttribute('aria-current')})}
function paint(p){const a=Math.round(p);setActive(a);meter.style.transform='scaleX('+p/2+')';
scenes.forEach((s,i)=>{const d=i-p,abs=Math.abs(d),v=smooth(clamp(abs)),visible=abs<1.01,alpha=1-smooth(clamp((abs-.26)/.74));s.style.visibility=visible?'visible':'hidden';s.style.opacity=String(alpha);s.style.transform='translate3d('+d*64+'vw,'+d*6+'vh,'+(-v*370)+'px) rotateY('+(-d*31)+'deg) rotateX('+d*7+'deg)';s.style.pointerEvents=i===a?'auto':'none';s.inert=i!==a;
s.querySelectorAll('.maskline b').forEach((el,j)=>{const w=smooth(clamp((abs-.08-j*.08)/.65));el.style.transform='translateY('+w*115+'%) rotate('+w*5+'deg)'});
s.querySelectorAll('.roadrow').forEach((el,j)=>{const w=smooth(clamp((abs-.1-j*.07)/.65));el.style.transform='translateX('+w*90+'px)';el.style.opacity=String(1-w)});
});identity.style.transform='rotateY('+mx*12+'deg) rotateX('+(-my*8)+'deg) translate3d('+mx*13+'px,'+my*9+'px,0)';}
function tick(t){frame=0;if(!on)return;const dt=Math.min(.05,(t-last)/1000||.016);last=t;const k=1-Math.exp(-dt*12);position+=(target-position)*k;mx+=(px-mx)*k;my+=(py-my)*k;if(Math.abs(target-position)<.0002)position=target;paint(position);if(Math.abs(target-position)>.0001||Math.abs(px-mx)+Math.abs(py-my)>.001)wake()}
function wake(){if(on&&!frame){last=performance.now();frame=requestAnimationFrame(tick)}}
function update(){if(on){readScroll();wake()}else{let a=0;scenes.forEach((s,i)=>{if(s.getBoundingClientRect().top<innerHeight*.45)a=i});setActive(a)}}
function go(i,behavior='smooth'){if(on){const b=bounds();window.scrollTo({top:b.start+b.span*i/2,behavior})}else scenes[i].scrollIntoView({behavior,block:'start'});}
function configure(){const wanted=override===null?!pref.matches:override;on=wanted&&large.matches;document.body.classList.toggle('motion-on',on);document.body.classList.toggle('motion-off',!on);toggle.setAttribute('aria-pressed',String(on));label.textContent=on?'Движение: вкл':(wanted?'Движение: упрощено':'Движение: выкл');if(frame)cancelAnimationFrame(frame);frame=0;
scenes.forEach(s=>{s.removeAttribute('style');s.inert=false;s.querySelectorAll('.maskline b,.roadrow').forEach(x=>x.removeAttribute('style'))});identity.removeAttribute('style');if(on){readScroll();position=target;paint(position)}else update();}
toggle.addEventListener('click',()=>{override=!(override===null?!pref.matches:override);configure()});
links.forEach((l,i)=>l.addEventListener('click',e=>{e.preventDefault();go(i)}));
document.querySelectorAll('a[href="#about"]').forEach(l=>{if(l.hasAttribute('data-nav'))return;l.addEventListener('click',e=>{e.preventDefault();go(1)})});
document.querySelector('.brand').addEventListener('click',e=>{e.preventDefault();go(0)});
addEventListener('scroll',update,{passive:true});addEventListener('resize',update,{passive:true});
addEventListener('pointermove',e=>{if(!on)return;px=clamp(e.clientX/innerWidth*2-1,-1,1);py=clamp(e.clientY/innerHeight*2-1,-1,1);wake()},{passive:true});
document.addEventListener('pointerleave',()=>{px=py=0;wake()});pref.addEventListener('change',configure);large.addEventListener('change',configure);
configure();if(location.hash==='#about'||location.hash==='#development')requestAnimationFrame(()=>go(location.hash==='#about'?1:2,'instant'));
