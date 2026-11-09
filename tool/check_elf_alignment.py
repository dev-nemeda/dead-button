#!/usr/bin/env python3
"""Check 64-bit Android PT_LOAD alignment in an AAB, without executing libraries.

This is static build evidence only; a 16KB-page Android runtime test remains a
separate release check. No extraction, signing, keystores or uploads are used.
"""
import argparse
from pathlib import Path
import struct
import sys
import zipfile


def load_segments(data):
    if len(data) < 64 or data[:4] != b'\x7fELF' or data[4] != 2 or data[5] not in (1, 2):
        raise ValueError('Expected a complete 64-bit ELF header')
    endian = '<' if data[5] == 1 else '>'
    offset = struct.unpack_from(endian + 'Q', data, 32)[0]
    entry_size, count = struct.unpack_from(endian + 'HH', data, 54)
    if entry_size < 56 or count == 0 or offset + entry_size * count > len(data):
        raise ValueError('Invalid ELF program header table')
    result = []
    for i in range(count):
        start = offset + entry_size * i
        if struct.unpack_from(endian + 'I', data, start)[0] != 1:
            continue
        file_offset, virtual_address = struct.unpack_from(endian + 'QQ', data, start + 8)
        alignment = struct.unpack_from(endian + 'Q', data, start + 48)[0]
        result.append((alignment, file_offset, virtual_address))
    if not result:
        raise ValueError('No PT_LOAD segments found')
    return result


def inspect_bundle(path):
    issues, observed = [], {}
    try:
        with zipfile.ZipFile(path) as archive:
            libraries = [name for name in archive.namelist() if name.endswith('.so')
                         and any('/lib/' + abi + '/' in name for abi in ('arm64-v8a', 'x86_64'))]
            if not libraries:
                issues.append('No 64-bit Android native libraries found; no alignment evidence')
            for name in libraries:
                try:
                    segments = load_segments(archive.read(name))
                    observed[name] = [segment[0] for segment in segments]
                    if any(a < 16384 or a & (a - 1) or off % 16384 != addr % 16384
                           for a, off, addr in segments):
                        issues.append(f'{name}: PT_LOAD requires at least 16384-byte alignment and congruent offsets')
                except (ValueError, struct.error) as error:
                    issues.append(f'{name}: {error}')
    except (OSError, zipfile.BadZipFile, RuntimeError) as error:
        issues.append(f'Cannot read bundle: {error}')
    return issues, observed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('bundle', type=Path)
    args = parser.parse_args()
    issues, observed = inspect_bundle(args.bundle)
    for name, alignments in observed.items():
        print(f'{name}: PT_LOAD alignments {alignments}')
    if issues:
        for issue in issues:
            print('FAIL: ' + issue, file=sys.stderr)
        return 1
    print(f'PASS: static 16KB PT_LOAD alignment in {len(observed)} 64-bit libraries.')
    print('NOT CHECKED: 16KB-page runtime, device performance, APK ZIP alignment or production signing.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
