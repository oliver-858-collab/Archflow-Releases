# Public inputs only. Run strictly in an ephemeral, standard GitHub-hosted Windows x64 runner.
# Build and exercise an actual NSIS install. Do not publish or dispatch from this script.
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows' -or $env:RUNNER_ARCH -ne 'X64') {
  throw 'Run only in an isolated GitHub Actions Windows x64 runner'
}
$root=Join-Path $env:RUNNER_TEMP 'af20w'
if(Test-Path $root){throw 'Fresh runner directory required'}
New-Item -ItemType Directory -Path $root | Out-Null
Set-Location $root
$baseUrl='https://github.com/oliver-858-collab/Archflow-Releases/releases/download'
$raw='https://raw.githubusercontent.com/oliver-858-collab/Archflow-Releases/0661a0fd7cde32fec906b03214fb2d2dc6dae74d/desktop-preview'
$oldName='Archflow-1.5.3-Offline-Preview-Windows-x64-Setup.exe'
$runtimeName='Archflow-2.0.0-Offline-Runtime.zip'
$newName='Archflow-2.0.0-Offline-Preview-Windows-x64-Setup.exe'
$oldSha='32577a4c42ce2984c1f608091fb1b8f427b96377e1d988c2784d9c476aaf2853'
$runtimeSha='f4c738fc1fe016e80dd5e09d5791297b5bbdfd13a82d9ac1cb70ee6e6ae74699'
function Run($File,[string[]]$ArgsList){
  & $File @ArgsList
  if($LASTEXITCODE -ne 0){throw "Command failed: $File ($LASTEXITCODE)"}
}
function Download($Url,$Dest) {
  Run 'curl.exe' @('--fail','--silent','--show-error','--retry','3','--location','--output',$Dest,$Url)
  if(!(Test-Path -LiteralPath $Dest)){throw "Download missing: $Dest"}
}
function Digest($File) { (Get-FileHash -Algorithm SHA256 -LiteralPath $File).Hash.ToLowerInvariant() }
function AssertHash($File,$Expected) { if((Digest $File) -ne $Expected){throw "SHA256 mismatch: $File"} }
function Install-Nsis($File,$Dir) {
  if(Test-Path $Dir){throw "Install target is not fresh: $Dir"}
  $p=Start-Process -FilePath $File -ArgumentList "/S /D=$Dir" -PassThru
  if(!$p.WaitForExit(240000)){ $p.Kill(); throw "Installer timed out" }
  if($p.ExitCode -ne 0){throw "Installer exit $($p.ExitCode)"}
  if(!(Test-Path (Join-Path $Dir 'Archflow.exe'))){throw "Expected actual Archflow.exe install missing: $Dir"}
}
$oldInstaller=Join-Path $root $oldName
$runtimeZip=Join-Path $root $runtimeName
Download "$baseUrl/v1.5.3-windows-x64/$oldName" $oldInstaller
AssertHash $oldInstaller $oldSha
Download "$baseUrl/runtime-v2.0.0/$runtimeName" $runtimeZip
AssertHash $runtimeZip $runtimeSha
if((Get-Item $runtimeZip).Length -ne 33350508){throw 'Runtime byte length mismatch'}
$old=Join-Path $root 'old'
Install-Nsis $oldInstaller $old
$oldResources=Join-Path $old 'resources'
$oldNode=Join-Path $oldResources 'node/bin/node.exe'
if((& $oldNode --version).Trim() -ne 'v22.24.0' -or (& $oldNode -p 'process.arch').Trim() -ne 'x64'){throw 'Prior public package Node mismatch'}
$nodeHash=Digest $oldNode
$work=Join-Path $root 'b'
New-Item -ItemType Directory -Path $work | Out-Null
Set-Location $work
foreach($n in @('package.json','package-lock.json','icons.cjs','icons.json','native-picker-windows.ps1','smoke.mjs')) {
  Download "$raw/$n" (Join-Path $work $n)
}
# Known public lockfile and CI recipe; no private checkout or new source distribution.
$env:CSC_IDENTITY_AUTO_DISCOVERY='false'
$env:PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD='1'
Run 'npm.cmd' @('ci','--no-audit','--no-fund')
Run 'node.exe' @('icons.cjs')
@'
import hashlib, json, pathlib, shutil, stat, struct, sys, zipfile
from pathlib import Path
old, work, archive = map(Path, sys.argv[1:4])
v='2.0.0'
commit='d8bff2d3fa4fcc784c90ca5952d56d175e67430a'
runtime_sha='f4c738fc1fe016e80dd5e09d5791297b5bbdfd13a82d9ac1cb70ee6e6ae74699'
old_sha='32577a4c42ce2984c1f608091fb1b8f427b96377e1d988c2784d9c476aaf2853'
def require(ok, msg):
    if not ok: raise RuntimeError(msg)
def sha(b): return hashlib.sha256(b).hexdigest()
def file_sha(f):
    with f.open('rb') as h: return hashlib.file_digest(h,'sha256').hexdigest()
def verify_tree(root, archive):
    with zipfile.ZipFile(archive) as z:
        manifest_data=z.read('desktop-runtime-manifest.json')
        m=json.loads(manifest_data)
        require(m['version']==m['engineVersion']==v and m['webSourceCommit']==m['engineSourceCommit']==commit and m['publicEdition'] is True,'manifest identity')
        expected={x['path']: x for x in m['files']}
        require(len(expected)==len(m['files'])==784,'manifest count')
        names={x.relative_to(root).as_posix() for x in root.rglob('*') if x.is_file()}
        wanted=set(expected)|{'desktop-runtime-manifest.json'}
        missing=sorted(wanted-names)
        extra=sorted(names-wanted)
        print('Runtime tree verification:',root,'expected',len(wanted),'found',len(names),'maximum path length',max(len(str(root.joinpath(*pathlib.PurePosixPath(n).parts))) for n in wanted))
        require(not missing and not extra,'missing/stale installed web files: missing='+json.dumps(missing)+' extra='+json.dumps(extra))
        require((root/'desktop-runtime-manifest.json').read_bytes()==manifest_data,'manifest bytes')
        for name,r in expected.items():
            p=root.joinpath(*pathlib.PurePosixPath(name).parts)
            require(not p.is_symlink() and p.stat().st_size==r['size'] and file_sha(p)==r['sha256'],'web mismatch '+name)
        build=json.loads((root/'archflow-build.json').read_text())
        require(build['version']==build['engineVersion']==v and build['commit']==build['engineSourceCommit']==commit and build['publicEdition'] is True,'build identity')
        require((root/'LICENSE').is_file() and (root/'THIRD-PARTY-NOTICES').is_dir(),'missing licence/credits')
    print('PASS exact 784 compiled files plus manifest and build identity')
if len(sys.argv)>4 and sys.argv[4] in ('verify','copy-web'):
    target=old/'resources'/'web'
    if sys.argv[4]=='copy-web':
        require((old/'Archflow.exe').is_file(),'unpacked application missing')
        require(not target.exists(),'unexpected preexisting unpacked runtime directory')
        source=work/'runtime'/'web'
        verify_tree(source,archive)
        target.parent.mkdir(parents=True,exist_ok=True)
        # Direct exact copy, avoiding electron-builder extraResources' filtering.
        shutil.copytree(source,target)
        print('PASS copied exact runtime directly into unpacked application')
    verify_tree(target,archive)
    sys.exit(0)
resources=old/'resources'
# Decode the tiny installed ASAR's standard Chromium pickle header; extract only explicitly allowed names.
asar=(resources/'app.asar').read_bytes()
require(0<len(asar)<4_000_000,'unsupported prior ASAR size')
a,bn,c,d=struct.unpack_from('<4I',asar)
require(a==4 and d>0 and 16+d<=8+bn<=len(asar),'bad prior ASAR header')
header=json.loads(asar[16:16+d])['files']
def member(name):
    f=header[name]
    require('offset' in f and not f.get('unpacked'),'unexpected ASAR entry '+name)
    start=8+bn+int(f['offset']);end=start+int(f['size'])
    require(8+bn<=start<=end<=len(asar),'ASAR entry bounds')
    return asar[start:end]
prev=json.loads(member('package.json'))
require(prev['version']=='1.5.3' and prev['name']=='archflow-offline-preview' and prev['main']=='main.cjs' and prev['productName']=='Archflow','prior shell identity')
common={
'asset-libraries.cjs':'d50590c9fa5ecc87e1710556c0d2afba953bd3c6b296288d074b2d41c9af6150',
'asset-library-preload.cjs':'3bb99902a0b0f73fdc7c619339afef19dddc3f232a2222322eaf7448f2e67e52',
'secure-mcp.cjs':'900d53294c17d75e44f16e40f49df14deca464a0519289d2690c520ee4cea3c1',
'desktop-bridge.mjs':'12e469003f29a4c26daaf466ffb2feda8ede78b263ce39a27016f80bcdbe3be9'}
for n in ('main.cjs','asset-libraries.cjs','asset-library-preload.cjs','secure-mcp.cjs','LICENSE','README.md'):
    data=member(n)
    if n in common: require(sha(data)==common[n],'expected verified public shell module mismatch '+n)
    (work/n).write_bytes(data)
bridge=(resources/'desktop-bridge.mjs').read_bytes()
require(sha(bridge)==common['desktop-bridge.mjs'],'bridge mismatch')
(work/'desktop-bridge.mjs').write_bytes(bridge)
# All application code here is already distributed in the hash-pinned prior public installer.
rt=work/'runtime'; web=rt/'web'
web.mkdir(parents=True,exist_ok=False)
node_dst=rt/'node'; (node_dst/'bin').mkdir(parents=True)
for n in ('bin/node.exe','LICENSE','SHASUMS256.txt'):
    shutil.copy2(resources/'node'/n,node_dst/n)
require(file_sha(archive)==runtime_sha and archive.stat().st_size==33350508,'public runtime ZIP digest')
with zipfile.ZipFile(archive) as z:
    seen=set()
    require(len(z.infolist())==785,'unexpected archive entries')
    for f in z.infolist():
        p=pathlib.PurePosixPath(f.filename)
        key=f.filename.casefold()
        require(key not in seen and not p.is_absolute() and not any(x.startswith('.') or ':' in x or '\\' in x for x in p.parts) and not f.is_dir() and not stat.S_ISLNK(f.external_attr>>16),'unsafe runtime entry')
        seen.add(key)
        dst=web.joinpath(*p.parts);dst.parent.mkdir(parents=True,exist_ok=True)
        with z.open(f) as a,dst.open('xb') as b:shutil.copyfileobj(a,b)
verify_tree(web,archive)
pkg=json.loads((work/'package.json').read_text())
require(pkg['build']['appId']=='io.github.oliver858collab.archflow.preview' and pkg['devDependencies']['electron']=='45.8.2' and pkg['devDependencies']['electron-builder']=='26.18.0','public packaging recipe changed')
pkg['version']=v
pkg['description']='Archflow 2.0.0 standalone offline BIM development preview'
pkg['build']['artifactName']='Archflow-2.0.0-Offline-Preview-Windows-x64-Setup.exe'
pkg['build']['nsis']['artifactName']=pkg['build']['artifactName']
pkg['build']['nsis']['deleteAppDataOnUninstall']=False
# The unpacked native shell is built first, then all verified public runtime
# files are copied as-is before creating the NSIS from that prepackaged directory.
# This avoids extraResources filters silently omitting compiled files or notices.
resources_spec=pkg['build']['extraResources']
require(sum(1 for x in resources_spec if x.get('to')=='web')==1,'unexpected prior web filter')
pkg['build']['extraResources']=[x for x in resources_spec if x.get('to')!='web']
for n in ('asset-libraries.cjs','asset-library-preload.cjs','secure-mcp.cjs'):
    if n not in pkg['build']['files']: pkg['build']['files'].append(n)
# Preserve the tested public NSIS appId, product and per-user installer recipe.
(work/'package.json').write_text(json.dumps(pkg,indent=2)+'\n')
info=dict(product='Archflow',version=v,channel='development-preview',platform='windows-x64',source='public compiled runtime + hash-pinned public 1.5.3 wrapper',webSourceCommit=commit,engineSourceCommit=commit,engineVersion=v,webRuntimeVersion=v,runtimeArchiveSha256=runtime_sha,priorInstallerSha256=old_sha,bundledNodeVersion='22.24.0',electronVersion='45.8.2',signed=False,notarized=False,wrapperModuleHashes={**common,'main.cjs':file_sha(work/'main.cjs')},nodeSha256=file_sha(node_dst/'bin/node.exe'))
(work/'build-info.json').write_text(json.dumps(info,indent=2)+'\n')
print('PASS pinned prior public Windows shell; common-module hashes match prior verified release')
# The native dialog implementation & approved localhost bridge setup are reused verbatim
# from the pinned previous public smoke. Use a small synthetic two-wall revision/reopen
# instead of unrelated old 1.5.1 UI commands which may have moved.
old_smoke=(work/'smoke.mjs').read_text()
start=old_smoke[:old_smoke.index('async function controls(page)')]
start=start.replace("args:[],env,timeout:60000", "args:['--user-data-dir='+path.join(qa,'isolated-profile')],env,timeout:60000")
start=start.replace("const page=await app.firstWindow", "assert(await app.evaluate(({app})=>app.isPackaged)); assert.equal(await app.evaluate(({app})=>app.getVersion()),'2.0.0'); const page=await app.firstWindow")
start=start.replace("await page.getByLabel('Temporary pairing code').fill(pairing.code);", "await page.getByLabel('Temporary pairing code').fill(pairing.code); const remember=page.getByRole('checkbox',{name:/Remember this paired device/}); if(await remember.isVisible())await remember.uncheck();")
start=start.replace("page.on('pageerror',e=>console.error('PAGE ERROR',e.message));", "const pageErrors=[]; page.on('pageerror',e=>pageErrors.push(e.message));")
start=start.replace("return {app,page,external};","return {app,page,external,pageErrors};")
require('pageErrors.push' in start and 'return {app,page,external,pageErrors};' in start,'renderer exception gate adaptation')
require('isolated-profile' in start and '2.0.0' in start and 'remember.uncheck' in start,'smoke adaptation')
(work/'smoke-v20.mjs').write_text(start+r"""
async function addWall(run,connection,storeyId,y){
  const change=connection.tool('archflow_request_edit',{title:'Synthetic QA wall',steps:[{command:'architecture.addWall',args:{storeyId,x1:0,y1:y,x2:4,y2:y,height:3}}]});
  // Match the exact 2.0 pending-review button's public CSS and visible text
  // without depending on an en-dash's Windows shell/log encoding.
  const review=run.page.locator('button.af-ai-connect-button.review').filter({hasText:/^\s*AI review\s*$/});
  await review.waitFor({timeout:40000});
  assert.equal(await review.count(),1,'Unique pending AI review button');
  await review.click();
  const dialog=run.page.getByRole('dialog',{name:'AI Connect',exact:true});
  await dialog.getByText('Review proposed changes',{exact:true}).waitFor({timeout:40000});
  await dialog.getByRole('button',{name:'Approve and apply'}).click();
  assert.equal((await change).applied,true);
  await dialog.locator('button[title="Close"]').click();
}
let run,connection;
try {
  run=await start();
  const info=await run.page.evaluate(async()=>await(await fetch('/desktop-runtime-manifest.json')).json());
  assert.equal(info.version,'2.0.0');assert.equal(info.engineVersion,'2.0.0');
  assert.equal(info.webSourceCommit,'d8bff2d3fa4fcc784c90ca5952d56d175e67430a');
  assert.equal(info.engineSourceCommit,info.webSourceCommit);assert.equal(info.files.length,784);assert.equal(info.publicEdition,true);
  stage('create synthetic project and reviewed native wall');
  await run.page.getByRole('button',{name:'New project',exact:true}).first().click({timeout:120000});
  connection=await bridge(run.app,run.page,'review');
  const overview=await connection.tool('archflow_overview');
  const storey=overview.storeys.find(s=>/ground floor/i.test(s.name))??overview.storeys[0];
  assert(storey?.id);
  await addWall(run,connection,storey.id,0);
  assert.equal((await connection.tool('archflow_elements',{ifcClass:'IfcWall'})).total,1);
  stage('save through actual native system picker');
  assert.equal(await run.page.evaluate(()=>typeof window.showSaveFilePicker),'function');
  assert.equal(await run.page.evaluate(()=>typeof window.showOpenFilePicker),'function');
  await nativeFileDialog(()=>run.page.getByRole('button',{name:'Save',exact:true}).filter({visible:true}).first().click(),'save',saved,run.app);
  await until(()=>fs.existsSync(saved)&&fs.statSync(saved).size>1000,'native AF write',60000);
  assert.equal(fs.readFileSync(saved).subarray(0,2).toString(),'PK');
  const original=fs.readFileSync(saved);
  stage('revise native model, overwrite existing file');
  await addWall(run,connection,storey.id,3);
  assert.equal((await connection.tool('archflow_elements',{ifcClass:'IfcWall'})).total,2);
  const save=run.page.getByRole('button',{name:'Save',exact:true}).filter({visible:true}).first();
  await save.focus();await save.click();
  await until(()=>!fs.readFileSync(saved).equals(original),'same-file native overwrite',60000);
  await run.page.screenshot({path:path.join(qa,'model.png')});
  assert.equal(run.external.length,0,'External renderer traffic');assert.deepEqual(run.pageErrors,[],'Unhandled renderer errors before restart');
  connection.stop();connection=null;
  await quitSavedApp(run.app);run=null;currentPage=null;
  await wait(500);
  run=await start();
  stage('reopen persisted native file through recent projects after restart');
  await run.page.getByTestId('recent-project-card').filter({hasText:'Synthetic-Archflow-Desktop-QA'}).first().click({timeout:60000});
  await run.page.getByRole('button',{name:'AI Connect',exact:true}).waitFor({timeout:30000});
  connection=await bridge(run.app,run.page,'read');
  assert.equal((await connection.tool('archflow_elements',{ifcClass:'IfcWall'})).total,2,'Reopened geometry mismatch');
  assert.equal(run.external.length,0,'External renderer traffic after restart');assert.deepEqual(run.pageErrors,[],'Unhandled renderer errors after restart');
  await run.page.screenshot({path:path.join(qa,'reopened.png')});
  connection.stop();connection=null;await quitSavedApp(run.app);run=null;currentPage=null;
  fs.writeFileSync(path.join(qa,'native-gate.json'),JSON.stringify({version:'2.0.0',installed:true,bundledNode:'22.24.0',nativeModelWalls:2,nativeSaveAs:true,nativeOverwrite:true,reopenAfterRestart:true,externalRendererRequests:0,uncaughtRendererErrors:0})+'\n');
  console.log('PASS Windows installed 2.0 native model, system Save As, overwrite, clean restart and Recent Projects reopen');
} catch(e) {
  await failureEvidence(e);process.exitCode=1;
} finally {
  try{connection?.stop();for(const child of children)child.kill();for(const app of [...apps])await closeApp(app);}
  catch(e){console.error('QA cleanup failure',e);process.exitCode=1;}
  finally{hardStop();clearTimeout(watchdog);}
}
process.exit(process.exitCode||0);
""")
'@ | Set-Content -Encoding UTF8 'stage.py'
Run 'python.exe' @('stage.py',$old,$work,$runtimeZip)
Run 'node.exe' @('--check','smoke-v20.mjs')
Run 'npm.cmd' @('run','dist','--','--win','--x64','--dir')
$unpacked=Join-Path $work 'dist/win-unpacked'
Run 'python.exe' @('stage.py',$unpacked,$work,$runtimeZip,'copy-web')
# The exact prepackaged app must match both before and after NSIS creation.
Run 'npm.cmd' @('run','dist','--','--win','nsis','--x64','--prepackaged',$unpacked)
Run 'python.exe' @('stage.py',$unpacked,$work,$runtimeZip,'verify')
$newInstaller=Join-Path $work ("dist/"+$newName)
if(!(Test-Path $newInstaller)){throw 'Expected Windows NSIS installer missing'}
# Previous install was a synthetic, never-launched source-only extraction on an ephemeral runner.
$uninstaller=Get-ChildItem -Path $old -File -Filter 'Uninstall*.exe' | Select-Object -First 2
if(@($uninstaller).Count -ne 1){throw 'Missing or ambiguous prior uninstaller'}
$p=Start-Process -FilePath $uninstaller.FullName -ArgumentList '/S' -PassThru
if(!$p.WaitForExit(180000)){$p.Kill();throw 'Prior uninstall timed out'}
if($p.ExitCode -ne 0){throw "Prior uninstall exit $($p.ExitCode)"}
$installed=Join-Path $root 'v20'
Install-Nsis $newInstaller $installed
# No stale 1.5.3 web files may remain. Validate exact byte-for-byte compiled package.
Run 'python.exe' @('stage.py',$installed,$work,$runtimeZip,'verify')
$newNode=Join-Path $installed 'resources/node/bin/node.exe'
AssertHash $newNode $nodeHash
$env:ARCHFLOW_EXECUTABLE=Join-Path $installed 'Archflow.exe'
$env:ARCHFLOW_NODE=$newNode
$env:ARCHFLOW_BRIDGE=Join-Path $installed 'resources/desktop-bridge.mjs'
$env:ARCHFLOW_QA_DIR=Join-Path $root 'qa'
Run 'node.exe' @('smoke-v20.mjs')
$gate=Join-Path $env:ARCHFLOW_QA_DIR 'native-gate.json'
if(!(Test-Path $gate)){throw 'Native smoke passed without evidence gate'}
$evidence=Get-Content -Raw $gate | ConvertFrom-Json
if($evidence.version -ne '2.0.0' -or !$evidence.nativeSaveAs -or !$evidence.nativeOverwrite -or !$evidence.reopenAfterRestart -or $evidence.nativeModelWalls -ne 2 -or $evidence.externalRendererRequests -ne 0 -or $evidence.uncaughtRendererErrors -ne 0){throw 'Native acceptance evidence mismatch'}
# Only expose final files after exact runtime, actual install, native save & reopen succeeded.
$release=Join-Path $env:GITHUB_WORKSPACE 'windows-release-2.0'
if(Test-Path $release){throw 'Release output exists unexpectedly'}
New-Item -ItemType Directory -Path $release | Out-Null
Copy-Item $newInstaller (Join-Path $release $newName)
$hash=Digest (Join-Path $release $newName)
"$hash  $newName" | Set-Content -Encoding ascii (Join-Path $release 'SHA256SUMS.txt')
Copy-Item (Join-Path $work 'build-info.json') (Join-Path $release 'BUILD-INFO.json')
$bi=Get-Content -Raw (Join-Path $release 'BUILD-INFO.json')|ConvertFrom-Json
$bi | Add-Member -NotePropertyName installer -NotePropertyValue $newName
$bi | Add-Member -NotePropertyName installerSha256 -NotePropertyValue $hash
$bi | Add-Member -NotePropertyName installerBytes -NotePropertyValue (Get-Item $newInstaller).Length
$bi | Add-Member -NotePropertyName verification -NotePropertyValue 'PASS installed Windows native model, actual system Save As, same-file overwrite, restart and reopen, exact manifest and runtime, zero external renderer requests.'
$bi | ConvertTo-Json -Depth 6 | Set-Content -Encoding UTF8 (Join-Path $release 'BUILD-INFO.json')
Copy-Item $gate (Join-Path $release 'native-gate.json')
foreach($n in @('model.png','reopened.png')){Copy-Item (Join-Path $env:ARCHFLOW_QA_DIR $n) (Join-Path $release "QA-$n")}
Write-Output "PASS release candidate: $release/$newName SHA256 $hash"
