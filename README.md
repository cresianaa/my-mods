# my mods

Small quality-of-life mods in plain Lua.

## Silver Palace HUD

Three independent mods for the party panel of Silver Palace, loaded by Aurora. They only draw information the game already has on the client. They change no gameplay values and send nothing.

| Mod | Keys | What it does |
| --- | --- | --- |
| Swap Ready | Ctrl + Home | Greys out a portrait while a swap to that character is not possible. |
| Ult Ready | Ctrl + End | Draws a charge arc above each portrait, with a cooldown timer and a diamond when the ultimate is ready. |
| Skill Cooldowns | Ctrl + Insert, menu: Ctrl + Delete | Bends each character's own in-game skill bar around the portrait. The menu hides single characters or only their second gauge. |

![Party panel](SilverPalaceHUD/docs/party-panel.png)

![Character menu](SilverPalaceHUD/docs/menu.png)

The packages contain only scripts: every bar is drawn at runtime from textures the game already loads.

### Building

You need Python 3 and `pip install lupa` for the tests.

```
cd SilverPalaceHUD
python tools/build.py
```

The build also needs three compiled scripts from your own copy of the game. They are not part of this repository, see [`inputs/README.md`](SilverPalaceHUD/inputs/README.md). The result is written to `SilverPalaceHUD/dist/`: copy a mod's folder from there into `SilverPalace/Content/Paks/AuroraMods` while the game is closed.

Details about the rules of every character, the drawing and the tests are in the [project README](SilverPalaceHUD/README.md) (Turkish).

## Disclaimer

Unofficial fan work, not affiliated with or endorsed by the publisher of the game. Game names, artwork and textures belong to their owners. Mods may be against the terms of service of a game, so use them at your own risk.

## License

[MIT](LICENSE) for the code in this repository. It does not cover the game artwork visible in the screenshots.
