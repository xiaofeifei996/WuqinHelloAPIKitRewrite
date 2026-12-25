#!/usr/bin/env python3
"""Check *thin* iOS objects/dylibs. Never infer CPU subtype from a filename or DEB label."""
import argparse
import hashlib
import struct
import sys
from pathlib import Path


def inspect(path, arch, kind):
    b = path.read_bytes()
    magic, cpu, st, ft, n, size = struct.unpack_from('<6I', b)
    if magic != 0xfeedfacf or cpu != 0x100000c or ft != {'object': 1, 'dylib': 6}[kind]:
        raise ValueError('expected a thin ARM Mach-O ' + kind)
    target = {0: 'arm64', 2: 'arm64e'}.get(st & 0xffffff, 'unknown')
    pos, end = 32, 32 + size
    version = sig = None
    has_id = False
    if end > len(b) or n > size // 8:
        raise ValueError('truncated load commands')
    for _ in range(n):
        cmd, length = struct.unpack_from('<II', b, pos)
        if length < 8 or length % 8 or pos + length > end:
            raise ValueError('invalid load command')
        if cmd == 0x32 and length >= 24:
            version = struct.unpack_from('<III', b, pos + 8)
        if cmd == 0x1d and length >= 16:
            sig = struct.unpack_from('<II', b, pos + 8)
        if cmd == 0xd and length >= 24:
            has_id = True
        pos += length
    if pos != end or not version or version[:2] != (2, 0x100000):
        raise ValueError('expected PLATFORM_IOS, minimum version 16.0')
    sdk = version[2]
    print(f'{path.name}: {kind} actual={target} subtype=0x{st:08x} min=16.0 sdk={sdk >> 16}.{(sdk >> 8) & 255} bytes={len(b)} sha256={hashlib.sha256(b).hexdigest()}', flush=True)
    if target != arch:
        raise ValueError(f'expected {arch}, got {target}; do not package')
    if kind == 'dylib':
        if not has_id or sig is None:
            raise ValueError('dylib ID or signature record missing')
        offset, length = sig
        if offset < end or length < 12 or offset + length > len(b) or b[offset:offset+4] != bytes.fromhex('fade0cc0'):
            raise ValueError('invalid signature envelope')
        print('  LC_ID_DYLIB and embedded signature envelope present; not a trust check')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('arch', choices=['arm64','arm64e'])
    p.add_argument('kind', choices=['object','dylib'])
    p.add_argument('--stage', type=Path, help='Theos staging directory')
    p.add_argument('files', type=Path, nargs='*')
    a = p.parse_args()
    if a.stage is not None:
        if a.files or a.kind != 'dylib' or not a.stage.is_dir() or a.stage.resolve() == Path.cwd().resolve():
            p.error('expected only a valid staged dylib directory')
        a.files = list(a.stage.rglob('WuqinHelloAPIKitRewrite.dylib'))
        if len(a.files) != 1:
            p.error('expected exactly one staged WuqinHelloAPIKitRewrite.dylib')
    if not a.files:
        p.error('no files specified')
    for f in a.files:
        try:
            inspect(f, a.arch, a.kind)
        except (OSError, ValueError, struct.error) as exc:
            sys.exit(f'REJECT {f.name}: {exc}')
    print(f'PASS: {len(a.files)} thin {a.arch} {a.kind} file(s)')


if __name__ == '__main__':
    main()
