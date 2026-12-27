# Silver Palace HUD

Three independent mods for the party panel of Silver Palace, loaded by Aurora. They only draw information the game already has on the client. They change no gameplay values and send nothing.

![All three mods on the party panel](docs/party-panel.png)

## Swap Ready

Greys out the portrait of a character you cannot swap to.

- Key: Ctrl + Home
- [Download Swap Ready 1.1.1](https://github.com/cresianaa/my-mods/releases/download/swap-ready-1.1.1/SwapReady-1.1.1.zip)

## Ult Ready

Shows a champagne-coloured arc above the portrait, a timer with hundredths in the last two seconds, and a steady diamond when the ultimate is ready.

- Key: Ctrl + End
- [Download Ult Ready 1.8.0](https://github.com/cresianaa/my-mods/releases/download/ult-ready-1.8.0/UltReady-1.8.0.zip)

## Skill Cooldowns

Shrinks each character's own in-game skill bar (sword, bow, shell chambers, rose...) and bends it around the right side of the portrait. The [menu](#character-menu) hides single characters.

- Keys: Ctrl + Insert, menu: Ctrl + Delete
- [Download Skill Cooldowns 2.2.0](https://github.com/cresianaa/my-mods/releases/download/skill-cooldowns-2.2.0/SkillCooldowns-2.2.0.zip)

![Character menu](docs/menu.png)

## Installing

1. Close the game.
2. Extract the ZIP file into `<game folder>\SilverPalace\Content\Paks\AuroraMods`.
3. Start Aurora and enable the mod.

The on/off keys last for the game session. The choices in the menu are permanent. To switch a mod on or off for good, use Aurora.

Each download contains the original game script that the mod wraps, taken from the game version of 27 December 2026. A game update can change that script. If something breaks after an update, disable the mod until there is a new build.

## Indicators

The indicators are built directly from Lua with Unreal's UMG widgets. The game packages contain only Lua modules. The skill bars use the game's own textures: the mod loads them by path and ships no image files. The icons in Aurora's mod list are kept separately.

- **Ultimate timer:** Above two seconds, the number is rounded up to the next full second. In the last two seconds it reads like `2.00`, `1.87` or `0.43`, and the mod asks the game for the current time on every frame. The steps you see depend on the game's data rate and your frame rate. If the clock stops, the number stops too. `0.00` never appears before the time is over. Above 99 seconds the timer shows `99+`. Like the game's own PC indicator, it treats an empty and a full time depot as "no cooldown". If a running timer loses its data, the number disappears, and the cooldown is not assumed to be over.
- **Ultimate ready:** A single diamond appears at the top of the arc when the energy is full and no cooldown is known. While Ult Ready is on, it hides the game's yellow ultimate flame. Switching it off with Ctrl + End restores the flame's original opacity. The light behind the selected character stays.
- **Skill bar:** The bar on the right side is the one you see at the bottom of the screen while that character is on the field. The position and size of its parts come from the game's own widget tree and are then bent around the portrait: the left end of the original is at the top, the right end at the bottom. The filling is the real level of the E bar.
- **Frame:** A dim frame means E is not ready yet, a bright one means it can be used. Characters with separate dim and bright frame textures in the game use both. The others use a lighter tint of the same texture. Animations, targets and combo conditions can still prevent the use.
- **Extra parts:** Bullets, batteries, petals, wings and similar parts are drawn only if the game's bar has them. A bright part is full, a dark one is empty. Bottles fill from the bottom up. The bar never touches the HP ring, the ultimate arc or the number box.
- **E timer:** `~4s` means about four seconds. It appears to the left of the bar's lower end, if the threshold for using E is known and the energy has risen steadily for at least five samples and 0.55 seconds. The bar stays visible next to it.
- **Rules:** They come from the game's own skill bar code (see the table below). Characters in reserve are read live too. Tinsley is the only exception: the game reports her shell chambers only while she is on the field, so in reserve the last known chambers stay. If she has not been on the field yet, the chambers are drawn empty when her ammo depot is empty, and nothing is shown when it is not. The indicator is hidden for slots that are empty, banned, dead or without data. It is hidden on purpose in the Wanted Poster mode (Hilbert Hotel).
- **Geometry:** Each mod measures the tilt of the portrait panel on both axes and corrects only its own indicators. In the 1080p in-game check, 100 local units were about 60 screen pixels. The ultimate arc is 5.2 units thick (about 3.1 pixels). Extra thickness grows outward, so the gap to the HP ring stays the same. The ultimate and E timers use the game's font at sizes 20 and 16. The screen scale and the game's own interface settings can change the number of physical pixels.

## Character menu

Ctrl + Delete opens and closes the menu of Skill Cooldowns. The X button, a click outside the menu and Esc close it as well.

- The active team is in the top row. Below it are the 20 characters of the game, shown as round portraits. The detective is listed once, with the player's own appearance. Bensen has no portrait in this version of the game and is not listed.
- A click on a portrait hides the whole indicator of that character. Another click brings it back. Hidden characters are grey.
- 12 characters have a second gauge with its own energy, such as bullets, flowers, batteries, a bottle or an arrow. Their portraits have a small circle that switches only this second gauge. If you switch it on while the character is hidden, only the second gauge is shown.
- The choices are stored line by line in `SkillCooldowns/hidden.txt` in the game's Saved folder (`Munin`, `Munin.extra`). Delete the file to show everything again.

## Character bars

The "Ready" column is the condition for the bright frame. The names are the game's internal names.

| Character | Shape of the bar | Filling | Ready | Extra parts |
| --- | --- | --- | --- | --- |
| Munin (detective) | Navy blue bar with an arrow tip | Charge of the strong bullet | At least 1 bullet, or charge full | 6 bullets |
| Gratia | Sword | Energy | Full | none |
| SuSan | Thin bar with a bow on it | Energy | Full, or held E full | 2 wings (halves of the held E) + arrow (charged attack) |
| Tinsley | Shell chambers and gun | none | Shown by the chambers themselves | 3 chambers (a triple shot shows three shells) + charged shell |
| Alf | Pink bar with flowers and 6 sections | Shotgun, flamethrower after a weapon change | Full* | 6 flowers, and a face that wakes up when all six are full |
| Argos | Rifle with a dragon grip | Energy | Full | Flower: minimum cost reached |
| Ashley | Orange rifle | Energy, flare with the 2nd weapon | Above 25%, full with the 2nd weapon | 9 swords that light up in 5 steps |
| Bentham | Scythe | Two halves | Half | 6 points |
| Cordelia | Chainsaw | Three stages | Full* | 2 marks + saw blade |
| Cynthia | Orange bar with a fish tail | Energy | Full* | Bottle (fills up) |
| Faessy | Bar with wings and flowers | Energy | The frame follows the shield, not E | Face: bar is past the half |
| Firtho | Blade with a scissor handle | Energy | The game's threshold (55%) | none |
| Grimm | Pistol | Two halves | Half | 3 batteries |
| Gucia | Thin bar | Energy | Full, or ZanShin active | ZanShin bottle (fills up) |
| Lisa | Charger | Energy | Full | 3 sections for charged attacks |
| Lorin | Rifle | Energy | Full, or 2 orbs | 2 orbs |
| Morgane | Dragon skeleton | Energy | 60% | none |
| Rex | Two sticks on a chain | Two halves, red when ready | Half, or 3 stars | 3 stars (a bright hollow star can be earned next) |
| Rosy | Six stems with petals, a rose while the thorns last | Remaining thorns | 6 petals | 6 petals |
| Skink | 6 sections with a dragon head | Energy | Any energy at all | none |
| Bensen | Shared plain frame (no textures of his own in this version) | Two halves | Half | none |

\* The game defines no minimum cost for these characters. The frame lights up only when the bar is full, although E can be used earlier.

## Files

- `src/` holds the editable Lua sources. Each mod has its own folder and its own entry file. The build renames the text files to `.luac` inside the package.
- `inputs/` is the place for three compiled Lua modules of the current game version. The mods need them to call the original behaviour. They are the game's own files and not part of this repository, see [`inputs/README.md`](inputs/README.md). Check that they still match after a large game update.
- `src/Shared/Portrait.lua` contains layout, font and colour helpers. Ult Ready and Skill Cooldowns each package a copy under their own module name. `UltReady_Gauge.lua` and `SkillCooldowns_Gauge.lua` place and draw the indicators.
- `SkillCooldowns_State.lua` contains the rules of the characters. `SkillCooldowns_Art.lua` lists the parts of every bar: texture, position, size and colour, measured in the game's bar pixels.
- `SkillCooldowns_Strip.lua` does the drawing. The parts are put together on a flat sheet, bent around the portrait with a triangle mesh, painted at five times the screen size and halved until they fit. The game's textures have no smaller versions (mips), and this step prevents jagged edges. Each picture is painted once and afterwards only shown, hidden or clipped. If a texture is missing, a plain arc below the portrait replaces the bar and a line is written to the log.
- `SkillCooldowns_Menu.lua` is the character menu. `SkillCooldowns_Options.lua` keeps the hidden characters and their file. The characters with a second gauge are in the `Art.extra` table at the end of `SkillCooldowns_Art.lua`.
- `tools/mkpak.py` and `tools/unpak.py` write and read the local packages. The tests in `tests/` run the real files from the packages with Lua 5.4 in a fake game environment.
- `dist/` is created by the build and contains the Aurora folders and separate ZIP files. It is not part of the repository. The ZIP files are published as [releases](https://github.com/cresianaa/my-mods/releases).

## Building and testing

You need Python 3 and the three game scripts described in [`inputs/README.md`](inputs/README.md). The tests use Lupa 2.9 (Lua 5.4): `pip install lupa`.

This command, run in this folder, builds all mods and tests all seven combinations of them:

```powershell
python .\tools\build.py
```

The build does not change any game files. To install a mod, close the game and copy the mod's folder from `dist` to `AuroraMods`. Do not enable two versions of the same mod. This command compares the installed packages with the build:

```powershell
python .\tools\build.py --verify "<game folder>\SilverPalace\Content\Paks\AuroraMods"
```

## Checking in the game

1. Restart Aurora and enable the mods.
2. Use an ultimate in a fight and swap to another character. The number above the portrait must count down on the field and in reserve, and disappear when the time is over. If the energy is full first, the diamond must wait for the end of the cooldown.
3. Fire bullets. The bullets beside the bar must go out one by one.

It is normal to see no seconds for a character whose E does not recharge steadily. If something goes wrong, look at `UltReady/log.txt` and `SkillCooldowns/log.txt` in the game's Saved folder.
