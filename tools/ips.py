"""Make an IPS patch: python tools/ips.py original.nes patched.nes out.ips (RLE for long runs; the patched file may be
longer than the original, as the 256K demo ROM is)."""
import sys

def make(a, b):
    out = bytearray(b'PATCH')
    n = len(b); i = 0
    a = a + bytes(max(0, n - len(a)))
    while i < n:
        if a[i] == b[i] and i < len(a): i += 1; continue
        j = i
        while j < n and (a[j] != b[j] or (j + 1 < n and a[j + 1] != b[j + 1])) and j - i < 0xFFFF: j += 1
        chunk = b[i:j]
        k = 0
        while k < len(chunk):
            r = 1
            while k + r < len(chunk) and chunk[k + r] == chunk[k] and r < 0xFFFF: r += 1
            off = i + k
            assert off != 0x454F46                     # 'EOF' as an offset would end the patch early
            if r >= 16:
                out += off.to_bytes(3, 'big') + b'\0\0' + r.to_bytes(2, 'big') + bytes([chunk[k]]); k += r
            else:
                e = k
                while e < len(chunk) and e - k < 0xFFFF:
                    rr = 1
                    while e + rr < len(chunk) and chunk[e + rr] == chunk[e] and rr < 16: rr += 1
                    if rr >= 16: break
                    e += rr
                out += off.to_bytes(3, 'big') + (e - k).to_bytes(2, 'big') + chunk[k:e]; k = e
        i = j
    out += b'EOF'
    return bytes(out)

def apply(a, p):
    a = bytearray(a); i = 5
    while p[i:i + 3] != b'EOF':
        off = int.from_bytes(p[i:i + 3], 'big'); size = int.from_bytes(p[i + 3:i + 5], 'big'); i += 5
        if size == 0:
            r = int.from_bytes(p[i:i + 2], 'big'); data = bytes([p[i + 2]]) * r; i += 3
        else:
            data = p[i:i + size]; i += size
        if off + len(data) > len(a): a += bytes(off + len(data) - len(a))
        a[off:off + len(data)] = data
    return bytes(a)

if __name__ == '__main__':
    a = open(sys.argv[1], 'rb').read(); b = open(sys.argv[2], 'rb').read()
    p = make(a, b)
    assert apply(a, p) == b, 'patch does not reproduce the ROM'
    open(sys.argv[3], 'wb').write(p)
    print('ips', len(p), 'bytes, checked')
