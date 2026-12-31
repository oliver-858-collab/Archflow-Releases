/* Platform smoke through the installed/mounted desktop app, with new synthetic work only. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {_electron as electron} from 'playwright-core';
const exe=process.env.ARCHFLOW_EXECUTABLE;
assert(exe,'ARCHFLOW_EXECUTABLE is required');
const qa=path.resolve('qa');fs.mkdirSync(qa,{recursive:true});
const saved=path.join(qa,'Synthetic-Archflow-Desktop-QA.af');
const ORIGIN='http://127.0.0.1:5198';
const wait=ms=>new Promise(r=>setTimeout(r,ms));
async function until(fn,description,ms=30000){const end=Date.now()+ms;while(Date.now()<end){if(await fn())return;await wait(200);}throw new Error('Timed out: '+description);}
async function start(){
  const app=await electron.launch({executablePath:exe,args:[],timeout:120000});
  const page=await app.firstWindow({timeout:120000});
  const external=[];
  page.on('request',r=>{const u=new URL(r.url());if(['http:','https:','ws:','wss:'].includes(u.protocol)&&u.hostname!=='127.0.0.1')external.push(r.url());});
  page.on('pageerror',e=>console.error('PAGE ERROR',e.message));
  await page.addInitScript(()=>{
    localStorage.setItem('lapin.prefs',JSON.stringify({flowChosen:true}));
    Object.defineProperty(window,'showOpenFilePicker',{value:undefined,configurable:true});
    Object.defineProperty(window,'showSaveFilePicker',{value:undefined,configurable:true});
  });
  await page.reload({waitUntil:'domcontentloaded',timeout:120000});
  await page.getByText('Engine ready',{exact:true}).waitFor({timeout:120000});
  return {app,page,external};
}
async function bridge(app,page,mode){
  const resources=await app.evaluate(({app})=>app.isPackaged?process.resourcesPath:app.getAppPath());
  const packaged=path.join(resources,'web','archflow-ai-bridge.mjs');
  const script=fs.existsSync(packaged)?packaged:path.join(resources,'runtime','web','archflow-ai-bridge.mjs');
  const child=spawn(process.execPath,[script,'--origin',ORIGIN,'--port','47949'],{stdio:['pipe','pipe','pipe']});
  const rl=createInterface({input:child.stdout});let seq=0;const pending=new Map();
  child.stderr.on('data',b=>console.error(String(b)));
  rl.on('line',l=>{try{const r=JSON.parse(l);if(pending.has(r.id)){pending.get(r.id)(r);pending.delete(r.id);}}catch{}});
  const rpc=(method,params={})=>new Promise((resolve,reject)=>{const id=++seq;const timer=setTimeout(()=>reject(new Error('MCP timeout '+method)),60000);pending.set(id,r=>{clearTimeout(timer);resolve(r)});child.stdin.write(JSON.stringify({jsonrpc:'2.0',id,method,params})+'\n');});
  const tool=async(name,args={})=>{const r=await rpc('tools/call',{name,arguments:args});assert.equal(r.result?.isError,false,JSON.stringify(r).slice(0,1000));return JSON.parse(r.result.content[0].text);};
  await rpc('initialize',{protocolVersion:'2025-06-18'});
  const pairing=await tool('archflow_connect');
  await page.getByRole('button',{name:'AI Connect',exact:true}).click({timeout:120000});
  assert.equal(await page.getByText('ChatGPT directly',{exact:true}).count(),0,'Personal/direct connection must be absent');
  await page.getByLabel('Temporary pairing code').fill(pairing.code);
  await page.getByRole('radio',{name:mode==='review'?/Reviewed edits/:/Read only/}).last().check();
  await page.getByRole('button',{name:'Connect project',exact:true}).click();
  await page.getByText('Connected to your project',{exact:true}).waitFor({timeout:40000});
  await page.getByRole('button',{name:'Continue drawing'}).click();
  return {tool,stop:()=>{child.stdin.end();child.kill();}};
}
async function controls(page){
  await page.getByText('Construction',{exact:true}).first().click({timeout:60000});
  const expand=page.getByRole('button',{name:'Expand Estimate panel',exact:true});
  if(await expand.isVisible())await expand.click();
  await page.getByRole('button',{name:'Project controls',exact:true}).click({timeout:60000});
  const panel=page.getByTestId('project-controls');
  await panel.waitFor({timeout:60000});
  return panel;
}
let run, connection;
try {
  run=await start();
  await run.page.getByRole('button',{name:'New project',exact:true}).first().click({timeout:120000});
  connection=await bridge(run.app,run.page,'review');
  const overview=await connection.tool('archflow_overview');
  const storey=overview.storeys.find(s=>/ground floor/i.test(s.name))??overview.storeys[0];
  assert(storey?.id,'No default storey');
  const change=connection.tool('archflow_request_edit',{title:'Synthetic QA wall',steps:[{command:'architecture.addWall',args:{storeyId:storey.id,x1:0,y1:0,x2:4,y2:0,height:3}}]});
  await run.page.getByRole('button',{name:'AI Connect – review edit'}).click({timeout:40000});
  await run.page.getByText('Review proposed changes',{exact:true}).waitFor({timeout:40000});
  await run.page.getByRole('button',{name:'Approve and apply'}).click();
  assert.equal((await change).applied,true,'Model creation failed');
  await run.page.getByRole('button',{name:'Close',exact:true}).last().click();
  assert.equal((await connection.tool('archflow_elements',{ifcClass:'IfcWall'})).total,1);
  // Verify the public package is the exact approved 1.2 runtime and use its new UI.
  const info=await run.page.evaluate(async()=>await (await fetch('/desktop-runtime-manifest.json')).json());
  assert.equal(info.version,'1.2.0');
  assert.equal(info.webSourceCommit,'87f690927b2300660c4b8da7c2f8e8aa45f13db2');
  let panel=await controls(run.page);
  await panel.getByRole('button',{name:'Create KES estimate',exact:true}).click({timeout:60000});
  await run.page.getByText('Project controls',{exact:true}).last().click({timeout:60000});
  panel=run.page.getByTestId('project-controls');
  await panel.getByText('Direct estimate',{exact:true}).waitFor({timeout:60000});
  assert.match(await panel.innerText(),/KES/);
  await panel.getByRole('button',{name:'Generate schedule',exact:true}).click({timeout:60000});
  await run.page.getByRole('dialog').getByRole('button',{name:'Apply',exact:true}).click({timeout:60000});
  if(!await panel.isVisible())await run.page.getByText('Project controls',{exact:true}).last().click({timeout:60000});
  await panel.getByLabel('Construction reporting date',{exact:true}).fill('2027-01-05',{timeout:60000});
  await until(async()=>(await panel.getByLabel('Construction reporting date',{exact:true}).inputValue())==='2027-01-05','reporting date');
  await run.page.screenshot({path:path.join(qa,'controls.png')});
  // Test actual local file download through the packaged Electron session.
  await run.app.evaluate(({session},file)=>{
    globalThis.__qaDownloadStatus='pending';
    session.defaultSession.once('will-download',(_event,item)=>{
      item.setSavePath(file);
      item.once('done',(_event,state)=>globalThis.__qaDownloadStatus=state);
    });
  },saved);
  await run.page.getByRole('button',{name:'Save',exact:true}).click();
  const save=run.page.getByRole('dialog',{name:'Save as…'});
  await save.waitFor({timeout:40000});
  await save.getByRole('textbox').first().fill(path.basename(saved));
  await save.getByRole('button',{name:'OK',exact:true}).click();
  await until(async()=>await run.app.evaluate(()=>globalThis.__qaDownloadStatus)==='completed','AF download',60000);
  assert.equal(fs.readFileSync(saved).subarray(0,2).toString(),'PK');
  await run.page.screenshot({path:path.join(qa,'model.png')});
  assert.equal(run.external.length,0,'External page requests: '+run.external.join(','));
  connection.stop();connection=null;
  await run.app.close();run=null;
  await wait(400);
  run=await start();
  const fileChooser=run.page.waitForEvent('filechooser',{timeout:60000});
  await run.page.getByRole('button',{name:'Open project…',exact:true}).first().click({timeout:60000});
  await (await fileChooser).setFiles(saved);
  connection=await bridge(run.app,run.page,'read');
  assert.equal((await connection.tool('archflow_elements',{ifcClass:'IfcWall'})).total,1,'Reopened geometry lost');
  panel=await controls(run.page);
  await panel.getByText('Direct estimate',{exact:true}).waitFor({timeout:60000});
  assert.match(await panel.innerText(),/KES/);
  assert.equal(await panel.getByLabel('Construction reporting date',{exact:true}).inputValue(),'2027-01-05');
  assert.equal(run.external.length,0,'External page requests: '+run.external.join(','));
  console.log('PASS standalone installed desktop: created one real native wall with reviewed edit, saved AF, restarted app, reopened AF, read model via paired localhost MCP, KES estimate and 4D reporting date preserved, zero external browser requests.');
} finally {
  connection?.stop();
  await run?.app.close();
}

