"""Package an unchanged, previously compiled iOS 27.0 shell with current web resources."""
import json, re, tempfile
import hashlib, os, plistlib, struct, subprocess, sys, zipfile
from pathlib import Path

app = Path('DatawhaleReader')
root = 'Payload/DatawhaleReader.app/'
def native(tree):
    rows = subprocess.check_output(['git','ls-tree','-r',tree,'DatawhaleReader']).splitlines()
    return [line for line in rows if b'\tDatawhaleReader/Resources/' not in line
            and not line.endswith(b'\tDatawhaleReader/Info.plist')]

def pack(source, digest, base):
    assert native('HEAD') == native(base)
    assert hashlib.sha256(source.read_bytes()).hexdigest() == digest
    current = plistlib.loads((app/'Info.plist').read_bytes())
    version = current['CFBundleShortVersionString']
    assert 'v'+version == os.environ['RELEASE_TAG']
    with zipfile.ZipFile(source) as old:
        previous = plistlib.loads(old.read(root+'Info.plist'))
        original = plistlib.loads(subprocess.check_output(['git','show',base+':DatawhaleReader/Info.plist']))
        for key in ('CFBundleShortVersionString','CFBundleVersion','CFBundleIdentifier'):
            original[key] = previous[key] = current[key]
        assert original == current and previous['DTSDKName']=='iphoneos27.0'
        exe = old.read(root+'DatawhaleReader')
        pos = 32
        for _ in range(struct.unpack_from('<I',exe,16)[0]):
            cmd,size = struct.unpack_from('<II',exe,pos)
            if cmd == 50:
                assert struct.unpack_from('<III',exe,pos+8) == (2,27<<16,27<<16)
                break
            pos += size
        else:
            raise ValueError('missing Mach-O version')
        target = Path(f'datawhale-{version}.ipa')
        assert target.resolve() != source.resolve()
        with zipfile.ZipFile(target,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=1) as out:
            for f in old.infolist():
                if f.is_dir() or f.filename in (root+'DatawhaleReader',root+'Assets.car') or f.filename.startswith(root+'AppIcon'):
                    out.writestr(f,old.read(f),compresslevel=1)
            out.writestr(root+'Info.plist',plistlib.dumps(previous))
            for f in sorted((app/'Resources').iterdir()):
                assert f.is_file() and root+f.name not in out.namelist()
                out.write(f,root+f.name)
    with zipfile.ZipFile(target) as z:
        assert z.testzip() is None
        assert z.getinfo(root+'DatawhaleReader').external_attr >> 16 & 0o111
    print(target)

def reuse(release):
    tag = release['tag_name']
    assert re.fullmatch(r'v[0-9]+(?:[.][0-9]+)*',tag)
    assert native('HEAD') == native(tag)
    name = f'datawhale-{tag[1:]}.ipa'
    asset = next(x for x in release['assets'] if x['name']==name)
    digest = asset['digest']
    assert digest.startswith('sha256:')
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp)/name
        subprocess.run(['gh','release','download',tag,'-p',name,'-O',str(source)],check=True,timeout=30)
        pack(source,digest[7:],tag)

if __name__ == '__main__':
    if not __debug__:
        raise RuntimeError('Package checks must be enabled')
    reuse(json.loads(Path(sys.argv[1]).read_text()))
