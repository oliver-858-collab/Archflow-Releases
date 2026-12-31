"""Download an explicitly pinned compiled runtime and verify every member before extraction."""
import hashlib, json, pathlib, shutil, stat, urllib.request, sys, zipfile
BASE=pathlib.Path(__file__).resolve().parent
info=json.loads((BASE/'build-info.json').read_text())
target=BASE/'runtime'/'web'
archive=pathlib.Path(sys.argv[1]) if len(sys.argv)>1 else BASE/'runtime'/'public-runtime.zip'
archive.parent.mkdir(parents=True,exist_ok=True)
assert info['version']=='1.5.1' and info['webRuntimeVersion']=='1.5.1'
assert info['inputAsset'].startswith('https://'), 'Runtime must be public HTTPS'
assert len(info['inputSha256'])==64, 'Missing pinned archive SHA-256'
if not archive.exists():
    with urllib.request.urlopen(info['inputAsset'],timeout=180) as response,archive.open('wb') as out:
        shutil.copyfileobj(response,out)
with archive.open('rb') as f: assert hashlib.file_digest(f,'sha256').hexdigest()==info['inputSha256'], 'Archive SHA-256 mismatch'
stage=target.with_name('web.stage')
shutil.rmtree(stage,ignore_errors=True);stage.mkdir(parents=True)
seen=set();bad={'.af','.lapin','.map','.pdb','.cs','.ts','.tsx','.jsx','.rs','.pem','.key','.pfx','.p12','.db','.sqlite','.zip'}
with zipfile.ZipFile(archive) as z:
    manifest=json.loads(z.read('desktop-runtime-manifest.json'))
    assert manifest['version']==info['webRuntimeVersion'] and manifest['webSourceCommit']==info['webSourceCommit']
    assert manifest['engineVersion']==info['engineVersion'] and manifest['engineSourceCommit']==info['engineSourceCommit']
    rows=manifest['files']; expected={e['path']:e for e in rows}
    assert len(rows)==len(expected)>100
    assert len(z.infolist())==len(expected)+1
    for member in z.infolist():
        if member.filename=='desktop-runtime-manifest.json':continue
        p=pathlib.PurePosixPath(member.filename)
        assert not p.is_absolute() and '\\' not in member.filename and ':' not in member.filename and not any(x.startswith('.') for x in p.parts)
        assert not member.is_dir() and not stat.S_ISLNK(member.external_attr>>16)
        assert p.suffix.lower() not in bad
        key=member.filename.casefold()
        assert key not in seen, 'Case-insensitive archive collision'
        seen.add(key)
        e=expected.pop(member.filename)
        assert e['size']==member.file_size
        data=z.read(member)
        assert len(data)==e['size'] and hashlib.sha256(data).hexdigest()==e['sha256']
        dst=stage.joinpath(*p.parts);dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(data)
    assert not expected
    assert (stage/'index.html').is_file() and (stage/'LICENSE').is_file() and (stage/'THIRD-PARTY-NOTICES').is_dir()
    assert len(list(stage.glob('engine/**/*.wasm')))>20
    assert not any(b'archflow-ai-connect.' in p.read_bytes() for p in stage.rglob('*.js') if p.is_file())
    (stage/'desktop-runtime-manifest.json').write_text(json.dumps(manifest,separators=(',',':'))+'\n')
shutil.rmtree(target,ignore_errors=True);stage.replace(target)
print('PASS verified compiled runtime:',len(seen),'files',info['inputSha256'])

