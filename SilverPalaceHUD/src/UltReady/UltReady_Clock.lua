-- The ultimate energy meter is independent of the cooldown. The game's PC
-- ultimate button uses depot 99, weapon 0, in seconds, with character overrides.
local Clock = {}

local function foreground(head, info)
    local module = head.UseController:GetOtherSubModule("SkillUI")
    local system = module and module.GetCurrentSkillSystem and module:GetCurrentSkillSystem()
    if system and system.OverrideUltSkillCD then
        return system:OverrideUltSkillCD(info)
    end
    if info.GetWeaponDepotAllBulletEnergy_CPP then
        return info:GetWeaponDepotAllBulletEnergy_CPP(99, 0)
    end
end

local function sample(head, info)
    local operator = head.CharacterOperatorSystem
    if operator and operator.GetCurRoleID and operator:GetCurRoleID() == head.RoleID then
        local found, cur, max = foreground(head, info)
        if found then return found, cur, max end
    end
    if info.GetWeaponDepotAllEnergyByInstID_CPP then
        -- The order in the reserve query is weapon first and depot second.
        return info:GetWeaponDepotAllEnergyByInstID_CPP(head.RoleID, 0, 99)
    end
end

function Clock.read(head)
    local info = UE.USPGameSystemManager.Get(_SP.OwningGameInstance):GetGameSystem(UE.USPCharacterInfoFacade.StaticClass())
    if not info then return nil end
    local has, elapsed, duration = sample(head, info)
    elapsed, duration = tonumber(elapsed), tonumber(duration)
    if not has or not elapsed or not duration then return nil end
    -- The PC UI explicitly treats 0 and full as idle, including the 0/0 override.
    if elapsed == 0 or elapsed >= duration then return 0 end
    if elapsed < 0 or duration <= 0 then return nil end
    local remaining = duration - elapsed
    if remaining <= 2 then
        -- Use only measured time. Keep 0.01 visible until the game reports
        -- completion, even if the last sample is shorter than half a tick.
        return math.max(1, math.floor(remaining * 100 + 0.5)) / 100
    end
    return math.min(100, math.ceil(remaining))
end

return Clock
