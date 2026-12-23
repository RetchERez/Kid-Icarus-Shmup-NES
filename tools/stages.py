"""Every side-scrolling stage -> one data block, copied from ROM to cartridge RAM $6100 when the stage starts.
$6100 3 words: stage list (all three -> the screen list)   $6106 number of screens   $6107 Pit's start x, $6108 y   $6109 two checkpoints (screen, x, y each; screen 0 = none)
$6110 palettes (32)   $6130 group A kind per screen (40)   $6158 group B (40)   $6180 placed objects (6 bytes each, $FF ends)
$6280 piece table (128 words)   $6380 block -> tiles table (452)   $6544 screen list, pieces, screens ... up to $6DFF"""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); ROOT = os.path.join(HERE, '..')
import worlds, convert, objects
BASE, END = 0x6100, 0x6E00
PLACED_B = {1: {3: 3}}          # world 1's Nettlers stand on ledges
def ledges(B, s):               # runs of standable tops on screen s with three open rows above: (row, first col, length)
    out = []
    for r in range(5, 15):
        c = 0
        while c < 16:
            x = s * 16 + c
            ok = lambda x: B[r, x] >= 0x40 and (B[r - 3:r, x] < 0x40).all() and not (0x20 <= B[r - 1, x] < 0x30)
            if not ok(x): c += 1; continue
            z = c
            while z < 16 and ok(s * 16 + z): z += 1
            out.append((r, c, z - c)); c = z
    return out
def stage_objects(world, stage, B):
    n = B.shape[1] // 16
    if (world, stage) == (1, 0):
        A, G = [0] * 40, [0] * 40; recs = []
        for wx, y, k, p1, p2 in objects.read():
            if k & 0x80:
                t = G if k == 0x82 else A
                for s in range(wx // 256, p1): t[s] = k & 0x7F
            else: recs.append((wx, y, k, p1, p2))
        return A, G, recs
    ga, ra, gb, rb = worlds.groups(world, stage); recs = []; used = set()
    A = (list(ga)[:n] + [0] * 40)[:40]; G = (list(gb)[:n] + [0] * 40)[:40]
    import kinds
    rm = kinds.REMAP.get(world, {}); A = [rm.get(v, v) for v in A]
    def put(s, k, r0, c0, mn, mx):
        best = None
        for r, c, l in ledges(B, s):
            if l < mn or (s, r, c) in used: continue
            d = 2 * abs(r - r0) + abs(c + l / 2 - c0) - min(l, 6)
            if best is None or d < best[0]: best = (d, r, c, l)
        if best is None: return
        _, r, c, l = best; used.add((s, r, c)); l = min(l, mx)
        recs.append((s * 256 + c * 16 + 4, r * 16 - 8, k, (l - 1) * 16, 0))
    for T, R in ((A, ra), (G, rb)):
        for s in range(n):
            if T[s] == 13:
                T[s] = 0
                v = R[s] if R else 0
                put(s, 13, (v >> 4) + 1, v & 15, 3, 8)
    for s in range(n):
        if G[s] in PLACED_B.get(world, {}):
            k = PLACED_B[world][G[s]]; G[s] = 0
            put(s, k, 9, 4, 3, 7); put(s, k, 6, 11, 3, 7)
    for s, r, c, it in convert.items(world, stage):
        x = s * 16 + c; free = [y for y in range(4, 12) if B[y, x] < 0x40 and B[y - 1, x] < 0x40]
        y = min(free, key=lambda y: abs(y - r)); recs.append((x * 16 + 4, y * 16 + 8, 12 if it else 11, 0, 0))
    if world != 1 or True:
        A[n - 1] = G[n - 1] = 0; A[0] = G[0] = 0      # the first and the exit screen are quiet
    recs.sort(); return A, G, recs
def checkpoints(world, stage, B):
    """Where the stage goes on after a death: near one third and two thirds, on a screen that starts with open space.
    Short stages (under 16 screens) have one in the middle."""
    n = B.shape[1] // 16; out = []
    for want in ((n / 3, 2 * n / 3) if n >= 16 else (n / 2,)):
        best = None
        for s in range(max(2, int(want) - 3), min(n - 2, int(want) + 4)):
            if out and s <= out[-1][0] + 2: continue
            try: x, y = convert.startpos(B[:, s * 16:])
            except SystemExit: continue
            F = convert.pitfree(convert.hard(B[:, s * 16:])); r = 0
            while r < 60 and F[y // 4, x // 4 + r]: r += 1                       # open flight ahead, in 4 px steps
            if not convert.flyable(B[:, s * 16:], (x, y))[0]: continue
            v = min(r, 40) - 4 * abs(s - want) - abs(x - 84) / 4
            if best is None or v > best[0]: best = (v, s, x, y)
        assert best, ('no checkpoint', world, stage); out.append(best[1:])
    return out
def blob(world, stage):
    B, P = convert.build(world, stage); n = B.shape[1] // 16
    mem = {}
    def put(a, data, lim=END):
        assert a + len(data) <= lim, ('%d-%d' % (world, stage + 1), 'too big', hex(a + len(data)), hex(lim))
        for i, v in enumerate(data): mem[a + i] = int(v) & 255
        return a + len(data)
    x, y = convert.startpos(B)
    cps = checkpoints(world, stage, B); put(0x6106, [n, x, y] + sum((list(c) for c in cps), []) + [0] * (6 - 3 * len(cps))); put(0x6110, worlds.pals(world, stage))
    A, G, recs = stage_objects(world, stage, B)
    put(0x6130, A); put(0x6158, G)
    o = []
    for wx, yy, k, p1, p2 in recs: o += [wx & 255, wx >> 8, yy, k, p1, p2]
    put(0x6180, o + [255, 255], 0x6280)
    bt = bytearray(worlds.btab(world))
    for new, old in ((0x1F, 0x50), (0x1D, 0x51), (0x1E, 0x52)): bt[new * 4:new * 4 + 4] = bt[old * 4:old * 4 + 4]
    put(0x6380, bt, 0x6544)
    pieces, plist, scr, order = {}, [], {}, []
    for s in range(n):
        b, p = B[:, s*16:s*16+16], P[:, s*16:s*16+16]; key = b.tobytes() + p.tobytes()
        if key not in scr:
            vals, cnt = np.unique(p[b != 0], return_counts=True); attr = int(vals[np.argmax(cnt)]) if len(vals) else 0; pl = []
            for r in range(15):
                c = 0
                while c < 16:
                    if b[r, c] == 0: c += 1; continue
                    pa, run = p[r, c], []
                    while c < 16 and b[r, c] != 0 and p[r, c] == pa and len(run) < 8: run.append(int(b[r, c])); c += 1
                    k = tuple(run)
                    if k not in pieces: pieces[k] = len(plist); plist.append(k)
                    pl.append(((r << 4) | (c - len(run)), pieces[k], int(pa)))
            scr[key] = (attr, pl)
        order.append(key)
    # a piece list longer than the table: split the rarest runs into single blocks and pairs
    if len(plist) > 128:
        use = {}
        for a, pl in scr.values():
            for yx, pc, pa in pl: use[pc] = use.get(pc, 0) + 1
        keep = [i for i in sorted(use, key=lambda i: (-use[i], len(plist[i])))]
        good = {}; names = []
        for i in range(len(plist)):
            if len(plist[i]) == 1: good[plist[i]] = len(names); names.append(plist[i])
        for i in keep:
            for v in set(plist[i]):
                if (v,) not in good: good[(v,)] = len(names); names.append((v,))
        for i in keep:
            if len(names) >= 128: break
            if plist[i] not in good: good[plist[i]] = len(names); names.append(plist[i])
        for key, (attr, pl) in scr.items():
            np_ = []
            for yx, pc, pa in pl:
                run = plist[pc]; c = 0
                while c < len(run):
                    for l in range(len(run) - c, 0, -1):
                        if run[c:c + l] in good: break
                    np_.append((yx + c, good[run[c:c + l]], pa)); c += l
            scr[key] = (attr, np_)
        plist = names
    sl = 0x6544; cur = sl + 2 * (n + 1) + 2; pa_ = []
    for k in plist: pa_.append(cur); cur = put(cur, [len(k)] + list(k) + [255])
    sa = {}
    for key, (attr, pl) in list(scr.items()) + [(None, (0, []))]:
        d = [attr]
        for t in pl: d += t
        sa[key] = cur; cur = put(cur, d + [0xFD])
    w = lambda v: [v & 255, v >> 8]
    put(BASE, w(sl) * 3); put(0x6280, sum((w(a) for a in pa_), []), 0x6380)
    put(sl, sum((w(sa[k]) for k in order), []) + w(sa[None]) + [255, 255])
    out = bytearray(END - BASE)
    for a, v in mem.items(): out[a - BASE] = v
    # read it back with the game's rules
    import w1map
    rd = lambda a: out[a - BASE]; rw = lambda a: rd(a) | rd(a + 1) << 8
    for s in range(n):
        bb, pp, _, _ = w1map.decode_screen(rw(sl + 2 * s), 0x6280, rd, rw)
        assert (bb == B[:, s*16:s*16+16]).all(), ('blocks', world, stage, s)
        m = bb != 0; assert (pp[m] == P[:, s*16:s*16+16][m]).all(), ('palettes', world, stage, s)
    return bytes(out), dict(screens=n, pieces=len(plist), end=cur, objects=len(recs), start=(x, y), cps=cps, A=A[:n], B=G[:n])
if __name__ == '__main__':
    for w in (1, 2, 3):
        for s in range(3):
            b, i = blob(w, s); print('%d-%d' % (w, s + 1), 'screens', i['screens'], 'pieces', i['pieces'], 'free', END - i['end'], 'objects', i['objects'], 'start', i['start'], 'checkpoints', i['cps'])
