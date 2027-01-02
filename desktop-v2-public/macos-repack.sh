#!/usr/bin/env bash
# Repackage the already public, native-tested 1.5.3 macOS shell with the exact
# public Archflow 2.0 compiled runtime. No private source or credentials.
# Usage: bash macos-repack.sh macos-apple-silicon|macos-intel /absolute/output
set -euo pipefail
test "$#" -eq 2
platform="$1"
out="$(mkdir -p "$2" && cd "$2" && pwd)"
case "$platform" in
 macos-apple-silicon)
   machine=arm64; nodearch=arm64; suffix=AppleSilicon
   base_sha=98d6de0f01b93d060d5f812d90288502f5ffe987a1a4ab59984d53f392fed33f
   base_size=212300558 ;;
 macos-intel)
   machine=x86_64; nodearch=x64; suffix=Intel
   base_sha=ccb22f8d362240fb3432db7ddd88c7b608b91f907073e05c54425b7959434942
   base_size=217732689 ;;
 *) echo "Unknown platform $platform" >&2; exit 2 ;;
esac
test "$(uname -s)" = Darwin
test "$(uname -m)" = "$machine"
work="$(mktemp -d "${RUNNER_TEMP:-/tmp}/archflow2-mac.XXXXXXXX")"
mount="$work/base-mount"; testmount="$work/qa-mount"
mkdir "$mount" "$testmount"
cleanup(){
 hdiutil detach "$mount" >/dev/null 2>&1 || true
 hdiutil detach "$testmount" >/dev/null 2>&1 || true
}
trap cleanup EXIT
cd "$work"
base="Archflow-1.5.3-Offline-Preview-macOS-${suffix}.dmg"
archive=Archflow-2.0.0-Offline-Runtime.zip
installer="Archflow-2.0.0-Offline-Preview-macOS-${suffix}.dmg"
base_url=https://github.com/oliver-858-collab/Archflow-Releases/releases/download
curl --fail --location --retry 2 --proto '=https' "$base_url/v1.5.3-$platform/$base" -o "$base"
curl --fail --location --retry 2 --proto '=https' "$base_url/runtime-v2.0.0/$archive" -o "$archive"
curl --fail --location --retry 2 --proto '=https' "$base_url/runtime-v2.0.0/runtime-release.json" -o runtime-release.json
printf '%s  %s\n' "$base_sha" "$base" | shasum -a 256 -c -
printf '%s  %s\n' f4c738fc1fe016e80dd5e09d5791297b5bbdfd13a82d9ac1cb70ee6e6ae74699 "$archive" | shasum -a 256 -c -
printf '%s  %s\n' 80cae8b5f4b8d56f66c457c4dbd4ef01a0fa73af0f81a26aeb44f0bf6f57ed10 runtime-release.json | shasum -a 256 -c -
test "$(stat -f %z "$base")" -eq "$base_size"
test "$(stat -f %z "$archive")" -eq 33350508
# Use prior published synthetic QA's known dependency versions; never install
# any application dependencies or execute scripts from private source.
export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
printf '%s\n' '{"private":true}' > package.json
npm install --ignore-scripts --no-audit --no-fund --save-exact @electron/asar@3.4.1 playwright-core@1.66.1
# Pinned prior public, installed-tested native macOS picker driver. No secret.
curl --fail --location --retry 2 --proto '=https' https://raw.githubusercontent.com/oliver-858-collab/Archflow-Releases/0661a0fd7cde32fec906b03214fb2d2dc6dae74d/desktop-preview/native-picker-macos.applescript -o native-picker-macos.applescript
test "$(git hash-object native-picker-macos.applescript)" = f51c11a946647dda20d29844d8e26a003d13a556
hdiutil verify "$base"
hdiutil attach "$base" -readonly -nobrowse -mountpoint "$mount"
test -d "$mount/Archflow.app"
mkdir image
ditto "$mount/Archflow.app" "$work/image/Archflow.app"
hdiutil detach "$mount"
app="$work/image/Archflow.app"
resources="$app/Contents/Resources"
export ARCHFLOW_PACKAGE_APP="$app"
export ARCHFLOW_PACKAGE_ARCH="$machine"
export ARCHFLOW_PACKAGE_PLATFORM="$platform"
export ARCHFLOW_PACKAGE_BASE_SHA="$base_sha"
test -x "$resources/node/bin/node"
test "$("$resources/node/bin/node" --version)" = v22.24.0
test "$("$resources/node/bin/node" -p process.arch)" = "$nodearch"
test -f "$resources/desktop-bridge.mjs"
test -f "$resources/app.asar"
test -d "$resources/web"
# Electron was previously installed-tested and its shell code is deliberately
# unchanged; only package/version/build provenance records and web runtime change.
# A separate unpacked native module would require an audited repack recipe.
if [[ -d "$resources/app.asar.unpacked" ]] && [[ -n "$(find "$resources/app.asar.unpacked" -type f -print -quit)" ]]; then
  echo "Unexpected asar.unpacked content: refusing unverified repack" >&2; exit 1
fi
node --input-type=module <<'JS'
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
const asar=createRequire(import.meta.url)('@electron/asar');
let r=path.join(process.env.ARCHFLOW_PACKAGE_APP,'Contents','Resources');
const original=path.join(r,'app.asar');
asar.extractAll(original,'shell');
const pkg=JSON.parse(fs.readFileSync('shell/package.json','utf8'));
assert.equal(pkg.version,'1.5.3');
const main=path.join('shell',pkg.main||'index.js');assert(fs.existsSync(main));
const before=fs.readFileSync(main);
pkg.version='2.0.0';
if(typeof pkg.description==='string')pkg.description=pkg.description.replaceAll('1.5.3','2.0.0');
if(pkg.build?.artifactName)pkg.build.artifactName=pkg.build.artifactName.replaceAll('1.5.3','2.0.0');
fs.writeFileSync('shell/package.json',JSON.stringify(pkg,null,2)+'\n');
const provenance={
 product:'Archflow', version:'2.0.0', platform:process.env.ARCHFLOW_PACKAGE_PLATFORM,
 channel:'development-preview', shell:'Electron standalone (copied previously installed-tested public 1.5.3 shell)',
 priorVerifiedDmgSha256:process.env.ARCHFLOW_PACKAGE_BASE_SHA,
 webSourceCommit:'d8bff2d3fa4fcc784c90ca5952d56d175e67430a',
 engineSourceCommit:'d8bff2d3fa4fcc784c90ca5952d56d175e67430a',
 engineVersion:'2.0.0', webRuntimeVersion:'2.0.0',
 publicRuntimeSha256:'f4c738fc1fe016e80dd5e09d5791297b5bbdfd13a82d9ac1cb70ee6e6ae74699',
 bundledNodeVersion:'22.24.0', nativeTauri:false, developerIdSigned:false,
 notarized:false, verification:'Candidate only; native installed smoke must pass before release'
};
for(const rel of ['build-info.json','BUILD-INFO.json']){
 if(fs.existsSync(path.join('shell',rel)))fs.writeFileSync(path.join('shell',rel),JSON.stringify(provenance,null,2)+'\n');
}
await asar.createPackage('shell','new-app.asar');
assert(asar.extractFile('new-app.asar',pkg.main||'index.js').equals(before));
assert.equal(JSON.parse(asar.extractFile('new-app.asar','package.json')).version,'2.0.0');
const {createHash}=await import('node:crypto');
function files(root, prefix=''){
 const all=[];
 for(const d of fs.readdirSync(root,{withFileTypes:true})){
   const rel=prefix+d.name;const file=path.join(root,d.name);
   if(d.isDirectory())all.push(...files(file,rel+'/'));
   else{assert(d.isFile(), 'Unexpected nonregular wrapper entry: '+rel);all.push(rel)}
 }
 return all;
}
asar.extractAll('new-app.asar','shell-readback');
const expected=files('shell').sort();
assert.deepEqual(files('shell-readback').sort(),expected);
for(const f of expected)assert(fs.readFileSync(path.join('shell',f)).equals(fs.readFileSync(path.join('shell-readback',f))), 'Repacked ASAR mismatch '+f);
fs.writeFileSync('asar-header-sha.txt',createHash('sha256').update(asar.getRawHeader('new-app.asar').headerString).digest('hex'));
fs.copyFileSync('new-app.asar',original);
fs.writeFileSync('BUILD-INFO.candidate.json',JSON.stringify(provenance,null,2)+'\n');
JS
# Update only required bundle metadata and the valid new ASAR header hash.
# Never flip Electron safety fuses or disable ASAR validation.
python3 - <<'PY'
import os, pathlib, plistlib, hashlib, json, shutil, zipfile, stat
app=pathlib.Path(os.environ['ARCHFLOW_PACKAGE_APP'])
contents=app/'Contents'
plist=contents/'Info.plist'
info=plistlib.loads(plist.read_bytes())
assert info['CFBundleShortVersionString']=='1.5.3'
assert 'CFBundleExecutable' in info
info['CFBundleShortVersionString']=info['CFBundleVersion']='2.0.0'
if 'ElectronAsarIntegrity' in info:
    integrity=info['ElectronAsarIntegrity']
    assert set(integrity)=={'Resources/app.asar'} and integrity['Resources/app.asar']['algorithm'].upper()=='SHA256'
    integrity['Resources/app.asar']['hash']=pathlib.Path('asar-header-sha.txt').read_text().strip()
plist.write_bytes(plistlib.dumps(info))
web=contents/'Resources'/'web'
shutil.rmtree(web); web.mkdir()
release=json.loads(pathlib.Path('runtime-release.json').read_text())
assert release['version']=='2.0.0' and release['files']==784
with zipfile.ZipFile('Archflow-2.0.0-Offline-Runtime.zip') as z:
    manifest=json.loads(z.read('desktop-runtime-manifest.json'))
    assert manifest['publicEdition'] is True and manifest['sourceTree'] is None
    assert manifest['version']==manifest['engineVersion']=='2.0.0'
    assert manifest['webSourceCommit']==manifest['engineSourceCommit']==release['webSourceCommit']=='d8bff2d3fa4fcc784c90ca5952d56d175e67430a'
    manifest_files={v['path']:v for v in manifest['files']}
    assert len(manifest_files)==len(manifest['files'])==784
    names=z.namelist()
    assert len(names)==len(set(n.casefold() for n in names))==785
    assert set(names)==set(manifest_files)|{'desktop-runtime-manifest.json'}
    for item in z.infolist():
        rel=pathlib.PurePosixPath(item.filename)
        assert not rel.is_absolute() and all(not v.startswith('.') and '\\' not in v and ':' not in v for v in rel.parts)
        assert not item.is_dir() and not stat.S_ISLNK(item.external_attr>>16)
        data=z.read(item)
        if item.filename in manifest_files:
            row=manifest_files[item.filename]
            assert len(data)==row['size'] and hashlib.sha256(data).hexdigest()==row['sha256'], item.filename
        p=web.joinpath(*rel.parts);p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data)
assert json.loads((web/'archflow-build.json').read_text())==release['build']
assert (web/'LICENSE').is_file() and (web/'THIRD-PARTY-NOTICES').is_dir()
print('PASS exact 2.0 archive and all 784 public manifest files')
PY
exeName="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist")"
test "$exeName" = Archflow || test "$exeName" = archflow
file "$app/Contents/MacOS/$exeName"
test "$(lipo -archs "$app/Contents/MacOS/$exeName")" = "$machine"
# Previous downloads were unsigned/unnotarized development previews.
# Sign actual nested code bottom-up, then each containing bundle, then the
# modified outer .app. Do not change Electron fuses, Gatekeeper or security.
# Leave already valid leaf/nested signatures alone. If a nested signature is
# absent or invalid, renew it ad-hoc with the existing entitlements (if any).
# Do not use codesign --deep for signing: each nested object is identified.
python3 - "$app" > "$work/sign-plan.nul" <<'PY_SIGN_PLAN'
import os, pathlib, plistlib, subprocess, sys
root=pathlib.Path(sys.argv[1]).resolve()
bundles=[root]
regular=[]
suffixes={'.app','.framework','.xpc','.appex','.bundle','.plugin'}
for current, dirs, files in os.walk(root,followlinks=False):
    base=pathlib.Path(current)
    for d in dirs:
        q=base/d
        if not q.is_symlink() and q.suffix.lower() in suffixes: bundles.append(q)
    for f in files:
        q=base/f
        if q.is_symlink() or not q.is_file(): continue
        # Signature targets are Mach-O, not normal resource files.
        with q.open('rb') as stream: magic=stream.read(4)
        if magic.hex() not in {'feedface','cefaedfe','feedfacf','cffaedfe','cafebabe','bebafeca','cafebabf','bfbafeca'}: continue
        desc=subprocess.check_output(['/usr/bin/file','-b',str(q)],text=True)
        if 'Mach-O' in desc: regular.append(q)
# Bundle signing signs its own executable. Leave those executables to their
# enclosing bundle to avoid stripping bundle resource seals/entitlements.
main=set(); code_bundles=[]
for b in bundles:
    layouts=(
        (b/'Contents'/'Info.plist',b/'Contents'/'MacOS'),
        (b/'Resources'/'Info.plist',b),
        (b/'Versions'/'Current'/'Resources'/'Info.plist',b/'Versions'/'Current'),
        (b/'Info.plist',b),
    )
    own=None
    for info,where in layouts:
        if not info.is_file():continue
        name=plistlib.loads(info.read_bytes()).get('CFBundleExecutable')
        if isinstance(name,str) and (where/name).is_file():
            own=(where/name).resolve();break
    # Resource-only bundles aren't code and should not be signed as code.
    if own is None:
        if b==root or b.suffix in {'.framework','.app','.xpc','.appex'}:raise RuntimeError('Cannot identify bundle executable: '+str(b))
        continue
    main.add(own);code_bundles.append(b)
# All leaf binaries before their containing code bundles. Deepest bundle
# first (framework helpers before framework, framework before outer app).
plan=[('leaf',q) for q in regular if q.resolve() not in main]
plan += [('bundle',q) for q in sorted(code_bundles,key=lambda v:len(v.parts),reverse=True) if q!=root]
plan.append(('outer',root))
for kind,q in plan:
    sys.stdout.buffer.write(kind.encode()+b'\0'+os.fsencode(q)+b'\0')
PY_SIGN_PLAN
sign_one(){
 local kind="$1" target="$2" ent="$work/sign-entitlements.plist"
 local -a verify=(--verify --strict)
 if [[ "$kind" != leaf ]]; then verify+=(--deep); fi
 if [[ "$kind" != outer ]] && codesign "${verify[@]}" "$target" >/dev/null 2>&1; then
   echo "Retained valid nested signature: ${target##*/}"
   return 0
 fi
 rm -f "$ent"
 # The -d query reads the existing signature, even if its resource seal is
 # now stale. Preserve the prior entitlements, not identity requirements.
 # If unsigned, no entitlements are present.
 if codesign -d --entitlements :- "$target" >"$ent" 2>/dev/null && [[ -s "$ent" ]]; then
    /usr/bin/plutil -lint "$ent" >/dev/null
    codesign --force --sign - --timestamp=none --entitlements "$ent" "$target"
 else
    codesign --force --sign - --timestamp=none "$target"
 fi
 codesign "${verify[@]}" "$target"
 echo "Ad-hoc signed and verified: ${target##*/}"
}
while IFS= read -r -d '' kind && IFS= read -r -d '' target; do
 sign_one "$kind" "$target"
done < "$work/sign-plan.nul"
codesign --verify --deep --strict --verbose=2 "$app"
ln -s /Applications "$work/image/Applications"
hdiutil create -volname 'Archflow 2.0.0' -srcfolder "$work/image" -format UDZO -fs HFS+ "$work/$installer"
hdiutil verify "$work/$installer"
hdiutil attach "$work/$installer" -readonly -nobrowse -mountpoint "$testmount"
# QA the actual new DMG's copied installed app, not the staging directory.
mkdir qa-app
ditto "$testmount/Archflow.app" "$work/qa-app/Archflow.app"
hdiutil detach "$testmount"
testapp="$work/qa-app/Archflow.app"
codesign --verify --deep --strict --verbose=2 "$testapp"
export ARCHFLOW_MOUNTED_APP="$testapp"
python3 - <<'PY_MOUNTED'
import os,hashlib,json,pathlib
web=pathlib.Path(os.environ['ARCHFLOW_MOUNTED_APP'])/'Contents'/'Resources'/'web'
m=json.loads((web/'desktop-runtime-manifest.json').read_text())
assert len(m['files'])==784 and m['engineVersion']==m['version']=='2.0.0'
for row in m['files']:
    f=web/row['path']
    assert f.is_file() and f.stat().st_size==row['size'] and hashlib.sha256(f.read_bytes()).hexdigest()==row['sha256'], row['path']
assert {x.relative_to(web).as_posix() for x in web.rglob('*') if x.is_file()}=={r['path'] for r in m['files']}|{'desktop-runtime-manifest.json'}
print('PASS actual copied DMG runtime all 784 public files')
PY_MOUNTED
export ARCHFLOW_EXECUTABLE="$testapp/Contents/MacOS/$exeName"
export ARCHFLOW_QA_NODE="$testapp/Contents/Resources/node/bin/node"
export ARCHFLOW_QA_DIR="$work/qa"
export ARCHFLOW_QA_ARCH="$nodearch"
mkdir "$ARCHFLOW_QA_DIR"
cat > native-smoke.mjs <<'JS'
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import {spawn,execFileSync} from 'node:child_process';
import {_electron as electron} from 'playwright-core';
const qa=process.env.ARCHFLOW_QA_DIR;
const exe=process.env.ARCHFLOW_EXECUTABLE;
const bundledNode=process.env.ARCHFLOW_QA_NODE;
assert.equal(execFileSync(bundledNode,['--version'],{encoding:'utf8'}).trim(),'v22.24.0');
assert.equal(execFileSync(bundledNode,['-p','process.arch'],{encoding:'utf8'}).trim(),process.env.ARCHFLOW_QA_ARCH);
const profile=path.join(qa,'profile');
let saved=path.join(qa,'Synthetic-Archflow-2.0.0-Mac-QA.af');
const wait=ms=>new Promise(r=>setTimeout(r,ms));
let app,page,stage='launch';
let external=[],pageErrors=[];
const overall=setTimeout(()=>{console.error('Native QA timed out at '+stage);try{app?.process().kill('SIGKILL')}catch{}process.exit(1)},8*60*1000);
async function until(fn,label,ms=60000){
 const end=Date.now()+ms;while(Date.now()<end){if(await fn())return;await wait(200)}
 throw Error('Timed out: '+label);
}
async function start(){
 const env={...process.env};delete env.ELECTRON_RUN_AS_NODE;delete env.NODE_PATH;delete env.NODE_OPTIONS;
 external=[];pageErrors=[];
 app=await electron.launch({executablePath:exe,args:['--user-data-dir='+profile],env,timeout:60000});
 assert.equal(await app.evaluate(({app})=>app.isPackaged),true);
 assert.equal(await app.evaluate(({app})=>app.getVersion()),'2.0.0');
 const installed=await app.evaluate(()=>process.resourcesPath);
 assert.equal(fs.realpathSync(path.join(installed,'node','bin','node')),fs.realpathSync(bundledNode));
 page=await app.firstWindow({timeout:60000});page.setDefaultTimeout(30000);
 page.on('request',r=>{const u=new URL(r.url());if(['http:','https:','ws:','wss:'].includes(u.protocol)&&u.hostname!=='127.0.0.1')external.push(r.url());});
 page.on('pageerror',e=>pageErrors.push(e.message));
 // Prior published smoke uses this sole startup preference for synthetic QA;
 // it does not substitute the model, geometry, save or reopen APIs.
 await page.addInitScript(()=>localStorage.setItem('lapin.prefs',JSON.stringify({flowChosen:true})));
 await page.reload({waitUntil:'domcontentloaded',timeout:60000});
 await page.getByText('Engine ready',{exact:true}).waitFor({timeout:120000});
 await page.waitForFunction(()=>localStorage.getItem('lapin.starting')===null,undefined,{timeout:90000});
 const manifest=await page.evaluate(async()=>await(await fetch('/desktop-runtime-manifest.json')).json());
 assert.equal(manifest.version,'2.0.0');assert.equal(manifest.engineVersion,'2.0.0');
 assert.equal(manifest.webSourceCommit,'d8bff2d3fa4fcc784c90ca5952d56d175e67430a');
 assert.equal(manifest.engineSourceCommit,manifest.webSourceCommit);assert.equal(manifest.files.length,784);
}
async function shutdown(){
 // Confirm written native file first, then close app as prior public test did.
 const child=app.process(),exited=new Promise(resolve=>child.once('exit',resolve));
 await app.evaluate(({app,BrowserWindow})=>setTimeout(()=>{for(const w of BrowserWindow.getAllWindows())w.destroy();app.quit()},0));
 await Promise.race([exited,wait(15000).then(()=>{if(child.exitCode===null)throw Error('Installed app did not quit')})]);
 app=null;page=null;
}
async function assistant(){
 await page.getByRole('button',{name:'Ask Me',exact:true}).click();
 const dialog=page.getByRole('dialog',{name:'Archflow local assistant'});
 await dialog.waitFor();return dialog;
}
async function send(dialog,command){
 await dialog.getByRole('textbox',{name:'Ask Archflow'}).fill(command);
 await dialog.getByRole('button',{name:'Send',exact:true}).click();
}
async function count(dialog,n){
 const matches=dialog.getByRole('log').getByText(new RegExp('^'+n+' walls? in the open project\\.$'));
 const before=await matches.count();await send(dialog,'How many walls?');
 await until(async()=>(await matches.count())===before+1,'verify wall count '+n);
}
async function wall(dialog,cmd){
 const notices=dialog.getByRole('log').getByText(/^Applied: Create one wall\./);
 const before=await notices.count();await send(dialog,cmd);
 await dialog.getByRole('button',{name:'Approve and apply'}).click({timeout:60000});
 await until(async()=>(await notices.count())===before+1,'native reviewed wall edit');
}
async function nativeSave(){
 assert.equal(await page.evaluate(()=>typeof window.showSaveFilePicker),'function');
 assert.equal(await page.evaluate(()=>typeof window.showOpenFilePicker),'function');
 const saveClick=page.getByRole('button',{name:'Save',exact:true}).filter({visible:true}).first().click();
 const picker=new Promise((resolve,reject)=>{
   const child=spawn('/usr/bin/osascript',[path.resolve('native-picker-macos.applescript'),String(app.process().pid),path.dirname(saved),path.basename(saved,'.af')],{stdio:['ignore','inherit','inherit']});
   const timer=setTimeout(()=>{child.kill();reject(Error('Native picker timed out'))},65000);
   child.on('error',e=>{clearTimeout(timer);reject(e)});
   child.on('exit',code=>{clearTimeout(timer);code===0?resolve():reject(Error('Native picker failed '+code))});
 });
 await Promise.all([saveClick,picker]);
 await until(()=>{
  const dirs=[qa,process.cwd(),os.homedir(),...['Documents','Downloads','Desktop'].map(x=>path.join(os.homedir(),x))];
  const files=[...new Set(dirs.map(d=>path.join(d,path.basename(saved))))].filter(f=>fs.existsSync(f)&&fs.statSync(f).isFile()&&fs.statSync(f).size>1000&&fs.readFileSync(f).subarray(0,2).toString()==='PK');
  if(files.length>1)throw Error('Ambiguous native save paths');
  if(files.length===1){saved=files[0];return true}return false;
 },'real native AF to disk');
 assert.equal(fs.readFileSync(saved).subarray(0,2).toString(),'PK');
}
try {
 await start();
 stage='new synthetic model';
 await page.getByRole('button',{name:'New project',exact:true}).first().click({timeout:60000});
 let dialog=await assistant();await count(dialog,0);
 await wall(dialog,'Draw wall from (0,0) to (4,0) height 3m');await count(dialog,1);
 await dialog.getByTitle('Close',{exact:true}).click();
 stage='actual system picker save';
 await nativeSave();let original=fs.readFileSync(saved);
 stage='second native wall and Save overwrite';
 dialog=await assistant();await wall(dialog,'Draw wall from (0,4) to (4,4) height 3m');await count(dialog,2);
 await dialog.getByTitle('Close',{exact:true}).click();
 await page.getByRole('button',{name:'Save',exact:true}).filter({visible:true}).first().click();
 await until(()=>!fs.readFileSync(saved).equals(original),'same-file overwrite');
 await page.screenshot({path:path.join(qa,'model.png')});
 assert.deepEqual(external,[]);assert.deepEqual(pageErrors,[]);
 stage='restart and reopen real native file';
 await shutdown();await start();
 await page.getByTestId('recent-project-card').filter({hasText:'Synthetic-Archflow-2.0.0-Mac-QA'}).first().click({timeout:60000});
 dialog=await assistant();await count(dialog,2);
 await page.screenshot({path:path.join(qa,'reopened-project.png')});
 assert.deepEqual(external,[]);assert.deepEqual(pageErrors,[]);
 await dialog.getByTitle('Close',{exact:true}).click();
 await shutdown();
 console.log('PASS actual copied DMG app 2.0.0; bundled architecture-specific Node; native 2-wall authoring; OS Save As, overwrite, restart and Recent Projects reopen preserve 2 native walls; zero external renderer requests.');
}catch(e){console.error('FAIL native QA:',stage,e);try{await page?.screenshot({path:path.join(qa,'failure.png')})}catch{}process.exitCode=1}
finally{clearTimeout(overall);try{app?.process().kill('SIGKILL')}catch{}}
process.exit(process.exitCode||0);
JS
# Do not emit an installer in release output until all installed QA passes.
node native-smoke.mjs 2>&1 | tee "$work/qa.log"
test -s "$work/qa/model.png"
test -s "$work/qa/reopened-project.png"
mv "$work/$installer" "$out/$installer"
cp "$work/qa.log" "$out/QA.log"
cp "$work/qa/model.png" "$work/qa/reopened-project.png" "$out/"
(cd "$out" && shasum -a 256 "$installer" > SHA256SUMS.txt)
export ARCHFLOW_PACKAGE_OUTPUT="$out"
export ARCHFLOW_PACKAGE_INSTALLER="$installer"
python3 - <<'PY'
import pathlib,os,json
out=pathlib.Path(os.environ['ARCHFLOW_PACKAGE_OUTPUT'])
f=os.environ['ARCHFLOW_PACKAGE_INSTALLER']
info=json.loads(pathlib.Path('BUILD-INFO.candidate.json').read_text())
info.update(installer=f, installerBytes=(out/f).stat().st_size, installerSha256=(out/'SHA256SUMS.txt').read_text().split()[0], verification='PASS: actual copied mounted DMG app 2.0.0, bundled Node 22.24.0 native architecture, exact public runtime manifest and 784 files, two reviewed native walls, OS Save As, same-file overwrite, restart/reopen through Recent Projects, zero external renderer requests or page errors. Ad-hoc signature only; not notarized. No claim of full workflow retesting on macOS.')
(out/'BUILD-INFO.json').write_text(json.dumps(info,indent=2)+'\n')
PY
echo "PASS $platform: $out/$installer"
