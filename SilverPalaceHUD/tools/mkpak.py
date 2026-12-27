"""Writes an uncompressed, unencrypted UE pak v11.

usage: mkpak.py OUT.pak MOUNT SEED FILE [FILE ...]
Every FILE is stored under its base name, directly below MOUNT.
"""
import hashlib
import os
import struct
import sys

M64 = (1 << 64) - 1


def fstr(s):
    return struct.pack('<i', len(s) + 1) + s.encode('ascii') + b'\0'


def fnv(path, seed):
    h = (0xcbf29ce484222325 + seed) & M64
    for b in path.lower().encode('utf-16le'):
        h = ((h ^ b) * 0x00000100000001b3) & M64
    return h


def build(files, mount, seed=0):
    """files: list of (name, bytes)"""
    body, enc, locs = b'', b'', []
    for name, data in files:
        sha = hashlib.sha1(data).digest()
        off = len(body)
        body += struct.pack('<QQQI', 0, len(data), len(data), 0) + sha + struct.pack('<BI', 0, 0) + data
        locs.append((name, len(enc)))
        # 32-bit safe offset, uncompressed size and size; no compression, no blocks
        enc += struct.pack('<III', 0xE0000000, off, len(data))
    phi = struct.pack('<I', len(locs))
    for name, o in locs:
        phi += struct.pack('<Qi', fnv(name, seed), o)
    phi += struct.pack('<I', 0)
    fdi = struct.pack('<I', 1) + fstr('/') + struct.pack('<I', len(locs))
    for name, o in locs:
        fdi += fstr(name) + struct.pack('<i', o)

    head = fstr(mount) + struct.pack('<IQ', len(files), seed)
    size = len(head) + 2 * (4 + 8 + 8 + 20) + 4 + len(enc) + 4
    base = len(body)
    idx = head
    idx += struct.pack('<IQQ', 1, base + size, len(phi)) + hashlib.sha1(phi).digest()
    idx += struct.pack('<IQQ', 1, base + size + len(phi), len(fdi)) + hashlib.sha1(fdi).digest()
    idx += struct.pack('<I', len(enc)) + enc + struct.pack('<I', 0)
    assert len(idx) == size
    foot = b'\0' * 16 + b'\0' + struct.pack('<IIQQ', 0x5A6F12E1, 11, base, size) + hashlib.sha1(idx).digest() + b'\0' * 160
    return body + idx + phi + fdi + foot


if __name__ == '__main__':
    out, mount, seed = sys.argv[1], sys.argv[2], int(sys.argv[3], 0)
    files = [(os.path.basename(p), open(p, 'rb').read()) for p in sys.argv[4:]]
    blob = build(files, mount, seed)
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with open(out, 'wb') as f:
        f.write(blob)
    print(out, len(blob), 'bytes,', len(files), 'files')
