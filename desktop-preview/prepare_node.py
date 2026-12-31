"""Fetch exact upstream Node binary and license for the current runner architecture."""
import hashlib, json, pathlib, platform, shutil, tarfile, urllib.request, zipfile
base = pathlib.Path(__file__).resolve().parent
version = 'v22.24.0'
specs = {
    ('Windows','AMD64'): ('win-x64.zip','4263b6f719b291ceec663d4416100e745429f3981e76eb97d362409e635e3366','node.exe'),
    ('Darwin','arm64'): ('darwin-arm64.tar.gz','3c50870c74752340f1413be9b5005f1b1d71dbbe8e1a890a9425568614a75b5b','bin/node'),
    ('Darwin','x86_64'): ('darwin-x64.tar.gz','c31d8e8e0312aa534472f9bbc08745cc00df11ec32038a29a52c34a486478741','bin/node'),
}
suffix,digest,binary = specs[(platform.system(),platform.machine())]
stem='node-'+version+'-'+suffix.split('.')[0]
filename='node-'+version+'-'+suffix
url='https://nodejs.org/dist/'+version+'/'+filename
archive=base/'runtime'/filename
archive.parent.mkdir(parents=True,exist_ok=True)
with urllib.request.urlopen(url,timeout=120) as response, archive.open('wb') as out:
    shutil.copyfileobj(response,out)
with archive.open('rb') as infile:
    assert hashlib.file_digest(infile,'sha256').hexdigest()==digest,'Node archive digest mismatch'
target=base/'runtime'/'node'; target.mkdir(exist_ok=True); (target/'bin').mkdir(exist_ok=True)
files=[(binary,target/'bin'/('node.exe' if suffix.startswith('win') else 'node')),('LICENSE',target/'LICENSE')]
if suffix.endswith('.zip'):
    with zipfile.ZipFile(archive) as package:
        for rel,dest in files:
            with package.open(stem+'/'+rel) as source,dest.open('wb') as out: shutil.copyfileobj(source,out)
else:
    with tarfile.open(archive,'r:gz') as package:
        for rel,dest in files:
            member=package.getmember(stem+'/'+rel)
            assert member.isfile() and member.size>0
            with package.extractfile(member) as source,dest.open('wb') as out: shutil.copyfileobj(source,out)
            dest.chmod(0o755 if rel==binary else 0o644)
(target/'SHASUMS256.txt').write_text(digest+'  '+filename+'\n')
# The runtime extraction verifies the 1.5.1 compiled input separately.
info=json.loads((base/'build-info.json').read_text()); info['nodeRuntime']={'version':version,'archive':url,'sha256':digest}
(base/'build-info.json').write_text(json.dumps(info,indent=2)+'\n')
print('PASS pinned platform Node runtime and license',version,suffix)

