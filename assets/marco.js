/* Tovel — marco compartido: barra flotante, menú, rejilla de productos y pie. */
(function(){
'use strict';
var $=function(i){return document.getElementById(i)},nav=$('nav'),mb=$('tnb'),menu=$('tnm'),gd=$('tng'),apps=$('tna'),gw=$('gw');
if(!nav||!mb||!menu)return;
function pinta(){nav.classList.toggle('pg',scrollY>6||menu.classList.contains('open'));
  if(gw){var r=gw.getBoundingClientRect(),v=innerHeight;if(r.top<v)gw.style.setProperty('--gy',(1-Math.min(1,Math.max(0,(v-r.top)/(r.height*.9))))*45+'%')}}
function setApps(o){if(!apps)return;apps.classList.toggle('open',o);gd.setAttribute('aria-expanded',o);if(o)apps.style.top=nav.getBoundingClientRect().bottom+8+'px'}
function setMenu(o){menu.classList.toggle('open',o);mb.setAttribute('aria-expanded',o);mb.setAttribute('aria-label',o?'Cerrar menú':'Abrir menú');document.body.style.overflow=o?'hidden':'';if(o)setApps(false);pinta()}
mb.addEventListener('click',function(){setMenu(!menu.classList.contains('open'))});
menu.addEventListener('click',function(e){if(e.target.closest('a'))setMenu(false)});
if(gd)gd.addEventListener('click',function(e){e.stopPropagation();setApps(!apps.classList.contains('open'))});
addEventListener('click',function(e){if(apps&&!apps.contains(e.target))setApps(false)});
addEventListener('keydown',function(e){if(e.key==='Escape'){setMenu(false);setApps(false)}});
var pies=[].slice.call(document.querySelectorAll('.tf .fa'));
function abre(){if(innerWidth>=800)pies.forEach(function(d){d.open=true});if(innerWidth>=960)setMenu(false)}
abre();addEventListener('resize',function(){abre();pinta()});
var pend=false;addEventListener('scroll',function(){if(!pend){pend=true;requestAnimationFrame(function(){pend=false;pinta()})}},{passive:true});pinta();
})();
