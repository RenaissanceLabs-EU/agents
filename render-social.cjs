// Regenerate with Playwright and Chrome. Render the same vector paths as the site.
const fs=require('node:fs')
const {chromium}=require('playwright')
const asset=(file,mime)=>'data:'+mime+';base64,'+fs.readFileSync('docs/assets/'+file).toString('base64')
const art=fs.readFileSync('docs/app.js','utf8').split('const base=new URL')[0]
;(async()=>{
 const b=await chromium.launch({channel:'chrome'})
 try{
 const p=await b.newPage({viewport:{width:1200,height:630},deviceScaleFactor:1,reducedMotion:'reduce'})
 await p.setContent(`<!doctype html><meta charset="utf-8"><style>
 @font-face{font-family:Fraunces;src:url(${asset('fraunces-latin-opsz-normal.woff2','font/woff2')})}
 body{margin:0;overflow:hidden;color:#172f42;background:radial-gradient(ellipse 500px 440px at 76% 57%,#eee0be88,transparent),#fcf9f1;font-family:-apple-system,BlinkMacSystemFont,Arial,sans-serif}
 header{display:flex;align-items:center;font-size:33px;letter-spacing:-1px;font-weight:600;position:absolute;top:66px;left:62px;gap:14px}
 img{width:72px;filter:contrast(1.35) saturate(1.3)}
 main{position:absolute;left:74px;top:185px}
 h1{font:440 167px/1 Fraunces;letter-spacing:-7px;margin:0 0 32px -5px}
 p{font:400 44px/1.12 Fraunces;letter-spacing:-1.6px;color:#332c24;margin:0}
 footer{position:absolute;left:75px;bottom:67px;font:21px Menlo,monospace;color:#815b2d;letter-spacing:.3px}
 #map{width:700px;position:absolute;left:480px;top:83px;overflow:visible}
 #map text{display:none}
 #map .part{filter:drop-shadow(0 6px 3px #89653220)}
 .orbit{position:absolute;left:515px;top:0;width:630px}
 </style>
 <svg class="orbit" viewBox="0 0 630 630" fill="none" stroke="#b48b4e" opacity=".62">
 <circle cx="315" cy="315" r="278" stroke-width=".7"/><circle cx="315" cy="315" r="264" stroke-width=".65"/>
 ${Array.from({length:180},(_,i)=>'<path d="M315 37v'+(i%5?5:14)+'" transform="rotate('+2*i+' 315 315)"/>').join('')}
 <path d="M315 10V620M11 315H619" stroke-dasharray="2 6" opacity=".7"/>
 </svg>
 <header><img src="${asset('mark.png','image/png')}">Renaissance Labs</header>
 <main><h1>Agents</h1><p>A training harness<br>for AI labs</p></main>
 <footer>agents.renaissancelabs.eu</footer>
 <svg id="map" viewBox="0 0 640 452"></svg><script>${art}</script>`)
 await p.evaluate(()=>document.fonts.ready)
 await p.screenshot({path:'docs/assets/agents-social.png'})
 if(process.env.FEED_PREVIEW){
   await p.setViewportSize({width:480,height:252})
   await p.setContent(`<!doctype html><body style="margin:0"><img width="480" height="252" src="${asset('agents-social.png','image/png')}">`)
   await p.screenshot({path:process.env.FEED_PREVIEW})
 }
 }finally{await b.close()}
})()
