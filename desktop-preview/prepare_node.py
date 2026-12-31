"""Fetch the pinned upstream Node.js binary and license; do not ship npm."""
import hashlib, json, pathlib, shutil, tarfile, urllib.request
base=pathlib.Path(__file__).resolve().parent
info=json.loads((base/'build-info.json').read_text())['nodeRuntime']
assert info['version']=='v22.24.0'
archive=base/'runtime'/'node.tar.xz'
archive.parent.mkdir(parents=True,exist_ok=True)
if not archive.exists():
    with urllib.request.urlopen(info['archive'],timeout=120) as response, archive.open('wb') as out:
        shutil.copyfileobj(response,out)
with archive.open('rb') as f:
    assert hashlib.file_digest(f,'sha256').hexdigest()==info['sha256'], 'Node archive digest mismatch'
target=base/'runtime'/'node'
target.mkdir(exist_ok=True)
(target/'bin').mkdir(exist_ok=True)
root=f"node-{info['version']}-linux-x64/"
with tarfile.open(archive,'r:xz') as tar:
    for rel in ('bin/node','LICENSE'):
        member=tar.getmember(root+rel)
        assert member.isfile() and member.size>0
        file=target/rel
        with tar.extractfile(member) as source,file.open('wb') as out:shutil.copyfileobj(source,out)
        file.chmod(0o755 if rel=='bin/node' else 0o644)
(target/'SHASUMS256.txt').write_text(f"{info['sha256']}  node-{info['version']}-linux-x64.tar.xz\n")
print('PASS pinned local Node binary and LICENSE:',info['version'])
