const $=q=>document.querySelector(q), paths={
 book:'M12 6Q7 3 2 5V20Q7 18 12 21Q17 18 22 20V5Q17 3 12 6V21',
 saved:'M6 3H18V21L12 17L6 21Z',back:'M15 4L7 12L15 20',
 history:'M3 12A9 9 0 1 0 5 6L3 8M3 3V8H8M12 7V12L16 14'}
function icon(k,fill=false){return '<svg viewBox="0 0 24 24" fill="'+(fill?'currentColor':'none')+'" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.8"><path d="'+paths[k]+'"/></svg>'}
function cover(b){
 const src=b.cover||''
 return src?'<img class="art'+(b.id==='2247732132-1'?' musk':'')+'" decoding="async" src="'+esc(src).replaceAll('"','&quot;')+'" referrerpolicy="no-referrer" alt="">':''
}
function dateLabel(b){
 const [,m,d]=b.date.split('-')
 return b.date.replaceAll('-','.')
}
function toggleMark(b){
 state.marks=state.marks.includes(b.id)?state.marks.filter(id=>id!==b.id):[b.id,...state.marks]
 save()
}
const nativeReader=window.webkit?.messageHandlers?.readerVisibility
$('#webSection').hidden=!!nativeReader
$('#webSection').onchange=e=>selectSection(e.target.selectedIndex)
window.selectSection=function(index){
 if(!Number.isInteger(index)||index<0||index>3)return
 if(current)$('#back').click()
 tab=index
 $('#webSection').selectedIndex=index
 $('#query').hidden=index!==3
 if(index!==3)$('#query').blur()
 $('#shelf').scrollTop=0
 render()
 if(index===3)$('#query').focus()
}
const empty={marks:[],progress:{},recent:[],size:20,paper:'cream',loose:false}
let state=JSON.parse(localStorage.getItem('dw2')||'null')||empty, tab=0, reverse=false, current=null
const save=()=>localStorage.setItem('dw2',JSON.stringify(state))
const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
const names=['阅读','收藏','足迹','搜索'],bodies=$('#scroll')
function render(){
 const q=tab===3?$('#query').value.trim().toLowerCase():''
 $('header h1').textContent=tab?names[tab]:'Datawhale'
 const last=books.find(b=>b.id===state.recent[0]),hero=last||books.find(b=>b.id==='2247731981-1')||books[0]
 const featured=!tab&&!q
 const feature=$('#feature')
 feature.hidden=!featured
 feature.replaceChildren()
 if(featured){
  const headline=hero.id==='2247731981-1'?'用 GPT-6.3 Astra 重现<br>九百年前的《千里江山图》':esc(hero.title)
  feature.innerHTML='<button id="lead">'+cover(hero)+'<span class="badge glass">'+(last?'继续阅读':'编辑精选')+'</span><div class="info"><h2>'+headline+'</h2><span>'+dateLabel(hero)+(last?'　·　'+Math.round(100*state.progress[hero.id]||0)+'%':'')+'</span></div></button><button class="glass" aria-label="收藏精选" id="pin">'+icon('saved',state.marks.includes(hero.id))+'</button>'
  $('#lead').book=hero
  $('#lead').onclick=()=>openBook(hero)
  $('#pin').onclick=()=>{toggleMark(hero);render()}
 }
 let items=books.filter(b=>(!q||(b.title+b.text).toLowerCase().includes(q))&&(tab===3||!tab||(tab===1?state.marks:state.recent).includes(b.id)))
 if(tab===2)items.sort((a,b)=>state.recent.indexOf(a.id)-state.recent.indexOf(b.id))
 else if(reverse)items.reverse()
 $('main .section h2').textContent=q?'匹配文章 · '+items.length:tab===3?'全部文章 · '+items.length:tab?names[tab]+' · '+items.length:reverse?'往期文章':'最近更新'
 $('#sort').hidden=tab===2;$('#sort').textContent=reverse?'最早优先 ↑':'最新优先 ↓'
 const list=$('#list');list.replaceChildren()
 for(const b of items){
 if(featured&&b===hero)continue
 const row=document.createElement('button')
 row.className='row';row.book=b
 row.innerHTML='<div class="copy"><h3>'+esc(b.title)+'</h3><small>'+dateLabel(b)+'　·　'+(b.origin||'公众号')+' '+(state.marks.includes(b.id)?icon('saved',true):'')+'</small></div>'+(b.cover?'<div class="cover">'+cover(b)+'</div>':'')
 const image=row.querySelector('img');if(image)image.loading='lazy';row.onclick=()=>openBook(b);list.append(row)
 }
 if(!items.length)list.innerHTML='<p>'+(q?'没有找到相关文章':tab===1?'点按阅读页右上角的书签，即可收藏。':'阅读过的文章会出现在这里。')+'</p>'
 $('#sources').textContent='公众号 '+books.filter(b=>b.origin!=='官网').length+' 篇 · 官网 '+books.filter(b=>b.origin==='官网').length+' 篇'
 $('#stats').textContent='已收录 '+books.length+' 篇 · '+books.at(-1).date+' 至 '+books[0].date
}
$('#query').oninput=()=>{render();$('#shelf').scrollTop=0};$('#sort').onclick=()=>{reverse=!reverse;render()}
$('#back').innerHTML=icon('back')
$('#back').onclick=()=>{save();current=null;$('#reader').hidden=true;$('#shelf').inert=false;nativeReader?.postMessage(false);render()}
function mark(){$('#mark').innerHTML=icon('saved',state.marks.includes(current.id))}
$('#mark').onclick=()=>{toggleMark(current);mark()}
function progress(){
 if(!current)return
 const ratio=Math.max(0,Math.min(1,bodies.scrollTop/Math.max(1,bodies.scrollHeight-bodies.clientHeight)))
 state.progress[current.id]=ratio;$('progress').value=ratio;$('#percent').textContent=Math.round(ratio*100)+'%'
}
let timer
bodies.onscroll=()=>{progress();clearTimeout(timer);timer=setTimeout(save,300)}
function seek(p){bodies.scrollTop=p*(bodies.scrollHeight-bodies.clientHeight);progress()}
function openBook(b){
 current=b;state.recent=[b.id,...state.recent.filter(id=>id!==b.id)]
 const p=state.progress[b.id]||0
 $('#query').blur();nativeReader?.postMessage(true);$('#shelf').inert=true;$('#reader').hidden=false;$('#reader').classList.remove('quiet')
 $('article').innerHTML=(b.cover?'<div class="chapter">'+cover(b)+'</div>':'')+'<div class="page"><h1>'+esc(b.title)+'</h1><small>'+esc(b.author)+' · '+(b.origin||'公众号')+' · '+b.date+'</small><div class="prose">'+b.html+'</div><p class="end">·　完　·</p></div>'
 const first=$('.prose')?.firstElementChild
 if(first?.matches('figure')&&first.querySelector('img')?.src===b.coverSource)first.remove()
 document.querySelectorAll('article a').forEach(a=>{if(a.hostname==='mp.weixin.qq.com')a.replaceWith(a.textContent)})
 document.querySelectorAll('article img').forEach(img=>img.onerror=()=>img.hidden=true)
 mark();seek(p);save()
}
bodies.onclick=e=>{if(!e.target.closest('a')&&!getSelection().toString())$('#reader').classList.toggle('quiet')}
function apply(){
 const p=current?state.progress[current.id]:0
 document.body.dataset.theme=state.paper;document.body.style.setProperty('--size',state.size+'px');document.body.style.setProperty('--spacing',state.loose?'2.12':'1.83')
 $('output').textContent=state.size+' pt';$('#loose').checked=state.loose
 $('#papers').replaceChildren()
 for(const [value,text] of Object.entries({cream:'纸张',white:'纯白',night:'夜间'})){
 const b=document.createElement('button');b.textContent=text;b.classList.toggle('active',state.paper===value);b.onclick=()=>{state.paper=value;apply()};$('#papers').append(b)
 }
 if(current)seek(p);save()
}
$('#more').onclick=()=>{state.size=Math.min(32,state.size+1);apply()}
$('#less').onclick=()=>{state.size=Math.max(15,state.size-1);apply()}
$('#loose').onchange=e=>{state.loose=e.target.checked;apply()}
$('#format').onclick=()=>$('#prefs').showModal()
$('#manage').onclick=()=>$('#settings').showModal()
document.querySelectorAll('.close').forEach(b=>b.onclick=()=>b.closest('dialog').close())
$('#sync').textContent='浏览器预览使用内置文章。'
apply();render()
if(location.hash==='#read')openBook(books[1])
function updateFeed(history, xml){
 const norm=t=>t.normalize('NFKC').toLowerCase().replace(/[^\p{L}\p{N}]+/gu,'')
 const titles=new Set(books.map(b=>norm(b.title)))
 const known=new Set(books.map(b=>b.id)), archive=JSON.parse(history)
 const before=archive.length
 for(const b of archive)known.add(b.id)
 if(xml){
  const doc=new DOMParser().parseFromString(xml,'application/xml')
  for(const entry of doc.querySelectorAll('item')){
   const get=k=>entry.querySelector(k)?.textContent.trim()
   const url=new URL(get('link')),q=url.searchParams
   if(url.hostname!=='mp.weixin.qq.com'||q.get('__biz')!=='MzIyNjM2MzQyNg==')continue
   const id=q.get('mid')+'-'+q.get('idx')
   if(known.has(id)||!/^\d+-\d+$/.test(id))continue
   const raw=entry.getElementsByTagNameNS('*','encoded')[0]?.textContent
   if(!raw||!get('title')||titles.has(norm(get('title'))))continue
   titles.add(norm(get('title')))
   const body=new DOMParser().parseFromString(raw,'text/html').body
   body.querySelectorAll('script,style,iframe,svg,form').forEach(el=>el.remove())
   let cover=''
   const media=entry.getElementsByTagNameNS('*','thumbnail')[0]?.getAttribute('url')||entry.querySelector('enclosure[type^="image/"]')?.getAttribute('url')
   for(const value of [media,...Array.from(body.querySelectorAll('img'),img=>img.getAttribute('data-src')||img.getAttribute('src'))]){
    if(!value)continue
    try{
     let src=new URL(value)
     if(src.hostname==='wechat2rss.xlab.app')src=new URL(src.searchParams.get('u'))
     if(src.protocol==='https:'&&src.hostname==='mmbiz.qpic.cn'){cover=src.href;break}
    }catch{}
   }
   body.querySelectorAll('br,p,h1,h2,h3,li,section,pre').forEach(el=>el.after('\n'))
   const text=body.textContent.trim()
   if(!text)continue
   const date=new Date(Date.parse(get('pubDate'))+28800000).toISOString().slice(0,10)
   archive.push({id,cover,title:get('title'),date,author:'Datawhale',min:Math.ceil(text.length/400),text})
   known.add(id)
  }
 }
 const keys=new Set(books.map(b=>b.id))
 for(const b of archive)if(!keys.has(b.id)&&!books.some(x=>norm(x.title)===norm(b.title)))books.push({...b,html:b.text.split(/\n+/).filter(Boolean).map(t=>'<p>'+esc(t)+'</p>').join('')})
 books.sort((a,b)=>b.date.localeCompare(a.date)||b.id.localeCompare(a.id))
 $('#sync').textContent=xml?'已同步 · 新增 '+(archive.length-before)+' 篇':'当前显示本机存档'
 render()
 return JSON.stringify(archive)
}

document.addEventListener('pointermove',e=>{
 const el=e.target.closest?.('.glass')
 if(!el)return
 const rect=el.getBoundingClientRect()
 el.style.setProperty('--light',Math.round((e.clientX-rect.left)/rect.width*100)+'%')
},{passive:true})
document.addEventListener('error',e=>{
 if(e.target.matches?.('.art'))e.target.closest('.cover,.chapter')?.setAttribute('hidden','')
},true)

$('#query').onkeydown=e=>{if(e.key==='Enter'||e.key==='Escape')e.target.blur()}
let press=null,ignoreClick=null,toastTimer
const menu=$('#actions')
function stopPress(){
 if(press)clearTimeout(press.timer)
 press=null
}
function menuFor(target){
 const b=target.book||current
 if(!b||menu.open)return
 stopPress()
 ignoreClick=target
 const marked=state.marks.includes(b.id)
 $('#actionTitle').textContent=b.title
 const action=$('#favoriteAction')
 action.innerHTML=(marked?'取消收藏':'收藏')+icon('saved',marked)
 action.classList.toggle('remove',marked)
 action.onclick=()=>{
  menu.close()
  toggleMark(b)
  if(current)mark()
  else render()
  const toast=$('#toast')
  toast.hidden=false
  toast.textContent=marked?'已取消收藏':'已收藏'
  clearTimeout(toastTimer)
  toastTimer=setTimeout(()=>toast.hidden=true,1400)
 }
 menu.showModal()
}
$('#dismissAction').onclick=()=>menu.close()
menu.addEventListener('click',e=>{if(e.target===menu)menu.close()})
const pressTargets='.row,#lead,.page h1'
document.addEventListener('pointerdown',e=>{
 stopPress()
 ignoreClick=null
 const target=e.target.closest(pressTargets)
 if(!target||!e.isPrimary||e.button!==0)return
 press={target,x:e.clientX,y:e.clientY,timer:setTimeout(()=>menuFor(target),480)}
},{passive:true})
document.addEventListener('pointermove',e=>{
 if(press&&Math.hypot(e.clientX-press.x,e.clientY-press.y)>9){ignoreClick=press.target;stopPress()}
},{passive:true})
for(const type of ['pointerup','pointercancel','scroll','visibilitychange'])document.addEventListener(type,stopPress,true)
window.addEventListener('blur',stopPress)
document.addEventListener('contextmenu',e=>{
 const target=e.target.closest(pressTargets)
 if(target){e.preventDefault();menuFor(target)}
})
document.addEventListener('click',e=>{
 if(ignoreClick?.contains(e.target)){e.preventDefault();e.stopImmediatePropagation();ignoreClick=null}
},true)
