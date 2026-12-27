# Silver Palace HUD

Three independent mods for the party panel of Silver Palace, loaded by [Aurora Launcher](https://github.com/Daturaxoxo/Aurora). They only draw information the game already has on the client. They change no gameplay values and send nothing.

![All three mods on the party panel](docs/party-panel.png)

## Swap Ready

Greys out the portraits of the other characters while you cannot swap to them.

![Greyed out portraits](assets/swap_ready.png)

- Ctrl + Home: on / off
- [Download Swap Ready 1.1.1](https://github.com/cresianaa/my-mods/releases/download/swap-ready-1.1.1/SwapReady-1.1.1.zip)

## Ult Ready

Shows the ultimate charge and cooldown above each portrait, and a diamond when the ultimate is ready.

![Ultimate cooldown above a portrait](assets/ult_ready.png)

- Ctrl + End: on / off
- [Download Ult Ready 1.8.0](https://github.com/cresianaa/my-mods/releases/download/ult-ready-1.8.0/UltReady-1.8.0.zip)

## Charge Ready

Extra indicator for E: the charge bar of each character around its portrait, with bullets and other extras, and the time left until the hold ability is ready.

![Charge bar, bullets and time left](assets/charge_ready.png)

- Ctrl + Insert: on / off
- Ctrl + Delete: menu, click a character to hide or show its bar
- [Download Charge Ready 2.3.0](https://github.com/cresianaa/my-mods/releases/download/charge-ready-2.3.0/ChargeReady-2.3.0.zip)

![Character menu](docs/menu.png)

## Installing

1. Install [Aurora Launcher](https://github.com/Daturaxoxo/Aurora) and close the game.
2. Import the ZIP file in the mod manager of [Aurora Launcher](https://github.com/Daturaxoxo/Aurora). Do not unpack it.
3. Make sure the mod is enabled and start the game.

Each download contains the original game script that the mod wraps, taken from the game version of 27 December 2026. If something breaks after a game update, disable the mod until there is a new build.

## Building

You need Python 3, `pip install lupa` and the three game scripts described in [`inputs/README.md`](inputs/README.md). This command builds and tests all mods and writes them to `dist/`:

```powershell
python .\tools\build.py
```
