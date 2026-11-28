#!/usr/bin/env python3
"""Create and apply IPS patches (with RLE records and the >EOF size-extension that
IPS allows; offsets are limited to 16 MiB by the format).

    tools/ips.py make ORIGINAL MODIFIED PATCH.ips
    tools/ips.py apply ORIGINAL PATCH.ips OUTPUT
"""
import sys

MAX_RUN = 0xFFFF


def make(orig, mod):
    out = bytearray(b'PATCH')
    i, n = 0, len(mod)
    while i < n:
        if i < len(orig) and orig[i] == mod[i]:
            i += 1
            continue
        # a changed (or appended) run; allow short equal gaps to avoid record overhead
        j = i
        while j < n and j - i < MAX_RUN:
            if j < len(orig) and orig[j] == mod[j]:
                k = j
                while k < n and k < len(orig) and orig[k] == mod[k] and k - j < 6:
                    k += 1
                if k - j >= 6 or k >= n:
                    break
                j = k
            else:
                j += 1
        chunk = mod[i:j]
        if i == 0x454F46:          # "EOF" as an offset would end the patch early
            chunk = mod[i - 1:j]
            i -= 1
        if len(chunk) > 3 and chunk.count(chunk[0]) == len(chunk):
            out += i.to_bytes(3, 'big') + b'\0\0' + len(chunk).to_bytes(2, 'big') + chunk[:1]
        else:
            out += i.to_bytes(3, 'big') + len(chunk).to_bytes(2, 'big') + chunk
        i = j
    out += b'EOF'
    if len(mod) < len(orig):
        out += len(mod).to_bytes(3, 'big')   # truncation extension
    return bytes(out)


def apply(orig, patch):
    if patch[:5] != b'PATCH':
        raise ValueError('not an IPS patch')
    out = bytearray(orig)
    p = 5
    while patch[p:p + 3] != b'EOF':
        off = int.from_bytes(patch[p:p + 3], 'big')
        size = int.from_bytes(patch[p + 3:p + 5], 'big')
        p += 5
        if size == 0:
            size = int.from_bytes(patch[p:p + 2], 'big')
            data = patch[p + 2:p + 3] * size
            p += 3
        else:
            data = patch[p:p + size]
            p += size
        if len(out) < off + size:
            out.extend(b'\0' * (off + size - len(out)))
        out[off:off + size] = data
    p += 3
    if len(patch) >= p + 3:
        del out[int.from_bytes(patch[p:p + 3], 'big'):]
    return bytes(out)


if __name__ == '__main__':
    if len(sys.argv) == 5 and sys.argv[1] == 'make':
        a, b = open(sys.argv[2], 'rb').read(), open(sys.argv[3], 'rb').read()
        ips = make(a, b)
        assert apply(a, ips) == b, 'internal error: patch does not reproduce the target'
        open(sys.argv[4], 'wb').write(ips)
        print(f'{sys.argv[4]}: {len(ips)} bytes')
    elif len(sys.argv) == 5 and sys.argv[1] == 'apply':
        a, ips = open(sys.argv[2], 'rb').read(), open(sys.argv[3], 'rb').read()
        open(sys.argv[4], 'wb').write(apply(a, ips))
        print('wrote', sys.argv[4])
    else:
        print(__doc__)
        sys.exit(1)
