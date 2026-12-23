"""Every change to the ROM, in one list: (bank, cpu address, bytes or source file, note[, limit]).
Banks 0-6 original, 7 a copy of the old fixed bank, 8 / 13 / 14 stage data, 9 / 11 / 12 enemy engines, 10 the side-scroller's
copy of the flight bank, 15 fixed. Bank 3 (the final stage) keeps the original code."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'tools'))
_raw = open(os.path.join(HERE, 'rom', 'Kid Icarus (USA, Europe).nes'), 'rb').read()[16:]
def prg(off, n): return _raw[off:off + n]
def word(x): return [x & 0xFF, x >> 8]
NOP = 0xEA
import kinds, stages
kinds.write()
STAGE = [stages.blob(w, s) for w in (1, 2, 3) for s in range(3)]
F9, FE = 0xF900, 0xFE00
LOAD, NEXT, WORLD, PWORLD, PDIGIT, ROOMFLY, FORT, START = [F9 + 3 * i for i in range(8)]
NEWGAME = 0xFB00
INTRO = 0x8000
ENEMY, MAIN, CHIN, CHOUT = [FE + 3 * i for i in range(4)]
NOTFINAL = [0xA5, 0xA0, NOP, 0xC9, 0x08]       # LDA $A0 / NOP / CMP #$08 in place of LDA $012F / CMP #$03
W = bytes.fromhex                               # Pit's sprite list: the world's 8 frames + the 4 winged ones ($28-$2B)
WINGED = W('002e2f7a7b7d7c00402f2e7b7a7c7d00002e2f7a7b7e7c00402f2e7b7a7c7e00')
WALK = W('0270717273747500427170737275740002707172737677004271707372777600''02b0b1b2b3b4b50042b1b0b3b2b5b40002b0b1b2b3b6b70042b1b0b3b2b7b600')
FWALK = prg(5 * 0x4000 + 0x160, 32)
def scaled(off, n, k, cap=22):                  # contact damage against the full bar (39) instead of the small early ones
    return [v if v == 0 or v > 60 else min(cap, (v * k + 1) // 2) for v in prg(off, n)]
M7 = 6 * 0x4000 - 0x8000                        # bank 6 file offset of a cpu address
PATCHES = [(10, 0x8000, prg(3 * 0x4000, 0x4000), 'the side-scroller: a copy of the flight bank')]
PATCHES += [([8, 13, 14][i // 4], 0x8000 + (i % 4) * 0x1000, STAGE[i][0], 'stage data %d' % i) for i in range(9)]
PATCHES += [
    (15, F9, 'src/fixed_f9.s', 'stage loading and order', 0xF9FE),
    (15, 0xFB00, 'src/fixed_fb.s', 'new game', 0xFBF8),
    (15, FE, 'src/fixed_fe.s', 'bank calls', 0xFEEE),
    (9, 0x8000, 'src/engine_w1.s', 'enemies of world 1', 0xC000),
    (11, 0x8000, 'src/engine_w2.s', 'enemies of world 2', 0xC000),
    (12, 0x8000, 'src/engine_w3.s', 'enemies of world 3', 0xC000),
    (10, INTRO, 'src/intro.s', 'treasures scene once', 0x9C00),
    # which code an area runs
    (15, 0xC1AE, [10, 0x30, 0x9C], 'world 1 runs the side-scroller'),
    (15, 0xC1B4, [10, 0x30, 0x9C], 'world 2 runs the side-scroller'),
    (15, 0xC1BA, [10, 0x30, 0x9C], 'world 3 runs the side-scroller'),
    # NMI re-entry guard (busy flag = bit 7 of $6FF8), see DEMO_1-1_v1.0.md
    (15, 0xFFCD, [0x2C, 0xF8, 0x6F,  0x30, 0x07,  0x38,  0x6E, 0xF8, 0x6F,  0x4C, 0x66, 0xC8,  0x4E, 0xF8, 0x6F,  0x40], 'NmiGuard'),
    (15, 0xFFFA, [0xCD, 0xFF], 'NMI vector -> NmiGuard'),
    (15, 0xC899, [0x4E, 0xF8, 0x6F,  0x4C, 0xEE, 0xFE,  NOP, NOP], 'NMI exit: not busy, then NmiTail'),
    (15, 0xFEEE, [0xAD, 0x00, 0x01,  0x8D, 0x00, 0x20,  0x68,  0x40], 'NmiTail'),
    # the side-scroller's copy of the flight stage (bank 10)
    (1, 0xA145, [0x20] + word(NEWGAME), 'START: the treasures scene is due'),
    (10, 0x9C94, [0x4C] + word(INTRO), 'treasures scene once, at the start of a new game'),
    (3, 0x9C94, [0x4C, 0x9C, 0x9C], 'no treasures scene before the final stage'),
    (10, 0x9CA5, [NOP] * 5, 'keep the stage number'),
    (10, 0x9CAB, [0x1D, 0xEB], 'vertical mirroring'),
    (10, 0x9CF0, [0x4C] + word(NEXT), 'stage end: the next stage instead of Medusa / the ending'),
    (10, 0x9D2F, [0xFF], 'no Medusa approach at screen 15'),
    (10, 0x9DF2, [0xFF], 'no Medusa approach at screen 14'),
    (10, 0x9CE1, [0x20] + word(MAIN), 'main loop + bonus rooms'),
    (10, 0x9DF5, [0x20] + word(ENEMY) + [NOP] * 8, 'our enemy engine instead of the three groups'),
    (10, 0x9E42, [0x20] + word(INTRO + 3) + [NOP], 'load the stage, from its checkpoint after a death'),
    (10, 0x9E64, [0x4C] + word(START), "Pit's start position from the stage data"),
    (10, 0xB4C3, [0x4C, 0xCE, 0xB4], 'palettes from the stage data'),
    (10, 0xB4D2, [0xB9, 0x10, 0x61], 'palettes from the stage data'),
    (10, 0xB74D, [0x80], 'block table $6380'), (10, 0xB753, [0x63], 'block table'),
    (10, 0xB763, [0x80], 'block table'), (10, 0xB769, [0x63], 'block table'),
    (10, 0xB874, word(0x6100), 'stage list'), (10, 0xB879, word(0x6101), 'stage list'),
    (10, 0xB922, word(0x6280), 'piece table'), (10, 0xB927, word(0x6281), 'piece table'),
    (10, 0xB53A, [0xAD, 0xD1, 0x04,  0xCD, 0x06, 0x61,  0x90, 0x05,  0xB0, 0x15,  NOP, NOP, NOP], 'the scroll stops at the last screen ($6106)'),
    (10, 0xB56E, [0xD8], 'Pit can fly right to x 216'), (10, 0xB57C, [0xD8], 'Pit can fly right to x 216'),
    (10, 0xB58D, [0xAD, 0xD5, 0x04,  0xC9, 0x29,  0xF0, 0x05,  0xAD, 0xBA, 0x6F,  0xF0, 0xC0,  0xA9, 0x80,  0x85, 0xAB,  0x60,  NOP, NOP, NOP, NOP],
     'exit door (or EXIT_REQ $6FBA): stage done ($AB bit 7)'),
    (10, 0xB621, [0x00], 'no 50-kill loop'),
    # bonus rooms
    (6, 0x81D6, [0x20] + word(CHIN), 'room starts: its own world'),
    (6, 0x8212, [0x20] + word(CHOUT), 'room ends: back to the flight'),
    (6, 0x833D, [0x1E], 'used door, not solid'), (6, 0x8342, [0x1D], 'used door top'),
    (6, 0x8355, [0x1E], 'used door'), (6, 0x835A, [0x1D], 'used door top'),
    (6, 0x81C3, [0x88], 'Pit starts a room flying'),
    (6, 0x80B5, [ROOMFLY - 1 >> 8], 'rooms: the flying move'), (6, 0x80B8, [ROOMFLY - 1 & 255], 'rooms: the flying move'),
    (2, 0xBF00, WALK + WINGED, "Pit's sprite list with wings, worlds 1 and 2"),
    (2, 0x8046, [0x00, 0xBF], 'world 1 rooms'), (2, 0x99E6, [0x00, 0xBF], 'world 2 rooms'),
    (3, 0xBF80, WALK + WINGED[:16] + WINGED[16:], "Pit's sprite list with wings, world 3"),
    (3, 0x8046, [0x80, 0xBF], 'world 3 rooms'),
    (6, 0x9940 + 0xE40, scaled(M7 + 0x9940 + 0xE40, 15, 11), 'contact damage, world 1 rooms'),
    (2, 0xBEB4, scaled(2 * 0x4000 + 0x3EB4, 15, 8), 'contact damage, world 2 rooms'),
    (6, 0xA790 + 0x959, scaled(M7 + 0xA790 + 0x959, 15, 6), 'contact damage, world 3 rooms'),
    # Pit always flies
    (15, 0xCCB3, [0x20, 0x4E, 0xCD, NOP], 'Pit is always in the wings state (and has the long arrows)'),
    (15, 0xCD4E, [0xA5, 0xA5,  0x09, 0x0A,  0x85, 0xA5,  0x60], '... LDA $A5 / ORA #$0A / STA $A5 (was: the wings run out)'),
    (15, 0xCD3E, [0xA9, 0xFF, 0x85, 0xA7], 'the wings never run out'),
    (15, 0xCEC8, [0x4C, 0xED, 0xCE], 'Pit always draws the winged frames'),
    (15, 0xD3D3, [NOP, NOP], 'long arrows in the fortresses too'),
    (15, 0xCDE7, NOTFINAL, 'terrain is solid everywhere but the final stage (right)'),
    (15, 0xCE07, NOTFINAL, '... left'), (15, 0xCE82, NOTFINAL, '... down'), (15, 0xCE9E, NOTFINAL, '... up'),
    (15, 0xCF4C, [0xA5, 0x16], 'hold B to fire'), (15, 0xCF52, [0xA9, 0x12], 'arrow timer'),
    (15, 0xCF5E, [0xC6, 0x1F, NOP, NOP, NOP], 'arrow timer in the flight'),
    (15, 0xCE41, [0xA5, 0x16,  0x29, 0x0C,  0xC9, 0x04,  0xF0, 0x09,  0xC9, 0x08,  0xF0, 0x0A,
                  0xA9, 0x00, 0x85, 0x1D, 0x60,  0xA9, 0x08, 0x85, 0x1D, 0x60,  0xA9, 0xF7, 0x85, 0x1D, 0x60], 'tight up / down'),
    (15, 0xCD9E, [0xA5, 0x16,  0x4A,  0xB0, 0x08,  0x4A,  0xB0, 0x0A,
                  0xA9, 0x00, 0x85, 0x1C, 0x60,  0xA9, 0x08, 0x85, 0x1C, 0x60,  0xA9, 0xF7, 0x85, 0x1C, 0x60], 'tight left / right'),
    (15, 0xD2F7, [0x20, 0x06, 0xFB], 'score corridor: Pit flies'), (5, 0x9896, [0x4C, 0x03, 0xFB], 'ladders: Pit flies'),
    (15, 0xE00C, [0x20, 0x09, 0xFB], 'fortress: lower head probe, right'), (15, 0xE018, [0x20, 0x09, 0xFB], '... left'),
    (15, 0xCD8F, [0x20, 0x0C, 0xFB], 'fortress: thin platforms as in the original'),
    # the end-game Pit's arrows hit as hard as a trained Pit's (the strength level itself, which also colours him, still grows in play)
    (5, 0xAB46, [3], 'Twinbellows: 3 + strength per arrow (was 1)'), (5, 0xB1B9, [4], 'Hewdraw: 4 + strength'), (5, 0xB9EF, [5], 'Pandora: 5 + strength'),
    (15, 0xDCD6, [3, 4, 5, 5, 5], 'arrow damage by strength: fortress enemies, Medusa'),
    # music and the pause map go by the area, not by $012F (3 = "in flight")
    (15, 0xCB93, [0x20] + word(WORLD), 'stage music'),
    (5, 0x902B, [0x20] + word(PWORLD) + [NOP], 'pause map'), (15, 0xE3A8, [0x20] + word(PDIGIT), 'pause map digits'),
    # fortresses: the original mazes, flying
    (5, 0x8087, [0x20] + word(FORT), 'full health at the fortress start'),
    (5, 0xA500, FWALK + FWALK + WINGED, "Pit's sprite list with wings, fortresses"), (5, 0x8046, [0x00, 0xA5], 'its pointer'),
    (5, 0x98D4, [0x20, 0x72, 0xCD], 'boss room: the flying move instead of walking'),
]
for _b, _k in ((0xB0F9, 6), (0xB3ED, 5), (0xB6C1, 4)):
    PATCHES.append((6, _b + 0x243, scaled(M7 + _b + 0x243, 16, _k), 'fortress contact damage'))
