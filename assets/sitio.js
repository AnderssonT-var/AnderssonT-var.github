/* Tovel — comportamiento del sitio. Cada bloque actúa solo si su pieza existe en la página. */
(function(){
'use strict';
const $=id=>document.getElementById(id),$$=s=>[...document.querySelectorAll(s)],cl=(v,a=0,b=1)=>Math.min(b,Math.max(a,v));
const quieto=matchMedia('(prefers-reduced-motion: reduce)').matches;

/* barra flotante, menú y rejilla de productos */
const nav=$('nav'),mb=$('mb'),menu=$('menu'),gd=$('gd'),apps=$('apps');
const setApps=o=>{if(!apps)return;apps.classList.toggle('open',o);gd.setAttribute('aria-expanded',o);if(o)apps.style.top=nav.getBoundingClientRect().bottom+8+'px'};
const setMenu=o=>{menu.classList.toggle('open',o);mb.setAttribute('aria-expanded',o);mb.setAttribute('aria-label',o?'Cerrar menú':'Abrir menú');document.body.style.overflow=o?'hidden':'';if(o)setApps(false);pinta()};
mb.addEventListener('click',()=>setMenu(!menu.classList.contains('open')));
menu.addEventListener('click',e=>{if(e.target.closest('a'))setMenu(false)});
if(gd)gd.addEventListener('click',e=>{e.stopPropagation();setApps(!apps.classList.contains('open'))});
addEventListener('click',e=>{if(apps&&!apps.contains(e.target))setApps(false)});
addEventListener('keydown',e=>{if(e.key==='Escape'){setMenu(false);setApps(false)}});

/* portada: imágenes que rotan solas */
const hero=document.querySelector('.hero'),sls=$$('.sl'),hks=$$('.hk'),hkBox=$('hks');let cur=0;
const purl=$('purl');
function story(i){cur=(i+sls.length)%sls.length;sls.forEach((s,k)=>s.classList.toggle('on',k===cur));hks.forEach((h,k)=>{h.classList.toggle('on',k===cur);h.setAttribute('aria-selected',k===cur)});const h=hks[cur];if(h){hkBox.scrollTo({left:h.offsetLeft-hkBox.offsetLeft-12});if(purl)purl.textContent=h.dataset.u||''}}
if(hero&&sls.length>1&&hkBox){
  hks.forEach((h,k)=>{h.addEventListener('click',()=>story(k));h.querySelector('u').addEventListener('animationend',()=>story(cur+1))});
  const pz=$('pz');if(pz)pz.addEventListener('click',()=>{const p=hero.classList.toggle('pau');pz.setAttribute('aria-label',p?'Reanudar las imágenes':'Pausar las imágenes')});
  if(quieto)hero.classList.add('pau');
  /* el interruptor: apaga y enciende la pantalla (y con ella, el cambio de imágenes) */
  const pw=$('pw'),pan=$('pan'),est=$('est');
  if(pw){const enc=o=>{hero.classList.toggle('off',!o);hero.classList.toggle('pau',!o||quieto);pw.setAttribute('aria-checked',o);est.textContent=o?'Encendido':'Apagado';if(o&&!quieto){pan.classList.remove('enc');void pan.offsetWidth;pan.classList.add('enc')}};
    pw.addEventListener('click',()=>enc(hero.classList.contains('off')));
    hkBox.addEventListener('click',()=>{if(hero.classList.contains('off'))enc(true)});
    if(!quieto){enc(false);setTimeout(()=>enc(true),750)}}
  let tx=null;hero.addEventListener('touchstart',e=>{tx=e.touches[0].clientX},{passive:true});hero.addEventListener('touchend',e=>{if(tx===null)return;const d=e.changedTouches[0].clientX-tx;if(Math.abs(d)>60)story(cur+(d<0?1:-1));tx=null},{passive:true});
}

/* carruseles */
$$('.crs').forEach(car=>{const cds=[...car.querySelectorAll('.cd')],cn=car.parentElement.querySelector('.cn');if(!cds.length)return;
  const activa=()=>{const m=car.getBoundingClientRect(),c=m.left+m.width/2;let best=null,bd=1e9;cds.forEach(d=>{const r=d.getBoundingClientRect(),x=Math.abs(r.left+r.width/2-c);if(x<bd){bd=x;best=d}});const ancho=m.width>=900;cds.forEach(d=>{const r=d.getBoundingClientRect();d.classList.toggle('act',ancho?(r.left>=m.left-8&&r.right<=m.right+8):d===best)})};
  const hayMas=()=>{if(cn)cn.classList.toggle('hay',car.scrollWidth>car.clientWidth+8)};
  car.addEventListener('scroll',()=>requestAnimationFrame(activa),{passive:true});addEventListener('resize',()=>{activa();hayMas()});activa();hayMas();
  if(cn){const paso=()=>cds[0].getBoundingClientRect().width+12,[a,b]=cn.querySelectorAll('button');a.addEventListener('click',()=>car.scrollBy({left:-paso(),behavior:'smooth'}));b.addEventListener('click',()=>car.scrollBy({left:paso(),behavior:'smooth'}))}
});

/* Tovel OS: se enciende sobre la página */
const osd=$('osd'),osb=$('osb');
if(osd&&osb){osb.addEventListener('click',()=>{if(!osd.querySelector('iframe')){const f=document.createElement('iframe');f.src=osb.dataset.src||'demos/macos/';f.title='Tovel OS';osd.appendChild(f)}osd.showModal()});
  $('osc').addEventListener('click',()=>osd.close());osd.addEventListener('close',()=>{const f=osd.querySelector('iframe');if(f)f.remove()})}

/* contacto: mensaje listo para WhatsApp */
const need=$('need'),wa=$('wa');
if(need&&wa){const N=(need.dataset.ops||'Sistema a medida|Automatización o integración|Sitio web|Facmit SRI|VYTRAFIT|RADICAL|Hosting y mantenimiento|Prototipo electrónico|Otro proyecto').split('|'),hola=need.dataset.greet||'Hola Tovel';
  need.innerHTML=N.map(n=>`<button type="button" aria-pressed="false">${n}</button>`).join('');
  const pick=n=>{[...need.children].forEach(b=>b.setAttribute('aria-pressed',b.textContent===n));wa.href='https://wa.me/593959133066?text='+encodeURIComponent(hola+', me interesa: '+n+'.');wa.textContent='Escribir por WhatsApp: '+n};
  need.addEventListener('click',e=>{if(e.target.tagName==='BUTTON')pick(e.target.textContent)});$$('[data-need]').forEach(a=>a.addEventListener('click',()=>pick(a.dataset.need)));
  const q=new URLSearchParams(location.search).get('plan');if(q&&N.includes(q))pick(q)}

/* formulario de contacto: abre WhatsApp o el correo con el mensaje escrito */
const form=$('cform');
if(form){const plan=$('fPlan'),hint=$('fHint'),q=new URLSearchParams(location.search).get('plan');if(q)[...plan.options].forEach(o=>{if(o.text===q)plan.value=q});
  form.addEventListener('submit',e=>{e.preventDefault();const via=(e.submitter&&e.submitter.dataset.via)||'wa',n=$('fName'),m=$('fMsg'),mail=$('fMail');[n,m,mail].forEach(x=>x.classList.remove('err'));const bad=[];
    if(!n.value.trim())bad.push(n);if(!m.value.trim())bad.push(m);if(mail.value.trim()&&!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(mail.value.trim()))bad.push(mail);
    if(bad.length){bad.forEach(x=>x.classList.add('err'));bad[0].focus();hint.dataset.s='err';hint.textContent=bad[0]===mail?'Revisa tu correo: parece incompleto.':'Escribe tu nombre y tu idea para poder responderte.';return}
    const txt=`${form.dataset.greet||'Hola Tovel'}, soy ${n.value.trim()}.`+(mail.value.trim()?` Mi correo: ${mail.value.trim()}.`:'')+`\nMe interesa: ${plan.value}.\n\n${m.value.trim()}`;
    if(via==='wa')window.open('https://wa.me/593959133066?text='+encodeURIComponent(txt),'_blank','noopener');else location.href='mailto:'+form.dataset.mail+'?subject='+encodeURIComponent((form.dataset.subject||'Proyecto Tovel')+': '+plan.value)+'&body='+encodeURIComponent(txt);
    hint.dataset.s='ok';hint.textContent=via==='wa'?'Abriendo WhatsApp con tu mensaje. Solo toca enviar.':'Abriendo tu correo con el mensaje listo.'})}

/* pie: listas abiertas en pantallas anchas */
const pies=$$('.fa'),abre=()=>{if(innerWidth>=800)pies.forEach(d=>d.open=true);if(innerWidth>=960)setMenu(false)};

/* todo lo que depende del desplazamiento, en un solo cuadro */
const sks=$$('.sk'),sts=$$('.st'),prh=$('prh'),pr=document.querySelector('.pr'),gw=$('gw'),cnts=$$('.cnt');let contado=quieto||!cnts.length,pend=false;
function pinta(){pend=false;const vh=innerHeight,y=scrollY;
  nav.classList.toggle('pg',y>6||menu.classList.contains('open'));
  if(quieto)return;
  if(hero){const k=cl(y/80);hero.style.setProperty('--hm',8*(1-k)+'px');hero.style.setProperty('--hr',26*(1-k)+'px');hero.classList.toggle('fuera',y>hero.offsetHeight+200)}
  sks.forEach((c,i)=>{const n=sks[i+1];if(!n||n.parentElement!==c.parentElement){c.style.transform='';c.style.filter='';return}const a=c.getBoundingClientRect(),b=n.getBoundingClientRect(),p=1-cl((b.top-a.top-14)/(a.height-14));c.style.transform=p>0?`scale(${1-.055*p})`:'';c.style.filter=p>0?`brightness(${1-.45*p})`:''});
  if(pr){const r=pr.getBoundingClientRect();if(r.top<vh&&r.bottom>0){if(prh){const h=prh.getBoundingClientRect(),e=cl((vh*.92-h.top)/(vh*.38));prh.style.setProperty('--ho',e);prh.style.setProperty('--hy',(1-e)*40+'px')}pr.style.setProperty('--py',cl((vh-r.top)/(vh+r.height))*160+'px');
    const ancho=innerWidth>900;sts.forEach((s,i)=>{const q=s.getBoundingClientRect(),c=q.top+q.height/2;s.classList.toggle('lit',ancho?q.top<vh*(.8-(i%4)*.06):c>vh*.2&&c<vh*.68)})}}
  if(gw){const r=gw.getBoundingClientRect();if(r.top<vh)gw.style.setProperty('--gy',(1-cl((vh-r.top)/(r.height*.9)))*45+'%')}
  if(!contado&&cnts[0].getBoundingClientRect().top<vh*.92){contado=true;cnts.forEach(c=>{const to=+c.dataset.to,t0=performance.now();const f=t=>{const p=Math.min(1,(t-t0)/1200);c.textContent=Math.round(to*(1-Math.pow(1-p,3)));if(p<1)requestAnimationFrame(f)};requestAnimationFrame(f)})}}
const pide=()=>{if(!pend){pend=true;requestAnimationFrame(pinta)}};addEventListener('scroll',pide,{passive:true});addEventListener('resize',()=>{abre();pide()});abre();pinta();
if(quieto)sts.forEach(s=>s.classList.add('lit'));

/* aparición y demos que solo se mueven cuando se ven */
if('IntersectionObserver' in window){
  const io=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting){e.target.classList.add('in');io.unobserve(e.target)}}),{rootMargin:'0px 0px -7% 0px'});
  $$('.rv').forEach((el,i)=>{el.style.transitionDelay=(i%3)*80+'ms';io.observe(el)});
  const io2=new IntersectionObserver(es=>es.forEach(e=>e.target.classList.toggle('on',e.isIntersecting)),{threshold:.2});sks.forEach(c=>io2.observe(c));
}else{$$('.rv').forEach(el=>el.classList.add('in'));sks.forEach(c=>c.classList.add('on'))}
})();
/* Año al día sin tocar nada: cada 1 de enero el pie cambia solo. */
(function(){var a=new Date().getFullYear();document.querySelectorAll('[data-anio]').forEach(function(e){e.textContent=a})})();
