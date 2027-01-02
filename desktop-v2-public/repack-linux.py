#!/usr/bin/env python3
"""Build Linux Archflow from two immutable, already public release downloads only.
Usage: python3 repack-linux.py 1.5.3.deb 2.0.0.zip output-directory
Run only in disposable CI, with no credentials or project files.
"""
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import struct
import subprocess
import sys
import tarfile
import tempfile
import zipfile

OLD = '415f0e4a06f9a3e05e5e9f7d975204b3e72fc98c11fdcfaa1284289935134568'
RUNTIME = 'f4c738fc1fe016e80dd5e09d5791297b5bbdfd13a82d9ac1cb70ee6e6ae74699'
VERSION = '2.0.0'
SOURCE = 'd8bff2d3fa4fcc784c90ca5952d56d175e67430a'
NAME = 'Archflow-2.0.0-Offline-Preview-Linux-x64.deb'
SHELL = {
    'LICENSE': 'b504515a2a59093d1f2cc02e1803a5ab5e089ef5bc97a6e479f388d446c33ca7',
    'asset-libraries.cjs': 'd50590c9fa5ecc87e1710556c0d2afba953bd3c6b296288d074b2d41c9af6150',
    'asset-library-preload.cjs': '3bb99902a0b0f73fdc7c619339afef19dddc3f232a2222322eaf7448f2e67e52',
    'main.cjs': '9566fea5a35cc1e1a30669dbcaa0661c0e469893f1c56f59c069e5d77820a864',
    'secure-mcp.cjs': '900d53294c17d75e44f16e40f49df14deca464a0519289d2690c520ee4cea3c1',
}

def check(test, detail):
    if not test:
        raise RuntimeError(detail)

def digest(p, algorithm='sha256'):
    with p.open('rb') as f:
        return hashlib.file_digest(f, algorithm).hexdigest()

def command(*args):
    return subprocess.check_output(args, text=True).strip()

def output_json(file, obj):
    file.write_text(json.dumps(obj, indent=2)+'\n')

def public_asar_extract(asar, dest):
    """Read Chromium Pickle JSON header for this known, flat public ASAR.
    Refuse links, unpacked members, nesting, or unexpected shell content.
    """
    with asar.open('rb') as f:
        prefix, header, payload, json_len = struct.unpack('<4I', f.read(16))
        check(prefix == 4 and 8 <= header < 65536 and payload + 4 == header
              and 0 < json_len <= payload-4, 'Broken ASAR header')
        records = json.loads(f.read(json_len))['files']
        check(set(records)==set(SHELL)|{'README.md','build-info.json','package.json'}, 'Unexpected shell members')
        dest.mkdir()
        for name, item in records.items():
            check(set(item) <= {'size','offset','integrity','executable'} and '/' not in name and '\\' not in name, 'Unsafe ASAR entry')
            start, length = 8+header+int(item['offset']), int(item['size'])
            check(start >= 8+header and length >= 0 and start+length <= asar.stat().st_size, 'Invalid ASAR range')
            f.seek(start)
            (dest/name).write_bytes(f.read(length))
    for name, expected in SHELL.items():
        check(digest(dest/name)==expected, f'Shell differs: {name}')


def exact_web(archive, dest):
    with zipfile.ZipFile(archive) as z:
        entries=z.infolist()
        check(len(entries)==785 and len({e.filename.casefold() for e in entries})==785, 'Unexpected ZIP entries')
        manifest=json.loads(z.read('desktop-runtime-manifest.json'))
        check(manifest['publicEdition'] is True and manifest['version']==manifest['engineVersion']==VERSION and manifest['webSourceCommit']==manifest['engineSourceCommit']==SOURCE, 'Runtime identity mismatch')
        by_name={f['path']:f for f in manifest['files']}
        check(len(by_name)==len(manifest['files'])==784 and {e.filename for e in entries}==set(by_name)|{'desktop-runtime-manifest.json'}, 'Manifest coverage mismatch')
        dest.mkdir()
        for entry in entries:
            name=entry.filename
            relative=PurePosixPath(name)
            check(not entry.is_dir() and not stat.S_ISLNK(entry.external_attr>>16) and not relative.is_absolute() and relative.as_posix()==name and all(not p.startswith('.') for p in relative.parts) and ':' not in name and '\\' not in name,'Unsafe runtime member')
            file=dest.joinpath(*relative.parts)
            file.parent.mkdir(parents=True,exist_ok=True)
            with z.open(entry) as src, file.open('wb') as dst:
                shutil.copyfileobj(src,dst)
            if name in by_name:
                row=by_name[name]
                check(file.stat().st_size==row['size'] and digest(file)==row['sha256'], 'Mismatch: '+name)
    build=json.loads((dest/'archflow-build.json').read_text())
    check(build['version']==build['engineVersion']==VERSION and build['commit']==build['engineSourceCommit']==SOURCE and build['publicEdition'] is True, 'Build identity mismatch')
    check((dest/'LICENSE').is_file() and (dest/'THIRD-PARTY-NOTICES').is_dir(),'Missing notices')
    return build



def verify_packed_output(installer, runtime):
    with zipfile.ZipFile(runtime) as z:
        manifest_data=z.read('desktop-runtime-manifest.json')
    manifest=json.loads(manifest_data)
    expected={f['path']:f['sha256'] for f in manifest['files']}
    expected['desktop-runtime-manifest.json']=hashlib.sha256(manifest_data).hexdigest()
    seen=set()
    package_meta=None
    unpacker=subprocess.Popen(['dpkg-deb','--fsys-tarfile',str(installer)],stdout=subprocess.PIPE)
    try:
        with tarfile.open(fileobj=unpacker.stdout,mode='r|*') as archive:
            for member in archive:
                path=member.name.removeprefix('./')
                prefix='opt/Archflow/resources/web/'
                if path.startswith(prefix) and member.isfile():
                    name=path[len(prefix):]
                    check(name in expected and name not in seen,'Unexpected packaged runtime member: '+name)
                    with archive.extractfile(member) as file:
                        check(hashlib.sha256(file.read()).hexdigest()==expected[name], 'Packaged runtime mismatch: '+name)
                    seen.add(name)
                elif path=='opt/Archflow/resources/app/package.json' and member.isfile():
                    package_meta=json.load(archive.extractfile(member))
                elif path=='opt/Archflow/resources/app.asar':
                    raise RuntimeError('Stale ASAR in rebuilt package')
        check(unpacker.wait()==0, 'Could not stream finished DEB')
    finally:
        if unpacker.poll() is None:
            unpacker.kill()
            unpacker.wait()
    check(seen==set(expected) and package_meta and package_meta['version']==VERSION, 'Packaged file coverage or version mismatch')
    print('PASS reread built DEB: all 785 runtime entries, app version, no stale ASAR')

def main():
    check(len(sys.argv)==4, __doc__)
    prior, runtime, out=(Path(p).resolve() for p in sys.argv[1:])
    check(digest(prior)==OLD, 'Base DEB checksum failed')
    check(runtime.stat().st_size==33350508 and digest(runtime)==RUNTIME, 'Runtime checksum failed')
    out.mkdir(parents=True,exist_ok=True)
    installer=out/NAME
    check(not installer.exists(), 'Choose a fresh output directory')
    with tempfile.TemporaryDirectory(prefix='archflow-v2-repack-') as tmp:
        stage=Path(tmp)/'stage'
        subprocess.run(['dpkg-deb','-R',str(prior),str(stage)],check=True)
        app=stage/'opt/Archflow'; resources=app/'resources'; shell=resources/'app'
        binaries=['archflow','archflow-desktop','archflow-mcp','archflow-node','resources/node/bin/node','resources/desktop-bridge.mjs']
        before={n:digest(app/n) for n in binaries}
        check(command(str(resources/'node/bin/node'),'--version')=='v22.24.0' and command(str(resources/'node/bin/node'),'-p','process.arch')=='x64','Bundled runtime mismatch')
        # These executable JS bytes come only from the published installer.
        public_asar_extract(resources/'app.asar',shell)
        (resources/'app.asar').unlink()
        package=json.loads((shell/'package.json').read_text())
        check(package['version']=='1.5.3' and package['main']=='main.cjs' and package['name']=='archflow-offline-preview','Base application identity mismatch')
        package['version']=VERSION
        package['description']=f'Archflow {VERSION} Linux standalone offline BIM development preview'
        output_json(shell/'package.json',package)
        (shell/'README.md').write_text('Archflow 2.0.0 offline development preview. Includes the published compiled runtime, bundled Chromium and Node. Preserve all applicable notices; project drawings and quantities require independent verification before construction.\n')
        old_web=resources/'web'
        check(old_web.is_dir(),'Missing prior web runtime')
        shutil.rmtree(old_web)
        build=exact_web(runtime,old_web)
        info={'product':'Archflow','version':VERSION,'platform':'linux-x64','channel':'development-preview','shell':'Electron standalone','engineVersion':VERSION,'engineSourceCommit':SOURCE,'webRuntimeVersion':VERSION,'webSourceCommit':SOURCE,'runtimeArchiveSha256':RUNTIME,'basePublicInstallerSha256':OLD,'preservedShellSha256':SHELL,'preservedRuntimeBinariesSha256':before,'nodeRuntime':{'version':'v22.24.0'},'electronVersion':'45.8.2','signed':False,'verification':'Native acceptance required before release'}
        output_json(shell/'build-info.json',info)
        check(all(digest(app/name)==h for name,h in before.items()),'Preserved executables changed')
        control=stage/'DEBIAN/control'; data=control.read_text()
        check('Package: archflow-offline-preview\n' in data and 'Version: 1.5.3\n' in data and 'Architecture: amd64\n' in data,'Unexpected Debian metadata')
        files=[p for p in stage.rglob('*') if p.is_file() and not p.is_symlink() and p.relative_to(stage).parts[0]!='DEBIAN']
        size=sum(p.stat().st_size for p in files)//1024
        data=re.sub(r'^Installed-Size: \d+$',f'Installed-Size: {size}',data,flags=re.M)
        control.write_text(data.replace('Version: 1.5.3\n',f'Version: {VERSION}\n').replace('Archflow 1.5.3','Archflow 2.0.0'))
        (stage/'DEBIAN/md5sums').write_text(''.join(digest(f,'md5')+'  '+f.relative_to(stage).as_posix()+'\n' for f in sorted(files)))
        subprocess.run(['dpkg-deb','--root-owner-group','-Zxz','-z6','--build',str(stage),str(installer)],check=True)
    check(command('dpkg-deb','-f',str(installer),'Version')==VERSION,'Installer version mismatch')
    verify_packed_output(installer,runtime)
    sha=digest(installer)
    info.update(installer=NAME,installerSha256=sha,installerBytes=installer.stat().st_size)
    output_json(out/'BUILD-INFO.json',info)
    (out/'SHA256SUMS.txt').write_text(f'{sha}  {NAME}\n')
    print('PASS pinned public shell, all 784 runtime files, compiled engine identity and Debian metadata')
    print(sha,NAME)

if __name__=='__main__':
    main()
