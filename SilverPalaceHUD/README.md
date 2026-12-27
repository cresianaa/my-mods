# Silver Palace HUD

Three independent mods for the party panel of Silver Palace, loaded by Aurora. They only draw information the game already has on the client. They change no gameplay values and send nothing.

![All three mods on the party panel](docs/party-panel.png)

## Swap Ready

Greys out the portrait of a character you cannot swap to.

- Ctrl + Home: on / off
- [Download Swap Ready 1.1.1](https://github.com/cresianaa/my-mods/releases/download/swap-ready-1.1.1/SwapReady-1.1.1.zip)

## Ult Ready

Shows an arc above each portrait with the ultimate cooldown, and a diamond when the ultimate is ready.

- Ctrl + End: on / off
- [Download Ult Ready 1.8.0](https://github.com/cresianaa/my-mods/releases/download/ult-ready-1.8.0/UltReady-1.8.0.zip)

## Skill Cooldowns

Shows each character's own skill bar around the portrait. The frame lights up when E is ready.

- Ctrl + Insert: on / off
- Ctrl + Delete: menu, click a character to hide or show its bar
- [Download Skill Cooldowns 2.2.0](https://github.com/cresianaa/my-mods/releases/download/skill-cooldowns-2.2.0/SkillCooldowns-2.2.0.zip)

![Character menu](docs/menu.png)

## Installing

1. Close the game.
2. Extract the ZIP file into `<game folder>\SilverPalace\Content\Paks\AuroraMods`.
3. Start Aurora and enable the mod.

Each download contains the original game script that the mod wraps, taken from the game version of 27 December 2026. If something breaks after a game update, disable the mod until there is a new build.

## Building

You need Python 3, `pip install lupa` and the three game scripts described in [`inputs/README.md`](inputs/README.md). This command builds and tests all mods and writes them to `dist/`:

```powershell
python .\tools\build.py
```
