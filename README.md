# Next Level Echoes

A Bloodborne mod that adds a row in the Status screen, that shows the amount of Blood Echoes you need for the next level.

![The Status screen with the new Required row under Blood Echoes](screenshot.jpg)

- The row sits in the empty space between Blood Echoes and Insight, with the same icon, font and colours as the rows around it.
- The label comes from the game's own text, the same "Required" the level-up screen uses, so it appears in whatever language the game is set to.
- At the maximum level (544) the row shows "-".

## Installing

The mod is a single replacement game file:
```
Next Level Echoes\dvdroot_ps4\menu\playerstatus.gfx
```
Install it the way your engine or emulator loads file-replacement mods. If yours has a mods folder, put the `Next Level Echoes` folder there and enable it. Otherwise, copy `playerstatus.gfx` over the same file in your game dump, after backing up the original.

To uninstall, disable or delete the mod, or restore the original `playerstatus.gfx`.

**Compatibility**
- Made for the 1.09 game files (CUSA03173).
- It replaces `menu\playerstatus.gfx`, so it conflicts with any other mod that replaces that file.
- Only the main Status page is changed. The equipment page you switch to with **Display** is unchanged.

## Building from source

The source contains no game files. The build reads the original menu from your own game dump and changes it.

**You need:**
- Bash. On Windows, Git Bash works.
- [Java](https://adoptium.net/) 11 or newer.
- [JPEXS FFDec](https://github.com/jindrapetrik/jpexs-decompiler/releases), the Flash decompiler. The build uses its `ffdec.jar`.
- Your own Bloodborne 1.09 dump: the folder that holds `dvdroot_ps4` and `eboot.bin`.

**Setup:** copy `build.env.example` to `build.env` and set your paths:

| Setting | Meaning | Required |
|---|---|---|
| `BB_DUMP` | Game dump folder (holds `dvdroot_ps4`) | Yes |
| `INSTALL_DIR` | Mods folder to install into (the mod is copied to `INSTALL_DIR/Next Level Echoes`) | Only with `--install` |
| `FFDEC_JAR` | Path to `ffdec.jar` | No; defaults to `tools/ffdec/ffdec.jar` |
| `JAVA` | Java executable | No; defaults to `java` |

Environment variables work too, and they take priority over `build.env`.

**Build:**
```bash
./build.sh            # builds the mod into dist/
./build.sh --install  # builds, then copies it into INSTALL_DIR
```

The finished mod is `dist/Next Level Echoes/`. Zip that folder to make a release.

### How it works

Bloodborne's menus are Scaleform (Flash) files. The game's code writes each value into named text fields, and the menu's ActionScript does almost nothing. The build changes `playerstatus.gfx` in two ways:

1. **Layout** ([src/playerstatus/PatchLayout.java](src/playerstatus/PatchLayout.java)): adds a copy of the Blood Echoes row below it. The copy uses its own copy of the stat-row symbol, in which the label field is renamed to `StaticText_10202`. The game fills fields with that kind of name from its text files (entry 10202 is "Required"), in the current language.
2. **Script** ([src/playerstatus/MainTimeline.as](src/playerstatus/MainTimeline.as)): every frame, it reads the Level value, writes the cost into the new row, and copies two things from the Blood Echoes row:
   - **The icon:** our copy shows the game's whole icon sheet, so it's cropped to the top-left tile, which is the Blood Echoes icon.
   - **The number colour:** the game makes its numbers grey with a colour transform rather than the text colour, so the transform is copied as well.
