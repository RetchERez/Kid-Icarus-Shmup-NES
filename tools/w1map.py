"""Decode world 1's level data (screens of placed pieces) from the ROM and render 1-1's screens.

The format is the one the flight stage uses too (bank 2 $9791 = bank 3 $B8AB):
  stage list $7BF0 (word per stage) -> screen pointers (word each, $FF high byte ends)
  screen: attr byte (whole-screen palette 0-3), then [YX, piece, palette] triples, $FD ends
  piece ($7C7C word table): rows of (start column << 4 | count, blocks...), $FF ends
Block map: 16 x 15 blocks, index row * 16 + col; runs stop at column 15 (the right edge).
"""
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..')
RAW = open(os.path.join(ROOT, 'rom', 'Kid Icarus (USA, Europe).nes'), 'rb').read()[16:]
W1 = RAW[0x19940:0x19940 + 0xF00]           # copied to $7000 for world 1

def m(a): return W1[a - 0x7000]
def w(a): return m(a) | m(a + 1) << 8

STAGES, PIECES, BLOCKS = 0x7BF0, 0x7C7C, 0x799C

def screen_list(stage):
    p = w(STAGES + stage * 2); out = []
    while m(p + 1) != 0xFF:
        out.append(w(p)); p += 2
    return out

def piece_rows(n, pieces=PIECES, mem=m, wd=w):
    p = wd(pieces + n * 2); rows = []
    while mem(p) != 0xFF:
        h = mem(p); c = h & 15
        rows.append((h >> 4, [mem(p + 1 + i) for i in range(c)])); p += 1 + c
    return rows

def decode_screen(p, pieces=PIECES, mem=m, wd=w):
    """-> (blocks 15x16, palette 15x16, attr byte, placements)"""
    attr = mem(p) & 3
    blk = np.zeros((15, 16), np.uint8); pal = np.full((15, 16), attr, np.uint8)
    pl = []; q = p + 1
    while mem(q) != 0xFD:
        yx, pc, pa = mem(q), mem(q + 1), mem(q + 2); pl.append((yx, pc, pa)); q += 3
        r0, c0 = yx >> 4, yx & 15
        for i, (sc, bl) in enumerate(piece_rows(pc, pieces, mem, wd)):
            r = r0 + i
            if r >= 15: break
            for j, b in enumerate(bl):
                c = c0 + sc + j
                if c > 15: break
                blk[r, c] = b; pal[r, c] = pa & 3
                if c >= 15: break
    return blk, pal, attr, pl

# --- rendering -------------------------------------------------------------------------------------------------
NES = [0x666666,0x002A88,0x1412A7,0x3B00A4,0x5C007E,0x6E0040,0x6C0600,0x561D00,0x333500,0x0B4800,0x005200,0x004F08,0x00404D,0,0,0,
0xADADAD,0x155FD9,0x4240FF,0x7527FE,0xA01ACC,0xB71E7B,0xB53120,0x994E00,0x6B6D00,0x388700,0x0C9300,0x008F32,0x007C8D,0,0,0,
0xFFFEFF,0x64B0FF,0x9290FF,0xC676FF,0xF36AFF,0xFE6ECC,0xFE8170,0xEA9E22,0xBCBE00,0x88D800,0x5CE430,0x45E082,0x48CDDE,0x4F4F4F,0,0,
0xFFFEFF,0xC0DFFF,0xD3D2FF,0xE8C8FF,0xFBC2FF,0xFEC4EA,0xFECCC5,0xF7D8A5,0xE4E594,0xCFEF96,0xBDF4AB,0xB3F3CC,0xB5EBF2,0xB8B8B8,0,0]

def tile(chr_, t, table=1):
    b = table * 0x1000 + t * 16
    lo = np.frombuffer(chr_[b:b+8], np.uint8); hi = np.frombuffer(chr_[b+8:b+16], np.uint8)
    bits = np.arange(7, -1, -1)
    return (((lo[:, None] >> bits) & 1) | (((hi[:, None] >> bits) & 1) << 1)).astype(np.uint8)

def render(blk, pal, chr_, btab, pals, order=(0, 2, 1, 3)):
    """order: which of the 4 table bytes go TL, TR, BL, BR"""
    im = np.zeros((240, 256, 3), np.uint8)
    for r in range(15):
        for c in range(16):
            b = int(blk[r, c]); t = btab[b*4:b*4+4]
            for k, (dy, dx) in enumerate(((0, 0), (0, 8), (8, 0), (8, 8))):
                px = tile(chr_, t[order[k]])
                cols = [pals[pal[r, c] * 4 + i] for i in range(4)]
                rgb = np.array([[(NES[cols[v] & 0x3F] >> s) & 255 for s in (16, 8, 0)] for v in range(4)], np.uint8)
                im[r*16+dy:r*16+dy+8, c*16+dx:c*16+dx+8] = rgb[px]
    return im

def w1_assets():
    chr_ = open(os.path.join(ROOT, 'work', 'dump', 'm2', 'm2_0480.chr'), 'rb').read()
    btab = W1[BLOCKS - 0x7000:BLOCKS - 0x7000 + 0x1C4]
    pals = list(RAW[0x1A6E7:0x1A6E7 + 16])
    return chr_, btab, pals

if __name__ == '__main__':
    chr_, btab, pals = w1_assets()
    scr = screen_list(0)
    print('1-1 screens:', len(scr), [hex(s) for s in scr])
    ims = []
    for i, s in enumerate(scr):
        blk, pal, attr, pl = decode_screen(s)
        print(i, hex(s), 'attr', attr, 'placements', len(pl))
        ims.append(render(blk, pal, chr_, btab, pals, tuple(int(x) for x in (sys.argv[1] if len(sys.argv) > 1 else '0123'))))
    # climb order: screen 0 at the bottom
    Image.fromarray(np.vstack(ims[::-1])).save(os.path.join(ROOT, 'shots', 'w1_11_decoded.png'))
