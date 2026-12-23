"""Encode the sideways 1-1 (15 x 192 blocks + palettes) into the flight stage's level format, as one blob that the
game copies from bank 8 to cartridge RAM $7000 at the start of the flight stage (src/demo_fixed.s).

Blob ($7000):
  $7000  stage list: 3 words (stages 0-2 all point at the screen list)
  $7006  screen list: one word per screen, then $FF $FF
         piece table: one word per piece
         pieces: one row each: (start column 0 << 4 | count), blocks..., $FF
         screens: attribute byte (whole-screen palette), [YX, piece, palette]..., $FD
Each screen is cut into runs of blocks that share a palette (at most 8 long: the row buffer is $54-$5B); equal runs share one piece.
"""
import os, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..')
BASE = 0x7000; LIMIT = 0x0480    # $7480-$75FF enemy RAM, $77C5-$7EFF world 1 chamber rooms
B2 = 0x7600; B2_END = 0x7700      # second area: nothing reads or writes $7600-$76FF in the stage or the chambers
                                  # (checked with RWATCH); pieces and screens that do not fit under $7480 go here

def encode(FB, FP):
    H, FW = FB.shape; NS = FW // 16
    pieces = {}; plist = []
    screens = []
    for s in range(NS):
        b = FB[:, s * 16:(s + 1) * 16]; p = FP[:, s * 16:(s + 1) * 16]
        vals, cnt = np.unique(p[b != 0], return_counts=True)
        attr = int(vals[np.argmax(cnt)]) if len(vals) else 0
        pl = []
        for r in range(H):
            c = 0
            while c < 16:
                if b[r, c] == 0: c += 1; continue
                pa = p[r, c]; run = []
                while c < 16 and b[r, c] != 0 and p[r, c] == pa and len(run) < 8:   # the game buffers a row in $54-$5B
                    run.append(int(b[r, c])); c += 1
                key = tuple(run)
                if key not in pieces:
                    pieces[key] = len(plist); plist.append(key)
                pl.append(((r << 4) | (c - len(run)), pieces[key], int(pa)))
        screens.append((attr, pl))
    # one blank screen after the last: the loader reads the screen to the right of the view when the scroll stops
    screens.append((0, [])); NS += 1
    assert len(plist) < 256, len(plist)
    # lay out: header (stage list, screen list, piece table) first, then pieces and screens in order; an item that
    # would cross $7480 goes to the second area at $7600 (the game only follows pointers, so the split is free)
    sl = BASE + 6
    pt = sl + 2 * NS + 2
    cur = pt + 2 * len(plist)
    mem = {}
    def place(data):
        nonlocal cur
        if cur < BASE + LIMIT and cur + len(data) > BASE + LIMIT:
            cur = B2
        assert cur + len(data) <= (BASE + LIMIT if cur < B2 else B2_END), 'level does not fit: %04X' % (cur + len(data))
        a = cur
        for i, v in enumerate(data): mem[a + i] = v
        cur += len(data)
        return a
    paddr = [place(bytes([len(key)]) + bytes(key) + bytes([0xFF])) for key in plist]
    saddr = []
    for attr, pl in screens:
        sb = bytearray([attr])
        for yx, pc, pa in pl: sb += bytes([yx, pc, pa])
        sb.append(0xFD)
        saddr.append(place(sb))
    head = bytearray()
    for _ in range(3): head += sl.to_bytes(2, 'little')
    for x in saddr: head += x.to_bytes(2, 'little')
    head += bytes([0xFF, 0xFF])
    for x in paddr: head += x.to_bytes(2, 'little')
    for i, v in enumerate(head): mem[BASE + i] = v
    top = max(mem) + 1
    blob = bytearray(top - BASE)       # $7480-$75FF stays 0 (LoadDemo clears it anyway)
    for a, v in mem.items(): blob[a - BASE] = v
    used = sum(1 for a in mem if a < B2), sum(1 for a in mem if a >= B2)
    return bytes(blob), dict(stage_list=BASE, piece_table=pt, pieces=len(plist), screens=NS - 1,
                             bytes_7000=used[0], bytes_7600=used[1], free=LIMIT + (B2_END - B2) - used[0] - used[1])

def decode_check(blob, FB, FP):
    """Decode the blob with the game's rules (w1map.decode_screen) and compare with the grid."""
    import sys; sys.path.insert(0, HERE)
    from w1map import decode_screen
    mem = lambda x: blob[x - BASE]
    wd = lambda x: mem(x) | mem(x + 1) << 8
    sl = wd(BASE); pt = None
    NS = FB.shape[1] // 16
    n = 0
    while mem(sl + 2 * n + 1) != 0xFF: n += 1
    assert n == NS + 1, n
    pt = sl + 2 * n + 2
    for s in range(NS):
        blk, pal, attr, pl = decode_screen(wd(sl + 2 * s), pt, mem, wd)
        want = FB[:, s * 16:(s + 1) * 16]
        assert (blk == want).all(), ('blocks differ on screen', s)
        m = want != 0
        assert (pal[m] == FP[:, s * 16:(s + 1) * 16][m]).all(), ('palettes differ on screen', s)
    return True

def blob_from_file():
    FB, FP = np.load(os.path.join(ROOT, 'work', 'flight_blocks.npy'))
    blob, info = encode(FB, FP)
    decode_check(blob, FB, FP)
    return blob, info

if __name__ == '__main__':
    blob, info = blob_from_file()
    print(info)
