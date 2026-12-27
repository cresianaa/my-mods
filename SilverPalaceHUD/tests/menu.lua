-- The menu behind Ctrl + Delete, driven through the installed class. Runs after
-- skills.lua and uses its fake renderer.
local Original = require("s_CSM_UIC_RoleWeapon")
local Skills = require("SkillCooldowns_Main")
local Menu = require("SkillCooldowns_Menu")
local Options = require("SkillCooldowns_Options")
local Art = require("SkillCooldowns_Art")

local files, writes, pointer, hosts = {}, 0, {}, {}
local note = _SP.LoadManager.SaveStringToFile
_SP.LoadManager.SaveStringToFile = function(self, name, body, where)
    if name ~= "SkillCooldowns/hidden.txt" then return note(self, name, body, where) end
    assert(where == 1)
    files[name], writes = body, writes + 1
end
_SP.LoadManager.LoadFileToString = function(_, name, tag, where) assert(tag and where == 1) return files[name] or "" end
_SP.SPUtil.ShowMouseCursor = function(show, owner) assert(owner == "SkillCooldowns") pointer[#pointer + 1] = show end
local events, lastEvent = {}, 0
_SP.DelegateEntry = {
    RegisterMulticastCPPDelegate = function(_, delegate, owner, act)
        assert(delegate and type(owner) == "table" and type(act) == "function")
        lastEvent = lastEvent + 1
        events[lastEvent] = act
        delegate.act = act
        return lastEvent
    end,
    UnRegisterCppMulticastDelegate = function(_, id) assert(events[id]) events[id] = nil end,
}
UE.UButton = "UButton"
UE.ESlateVisibility.Visible = 0
local base = getmetatable(widget("probe"))
function base:SetBackgroundColor(c) self.back = c self.OnClicked = {} end
function base:SetBrushFromMaterial(m) assert(m) self.material = m end
function base:IsHovered() return self.over == true end
function base:GetClass() return "class" end
function base:AddToViewport(z) self.layer = z end
UE.UWidgetLayoutLibrary = {
    GetViewportSize = function() return { X = screen[1], Y = screen[2] } end,
    GetViewportScale = function() return screen[3] end,
}
UE.UWidgetBlueprintLibrary = { Create = function(_, class)
    assert(class == "class")
    local h = widget("host")
    h.WidgetTree, h.TextBlock_CD = {}, widget("TextBlock_CD")
    hosts[#hosts + 1] = h
    return h
end }
screen = { 1920, 1080, 0.6 }

-- a team of three and the game's list, with the detective in both appearances
local names = { [0] = "Default", [1001] = "Munin", [1002] = "Munin", [1013] = "SuSan", [1502] = "Gratia", [1503] = "Rex", [1508] = "Bensen", [1009] = "Lisa" }
local depots = {
    [1002] = { ["4,101"] = 50, ["4,102"] = 100 }, [1013] = { ["0,10133002"] = 40, ["0,10133001"] = 100 }, [1502] = { ["0,999"] = 45 },
}
for id in pairs(depots) do ult[id] = { 10, 100 } end
local function data(id) return { character_id = id, GetTeamHeadIcon = function() return "/Game/UI/Common/Atlas/Sprites/CommonSubModule/Character_skills/CharacterUI_Assets/CharacterSkills_Munin/T_" .. id .. ".T_" .. id end } end
local list = { portrait(1, 1002), portrait(2, 1013), portrait(3, 1502), portrait(4, 44) }
for i, id in ipairs({ 1002, 1013, 1502 }) do
    list[i].RoleBaseInfo = data(id)
    local item = list[i].WidgetBP
    rawset(item, "GetClass", function() return "class" end)
end
local panel = { HeadControllerList = list, PlayerDetailModule = {
    GetCharacterData = function(_, id) if id == 1508 then return nil end return data(id) end,
    GetInstIDByCharacterID = function(_, id) return id == 1002 and 99 or 0 end,
} }
local control = { CharacterID2SystemName = names, GetSkillSystemByCharID = function(_, id) return {}, names[id] or "Default" end }
local system = setmetatable({
    curRoleID = 1502, currentUltimateAmmo = {},
    CharacterOperatorSystem = { GetCurRoleIndex = function() return 1 end, onCurrentCharacterChangedEvent = { UnRegister = function() end } },
    PlayerDetailDataModule = { GetCurrentTeamList = function() return {} end },
    TeamData = { GetCurrentCharacterSlotToIndex = function(_, i) return i end },
    OnWeaponUltimateCD = { ExecuteIfBind = function() end }, OnWeaponAdmisChange = { Broadcast = function() end },
    CharacterInfo = {
        GetWeaponDepotAllEnergyByInstID_CPP = function(_, id, w, d)
            local v = depots[id] and depots[id][w .. "," .. d]
            return v ~= nil, v and (d == 102 and 6 or v), d == 102 and 6 or 100
        end,
        GetUltimateAmmoDepotByCharacterID_CPP = function() return true, 100, 10 end,
        IsElementEnoughChangeCharacterSkill_CPP = function() return true, {} end,
    },
    ParentSubModule = { GetViewModel = function() return { GetWidgetLuaObject = function() return panel end } end },
    GetOtherSubModule = function() return { GetSubModuleSystem = function() return control end } end,
}, { __index = Original })
local function run(n) for _ = 1, n or 1 do system:OnCoreTick(0.1) end end
local function press(...)
    keys = {} run()
    for _, k in ipairs({ ... }) do keys[k] = true end
    run(3)
    keys = {} run()
end
local function view(i) return Skills.Views[list[i]] end
local function shown(w) return w.vis == 3 end

Options.forget()
keys = {}
run(25)
assert(view(1).shown and view(2).shown and view(3).shown and not Menu.isOpen())
press("Delete")
assert(not Menu.isOpen(), "Delete alone does nothing")
press("LeftControl", "Delete")
assert(Menu.isOpen() and #pointer == 1 and pointer[1] == true and #hosts == 1 and hosts[1].layer == 900)
run(60)
local _, m = debug.getupvalue(Menu.isOpen, 1)
assert(#m.work == 0 and #m.clicks == 0)

-- the team first, then everyone once: no Default, no Bensen without a picture
local order = {}
for i, t in ipairs(m.tokens) do order[i] = t.name end
assert(table.concat(order, " ") == "Munin SuSan Gratia Munin Lisa SuSan Gratia Rex", table.concat(order, " "))
local function token(name, nth)
    for _, t in ipairs(m.tokens) do
        if t.name == name then
            nth = (nth or 1) - 1
            if nth == 0 then return t end
        end
    end
end
for _, t in ipairs(m.tokens) do
    assert(t.portrait.face and t.portrait.lit and (t.badge ~= nil) == (Art.extra[t.name] ~= nil), t.name)
    assert(t.portrait.button.vis == 0 and t.portrait.button.IsFocusable == false)
end
-- every circle lies on the panel and no two portraits touch
local w, h = m.root.Slot.s.X, m.root.Slot.s.Y
assert(w * screen[3] <= screen[1] and h * screen[3] <= screen[2])
local function middle(c) local s = c.box.Slot return s.p.X + s.s.X / 2, s.p.Y + s.s.Y / 2, s.s.X / 2 end
for i, a in ipairs(m.circles) do
    local x, y, r = middle(a)
    assert(x - r >= 0 and x + r <= w and y - r >= 0 and y + r <= h, "circle leaves the menu")
end
for i, a in ipairs(m.tokens) do for k = i + 1, #m.tokens do
    local x, y, r = middle(a.portrait)
    local x2, y2, r2 = middle(m.tokens[k].portrait)
    assert((x - x2)^2 + (y - y2)^2 > (r + r2)^2, "portraits overlap")
end end
print("ok   Ctrl+Delete opens the menu: team, every character once, pointer on")

local function click(c) c.button.OnClicked.act() run(2) end
local function grey(c) return shown(c.off) and not shown(c.on) end
local munin, twin = token("Munin"), token("Munin", 2)
click(munin.badge)
assert(grey(munin.badge) and grey(twin.badge) and not grey(munin.portrait) and munin.portrait.face.params.Desaturation == 0)
local v = view(1).layers[1].view
assert(view(1).shown and shown(v.main) and not shown(v.front) and files["SkillCooldowns/hidden.txt"] == "Munin.extra\n")
click(munin.portrait)
assert(grey(munin.portrait) and grey(twin.portrait) and munin.portrait.face.params.Desaturation == 1 and not view(1).shown)
assert(view(1).layers[1].root.vis == 1 and view(1).layers[2].root.vis == 1 and view(2).shown)
click(munin.badge)
assert(grey(munin.portrait) and not grey(munin.badge) and view(1).shown and not shown(v.main) and shown(v.front), "bullets alone")
click(munin.portrait)
assert(not grey(munin.portrait) and not grey(munin.badge) and shown(v.main) and shown(v.front))
click(token("Gratia").portrait)
assert(not view(3).shown and token("Gratia").badge == nil)
click(token("Rex").portrait)
assert(files["SkillCooldowns/hidden.txt"] == "Gratia\nRex\nRex.extra\n", files["SkillCooldowns/hidden.txt"])
print("ok   portrait hides a character, small circle only the second gauge, grey and saved")

m.circles[1].button.over = true run()
assert(shown(m.circles[1].over) and m.circles[1].box.scale.X > 1)
m.circles[1].button.over = false run()
assert(not shown(m.circles[1].over) and m.circles[1].box.scale.X == 1)
local before = creations
run(5)
assert(creations == before, "an open menu must not create widgets")
press("RightControl", "Delete")
assert(not Menu.isOpen() and pointer[#pointer] == false and next(events) == nil and hosts[1].parent == nil)
-- the choice outlives the session
Options.forget()
run(3)
assert(not view(3).shown and view(1).shown and not Options.shows("Rex", "extra"))
-- the ways out: X, a click beside the menu, Escape, the end of the map
for _, way in ipairs({ "x", "beside", "escape", "map" }) do
    press("LeftControl", "Delete")
    assert(Menu.isOpen(), way)
    _, m = debug.getupvalue(Menu.isOpen, 1)
    if way == "x" then run(60) click(m.circles[#m.circles])
    elseif way == "beside" then m.screenRoot.kids[2].OnClicked.act() run()
    elseif way == "escape" then press("Escape")
    else system:OnUnInitialize() end
    assert(not Menu.isOpen() and pointer[#pointer] == false and next(events) == nil, way)
end
for i = 1, #pointer do assert(pointer[i] == (i % 2 == 1), "the pointer is asked for and given back in turns") end
print("ok   four ways to close, pointer and events given back, choice kept")

-- other screens, and a picture that a game update removed
for _, s in ipairs({ { 1280, 720, 0.44 }, { 2560, 1080, 0.6 }, { 3840, 2160, 1.2 }, { 1024, 768, 0.5 } }) do
    screen = s
    press("LeftControl", "Delete")
    _, m = debug.getupvalue(Menu.isOpen, 1)
    local slot = m.root.Slot
    assert(slot.p.X >= 0 and slot.p.Y >= 0 and (slot.p.X + slot.s.X) * s[3] <= s[1] + 0.01 and (slot.p.Y + slot.s.Y) * s[3] <= s[2] + 0.01, s[1])
    press("LeftControl", "Delete")
end
local load = UE.UObject.Load
UE.UObject.Load = function(path) if path:find("Susan") then return nil end return load(path) end
press("LeftControl", "Delete")
run(60)
assert(Menu.isOpen() and #saved >= 1 and saved[1]:find("missing texture"), "a missing emblem is logged and the menu stays")
press("LeftControl", "Delete")
UE.UObject.Load, saved = load, {}
system:OnUnInitialize()
_SP.LoadManager.SaveStringToFile = note
assert(next(events) == nil)
print("ok   four screen sizes and a missing picture")
