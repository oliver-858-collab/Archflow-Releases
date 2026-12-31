/* Platform smoke through the installed/mounted desktop app, with new synthetic work only. */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import {spawn,execFileSync} from 'node:child_process';
import {createInterface} from 'node:readline';
import {_electron as electron} from 'playwright-core';
const exe=process.env.ARCHFLOW_EXECUTABLE;
const bundledNode=process.env.ARCHFLOW_NODE;
const bundledBridge=process.env.ARCHFLOW_BRIDGE;
assert(bundledNode&&bundledBridge,'Both installed runtime and bridge paths required');
assert.equal(execFileSync(bundledNode,['--version'],{encoding:'utf8'}).trim(),'v22.24.0');
assert(exe,'ARCHFLOW_EXECUTABLE is required');
const qa=path.resolve(process.env.ARCHFLOW_QA_DIR||'qa');fs.mkdirSync(qa,{recursive:true});
let saved=path.join(qa,'Synthetic-Archflow-Desktop-QA.af');
const ORIGIN='http://127.0.0.1:5198';
const wait=ms=>new Promise(r=>setTimeout(r,ms));
async function nativeFileDialog(action,kind,file,app){
  assert.equal(kind,'save');
  const click=action();
  // Interact with the actual OS Save As panel; the Chromium file API and
  // Electron's permission checks remain unchanged.
  const pid=app.process().pid;
  const helper=path.resolve(process.cwd(),process.platform==='win32'?'native-picker-windows.ps1':'native-picker-macos.applescript');
  const command=process.platform==='win32'?'powershell.exe':'osascript';
  const args=process.platform==='win32'?['-NoLogo','-NoProfile','-File',helper,'-ProcessId',String(pid),'-FilePath',file]:[helper,String(pid),path.dirname(file),path.basename(file,'.af')];
  const picker=new Promise((resolve,reject)=>{
    const child=spawn(command,args,{stdio:['ignore','inherit','inherit']});children.add(child);
    const timer=setTimeout(()=>{child.kill();reject(Error('Native picker helper timed out'));},65000);
    child.on('error',e=>{clearTimeout(timer);children.delete(child);reject(e);});
    child.on('exit',code=>{clearTimeout(timer);children.delete(child);if(code===0)resolve();else reject(Error('Native picker helper failed: '+code));});
  });
  await Promise.all([click,picker]);
}
const apps=new Set(),children=new Set();
let currentPage,lastStage='initialization';
function stage(v){lastStage=v;console.log('QA stage:',v);}
function hardStop(){for(const child of children){try{child.kill('SIGKILL');}catch{}}for(const app of apps){try{app.process().kill('SIGKILL');}catch{}}}
const watchdog=setTimeout(()=>{console.error('QA absolute timeout at',lastStage);hardStop();process.exit(1);},10*60*1000);
async function closeApp(app){
  if(!app)return;
  let timer; try{await Promise.race([app.close(),new Promise((_,reject)=>timer=setTimeout(()=>reject(Error('Electron close timeout')),12000))]);}
  catch(e){try{app.process().kill('SIGKILL');}catch{};throw e;}
  finally{clearTimeout(timer);apps.delete(app);}
}
async function quitSavedApp(app){
  const pid=app.process();
  const exited=new Promise(resolve=>pid.once('exit',resolve));
  // A clean app quit, after the downloaded file is confirmed. A synthetic QA window
  // may still show the browser's beforeunload confirmation due to download fallback.
  await app.evaluate(({app,BrowserWindow})=>{setTimeout(()=>{for(const w of BrowserWindow.getAllWindows())w.destroy();app.quit();},0)});
  await Promise.race([exited,wait(15000).then(()=>{if(pid.exitCode===null)throw Error('Installed app did not quit after save');})]);
  apps.delete(app);
}
async function failureEvidence(e){
  console.error('QA failure at',lastStage, e?.stack||e);
  if(currentPage)try{console.log('QA visible UI:',(await currentPage.locator('body').innerText({timeout:5000})).slice(-12000));await currentPage.screenshot({path:path.join(qa,'failure.png'),timeout:5000});}catch{}
  if(fs.existsSync(path.join(qa,'native-picker.png')))fs.copyFileSync(path.join(qa,'native-picker.png'),path.join(qa,'failure.png'));
}
async function until(fn,description,ms=30000){const end=Date.now()+ms;while(Date.now()<end){if(await fn())return;await wait(200);}throw new Error('Timed out: '+description);}
async function start(){
  stage('launch installed Electron');
  const env={...process.env,ARCHFLOW_QA_FILE_PERMISSION:'1'};delete env.ELECTRON_RUN_AS_NODE;delete env.NODE_OPTIONS;delete env.NODE_PATH;
  const app=await electron.launch({executablePath:exe,args:[],env,timeout:60000}); apps.add(app);
  app.process().stdout?.on('data', b=>console.log('Electron:',String(b)));
  app.process().stderr?.on('data', b=>{if(String(b).includes('File-system check'))console.log('Electron:',String(b))});
  stage('Electron launched; wait for window');
  const page=await app.firstWindow({timeout:60000}); currentPage=page; page.setDefaultTimeout(30000);
  stage('window open; reload for QA startup settings');
  const external=[];
  page.on('request',r=>{const u=new URL(r.url());if(['http:','https:','ws:','wss:'].includes(u.protocol)&&u.hostname!=='127.0.0.1')external.push(r.url());});
  page.on('pageerror',e=>console.error('PAGE ERROR',e.message));
  await page.addInitScript(()=>{
    localStorage.setItem('lapin.prefs',JSON.stringify({flowChosen:true}));

  });
  await page.reload({waitUntil:'domcontentloaded',timeout:60000}); stage('reloaded; wait for BIM engine');
  await page.getByText('Engine ready',{exact:true}).waitFor({timeout:120000});
  stage('engine ready'); return {app,page,external};
}
async function bridge(app,page,mode){
  stage('locate local bridge');
  const resources=await app.evaluate(({app})=>app.isPackaged?process.resourcesPath:app.getAppPath());
  const expectedNode=path.join(resources,'node','bin',process.platform==='win32'?'node.exe':'node');
  assert.equal(fs.realpathSync(bundledNode),fs.realpathSync(expectedNode),'Must use application-bundled Node');
  const expectedBridge=path.join(resources,'desktop-bridge.mjs');
  assert.equal(fs.realpathSync(bundledBridge),fs.realpathSync(expectedBridge),'Must use packaged bridge');
  const child=spawn(bundledNode,[bundledBridge,'--port','47949'],{stdio:['pipe','pipe','pipe']});
  children.add(child); child.once('exit',()=>children.delete(child));
  const rl=createInterface({input:child.stdout});let seq=0;const pending=new Map();
  child.stderr.on('data',b=>console.error(String(b)));
  rl.on('line',l=>{try{const r=JSON.parse(l);if(pending.has(r.id)){pending.get(r.id)(r);pending.delete(r.id);}}catch{}});
  const rpc=(method,params={})=>new Promise((resolve,reject)=>{const id=++seq;const timer=setTimeout(()=>reject(new Error('MCP timeout '+method)),60000);pending.set(id,r=>{clearTimeout(timer);resolve(r)});child.stdin.write(JSON.stringify({jsonrpc:'2.0',id,method,params})+'\n');});
  const tool=async(name,args={})=>{const r=await rpc('tools/call',{name,arguments:args});assert.equal(r.result?.isError,false,JSON.stringify(r).slice(0,1000));return JSON.parse(r.result.content[0].text);};
  stage('initialize local bridge');
  await rpc('initialize',{protocolVersion:'2025-06-18'});
  const pairing=await tool('archflow_connect'); stage('pair local bridge in app');
  await page.getByRole('button',{name:'AI Connect',exact:true}).click({timeout:120000});
  assert.equal(await page.getByText('ChatGPT directly',{exact:true}).count(),0,'Personal/direct connection must be absent');
  await page.getByLabel('Temporary pairing code').fill(pairing.code);
  await page.getByRole('radio',{name:mode==='review'?/Reviewed edits/:/Read only/}).last().check();
  await page.getByRole('button',{name:'Connect project',exact:true}).click();
  await page.getByText('Connected to your project',{exact:true}).waitFor({timeout:40000});
  await page.getByRole('button',{name:'Continue drawing'}).click();
  stage('local pairing complete'); return {tool,stop:()=>{child.stdin.end();child.kill();children.delete(child);}};
}
async function controls(page){
  const existing=page.getByTestId('project-controls');
  if(await existing.isVisible()){await existing.getByRole('heading',{name:'4D · Construction programme'}).waitFor({timeout:60000});return existing;}
  const tab = page.locator('button[data-tab="construction"]');
  if(await tab.isVisible()) await tab.click({timeout:60000});
  else {
    // The responsive ribbon collapses non-priority tabs under More on smaller displays.
    await page.getByTestId('tabs-more').click({timeout:60000});
    await page.getByRole('menuitem',{name:'Construction',exact:true}).click({timeout:60000});
    await tab.waitFor({timeout:60000});
  }
  const expand=page.getByRole('button',{name:'Expand Estimate panel',exact:true});
  if(await expand.isVisible())await expand.click();
  await page.getByRole('button',{name:'Project controls',exact:true}).click({timeout:60000});
  const panel=page.getByTestId('project-controls');
  await panel.waitFor({timeout:60000});
  await panel.getByRole('heading',{name:'4D · Construction programme'}).waitFor({timeout:60000});
  return panel;
}
let run, connection;
try {
  run=await start();
  stage('create new project');
  await run.page.getByRole('button',{name:'New project',exact:true}).first().click({timeout:120000});
  connection=await bridge(run.app,run.page,'review');
  stage('create reviewed model wall');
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
  stage('select a local split-glTF asset folder and drop a reference into the model');
  const assetFolder=path.join(qa,'QA-Local-Assets');
  fs.mkdirSync(path.join(assetFolder,'Furniture'),{recursive:true});
  const binary=Buffer.alloc(42);
  [0,0,0,1,0,0,0,0,-1].forEach((x,i)=>binary.writeFloatLE(x,i*4));
  [0,1,2].forEach((x,i)=>binary.writeUInt16LE(x,36+i*2));
  fs.writeFileSync(path.join(assetFolder,'Furniture','triangle.bin'),binary);
  fs.writeFileSync(path.join(assetFolder,'Furniture','QA-Asset.gltf'),JSON.stringify({asset:{version:'2.0'},buffers:[{uri:'triangle.bin',byteLength:42}],bufferViews:[{buffer:0,byteLength:36},{buffer:0,byteOffset:36,byteLength:6}],accessors:[{bufferView:0,componentType:5126,count:3,type:'VEC3'},{bufferView:1,componentType:5123,count:3,type:'SCALAR'}],meshes:[{primitives:[{attributes:{POSITION:0},indices:1}]}],nodes:[{mesh:0}],scenes:[{nodes:[0]}],scene:0}));
  await run.page.locator('.view-tab').filter({hasText:/^Plan/}).first().click();
  const modelPlan=run.page.getByTestId('plan');await modelPlan.waitFor({timeout:30000});
  await run.page.getByRole('tab',{name:'Library',exact:true}).click();
  await run.page.getByRole('tab',{name:'My asset folder',exact:true}).click();
  const lib=run.page.getByTestId('folder-asset-browser');
  await lib.locator('input[type=file]').setInputFiles(assetFolder);
  const row=lib.locator('[data-asset]').filter({hasText:'QA-Asset.gltf'});await row.waitFor({timeout:30000});
  const planBox=await modelPlan.boundingBox();assert(planBox);
  await row.dragTo(modelPlan,{sourcePosition:{x:10,y:10},targetPosition:{x:Math.round(planBox.width*.7),y:Math.round(planBox.height*.65)}});
  const importBox=run.page.getByRole('dialog',{name:'Import QA-Asset.glb'});await importBox.waitFor({timeout:30000});
  await importBox.getByRole('button',{name:'OK',exact:true}).click();
  await run.page.getByText(/Imported QA-Asset.glb: 1 reference, 1 triangles/).waitFor({timeout:60000});
  assert.equal((await connection.tool('archflow_elements',{ifcClass:'IfcBuildingElementProxy'})).total,1,'Imported mesh is missing from the native model');
  await run.page.getByRole('tab',{name:'Project',exact:true}).click();
  stage('verify configured one-minute recovery checkpoint');
  await run.page.getByRole('button',{name:'File',exact:true}).click();
  await run.page.getByRole('menuitem',{name:/Preferences/}).click();
  const recoveryInterval=run.page.locator('[data-field=prefs-autosave]');await recoveryInterval.waitFor({timeout:30000});
  await recoveryInterval.selectOption('1');assert.equal(await recoveryInterval.inputValue(),'1');
  await run.page.keyboard.press('Escape');
  await run.page.getByText('Local recovery copy saved.',{exact:true}).waitFor({timeout:105000});
  console.log('PASS installed local folder split glTF and timed recovery checkpoint');

  // Verify the public package is the exact approved 1.2 runtime and use its new UI.
  const info=await run.page.evaluate(async()=>await (await fetch('/desktop-runtime-manifest.json')).json());
  assert.equal(info.version,'1.5.1');
  assert.equal(await run.app.evaluate(({app})=>app.getVersion()),'1.5.1');
  assert.equal(info.webSourceCommit,'0e13f433f5095363c2f94e4e2e148b39a0266089');
  assert.equal(info.engineVersion,'1.5.0');
  assert.equal(info.engineSourceCommit,'686c53ebc551c4ef02c6a3af0b5ee22897870055');
  stage('verify installed Archflow version and automatic asset display preference');
  await run.page.locator('.help-menu > button').click();
  await run.page.getByRole('menuitem',{name:'About Archflow…'}).click();
  let about=run.page.getByRole('dialog',{name:'About Archflow'});
  await about.getByText('1.5.1',{exact:true}).waitFor({timeout:30000});
  await about.getByText('Geometry engine 1.5.0',{exact:true}).waitFor({timeout:30000});
  await about.getByRole('button',{name:'Close',exact:true}).click();
  const viewTab=run.page.locator('button[data-tab="view"]');
  if(await viewTab.isVisible())await viewTab.click();else{
    await run.page.getByTestId('tabs-more').click();await run.page.getByRole('menuitem',{name:'View',exact:true}).click();
  }
  const qualityTool=run.page.locator('[data-tip-tool="view.displayQuality"]').filter({visible:true}).first();
  if(await qualityTool.isVisible())await qualityTool.click({timeout:30000});
  else {
    // Narrow ribbon on Windows CI hides the tool in a collapsed group.
    // The same real dialog is explicitly exposed from Preferences > Appearance.
    await run.page.getByRole('button',{name:'File',exact:true}).click();
    await run.page.getByRole('menuitem',{name:/Preferences/}).click();
    await run.page.locator('.prefs-nav').getByRole('button',{name:'Appearance',exact:true}).click();
    await run.page.locator('[data-pref="display-quality"] button').click();
  }
  const toggle=run.page.getByLabel('Automatically simplify heavy asset display');
  await toggle.waitFor({timeout:30000});assert(await toggle.isChecked(),'Smart assets should default on');
  await toggle.uncheck();assert.equal(await run.page.evaluate(()=>localStorage.getItem('archflow.smartAssetDisplay')),'off');
  await toggle.check();assert.equal(await run.page.evaluate(()=>localStorage.getItem('archflow.smartAssetDisplay')),'on');
  await run.page.screenshot({path:path.join(qa,'smart-assets.png')});
  await run.page.getByRole('dialog',{name:'Display quality'}).getByRole('button',{name:'Close',exact:true}).last().click();
  console.log('PASS installed application 1.5.1, geometry engine 1.5.0 and smart asset setting');
  stage('verify runtime and open construction controls');
  let panel=await controls(run.page);
  stage('create KES estimate');
  await panel.getByRole('button',{name:'Create KES estimate',exact:true}).click({timeout:60000});
  await panel.waitFor({state:'hidden',timeout:60000});
  panel=await controls(run.page);
  await panel.getByText('Direct estimate',{exact:true}).waitFor({timeout:60000});
  assert.match(await panel.innerText(),/KES/);
  stage('generate 4D schedule and reporting date');
  await panel.getByRole('button',{name:'Generate schedule',exact:true}).click({timeout:60000});
  const gen=run.page.getByRole('dialog');
  await gen.locator('[data-field=gen-summary]').waitFor({timeout:60000});
  await gen.getByRole('button',{name:'Apply',exact:true}).click({timeout:60000});
  await gen.waitFor({state:'hidden',timeout:60000});
  panel=await controls(run.page);
  await panel.getByLabel('Construction reporting date',{exact:true}).fill('2027-01-05',{timeout:60000});
  await until(async()=>(await panel.getByLabel('Construction reporting date',{exact:true}).inputValue())==='2027-01-05','reporting date');
  await run.page.screenshot({path:path.join(qa,'controls.png')});
  stage('save native project using real system picker');
  assert.equal(await run.page.evaluate(()=>typeof window.showSaveFilePicker),'function','Native save picker hidden');
  assert.equal(await run.page.evaluate(()=>typeof window.showOpenFilePicker),'function','Native open picker hidden');
  const closeControls=panel.getByRole('button',{name:'Close',exact:true});
  if(await closeControls.isVisible())await closeControls.click();
  await nativeFileDialog(()=>run.page.getByRole('button',{name:'Save',exact:true}).filter({visible:true}).first().click(),'save',saved,run.app);
  await until(()=>{
    if(fs.existsSync(saved)&&fs.statSync(saved).size>1000)return true;
    if(process.platform==='darwin'){
      // NSPanel can use its last/default folder even when Go To Folder doesn't
      // advance. Verify the exact selected filename in the clean runner's
      // normal save destinations, rather than creating or substituting a file.
      const dirs=[qa,process.cwd(),os.homedir(),...['Documents','Downloads','Desktop'].map(x=>path.join(os.homedir(),x))];
      const candidates=[...new Set(dirs.map(dir=>path.join(dir,path.basename(saved))))].filter(f=>fs.existsSync(f)&&fs.statSync(f).isFile()&&fs.statSync(f).size>1000&&fs.readFileSync(f).subarray(0,2).toString()==='PK');
      if(candidates.length>1)throw Error('Ambiguous native save paths: '+candidates.join(', '));
      if(candidates.length===1){saved=candidates[0];console.log('Actual system-picker path:',saved);return true;}
    }
    return false;
  },'native AF write at selected path',60000);
  assert.equal(fs.readFileSync(saved).subarray(0,2).toString(),'PK');
  console.log('Native project file confirmed, bytes:',fs.statSync(saved).size);
  const original=fs.readFileSync(saved);
  panel=await controls(run.page);
  await panel.getByLabel('Construction reporting date',{exact:true}).fill('2027-01-06',{timeout:60000});
  await panel.getByLabel('Construction reporting date',{exact:true}).press('Tab');
  assert.equal(await panel.getByLabel('Construction reporting date',{exact:true}).inputValue(),'2027-01-06');
  // Project controls is a split view, not a modal. Focus the existing model
  // Plan pane to exit the date field before invoking the actual Save button.
  await run.page.locator('.view-tab').filter({hasText:/^Plan/}).first().click();
  const saveButton=run.page.getByRole('button',{name:'Save',exact:true}).filter({visible:true}).first();
  await saveButton.focus();
  console.log('Save-button focus:',await run.page.evaluate(()=>({tag:document.activeElement?.tagName,title:document.activeElement?.getAttribute('title')})));
  await saveButton.click();
  await until(()=>!fs.readFileSync(saved).equals(original),'overwrite existing native handle',60000);
  console.log('PASS actual native Save As and subsequent Save overwrite');
  await run.page.screenshot({path:path.join(qa,'model.png')});
  assert.equal(run.external.length,0,'External page requests: '+run.external.join(','));
  connection.stop();connection=null;
  fs.renameSync(assetFolder,assetFolder+'.relocated');
  stage('close and restart installed application after relocating the source asset folder');
  await quitSavedApp(run.app);run=null;currentPage=null;
  await wait(400);
  run=await start();
  stage('reopen saved native project');
  // Exercise the user's real Recent Projects card after restarting; it must
  // reopen the native .af through the persisted desktop file handle.
  await run.page.getByTestId('recent-project-card').filter({hasText:'Synthetic-Archflow-Desktop-QA'}).first().click({timeout:60000});
  await run.page.getByRole('button',{name:'AI Connect',exact:true}).waitFor({timeout:30000});
  console.log('PASS native handle reopened from actual Recent Projects card');
  connection=await bridge(run.app,run.page,'read');
  assert.equal((await connection.tool('archflow_elements',{ifcClass:'IfcWall'})).total,1,'Reopened geometry lost');
  assert.equal((await connection.tool('archflow_elements',{ifcClass:'IfcBuildingElementProxy'})).total,1,'Imported reference did not survive source-folder relocation and reopen');
  stage('verify saved KES estimate and reporting date');
  panel=await controls(run.page);
  await panel.getByText('Direct estimate',{exact:true}).waitFor({timeout:60000});
  assert.match(await panel.innerText(),/KES/);
  assert.equal(await panel.getByLabel('Construction reporting date',{exact:true}).inputValue(),'2027-01-06');
  assert.equal(run.external.length,0,'External page requests: '+run.external.join(','));
  connection.stop();connection=null;await quitSavedApp(run.app);run=null;currentPage=null;
  console.log('PASS 1.5.1 bundled Node / installed desktop: created one real native wall and imported split glTF from local folder, timed autosave checkpoint, saved AF via actual native dialog, overwrote same AF, restarted app, reopened AF, read model via paired localhost MCP, KES estimate and 4D reporting date preserved, zero external browser requests.');
} catch(e) {
  await failureEvidence(e);
  process.exitCode=1;
} finally {
  try{connection?.stop();for(const child of children)child.kill();for(const app of [...apps])await closeApp(app);}
  catch(e){console.error('QA cleanup failure',e);process.exitCode=1;}
  finally{hardStop();clearTimeout(watchdog);}
}
// Force the QA runner to return even if a failed connection leaves an internal handle open.
process.exit(process.exitCode||0);


