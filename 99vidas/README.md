# 99Vidas on PortMaster

99Vidas's own Android build, run natively on the handheld by
[portmaster-unity](https://github.com/wild1walker/portmaster-unity)'s `ua_host`: Unity's Android
player inside the game's APK, without Android. No game files come with this port: you provide
your own copy, and the first launch installs it.

## What you need

- **the Android build of 99vidas (Unity 2021.3.11f1): its APK with its .obb files if it has any, or the .xapk, .apks or .aab it came as.** The setup checks the game's package and the Unity version it was built with
  (this port is made for 2021.3.11f1).
- About as much free space on the card as the game takes, during the setup (on exFAT and FAT
  cards the files are copied; on ext4 they are linked).
- A 64-bit (aarch64) handheld with GLES 3. The game's 64-bit (arm64-v8a) player runs (no 32-bit
  userland needed).

No Wi-Fi: nothing is downloaded and nothing of the game is converted.

## Setting it up

1. Copy the game into `ports/99vidas/gamedata/`: the `.apk` with the `.obb` files that came
   with it (from `Android/obb/<package>/` on a phone, if it has any), the split APKs of an install
   (`base.apk`, `split_config.*.apk`), or the `.xapk`, `.apks` or `.aab` file.
2. Launch 99Vidas from the Ports menu. PortMaster's patcher shows the setup's progress: it checks
   the game, takes the player that fits the system and installs it (a few minutes). If it is
   interrupted, launch again: it continues where it stopped. The log is
   `ports/99vidas/patchlog.txt`.
3. When it is done the game starts. The setup deletes the files you put in `gamedata/` once the
   game is installed (`keep_installers=1` in `ports/99vidas/setup.txt` keeps them).

Saves and settings: `ports/99vidas/data/`. PortMaster's exit hotkey quits. The game's options
(pointer mode for touch or mouse menus, keys, ...) are in `ports/99vidas/port.env`; `log.txt`
is the last run's log.

The game's Java code does not run: Google Play services, ads, purchases and other Java SDKs see a
phone without them. Games made only for touch need the pointer mode (`UA_POINTER=touch` in
`port.env`).

## Controls

The game reads the handheld's pad as a gamepad and keeps its own gamepad controls.

| Button | Action |
|--|--|
| Select + Start | Quit |

## Licences

The port's code is MIT (`licenses/`). The setup's tools and files are removed when the setup is
done (to set the game up again, install the port again first); their licences are in `licenses/`
too. Unity is a trademark of Unity Technologies; this port is not affiliated with Unity
Technologies or the game's makers.
