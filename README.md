![KidIcarusShmup_v1.0](media/KidIcarusShmup_v1.0.gif)

# Kid Icarus Shmup v1.0 (NES)

By Retch*

The full Kid Icarus game as a side-scrolling shmup. Pit has his wings from the first second and flies the whole game, from the Underworld to Medusa.

## Stages

- 1-1 to 3-3: all nine stages rebuilt to scroll sideways, in the original order
- Original tiles, palettes, music, enemies and items
- 1-4, 2-4 and 3-4: the original fortress mazes and bosses, explored in flight
- Palace in the Sky: the original final stage, ending with Medusa
- Shops, treasure rooms and the other chambers are all here, and you fly in them too

![1-1](media/shot_1-1.png) ![1-2](media/shot_1-2.png)

## Pit

- Starts with the Pegasus Wings, Mirror Shield and Light Arrows
- Tight flight controls with no drift
- Hold B for auto-fire
- Stronger arrows for shmup-style boss fights

![2-1](media/shot_2-1.png) ![2-2](media/shot_2-2.png)

## Gameplay

- Enemies come from the right, drop in or walk in
- Walls and platforms are solid, and getting pinned against the left edge is fatal
- Dropped hearts stay for 4 seconds, blink for 1, then disappear
- Nearby hearts drift to Pit
- One or two checkpoints in every side-scrolling stage
- Enemy count limited to avoid slowdown
- Passwords work

![2-4](media/shot_2-4.png) ![shop](media/shot_shop.png)

## Controls

- D-pad: fly
- B: shoot, hold for auto-fire
- Doors: fly into them
- Fortress ladders: fly onto them and hold Up or Down
- Fortress thin platforms: hold Down to drop through
- Start: pause

![3-1](media/shot_3-1.png) ![3-2](media/shot_3-2.png)

## How to patch

1. Get Kid Icarus (USA, Europe), the first release, not Rev 1
2. Download the ZIP and extract the IPS file
3. Apply it with any IPS patcher
4. Play the patched ROM in your emulator

## If the patch does not work

Check the CRC32 of your ROM:

- Original: F95E4E9A (without header: D9F0749F)
- Patched: 276A403C (without header: 55ADBAB7)

The patched ROM is 256 KB and uses the MMC1 mapper.

## Good to know

- Tested with scripts in Mesen from start to ending, not yet played through by hand
- Not tested on real hardware or flash carts
- 2-2 and 2-3 are long, over 4 minutes each
- The Palace in the Sky repeats until you beat 50 enemies, as in the original

**Download:** https://github.com/RetchERez/Kid-Icarus-Shmup-NES/releases/latest

**Feedback:** Open an issue on GitHub. The stage number helps if something breaks or feels too hard.

## Building

Needs Python with numpy and Pillow, and ca65 / ld65 (on the PATH, or set `CC65` to their folder). Put your own `Kid Icarus (USA, Europe).nes` in `rom/` and run `python build.py`. All ROM changes are listed in `patches.py`.

No ROM is included. Kid Icarus belongs to Nintendo; this is an unofficial fan patch.

\*AI-Directed by Retch

---

Unofficial fan project. Ownership, reuse and warranty: [legal notice](LEGAL.md)
