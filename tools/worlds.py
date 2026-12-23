"""Decode and draw the original stages of worlds 1-3 from the first-release ROM. python tools/worlds.py -> shots/orig_W-S.png"""
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); ROOT = os.path.join(HERE, '..')
RAW = open(os.path.join(ROOT, 'rom', 'Kid Icarus (USA, Europe).nes'), 'rb').read()[16:]
import w1map
class Mem:
    def __init__(s, off, base): s.o, s.b = off, base
    def __call__(s, a): return RAW[s.o + a - s.b]
    def w(s, a): return s(a) | s(a + 1) << 8
W = {1: Mem(0x19940, 0x7000), 2: Mem(0x8000, 0x8000), 3: Mem(0x1A790, 0x7000)}
STAGES = {1: 0x7BF0, 2: 0xBB04, 3: 0x772B}
PIECES = {1: 0x7C7C, 2: 0xBBE2, 3: 0x77AD}
BLOCKS = {1: 0x799C, 2: 0xB930, 3: 0x74D7}
PAGE = {1: 0x80, 2: 0x88, 3: 0x90}
def b3w(a): return RAW[0xC000 + a - 0x8000] | RAW[0xC000 + a - 0x7FFF] << 8
def chr_of(world): # the shared 8K of bank 0 + the world's two 1K blocks of bank 1 ($C0C9)
    c = bytearray(RAW[:0x2000]); o = 0x4000 + (PAGE[world] - 0x80) * 256
    c[0xC00:0x1000] = RAW[o:o + 0x400]; c[0x1C00:0x2000] = RAW[o + 0x400:o + 0x800]
    return bytes(c)
def screens(world, stage):
    m = W[world]; p = m.w(STAGES[world] + 2 * stage); out = []
    while m(p + 1) != 0xFF and len(out) < 60: out.append(m.w(p)); p += 2
    return out
PALIDX = {1: (0x7DA4, 0x7DA7), 2: (0xBE33, 0xBE36), 3: (0x78C9, 0x78CC)}
def pals(world, stage):   # 32 bytes: background then sprites. The index table gives the LAST byte's position
    m = W[world]; i, t = PALIDX[world]; e = m(i + stage)
    return [m(t + e - 31 + k) for k in range(32)]
def btab(world): return [W[world](BLOCKS[world] + i) for i in range(0x1C4)]
def grid(world, stage):   # list of (blocks 15x16, palettes 15x16)
    m = W[world]
    return [w1map.decode_screen(p, PIECES[world], m, m.w)[:2] for p in screens(world, stage)]
def groups(world, stage):
    """the stage's own enemy tables, one value per screen: group A, group B (and the Reaper tables)"""
    m = W[world]; T = {1: (0x7CD0, 0x7D05, 0x7D3A, 0x7D6F), 2: (0xBC3F, None, 0xBCF9, None), 3: (0x77E1, 0x781B, 0x7855, 0x788F)}[world]
    n = len(screens(world, stage)); out = []
    for t in T:
        if t is None: out.append(None); continue
        p = m.w(t + 2 * stage); out.append([m(p + i) for i in range(n + 1)])
    return out
DOORW = {1: (2, 0x8056), 2: (2, 0x99F6), 3: (3, 0x8056)}
def doors(world, stage):  # (screen, yx, block)
    b, a = DOORW[world]; p = RAW[b * 0x4000 + a - 0x8000] | RAW[b * 0x4000 + a - 0x7FFF] << 8; out = []
    f = lambda x: RAW[7 * 0x4000 + x - 0xC000]
    while f(p) != 0xFF:
        if f(p) == stage: out.append((f(p + 1), f(p + 2), f(p + 3)))
        p += 4
    return out
def sheet(world, stage, per=8):
    c, bt, pl = chr_of(world), btab(world), pals(world, stage); g = grid(world, stage)
    ims = [w1map.render(b, p, c, bt, pl, (0, 1, 2, 3)) for b, p in g]
    rows = (len(ims) + per - 1) // per
    out = Image.new('RGB', (per * 264, rows * 248), (90, 0, 90))
    for i, im in enumerate(ims): out.paste(Image.fromarray(im), ((i % per) * 264, (i // per) * 248))
    out.resize((out.width * 5 // 8, out.height * 5 // 8), Image.LANCZOS).save(os.path.join(ROOT, 'shots', 'orig_%d-%d.png' % (world, stage + 1)))
if __name__ == '__main__':
    for w in (1, 2, 3):
        for s in range(3):
            sheet(w, s); g = groups(w, s)
            print('%d-%d' % (w, s + 1), 'A', g[0]); print('    RA', g[1]); print('    B ', g[2]); print('    RB', g[3]); print('    doors', [(a, hex(b), hex(c)) for a, b, c in doors(w, s)])
