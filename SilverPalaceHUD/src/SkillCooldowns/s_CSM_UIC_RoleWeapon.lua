-- Separate entry point from both portrait mods. The original system owns its delegates.
local RoleWeapon = require("SkillCooldowns_OrigRoleWeapon")
local ok, Skills = pcall(require, "SkillCooldowns_Main")
if ok and type(Skills) == "table" and Skills.Install then
    pcall(Skills.Install, RoleWeapon)
end
return RoleWeapon
