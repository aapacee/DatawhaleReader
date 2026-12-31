const $=q=>document.querySelector(q), paths={
 book:'M12 6Q7 3 2 5V20Q7 18 12 21Q17 18 22 20V5Q17 3 12 6V21',
 saved:'M6 3H18V21L12 17L6 21Z',back:'M15 4L7 12L15 20',
 history:'M3 12A9 9 0 1 0 5 6L3 8M3 3V8H8M12 7V12L16 14'}
function icon(k,fill=false){return '<svg viewBox="0 0 24 24" fill="'+(fill?'currentColor':'none')+'" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.8"><path d="'+paths[k]+'"/></svg>'}
function landscape(n,wide=false){
 const palette=['#15415b #ecaf80 #559496 #29596b #123546','#47365c #f8ba8d #cb7770 #884969 #392e50','#1a5257 #efd09d #83aba0 #417971 #153e45','#99583e #ffcf8e #e19464 #a65843 #673b38','#273758 #9bd6e7 #627ea8 #394d76 #172643'][n%5].split(' ')
 const id='art'+n+(wide?'w':'s'),w=wide?360:120,x=wide?286:77
 let seed=n+71,random=()=>((seed=seed*16807%2147483647)/2147483647)
 let out='<svg viewBox="0 0 '+w+' 180" preserveAspectRatio="none"><defs><linearGradient id="'+id+'" x2="0" y2="1"><stop stop-color="'+palette[0]+'"/><stop offset=".7" stop-color="'+palette[1]+'"/></linearGradient></defs><rect width="100%" height="100%" fill="url(#'+id+')"/>'
 for(let j=0;j<46;j++)out+='<circle fill="#fff9" cx="'+random()*w+'" cy="'+random()*63+'" r="'+random()+'"/>'
 out+='<circle cx="'+x+'" cy="61" r="24" fill="#ffe7ba"/><circle cx="'+x+'" cy="61" r="30" fill="none" stroke="#ffefd449"/>'
 for(let j=0;j<3;j++){
 let d='M0 180'
 for(let i=0;i<=w;i+=2)d+='L'+i+' '+(100+j*25+Math.sin(i/35+n*3+j*2)*17+Math.sin(i/12+j)*6-random()*5)
 out+='<path fill="'+palette[j+2]+'" d="'+d+'L'+w+' 180Z"/>'
 }
 if(wide)out+='<path d="M229 49q6 -1 10 4q2 -6 9 -7M211 39q5 0 7 3q2 -5 7 -5M319 75q4 0 6 4q2 -5 6 -5" stroke="#23384a" stroke-width="1.5" fill="none"/>'
 return out+'</svg>'
}
const empty={marks:[],progress:{},recent:[],size:20,paper:'cream',loose:false}
let state=JSON.parse(localStorage.getItem('dw2')||'null')||empty, tab=0, reverse=false, current=null
const save=()=>localStorage.setItem('dw2',JSON.stringify(state))
const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
const names=['阅读','收藏','足迹'],bodies=$('#scroll')
function render(){
 const q=$('#query').value.trim().toLowerCase()
 $('header h1').textContent=names[tab]
 $('nav').innerHTML=names.map((name,i)=>'<button class="'+(tab===i?'active':'')+'">'+icon(['book','saved','history'][i])+name+'</button>').join('')
 document.querySelectorAll('nav button').forEach((b,i)=>b.onclick=()=>{tab=i;$('#query').value='';render();$('#shelf').scrollTop=0})
 const last=books.find(b=>b.id===state.recent[0]),hero=last||books[0]
 const featured=!tab&&!q
 $('#feature').innerHTML=featured?'<button>'+landscape(0,true)+'<div class="info"><small>'+(last?'继续阅读':'今日选读')+'</small><h2>'+esc(hero.title)+'</h2><span>'+hero.date+'　·　'+(last?Math.round(100*state.progress[hero.id]||0)+'%':hero.min+' 分钟')+'</span><i>→</i></div></button>':''
 $('#feature').onclick=()=>openBook(hero)
 let items=books.filter(b=>(!q||(b.title+b.text).toLowerCase().includes(q))&&(!tab||(tab===1?state.marks:state.recent).includes(b.id)))
 if(tab===2)items.sort((a,b)=>state.recent.indexOf(a.id)-state.recent.indexOf(b.id))
 else if(reverse)items.reverse()
 $('main .section h2').textContent=q?'匹配文章 · '+items.length:tab?names[tab]+' · '+items.length:reverse?'往期文章':'最近更新'
 $('#sort').hidden=tab===2;$('#sort').textContent=reverse?'最早优先 ↑':'最新优先 ↓'
 const list=$('#list');list.replaceChildren()
 for(const b of items){
 if(featured&&b===hero&&!reverse)continue
 const row=document.createElement('button'),n=books.indexOf(b)
 row.className='row'
 row.innerHTML='<div class="cover">'+landscape(n)+'<b>'+String(n+1).padStart(2,'0')+'</b></div><div><h3>'+esc(b.title)+'</h3><small>'+b.date+'　·　'+b.min+' 分钟</small></div>'+(state.marks.includes(b.id)?icon('saved',true):'')
 row.onclick=()=>openBook(b);list.append(row)
 }
 if(!items.length)list.innerHTML='<p>'+(q?'没有找到相关文章':tab===1?'点按阅读页右上角的书签，即可收藏。':'阅读过的文章会出现在这里。')+'</p>'
 $('#stats').textContent='已收录 '+books.length+' 篇 · '+books.at(-1).date+' 至 '+books[0].date
}
$('#query').oninput=render;$('#sort').onclick=()=>{reverse=!reverse;render()}
$('#back').innerHTML=icon('back')
$('#back').onclick=()=>{save();current=null;$('#reader').hidden=true;$('#shelf').inert=false;$('nav').hidden=false;render()}
function mark(){$('#mark').innerHTML=icon('saved',state.marks.includes(current.id))}
$('#mark').onclick=()=>{const id=current.id;state.marks=state.marks.includes(id)?state.marks.filter(x=>x!==id):[id,...state.marks];save();mark()}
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
 $('nav').hidden=true;$('#shelf').inert=true;$('#reader').hidden=false;$('#reader').classList.remove('quiet')
 $('article').innerHTML='<h1>'+esc(b.title)+'</h1><small>'+esc(b.author)+'　·　'+b.date+'　·　'+b.min+' 分钟</small><div class="prose">'+b.html+'</div><p class="end">·　完　·</p>'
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
   if(!raw||!get('title'))continue
   const body=new DOMParser().parseFromString(raw,'text/html').body
   body.querySelectorAll('script,style,iframe,svg,form').forEach(el=>el.remove())
   body.querySelectorAll('br,p,h1,h2,h3,li,section,pre').forEach(el=>el.after('\n'))
   const text=body.textContent.trim()
   if(!text)continue
   const date=new Date(Date.parse(get('pubDate'))+28800000).toISOString().slice(0,10)
   archive.push({id,title:get('title'),date,author:'Datawhale',min:Math.ceil(text.length/400),text})
   known.add(id)
  }
 }
 const keys=new Set(books.map(b=>b.id))
 for(const b of archive)if(!keys.has(b.id))books.push({...b,html:b.text.split(/\n+/).filter(Boolean).map(t=>'<p>'+esc(t)+'</p>').join('')})
 books.sort((a,b)=>b.date.localeCompare(a.date)||b.id.localeCompare(a.id))
 $('#sync').textContent=xml?'已同步 · 新增 '+(archive.length-before)+' 篇':'当前显示本机存档'
 render()
 return JSON.stringify(archive)
}
