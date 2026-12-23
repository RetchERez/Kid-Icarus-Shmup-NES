# Kid Icarus Shmup

By Retch*

Kid Icarus (NES) as a side-scrolling shmup.

![Kid Icarus Shmup](media/KidIcarusShmup_v1.0.gif)

## Features

- All nine stages (1-1 to 3-3) scroll sideways with their original tiles, palettes, music, enemies and items
- Pit has the Pegasus Wings, Mirror Shield and Light Arrows from the start and flies the whole game
- Fortresses keep their original mazes and bosses, now in flight
- Palace in the Sky and Medusa close the game
- Hold B for auto-fire
- Fly into a door to enter shops, treasure rooms and the other chambers
- Dropped hearts drift to Pit when he is close
- One or two checkpoints in every sideways stage
- Walls and platforms are solid; getting pinned against the left edge is fatal
- Passwords work as in the original

## Screenshots

![1-1](media/shot_1-1.png) ![1-2](media/shot_1-2.png)
![2-1](media/shot_2-1.png) ![2-2](media/shot_2-2.png)
![2-4](media/shot_2-4.png) ![shop](media/shot_shop.png)
![3-1](media/shot_3-1.png) ![3-2](media/shot_3-2.png)

## Controls

- D-pad: fly
- B: fire, hold for auto-fire
- Fortress ladders: fly onto them and hold Up or Down
- Start: pause and map

## How to patch

1. Get Kid Icarus (USA, Europe), the first release, not Rev 1
2. Apply "Kid Icarus Shmup v1.0.ips" with any IPS patcher

Download: [v1.0 release](https://github.com/RetchERez/Kid-Icarus-Shmup-NES/releases/latest)

If it does not work, check your ROM:

- Original with header: CRC32 F95E4E9A; without header: CRC32 D9F0749F
- Patched with header: CRC32 276A403C; without header: CRC32 55ADBAB7

## Testing

Every stage, fortress room, chamber, boss and the ending were run with scripts in Mesen. It has not had a full playthrough by hand yet, so reports are welcome in Issues.

## Building

Needs Python with numpy and Pillow, and ca65 / ld65 (on the PATH, or set `CC65` to their folder). Put your own `Kid Icarus (USA, Europe).nes` in `rom/` and run `python build.py`. All ROM changes are listed in `patches.py`.

No ROM is included. Kid Icarus belongs to Nintendo; this is an unofficial fan patch.

\*AI-Directed by Retch
