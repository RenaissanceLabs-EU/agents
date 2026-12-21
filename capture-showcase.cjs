// Run against a local --showcase server only. Capture the actual views at 2x.
const {chromium}=require('playwright')
const assert=require('node:assert')
;(async()=>{
 const b=await chromium.launch({channel:'chrome'})
 try{
   for(const [i,name] of ['checkpoint','loss','gpu','cluster','monitor'].entries()){
     const p=await b.newPage({viewport:{width:1360,height:890},deviceScaleFactor:2,reducedMotion:'reduce'})
     p.on('pageerror',err=>{throw err})
     const url='http://127.0.0.1:8853'
     const response=p.waitForResponse(r=>r.url()===url+'/state')
     await p.goto(url+'/#'+name)
     assert.equal((await (await response).json()).showcase,true)
     await p.waitForSelector('#tourNav',{timeout:4000})
     if([1,3].includes(i))await p.click('#theme')
     await p.mouse.move(0,0)
     await p.waitForTimeout(720)
     await p.screenshot({path:'docs/assets/studio-'+name+'.png'})
     await p.setViewportSize({width:390,height:815})
     assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth))
     await p.close()
   }
 }finally{await b.close()}
})()
