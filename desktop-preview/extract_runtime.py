"""Use only the already public, checksum-verified compiled runtime; no source checkout."""
import hashlib, io, json, pathlib, shutil, tarfile, urllib.request, sys
BASE = pathlib.Path(__file__).resolve().parent
info = json.loads((BASE / 'build-info.json').read_text())
target = BASE / 'runtime' / 'web'
archive = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else BASE / 'runtime' / 'public-preview.deb'
archive.parent.mkdir(parents=True, exist_ok=True)
if not archive.exists():
    with urllib.request.urlopen(info['inputAsset'], timeout=90) as response, archive.open('wb') as out:
        shutil.copyfileobj(response, out)
data = archive.read_bytes()
assert hashlib.sha256(data).hexdigest() == info['inputSha256'], 'Public compiled archive SHA-256 mismatch'
assert data.startswith(b'!<arch>\n'), 'Expected Debian ar archive'
offset = 8
payload = None
while offset < len(data):
    header = data[offset:offset + 60]
    assert len(header) == 60 and header[58:60] == b'`\n'
    name = header[:16].decode().strip().rstrip('/')
    size = int(header[48:58].decode().strip())
    offset += 60
    if name.startswith('data.tar'):
        assert payload is None
        payload = data[offset:offset + size]
    offset += size + (size % 2)
assert payload is not None, 'No data.tar member'
shutil.rmtree(target, ignore_errors=True)
target.mkdir(parents=True)
prefix = pathlib.PurePosixPath('usr/lib/archflow-preview/web')
count = 0
with tarfile.open(fileobj=io.BytesIO(payload), mode='r:*') as tar:
    for entry in tar:
        name = pathlib.PurePosixPath(entry.name)
        if not name.is_relative_to(prefix) or name == prefix:
            continue
        rel = name.relative_to(prefix)
        assert '..' not in rel.parts and not rel.is_absolute(), 'Archive path escape'
        doc = target.joinpath(*rel.parts)
        if entry.isdir():
            doc.mkdir(parents=True, exist_ok=True)
            continue
        assert entry.isfile(), 'Unexpected link/special entry: ' + str(name)
        assert not (rel.suffix.lower() in {'.af','.lapin','.map','.pdb'} or rel.name.startswith('.env') or '.git' in rel.parts), 'Private/debug artifact in runtime: ' + str(rel)
        doc.parent.mkdir(parents=True, exist_ok=True)
        with tar.extractfile(entry) as source, doc.open('wb') as dest:
            shutil.copyfileobj(source, dest)
        count += 1
assert count > 40
assert (target / 'index.html').is_file()
assert (target / 'LICENSE').is_file()
assert (target / 'THIRD-PARTY-NOTICES').is_dir()
assert any(target.glob('engine/**/*.wasm')), 'Missing bundled model engine'
print('Verified public archive and extracted', count, 'compiled app files and notices.')
