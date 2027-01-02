/* Public synthetic acceptance only: no user data, test-only isolated profile. */
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync, readFileSync, existsSync, statSync, mkdirSync, realpathSync, rmSync} from 'node:fs';
import {join, resolve} from 'node:path';
import {tmpdir} from 'node:os';
import {_electron as electron} from 'playwright-core';
const EXE = '/opt/Archflow/archflow';
const expectedCommit='d8bff2d3fa4fcc784c90ca5952d56d175e67430a';
const work=mkdtempSync(join(tmpdir(),'archflow-v2-ci-'));
const profile=join(work,'profile'); mkdirSync(profile);
const save=join(work,'Archflow-2-synthetic.af');
const evidence=resolve(process.env.ARCHFLOW_QA_DIR||'qa-linux'); mkdirSync(evidence,{recursive:true});
const env={...process.env,XDG_CONFIG_HOME:profile,XDG_CACHE_HOME:join(work,'cache'),XDG_DATA_HOME:join(work,'data')};
for(const variable of ['ELECTRON_RUN_AS_NODE','NODE_OPTIONS','NODE_PATH'])delete env[variable];
const wait=ms=>new Promise(r=>setTimeout(r,ms));
const xdotool=(...args)=>execFileSync('xdotool',args,{encoding:'utf8'}).trim();
async function until(fn,reason,ms=45000){
  const deadline=Date.now()+ms;
  while(Date.now()<deadline){if(await fn())return;await wait(250);}
  throw new Error('Timed out: '+reason);
}
function saveDialogWindows(){
  try{return xdotool('search','--onlyvisible','--name','^(Save|Choose|Select)').split(/\s+/).filter(Boolean).filter(id=>!/^Archflow.*Offline Preview/i.test(xdotool('getwindowname',id)));}
  catch{return [];}
}
async function selectNativeSave(action){
  const pending=action();
  let chooser;
  await until(()=>{chooser=saveDialogWindows()[0];return chooser;},'real GTK Save As');
  console.log('Native GTK dialog:',xdotool('getwindowname',chooser));
  xdotool('windowfocus','--sync',chooser);await wait(350);
  xdotool('key','ctrl+a');xdotool('type','--clearmodifiers','--delay','15',save);await wait(400);xdotool('key','Return');await wait(1000);
  if(saveDialogWindows().includes(chooser)){xdotool('windowfocus','--sync',chooser);xdotool('key','alt+s');await wait(800);}
  if(saveDialogWindows().includes(chooser)){xdotool('key','Return');await wait(700);}
  await until(()=>!saveDialogWindows().includes(chooser),'native Save As accepted');
  await pending;
  await until(()=>existsSync(save)&&statSync(save).size>1000,'saved native AF exists',60000);
}
let app,page;const external=[],errors=[];
async function start(){
  // Use the real installed binary with sandbox enabled. The runner provides Xvfb, AppArmor, and X11 display.
  app=await electron.launch({executablePath:EXE,args:['--user-data-dir='+profile],env,timeout:60000});
  const identity=await app.evaluate(({app})=>({packaged:app.isPackaged,version:app.getVersion(),resources:process.resourcesPath,electron:process.versions.electron}));
  assert.deepEqual(identity,{packaged:true,version:'2.0.0',resources:'/opt/Archflow/resources',electron:'45.8.2'});
  page=await app.firstWindow({timeout:60000});page.setDefaultTimeout(45000);
  page.on('pageerror',e=>errors.push(e.message));
  page.on('request',request=>{const u=new URL(request.url());if(['http:','https:','ws:','wss:'].includes(u.protocol)&&u.hostname!=='127.0.0.1')external.push(u.origin);});
  await page.getByText('Engine ready',{exact:true}).waitFor({timeout:120000});
  await page.waitForFunction(()=>localStorage.getItem('lapin.starting')===null,undefined,{timeout:90000});
  const manifest=await page.evaluate(async()=>await(await fetch('/desktop-runtime-manifest.json')).json());
  assert.equal(manifest.version,'2.0.0');assert.equal(manifest.engineVersion,'2.0.0');
  assert.equal(manifest.webSourceCommit,expectedCommit);assert.equal(manifest.engineSourceCommit,expectedCommit);assert.equal(manifest.files.length,784);
  // Set only the welcome flow preference in the isolated profile. Never stub an engine, file picker, or file API.
  await page.evaluate(()=>localStorage.setItem('lapin.prefs',JSON.stringify({flowChosen:true})));
  await page.reload();await page.getByText('Engine ready',{exact:true}).waitFor({timeout:120000});
  await page.waitForFunction(()=>localStorage.getItem('lapin.starting')===null,undefined,{timeout:90000});
}
async function drawWall(shift){
  await page.locator('.view-tab').filter({hasText:/^Plan/}).first().click();
  const plan=page.locator('.plan-svg');await plan.waitFor(); const box=await plan.boundingBox();assert(box);
  await page.getByRole('button',{name:'Architecture',exact:true}).click();
  await page.locator('[data-tip-tool="architecture.wall"]').first().click();
  const cy=box.y+box.height/2+shift;
  await page.mouse.click(box.x+box.width/2-150,cy);
  await page.mouse.click(box.x+box.width/2+150,cy);
  await page.keyboard.press('Escape');await page.keyboard.press('Escape');
}
async function quit(){
  if(!app)return;
  const child=app.process();
  await app.evaluate(({app})=>{setTimeout(()=>app.quit(),0);});
  await until(()=>child.exitCode!==null||child.signalCode!==null,'normal application exit',20000);
  app=null;page=null;
}
const watchdog=setTimeout(()=>{try{app?.process().kill('SIGKILL');}catch{}process.exit(1)},10*60*1000);
try{
  assert.equal(realpathSync('/usr/bin/archflow-desktop'),'/opt/Archflow/archflow-desktop');
  assert.equal(execFileSync('/usr/bin/archflow-node',['--version'],{encoding:'utf8'}).trim(),'v22.24.0');
  await start();
  await page.getByRole('button',{name:'New project',exact:true}).first().click({timeout:90000});
  await drawWall(-70);
  // 1 element may be rendered as singular or plural.
  await page.getByText(/^1 elements?$/).waitFor({timeout:60000});
  await selectNativeSave(()=>page.getByRole('button',{name:'Save',exact:true}).filter({visible:true}).first().click({timeout:90000}));
  await page.waitForFunction(()=>!document.querySelector('.status-file')?.textContent.includes('unsaved'),undefined,{timeout:60000});
  const baseline=readFileSync(save);assert(baseline.length>1000);
  await drawWall(70);
  await page.getByText('2 elements',{exact:true}).waitFor({timeout:60000});
  await page.getByRole('button',{name:'Save',exact:true}).filter({visible:true}).first().click();
  await until(()=>!readFileSync(save).equals(baseline),'native FileSystemAccess overwrite',60000);
  await page.waitForFunction(()=>!document.querySelector('.status-file')?.textContent.includes('unsaved'),undefined,{timeout:60000});
  const committed=readFileSync(save);assert(committed.length>1000);
  await page.screenshot({path:join(evidence,'linux-2.0-saved.png')});
  await quit();await wait(400);await start();
  await page.getByTestId('recent-project-card').filter({hasText:'Archflow-2-synthetic'}).first().click({timeout:60000});
  await page.getByText('2 elements',{exact:true}).waitFor({timeout:60000});
  assert(readFileSync(save).equals(committed),'Reopen changed saved bytes');
  await page.screenshot({path:join(evidence,'linux-2.0-reopened.png')});
  assert.deepEqual(external,[],'External renderer traffic');assert.deepEqual(errors,[],'Uncaught renderer errors');
  await quit();
  console.log('PASS installed Linux x64: app+engine+bundled runtime identity, one real wall, native GTK Save As, second wall, overwrite existing AF, clean restart, two elements from Recent Projects, zero external renderer requests.');
}catch(e){
  console.error(e.stack||e); if(page)await page.screenshot({path:join(evidence,'linux-failure.png')}).catch(()=>{});process.exitCode=1;
}finally{
  clearTimeout(watchdog);if(app){try{app.process().kill('SIGKILL');}catch{}}
  rmSync(work,{recursive:true,force:true});
}
