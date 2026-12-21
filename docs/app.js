const $=s=>document.querySelector(s)
const paper='#fffdf6',sand='#e9ddc3',blue='#28495f',brass='#ba853e'
const repeat=(n,fn)=>Array.from({length:n},(_,i)=>fn(i)).join('')
function slab(x,y,w,h,top=paper,left=sand,right='#b7c3c6'){
  const d=w*.43
  return `<g transform="translate(${x} ${y})"><path d="M${-w} 0v${h}l${w} ${d}v${-h}Z" fill="${left}"/><path d="M${w} 0v${h}l${-w} ${d}v${-h}Z" fill="${right}"/><path d="M0 ${-d}L${w} 0 0 ${d} ${-w} 0Z" fill="${top}"/></g>`
}
function rack(x,y){
  return `<g transform="translate(${x} ${y})">${slab(0,-89,32,89,paper,blue,'#b3c2c7')}
  ${repeat(9,i=>`<path d="M-30 ${-85+i*9.5}l28 12v7l-28 -12Z" fill="#204158" stroke="#718493" stroke-width=".7"/><path d="M-25 ${-80+i*9.5}l12 5" stroke="#a3b6bd"/><circle cx="-7" cy="${-72+i*9.5}" r="1.6" fill="${i%3?'#f7cf80':paper}"/>`)}
  ${repeat(10,i=>`<path d="M${4+i*2.7} ${-71-i*1.16}v77" stroke="#798d98" stroke-width=".65"/>`)}
  ${slab(0,-91,32,3)}</g>`
}
function station(key,title,x,y,offset,shape){
  return `<a href="#${key}" aria-label="Read the ${title} guide" transform="translate(${x} ${y})"><g class="part">${shape}<text y="${offset}" text-anchor="middle">${title} ↗</text></g></a>`
}
function diagram(){
  const nodes=[[100,178],[320,82],[540,178],[502,325],[138,325]]
  const links=nodes.map(([x,y])=>`M${x} ${y}L320 241`).join('')
  const network=repeat(3,i=>repeat(4,j=>`<path d="M-34 ${-33+i*20}L0 ${-49+j*24}L34 ${-33+i*20}" stroke-width=".8"/>`))
  const db=repeat(3,i=>`<g transform="translate(0 ${-14-17*i})"><path d="M-34 0v15a34 12 0 0 0 68 0V0" fill="${i===1?sand:paper}"/><ellipse rx="34" ry="12" fill="${i===2?paper:'#d1ba8c'}"/><path d="M-27 12l8 3" stroke="${brass}" stroke-width="2"/></g>`)
  $('#map').innerHTML=`<defs><pattern id="grid" width="36" height="15.48" patternUnits="userSpaceOnUse"><path d="M0 0L36 15.48M36 0L0 15.48" stroke="#b9a681" stroke-width=".58"/></pattern><radialGradient id="fade"><stop stop-color="white"/><stop offset="1" stop-color="white" stop-opacity="0"/></radialGradient><mask id="vignette"><ellipse cx="320" cy="240" rx="340" ry="224" fill="url(#fade)"/></mask></defs>
  <rect width="640" height="452" fill="url(#grid)" mask="url(#vignette)"/>
  <g stroke="#28495f" stroke-linejoin="round" fill="none" stroke-width="1.35">
  <path d="M100 178L320 82 540 178 502 325 320 404 138 325Z" stroke="#b79a6f" stroke-dasharray="3 5"/>
  <path d="${links}" stroke="#aa8d60" stroke-width="4"/><path d="${links}" stroke="#f8efd9" stroke-width="2.5"/><path d="${links}" stroke="#946120" stroke-width="3" class="flow"/>
  ${station('models','Architecture',320,79,-62,slab(0,0,57,7)+network+[-34,0,34].map(x=>repeat(x?3:4,j=>`<circle cx="${x}" cy="${x?-33+20*j:-49+24*j}" r="5" fill="${x?paper:'#efc179'}"/>`)).join(''))}
  ${station('data','Data',100,178,-76,slab(0,0,54,7)+db)}
  ${station('monitor','Monitor',540,178,-76,slab(0,0,55,7)+`<rect x="-43" y="-62" width="86" height="59" rx="4" fill="${blue}"/><path d="M-36 -50H36M-36 -32H36M-36 -14H36" stroke="#668092" stroke-width=".8"/><path d="M-36 -50L-25 -33 -14 -37 -4 -21 6 -44 16 -17 33 -13" stroke="#f2c07c" stroke-width="2"/>`)}
  ${station('launch','Slurm launch',320,243,87,slab(0,6,121,7)+slab(0,-2,121,6,paper,sand,'#98aeb7')+rack(0,-22)+rack(-61,5)+rack(61,5)+rack(0,32))}
  ${station('recovery','Checkpoints',138,325,58,repeat(3,i=>slab(0,-i*14,50,9,i==2?'#f7e3ba':paper))+slab(0,-32,23,3))}
  ${station('evaluation','Evaluation',502,325,58,slab(0,0,58,7)+[15,32,56].map((h,i)=>slab((i-1)*25,-h,12,h,paper,i===2?brass:blue,sand)).join(''))}
  </g>`
}
diagram()
const base=new URL('.',location.href).href
const snippets=[
  ['Local harness','Download the Python app and search a local SQLite vector index. Add an Ollama model for answers with sources.','Python 3.10+ · terminal','agents.pyz','Search, diagnosis and job planning use the Python standard library. For a local model, run python3 agents.pyz ask "How do I resume?" --model MODEL with Ollama running.'],
  ['Skill pack','Already have an agent? Install 14 skills with their scripts, references and benchmark catalogue.','Portable SKILL.md folders','skills.zip','Run from a project root for Codex. For other hosts, unpack into a fresh folder and select the skill directories you need. Some tools require their own dependencies or data downloads.'],
  ['Slurm planner','Set your allocation to generate a command for a distributed PyTorch job. Run it beside your training script.','Draft only','agents.pyz','The harness writes a new smoke.sbatch file. Review site GPU flags, environment, paths and budget before submitting. No job is sent from this page.'],
  ['Console','Compare two independent answers to one training question. Inspect past runs, calculate GPU-hours and draft jobs without leaving the terminal.','Training console','agents.pyz','Sign in with each selected CLI first. Use /runs for local history and /consult to review exactly which notes you want to share.']
]
let mode=0
function setup(){
  const [,info,caption,file,hint]=snippets[mode]
  $('#job').hidden=mode!==2
  $('#providerLabel').hidden=mode!==3
  $('#info').textContent=info
  $('#manual').href=['#harness','#supercomputers','#launch','#console'][mode]
  $('#download').href=file
  $('#download').textContent='Download '+file+' ↓'
  $('#note').textContent=hint
  $('#caption').textContent=caption
  $('#copy').disabled=false
  const get='curl -fLO '+base+file
  let text=get+'\npython3 agents.pyz doctor\npython3 agents.pyz search "resume a failed job"'
  if(mode===1)text=get+'\nmkdir -p .agents/skills\nunzip -n skills.zip -d .agents/skills'
  if(mode===2){
    const {account,nodes,gpus,minutes}=Object.fromEntries(new FormData($('#job')))
    if(!$('#job').checkValidity()){
      text='Enter a valid account and positive resource counts.'
      $('#copy').disabled=true
    }else{
      $('#caption').textContent=nodes*gpus+' GPUs · '+(nodes*gpus*minutes/60).toFixed(2)+' GPU-hours max'
      text=get+'\npython3 agents.pyz plan --account '+account+' --nodes '+nodes+' --gpus '+gpus+' --minutes '+minutes+' --out smoke.sbatch -- train.py --config smoke.yaml\ncat smoke.sbatch'
    }
  }
  if(mode===3){
    const provider=$('#provider').value
    text=get+'\npython3 agents.pyz chat --project pilot --provider '+provider
    if(provider.startsWith('api:'))$('#note').textContent='Set RL_API_BASE and RL_API_KEY in your shell and replace MODEL. API usage is billed separately.'
    if(provider.startsWith('ollama:'))$('#note').textContent='Replace MODEL with a local Ollama model. Start Ollama before asking a question.'
    if(provider.startsWith('dsh:'))$('#note').textContent='Install deepseek-harness-sdk==0.3.0rc2 in a virtual environment and set DEEPSEEK_API_KEY. API charges apply.'
  }
  $('#commands').textContent=text
  document.querySelectorAll('#modes button').forEach((b,i)=>b.setAttribute('aria-pressed',mode===i))
}
document.querySelectorAll('#modes button').forEach((b,i)=>b.onclick=()=>{mode=i;setup()})
$('#provider').onchange=setup
$('#job').oninput=setup
$('#job').onsubmit=e=>e.preventDefault()
$('#copy').onclick=async e=>{
  const button=e.currentTarget
  try{await navigator.clipboard.writeText($('#commands').textContent);button.textContent='Copied'}
  catch{button.textContent='Select and copy below'}
  setTimeout(()=>button.textContent='Copy commands',1800)
}
setup()
const search=$('[type=search]'), filter=$('.filters select'), reader=$('#reader'), list=$('#list')
let docs=[]
const slug=d=>d.path.slice(7,-3)
function el(parent,tag,text){
  const node=document.createElement(tag);node.textContent=text;parent.append(node);return node
}
function line(parent,text){
  for(const s of text.split(/(\[[^\]]+\]\(https?:\/\/[^)]+\)|`[^`]+`)/g)){
    if(s.startsWith('[')&&s.includes('](http')){
      const i=s.indexOf('](')
      el(parent,'a',s.slice(1,i)).href=s.slice(i+2,-1)
    }else if(s.startsWith('`'))el(parent,'code',s.slice(1,-1))
    else for(const chunk of s.split(/(\*\*[^*]+\*\*|https?:\/\/[^\s)]+)/g)){
      if(chunk.startsWith('**'))el(parent,'strong',chunk.slice(2,-2))
      else if(/^https?:/.test(chunk))el(parent,'a',chunk).href=chunk
      else parent.append(chunk)
    }
  }
}
function read(d){
  reader.replaceChildren()
  if(!d)return
  const meta=el(reader,'div','')
  meta.className='meta'
  el(meta,'span',d.kind)
  el(meta,'a','Markdown ↗').href=d.kind==='Skill'?'skills/'+d.title+'/SKILL.md':d.path
  el(reader,'h3',d.title)
  let ul,block,table
  for(const row of d.text.split('\n')){
    if(row.startsWith('```')){
      block=block?null:el(reader,'pre','')
      ul=null
      continue
    }
    if(block){block.textContent+=row+'\n';continue}
    if(!row.trim())continue
    if(row.startsWith('|')){
      if(row.startsWith('| :---'))continue
      const tag=table?'td':'th'
      table=table||el(reader,'table','')
      const tr=el(table,'tr','')
      for(const cell of row.slice(1,-1).split('|'))line(el(tr,tag,''),cell.trim())
      continue
    }
    table=null
    if(row.startsWith('### ')){el(reader,'h4',row.slice(4));continue}
    if(row.startsWith('- ')){
      ul=ul||el(reader,'ul','')
      line(el(ul,'li',''),row.slice(2))
    }else{
      ul=null
      if(row.startsWith('## '))el(reader,'h4',row.slice(3))
      else line(el(reader,'p',''),row)
    }
  }
  if(d.kind!=='Guide')el(reader,'a','View original '+d.kind.toLowerCase()+' ↗').href=d.url
  list.querySelectorAll('button').forEach(b=>b.setAttribute('aria-current',b.dataset.key===slug(d)))
}
function render(key){
  const terms=search.value.toLowerCase().trim().split(/\s+/)
  const hits=docs.filter(d=>(!filter.value||d.kind===filter.value)&&terms.every(t=>(d.title+' '+d.text).toLowerCase().includes(t)))
  $('#total').textContent=hits.length+' entries'
  list.replaceChildren()
  for(const d of hits){
    const b=el(list,'button','')
    b.dataset.key=slug(d)
    el(b,'small',d.kind)
    b.append(d.title)
    b.onclick=()=>{
      history.pushState(null,'','#'+slug(d))
      read(d)
      if(innerWidth<701)reader.scrollIntoView()
    }
  }
  if(!hits.length)el(list,'p','No matches. Try fewer words or another collection.')
  read(hits.find(d=>slug(d)===key)||hits[0])
}
function route(){
  const key=location.hash.slice(1)
  if(!docs.some(d=>slug(d)===key))return
  search.value=filter.value=''
  render(key)
  const active=list.querySelector('[aria-current=true]')
  list.scrollTop+=active.getBoundingClientRect().top-list.getBoundingClientRect().top
  $(innerWidth<701?'#reader':'#library').scrollIntoView()
}
search.oninput=filter.onchange=()=>{history.replaceState(null,'','#library');render()}
window.addEventListener('hashchange',route)
document.addEventListener('click',e=>{if(e.target.closest('a')?.getAttribute('href')===location.hash)route()})
fetch('corpus.json').then(r=>r.json()).then(data=>{
  docs=data
  for(const kind of new Set(docs.map(d=>d.kind)))filter.add(new Option(kind+' · '+docs.filter(d=>d.kind===kind).length,kind))
  render('harness')
  route()
}).catch(()=>{list.textContent='Could not load the guides. Reload to try again.'})

const sceneDescriptions={
  checkpoint:'Compare training and validation loss before choosing a checkpoint.',
  loss:'Investigate a loss spike while validation continues to improve.',
  gpu:'Trace a slowdown across four simulated GPUs.',
  cluster:'Compare queue times and plan the GPU budget for a run.',
  monitor:'See how the monitor flags three incidents while a healthy control keeps training.'
}
for(const button of document.querySelectorAll('#scenes button')){
  button.onclick=()=>{
    for(const b of document.querySelectorAll('#scenes button'))b.setAttribute('aria-pressed',String(b===button))
    const view=button.dataset.view
    const url='assets/studio-'+view+'.png'
    document.getElementById('sceneCaption').textContent=sceneDescriptions[view]
    document.getElementById('shot').alt=sceneDescriptions[view]
    document.getElementById('shot').src=url
    document.getElementById('shotLink').href=url
    document.getElementById('fullShot').href=url
  }
}
