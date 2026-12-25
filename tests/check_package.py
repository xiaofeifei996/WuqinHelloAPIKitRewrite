#!/usr/bin/env python3
"""Validate the actual RootHide DEB; never install or execute its payload."""
import hashlib
import io
import plistlib
import struct
import sys
import tarfile
import tempfile
from pathlib import Path, PurePosixPath
from check_macho import inspect

NAME = 'WuqinHelloAPIKitRewrite'
BASE = 'Library/MobileSubstrate/DynamicLibraries/' + NAME
PACKAGE = 'com.wuqin.helloapikitrewrite'


def require(ok, label):
    if not ok:
        raise SystemExit('REJECT: ' + label)


def deb_members(blob):
    require(blob[:8] == b'!<arch>\n', 'ar header')
    pos = 8
    members = {}
    while pos < len(blob):
        hdr = blob[pos:pos+60]
        require(len(hdr) == 60 and hdr[58:] == b'`\n', 'ar member header')
        name = hdr[:16].decode('ascii').strip().rstrip('/')
        size = int(hdr[48:58]); pos += 60
        require(0 <= size <= len(blob)-pos and name not in members, 'ar member')
        members[name] = blob[pos:pos+size]
        pos += size + (size % 2)
    require(list(members) == ['debian-binary','control.tar.gz','data.tar.gz'] and
            members['debian-binary'].strip() == b'2.0', 'unexpected Debian archive layout')
    return members


def files(blob):
    result = {}
    with tarfile.open(fileobj=io.BytesIO(blob), mode='r:gz') as tf:
        for m in tf:
            path = PurePosixPath(m.name)
            require(not path.is_absolute() and '..' not in path.parts, 'archive path')
            if m.isdir():
                continue
            require(m.isfile() and str(path) not in result and m.size < 8*1024*1024,
                    'unexpected or duplicate tar entry')
            result[str(path)] = tf.extractfile(m).read()
    return result


def verify(path, version):
    blob = path.read_bytes()
    members = deb_members(blob)
    metadata = files(members['control.tar.gz'])
    require('control' in metadata and set(metadata) <= {'control','md5sums'}, 'extra control files')
    lines = metadata['control'].decode('utf-8').splitlines()
    fields = dict(line.split(': ', 1) for line in lines if line)
    for key, value in [('Package', PACKAGE), ('Version', version), ('Architecture', 'iphoneos-arm64e')]:
        require(fields.get(key) == value, 'unexpected ' + key)
        print(key + ':', value)
    require({item.strip() for item in fields['Depends'].split(',')} == {
        'mobilesubstrate', 'firmware (>= 16.0)', 'com.iosdump.shellx', 'cn.zqbb.hello.keyboard.ai'
    }, 'dependencies')
    print('Depends:', fields['Depends'])
    data = files(members['data.tar.gz'])
    require(set(data) == {BASE+'.dylib', BASE+'.plist'}, 'unexpected payload contents')
    require(plistlib.loads(data[BASE+'.plist']) == {
        'Filter': {'Bundles': ['com.apple.springboard', 'com.apple.Preferences']}
    }, 'only SpringBoard and Settings')
    dylib = data[BASE+'.dylib']
    for marker in (b'cn.zqbb.snapper3.plugin.ai.action.%d', b'TBPJTG', b'NYIBQT',
                   b'prefs://root=shellx_hello', b'showURLSchemes', b'applicationOpenURL:',
                   b'applicationOpenURL:publicURLsOnly:', b'cn.zqbb.hello.keyboard.ai.screenshot.notif'):
        require(marker in dylib, 'missing implementation marker: ' + marker.decode())
    with tempfile.TemporaryDirectory() as tmp:
        p = Path(tmp)/(NAME+'.dylib'); p.write_bytes(dylib)
        inspect(p, 'arm64e', 'dylib')
    require(struct.unpack_from('<I', dylib, 8)[0] == 0x80000002, 'arm64e ABI v2')
    ids = []
    at = 32
    for _ in range(struct.unpack_from('<I', dylib, 16)[0]):
        cmd, size = struct.unpack_from('<II', dylib, at)
        if cmd == 0xd:
            start = struct.unpack_from('<I', dylib, at+8)[0]
            require(24 <= start < size, 'invalid LC_ID_DYLIB offset')
            ids.append(dylib[at+start:at+size].split(b'\0',1)[0].decode())
        at += size
    require(ids == ['@loader_path/.jbroot/'+BASE+'.dylib'], 'not a RootHide install name')
    print('ID:', ids[0])
    print('PASS: thin arm64e ABI v2, iOS 16.0, RootHide, SpringBoard + Settings, 2 payload files')
    print(path.name, len(blob), 'bytes, sha256='+hashlib.sha256(blob).hexdigest())


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit('usage: python3 tests/check_package.py VERSION FILE.deb')
    verify(Path(sys.argv[2]), sys.argv[1])
