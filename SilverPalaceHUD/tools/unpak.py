"""Reader for unencrypted UE pak v11 files: lists entries and extracts them."""
import os
import struct
import sys
import zlib


def unpak(f, out):
    d = open(f, 'rb').read()
    i = d.rfind(bytes.fromhex('e1126f5a'))
    ver, off, size = struct.unpack_from('<IQQ', d, i + 4)
    methods = [d[i + 44 + 32 * k:i + 76 + 32 * k].rstrip(b'\0').decode('latin1') for k in range(5)]
    print(f, 'ver', ver, 'idx', off, size, methods)
    p = off

    def S():
        nonlocal p
        n, = struct.unpack_from('<i', d, p)
        p += 4
        if n < 0:
            s = d[p:p - 2 * n].decode('utf-16le')
            p += -2 * n
        else:
            s = d[p:p + n].decode('latin1')
            p += n
        return s.rstrip('\0')

    mount = S()
    cnt, seed = struct.unpack_from('<IQ', d, p)
    p += 12
    print('mount', mount, 'count', cnt, 'seed', hex(seed))
    h, = struct.unpack_from('<I', d, p)
    p += 4
    if h:
        print('pathhash', struct.unpack_from('<QQ', d, p))
        p += 36
    h, = struct.unpack_from('<I', d, p)
    p += 4
    fo, fs = struct.unpack_from('<QQ', d, p)
    p += 36
    n, = struct.unpack_from('<I', d, p)
    p += 4
    enc = d[p:p + n]
    p = fo
    nd, = struct.unpack_from('<I', d, p)
    p += 4
    for _ in range(nd):
        dn = S()
        nf, = struct.unpack_from('<I', d, p)
        p += 4
        for _ in range(nf):
            fn = S()
            eo, = struct.unpack_from('<i', d, p)
            p += 4
            q = eo
            fl, = struct.unpack_from('<I', enc, q)
            q += 4
            m = (fl >> 23) & 0x3f
            e = (fl >> 22) & 1
            if fl & 0x3f == 0x3f:
                q += 4

            def V(b):
                nonlocal q
                if fl >> b & 1:
                    v, = struct.unpack_from('<I', enc, q)
                    q += 4
                else:
                    v, = struct.unpack_from('<Q', enc, q)
                    q += 8
                return v

            o = V(31)
            us = V(30)
            if m == 0:
                data = d[o + 53:o + 53 + us]
            else:
                V(29)
                nb, = struct.unpack_from('<I', d, o + 48)
                bl = [struct.unpack_from('<QQ', d, o + 52 + 16 * k) for k in range(nb)]
                data = b''.join(zlib.decompress(d[o + a:o + b]) if methods[m - 1] == 'Zlib' else d[o + a:o + b]
                                for a, b in bl)
            path = (mount + dn + fn).replace('../', '').lstrip('/').replace('//', '/')
            print(' ', path, us, 'method', m, 'enc', e)
            t = os.path.join(out, path)
            os.makedirs(os.path.dirname(t), exist_ok=True)
            with open(t, 'wb') as h2:
                h2.write(data)


unpak(sys.argv[1], sys.argv[2])
