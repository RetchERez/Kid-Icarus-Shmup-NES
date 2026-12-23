"""Release GIF: 15 fps, 2x native, small. python tools/gif.py OUT.gif PREFIX:FIRST:COUNT ...   (pictures work/run/PREFIX_?????.png, one per 4 game frames)
Every frame is stored as the changed box, with unchanged pixels transparent or not, whichever is smaller."""
import sys, glob, os, io
import numpy as np
from PIL import Image
def lzw(ix, bits, keep=0):           # keep: pixels to go on with a full table before clearing it
    clear, end = 1 << bits, (1 << bits) + 1; out = bytearray(); acc = n = 0
    def put(c, w):
        nonlocal acc, n
        acc |= c << n; n += w
        while n >= 8: out.append(acc & 255); acc >>= 8; n -= 8
    since = 0; d = {}; w = bits + 1; nxt = end + 1; put(clear, w); it = iter(ix.tobytes()); cur = next(it)
    for p in it:
        k = cur << 8 | p; c = d.get(k)
        if c is not None: cur = c; continue
        put(cur, w)
        if nxt < 4096:
            d[k] = nxt
            if nxt == 1 << w and w < 12: w += 1
            nxt += 1
        else:
            since += 1
            if since > keep: put(clear, w); d = {}; w = bits + 1; nxt = end + 1; since = 0
        cur = p
    put(cur, w); put(end, w)
    if n: out.append(acc & 255)
    r = bytearray([bits])
    for i in range(0, len(out), 255): r += bytes([len(out[i:i + 255])]) + out[i:i + 255]
    return bytes(r + b'\0')
def make(out, clips):
    fr = []; marks = []
    for c in clips:
        g, a, n = c.split(':'); fs = sorted(glob.glob('work/run/%s_?????.png' % g))[int(a):int(a) + int(n)]
        fr += [np.array(Image.open(f).convert('RGB')) for f in fs]; marks.append(len(fr))
    cols = sorted({tuple(int(q) for q in c) for f in fr for c in np.unique(f.reshape(-1, 3), axis=0)}); assert len(cols) < 64
    m = {c[0] << 16 | c[1] << 8 | c[2]: i for i, c in enumerate(cols)}; T = len(cols); bits = max(2, (T).bit_length())
    pal = b''.join(bytes(c) for c in cols) + bytes(3 * ((1 << bits) - len(cols)))
    H, W = fr[0].shape[:2]
    o = bytearray(b'GIF89a' + (W * 2).to_bytes(2, 'little') + (H * 2).to_bytes(2, 'little') + bytes([0xF0 | bits - 1, 0, 0]) + pal + b'\x21\xFF\x0BNETSCAPE2.0\x03\x01\0\0\0')
    prev = None; sizes = []; last = len(o)
    for i, f in enumerate(fr):
        v = f.astype(int); v = v[..., 0] << 16 | v[..., 1] << 8 | v[..., 2]; ix = np.vectorize(m.get)(np.unique(v))[np.unique(v, return_inverse=True)[1]].reshape(H, W).astype(np.uint8)
        y0, y1, x0, x1 = 0, H, 0, W; cand = [(ix, False)]
        if prev is not None:
            d = ix != prev
            if d.any(): ys, xs = np.where(d.any(1))[0], np.where(d.any(0))[0]; y0, y1, x0, x1 = ys[0], ys[-1] + 1, xs[0], xs[-1] + 1
            else: y1 = x1 = 1
            cand = [(ix, False), (np.where(d, ix, T).astype(np.uint8), True)]
        best = min(((lzw(np.ascontiguousarray(np.repeat(np.repeat(c[y0:y1, x0:x1], 2, 0), 2, 1)), bits, k), t) for c, t in cand for k in (0, 600, 1500, 1 << 30)), key=lambda z: len(z[0]))
        o += b'\x21\xF9\x04' + bytes([4 | best[1]]) + (7 if i % 3 != 2 else 6).to_bytes(2, 'little') + bytes([T, 0]) + b'\x2C' + b''.join(int(q * 2).to_bytes(2, 'little') for q in (x0, y0, x1 - x0, y1 - y0)) + b'\0' + best[0]
        prev = ix
        if i + 1 in marks: sizes.append(len(o) - last); last = len(o)
    o += b';'; open(out, 'wb').write(o); return len(o), len(fr), sizes, fr
if __name__ == '__main__':
    n, k, s, fr = make(sys.argv[1], sys.argv[2:]); im = Image.open(sys.argv[1]); assert im.n_frames == k
    for i in range(k):
        im.seek(i); assert (np.array(im.convert('RGB'))[::2, ::2] == fr[i]).all(), i
    print(n, 'bytes', k, 'frames', im.size, 'per clip', s)
