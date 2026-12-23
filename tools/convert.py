"""Original stages -> sideways stages. levels are built here for 1-2 ... 3-3 (1-1 stays the hand-made levels/1-1.txt).
World 2 already runs sideways: its screens are used as they are. Worlds 1 and 3 climb: every screen becomes one
screen of the flight in the same order, with its own ledges, pillars, statues, pools and doors where they were; the
shaft walls that would block a sideways flight are cut open in the flying rows and stay as ceiling and floor.
flyable() searches every position Pit can be in (4 px grid) while the stage scrolls: proof that a way through exists."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); ROOT = os.path.join(HERE, '..')
import worlds
EXIT, TOPF = 0x29, 0x1F
def solid(b): return b >= 0x50
def hard(b): return b >= 0x40        # what stops Pit in the stages: the thin platforms too
def load(world, stage):
    g = worlds.grid(world, stage)
    B = np.hstack([b for b, p in g]); P = np.hstack([p for b, p in g])
    for s, yx, blk in worlds.doors(world, stage):
        r, c = yx >> 4, yx & 15
        if r < 14: B[r, s * 16 + c] = TOPF; B[r + 1, s * 16 + c] = blk
    return B, P
def open_walls(B, P, keep_top=2, keep_bot=12, maxrun=3):
    """Cut every solid run that is too tall for the flight: keep its part in the top rows and the bottom rows."""
    H, W = B.shape
    for x in range(W):
        y = 0
        while y < H:
            if not solid(B[y, x]): y += 1; continue
            z = y
            while z < H and solid(B[z, x]): z += 1
            if z - y > maxrun and not (y >= keep_bot - 2):
                # a wall: what hangs from the top stays up to keep_top, what stands on the bottom stays from keep_bot
                for r in range(max(y, keep_top), min(z, keep_bot)): B[r, x] = 0
            y = z
    return B, P
SPEED = 2   # Pit moves 1 px a frame, the stage 0.5 px: per 4 px of scroll (8 frames) he can move 8 px each way
def pitfree(S):
    """free[y4][x4] for Pit's box: x-2..x+10, y-16..y+8 around ($0723,$0720), as the game probes it"""
    H, W = S.shape; px = np.repeat(np.repeat(S, 4, 0), 4, 1)          # 4 px cells
    I = np.zeros((px.shape[0] + 1, px.shape[1] + 1), int); I[1:, 1:] = px.cumsum(0).cumsum(1)
    ny, nx = px.shape; out = np.zeros((ny, nx), bool)
    for y in range(ny):
        if y * 4 < 48 or y * 4 > 208: continue
        y0, y1 = max(0, y - 4), min(ny, y + 2)
        x0 = np.clip(np.arange(nx) - 1, 0, nx); x1 = np.clip(np.arange(nx) + 3, 0, nx)
        out[y] = (I[y1, x1] - I[y0, x1] - I[y1, x0] + I[y0, x0]) == 0
    return out
def startpos(B):
    F = pitfree(hard(B))
    for x in (84, 72, 60, 48, 36, 24):
        ys = [y * 4 for y in range(F.shape[0]) if F[y, x // 4 - 1:x // 4 + 12].all()]
        if ys: return x, min(ys, key=lambda y: abs(y - 100))
    raise SystemExit('no start position')
def flyable(B, start=None):
    """-> (ok, world x where the last way closed, smallest number of open positions). Doors and exit are not solid."""
    H, W = B.shape; F = pitfree(hard(B)); ny, nx = F.shape
    lo, hi = 16 // 4, 180 // 4
    start = start or startpos(B)
    st = np.zeros((ny, hi + 1), bool); st[start[1] // 4, start[0] // 4] = True
    minc, minx = 9999, 0
    end = (W - 16) * 4
    for cam in range(end + 1):
        view = F[:, cam:cam + hi + 1]
        # pushed: a wall moving in pushes Pit left by up to one cell; not free anywhere = crushed
        if cam:
            sh = np.zeros_like(st); sh[:, :-1] = st[:, 1:]
            st = (st | sh)
        st[:, :lo] = False; st &= view
        for _ in range(2):
            n = st.copy(); n[1:] |= st[:-1]; n[:-1] |= st[1:]; st = n & view
            n = st.copy(); n[:, 1:] |= st[:, :-1]; n[:, :-1] |= st[:, 1:]; n[:, :lo] = False; st = n & view
        c = int(st.sum())
        if c < minc and cam > 60: minc, minx = c, cam
        if c == 0: return False, cam * 4, 0
    # the scroll has stopped: fly on to the exit door (nose at x + 14, height y or y - 8, as DoorCheck looks)
    hi2 = 216 // 4; view = F[:, end:end + hi2 + 1]; full = np.zeros_like(view); full[:, :hi + 1] = st; st = full
    while True:
        n = st.copy(); n[1:] |= st[:-1]; n[:-1] |= st[1:]; n[:, 1:] |= st[:, :-1]; n[:, :-1] |= st[:, 1:]; n &= view
        if (n == st).all(): break
        st = n
    for y, x in np.argwhere(st):
        for yy in (y * 4, y * 4 - 8):
            for nose in (4, 14):
                if B[yy // 16, min(W - 1, (end * 4 + x * 4 + nose) // 16)] == EXIT: return True, minx * 4, minc
    return False, W * 16 - 1, minc
def shaft(B, P, world, stage):
    """World 1: the shaft's rock as a ceiling (row 0) and a floor (row 14), in each screen's own wall block"""
    g = worlds.grid(world, stage); mat = None; n = len(g); mats = []
    for b, p in g:
        cells = [(int(b[r, c]), int(p[r, c])) for r in range(15) for c in (0, 1, 14, 15) if solid(b[r, c]) and b[r, c] not in (0x50, 0x51, 0x52)]
        mat = max(set(cells), key=cells.count) if cells else mat; mats.append(mat)
    first = next(m for m in mats if m); mats = [m or first for m in mats]
    for i, (k, pl) in enumerate(mats):
        for c in range(i * 16, i * 16 + 16):
            for r in (0, 14):
                if not solid(B[r, c]): B[r, c] = k; P[r, c] = pl
            if (c // 3 + i) % 3 == 0:                 # an uneven roof, as the shaft walls are
                if B[1, c] == 0: B[1, c] = k; P[1, c] = pl
def stand(B, x, r):      # two open cells over something to stand on
    return 3 <= r <= 11 and B[r, x] == 0 and B[r + 1, x] == 0 and B[r + 2, x] >= 0x40
def place_doors(B, P, world, stage):
    out = []; n = B.shape[1] // 16
    for s, yx, blk in worlds.doors(world, stage):
        r, c = yx >> 4, yx & 15; lo = 11 if s == 0 else 1; taken = [o[0] for o in out]
        best = None
        for x in range(s * 16 + lo, s * 16 + 15):
            if any(abs(x - t) < 3 for t in taken): continue
            for y in range(3, 12):
                if stand(B, x, y):
                    d = abs(x - s * 16 - c) + 2 * abs(y - r)
                    if best is None or d < best[0]: best = (d, x, y)
        if best is None:                               # nothing to stand on: a small ledge of the screen's own block
            x, y = s * 16 + max(lo, min(c, 13)), max(4, min(r, 9)); ref = B[:, s*16:s*16+16]; pr = P[:, s*16:s*16+16]
            m = [(int(v), int(q)) for v, q in zip(ref.ravel(), pr.ravel()) if v >= 0x53 or 0x40 <= v < 0x50]
            k, q = max(set(m), key=m.count) if m else (0x59, 3)
            for xx in (x - 1, x, x + 1): B[y + 2, xx] = k; P[y + 2, xx] = q
            for xx in (x - 1, x, x + 1): B[y:y + 2, xx] = 0
            best = (0, x, y)
        _, x, y = best
        B[y, x] = TOPF; B[y + 1, x] = blk; P[y, x] = P[y + 1, x] = P[y + 2, x]; out.append((x, y, blk))
    return out
def build(world, stage):
    if (world, stage) == (1, 0):
        import design
        B, P, _ = design.read(); return B, P
    g = worlds.grid(world, stage)
    B = np.hstack([b for b, p in g]); P = np.hstack([p for b, p in g]); W = B.shape[1]
    last = B[:, W - 16:].copy(), P[:, W - 16:].copy()
    if world != 2:
        B, P = open_walls(B, P)
        B[:, W - 7:] = last[0][:, 9:]; P[:, W - 7:] = last[1][:, 9:]       # the exit hall keeps its walls
    if world == 1: shaft(B, P, world, stage)
    place_doors(B, P, world, stage)
    import tune
    tune.apply(world, stage, B, P)
    return B, P
def items(world, stage):     # (screen, row, col, 0 harp / 1 chalice), the game's own item tables
    m = worlds.W[world]; base = {1: 0x7E07, 2: 0xBC2A, 3: 0x792C}[world]; k = 3 if world == 3 else 4; out = []
    for i in range(m(base)):
        a = base + 1 + i * k
        if m(a) == stage: out.append((m(a + 1), m(a + 2) >> 4, m(a + 2) & 15, 0 if world == 3 else m(a + 3)))
    return out
def picture(world, stage, B, P, per=8):
    import w1map
    from PIL import Image
    c, bt, pl = worlds.chr_of(world), bytearray(worlds.btab(world)), worlds.pals(world, stage)
    for new, old in ((0x1F, 0x50), (0x1D, 0x51), (0x1E, 0x52)): bt[new * 4:new * 4 + 4] = bt[old * 4:old * 4 + 4]
    n = B.shape[1] // 16; rows = (n + per - 1) // per
    out = Image.new('RGB', (per * 256, rows * 248), (90, 0, 90))
    for i in range(n):
        out.paste(Image.fromarray(w1map.render(B[:, i*16:i*16+16], P[:, i*16:i*16+16], c, bt, pl, (0, 1, 2, 3))), ((i % per) * 256, (i // per) * 248))
    out.resize((out.width * 5 // 8, out.height * 5 // 8), Image.LANCZOS).save(os.path.join(ROOT, 'shots', 'side_%d-%d.png' % (world, stage + 1)))
if __name__ == '__main__':
    for w in (1, 2, 3):
        for s in range(3):
            if len(sys.argv) > 1 and '%d-%d' % (w, s + 1) not in sys.argv[1:]: continue
            B, P = build(w, s); picture(w, s, B, P)
            ok, x, c = flyable(B)
            used = sorted(set(worlds.load(w, s)[0].ravel()) & {0x1D, 0x1E, 0x1F}) if hasattr(worlds, 'load') else ''
            print('%d-%d screens %d flyable %s at screen %d col %d (open %d) exits %s' % (w, s + 1, B.shape[1] // 16, ok, x // 256, x % 256 // 16, c, [(int(a), int(b) // 16, int(b) % 16) for a, b in np.argwhere(B == EXIT)]))
