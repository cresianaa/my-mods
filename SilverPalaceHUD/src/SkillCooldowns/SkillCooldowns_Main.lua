-- Every party portrait wears the skill bar of its character.
-- Ctrl + Insert toggles them independently of Ult Ready and Swap Ready.
-- Ctrl + Delete opens the menu that hides single characters.
local State = require("SkillCooldowns_State")
local Gauge = require("SkillCooldowns_Gauge")
local Strip = require("SkillCooldowns_Strip")
local HUD = require("SkillCooldowns_Portrait")
local Art = require("SkillCooldowns_Art")
local Options = require("SkillCooldowns_Options")
local Menu = require("SkillCooldowns_Menu")
local Skills = { VERSION = "2.2.0", enabled = true }
local views = setmetatable({}, {__mode = "k"})
Skills.Views = views
local errors = 0
local function log(err)
    if errors >= 4 then return end
    errors = errors + 1
    pcall(function()
        _SP.LoadManager:SaveStringToFile("SkillCooldowns/log.txt", Skills.VERSION .. " " .. tostring(err),
            _SP.PathUtil.DirectoryType.Saved)
    end)
end
Menu.log = log

local function clear(view)
    if not view then return end
    if view.shown then
        for _, gauge in ipairs(view.layers) do HUD.show(gauge.root, false) end
        view.shown = false
    end
    view.history = nil
end

-- Pictures belong to one character. A slot that changes hands starts again; a
-- character with two bars keeps both, and the old one stays until the new is done.
local function dress(view, item, r)
    if view.name ~= r.name then
        for _, look in pairs(view.looks or {}) do
            for _, v in ipairs(look) do v.panel:RemoveFromParent() end
            if look.job and look.job.keep then look.job.keep:RemoveFromParent() end
        end
        for _, g in ipairs(view.layers) do g.view = nil end
        view.name, view.looks, view.look = r.name, {}, nil
    end
    local art = r.art or r.name
    local look = view.looks[art]
    if not look then
        look = { job = Strip.prepare(item, art, view.layers[1].root) }
        view.looks[art] = look
    end
    if look.job then
        if not Strip.work(item, look.job) then return false end
        if look.job.failed then log(look.job.failed) end
        for i, g in ipairs(view.layers) do look[i] = Strip.build(item, g, g.layout, look.job) end
        look.job.keep:RemoveFromParent()
        look.job = nil
    end
    if view.look == look then return false end
    view.look = look
    for i, g in ipairs(view.layers) do
        if g.view then HUD.show(g.view.panel, false) end
        g.view = look[i]
        HUD.show(g.view.panel, true)
    end
    return true
end

local function same(a, b)
    if not a or not b or #a ~= #b then return a == b end
    for i, v in ipairs(a) do if b[i] ~= v then return false end end
    return true
end

local function update(head, system, control, dt)
    local view = views[head]
    local item, id = head.WidgetBP, head.RoleID
    if view and view.item ~= item then
        HUD.release(view.layers)
        views[head], view = nil, nil
    end
    if not item or not id or id == 0 or head.IsDead or head.IsBanned or not head.RoleBaseInfo or head:IsWantedPoster() then
        return clear(view)
    end
    local activeID = system.curRoleID
    local r = State.read(head, system.CharacterInfo, control, activeID)
    if not r then return clear(view) end
    -- the player's choice in the menu
    r.bar, r.extra = Options.shows(r.name), Art.extra[r.name] ~= nil and Options.shows(r.name, "extra")
    if not r.bar and not r.extra then return clear(view) end
    if not view then
        view = { item = item, layers = HUD.build(item, Gauge.new) }
        views[head] = view
    end
    HUD.align(item, view.layers)
    local fresh = dress(view, item, r)
    local active = id == activeID
    if not view.history or id ~= view.id or active ~= view.active then
        view.history = {}
        view.id, view.active = id, active
    end
    local eta = State.estimate(view.history, r.share, r.goal, r.ready or r.charged, r.source, dt)
    if not r.bar then eta = nil end
    local old = view.reading
    if not fresh and view.shown and old and view.eta == eta and old.ready == r.ready and old.share == r.share
        and old.bar == r.bar and old.extra == r.extra and same(old.pips, r.pips) then return end
    for _, gauge in ipairs(view.layers) do Gauge.paint(gauge, r, eta) end
    view.shown, view.reading, view.eta = true, r, eta
end

local function clearAll()
    for _, view in pairs(views) do pcall(clear, view) end
end

-- the party panel and the game's list of skill bars, once both exist
local function sources(self)
    local vm = self.ParentSubModule:GetViewModel()
    local panel = vm and vm:GetWidgetLuaObject("UMG_MainHeadList")
    local module = self:GetOtherSubModule("SkillUI")
    local control = module and module:GetSubModuleSystem("SkillUIControl")
    if panel and panel.HeadControllerList and control then return panel, control end
end

local held = {}
local function pressed(player, name)
    local down = player:IsInputKeyDown(UE.EKeys[name]) == true
    local hit = down and not held[name]
    held[name] = down
    return hit
end

local function keys(self)
    local player = UE.UGameplayStatics.GetPlayerController(_SP.GetWorld(), 0)
    if not player then held = {} return end
    local toggle, menu, escape = pressed(player, "Insert"), pressed(player, "Delete"), pressed(player, "Escape")
    if escape and Menu.isOpen() then return Menu.close() end
    if not toggle and not menu then return end
    if not (player:IsInputKeyDown(UE.EKeys.LeftControl) or player:IsInputKeyDown(UE.EKeys.RightControl)) then return end
    if toggle then
        Skills.enabled = not Skills.enabled
        if not Skills.enabled then clearAll() end
        _SP.ModuleManager.CurrentModule.SubModules.Popup:ShowToastWidget("Skill Cooldowns: " .. (Skills.enabled and "ON" or "OFF"))
    end
    if menu then
        if Menu.isOpen() then return Menu.close() end
        local panel, control = sources(self)
        if panel then Menu.open(panel, control) end
    end
end

local function tick(self, dt)
    if not Skills.enabled then return end
    self.SkillCooldownsElapsed = (self.SkillCooldownsElapsed or 0) + dt
    if self.SkillCooldownsElapsed < 0.095 then return end
    local elapsed = self.SkillCooldownsElapsed
    self.SkillCooldownsElapsed = 0
    local panel, control = sources(self)
    if not panel or panel.bIsWantedPoster or not self.CharacterInfo then return clearAll() end
    for _, head in pairs(panel.HeadControllerList) do
        local ok, err = pcall(update, head, self, control, elapsed)
        if not ok then
            pcall(clear, views[head])
            log(err)
        end
    end
end

function Skills.Install(RoleWeapon)
    if rawget(RoleWeapon, "SkillCooldownsInstalled") then return end
    local original, stop = RoleWeapon.OnCoreTick, RoleWeapon.OnUnInitialize
    if not original or not stop then return end
    rawset(RoleWeapon, "SkillCooldownsInstalled", true)
    RoleWeapon.OnCoreTick = function(self, dt, ...)
        original(self, dt, ...)
        local ok, err = pcall(keys, self)
        if not ok then log(err) end
        ok, err = pcall(Menu.tick)
        if not ok then Menu.close() log(err) end
        ok, err = pcall(tick, self, tonumber(dt) or 0)
        if not ok then clearAll() log(err) end
    end
    RoleWeapon.OnUnInitialize = function(self, ...)
        Menu.close()
        clearAll()
        for head, view in pairs(views) do
            HUD.release(view.layers)
            views[head] = nil
        end
        State.forget()
        held = {}
        self.SkillCooldownsElapsed = nil
        return stop(self, ...)
    end
end

return Skills
