# Files needed here

Each mod replaces one script of the game with a small wrapper and calls the original from there. The originals are the game's own compiled Lua 5.4 scripts, so they are not part of this repository. Take them from your own copy of the game and save them under these names:

| File | Original script |
| --- | --- |
| `SwapReady_OrigHeadList.luac` | `Module/CommonSubModule/SubModule_UIController/Controller/Battle/c_UMG_MainHeadList_New_V2` |
| `UltReady_OrigMainHead.luac` | `Module/CommonSubModule/SubModule_UIController/Controller/Battle/lt_Common_MainHead` |
| `SkillCooldowns_OrigRoleWeapon.luac` | `Module/CommonSubModule/SubModule_UIController/ModuleSystem/s_CSM_UIC_RoleWeapon` |

A game update can change these scripts. Replace the files after an update, otherwise the mods bring back the old version of that script.
