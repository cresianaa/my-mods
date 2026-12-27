-- Ult Ready for Silver Palace.
-- A gold gauge above each party portrait. The crown requires charge and an idle clock.
-- Ctrl + End turns it off and on. It is always on when the game starts.

local Ult = { VERSION = "1.8.0", enabled = true }
local HUD = require("UltReady_Portrait")
local Gauge = require("UltReady_Gauge")
local Clock = require("UltReady_Clock")

local TOGGLE_KEY = "End"                        -- together with Ctrl
local LOG_FILE = "UltReady/log.txt"

local views = setmetatable({}, { __mode = "k" })        -- portrait controller -> what we drew on it
Ult.Views = views
local heads = setmetatable({}, { __mode = "k" })        -- every living portrait controller
local errors = 0

local function note(where, err)
    errors = errors + 1
    if errors > 5 then return end
    pcall(function()
        _SP.LoadManager:SaveStringToFile(LOG_FILE, "Ult Ready " .. Ult.VERSION .. "\n" .. where .. ": " .. tostring(err) .. "\n",
            _SP.PathUtil.DirectoryType.Saved)
    end)
end

-- True once per press of Ctrl + TOGGLE_KEY.
local keyWasDown = false
local function togglePressed()
    local player = UE.UGameplayStatics.GetPlayerController(_SP.GetWorld(), 0)
    if not player then return false end
    local down = player:IsInputKeyDown(UE.EKeys[TOGGLE_KEY]) == true
    local hit = down and not keyWasDown
        and (player:IsInputKeyDown(UE.EKeys.LeftControl) or player:IsInputKeyDown(UE.EKeys.RightControl))
    keyWasDown = down
    return hit
end

-- A short message in the game's own style.
local function say(text)
    _SP.ModuleManager.CurrentModule.SubModules.Popup:ShowToastWidget(text)
end

local function viewOf(head)
    local view = views[head]
    if view and view.item == head.WidgetBP then return view end
    if view then Gauge.release(view.looks) end
    local item = head.WidgetBP
    view = { item = item, looks = HUD.build(item, Gauge.new) }
    views[head] = view
    return view
end

local refresh
local untilClock = 0
local function tick(_, dt)
    dt = tonumber(dt) or 0
    local ok, err = pcall(function() if togglePressed() then Ult.Toggle() end end)
    if not ok then note("key", err) end
    untilClock = untilClock - dt
    if Ult.enabled then
        local regular = untilClock <= 0
        if regular then untilClock = 0.1 end
        -- Sample only clocks near expiry every frame. Start on the preceding
        -- whole second so the switch to hundredths isn't late by a slow tick.
        for head, view in pairs(views) do
            local near = view.seconds and view.seconds > 0 and view.seconds <= 3
            if (regular or near) and view.shown and head.RoleID == view.role and head.WidgetBP == view.item then
                ok, err = pcall(refresh, head, view.share, 1, true)
                if not ok then note("clock", err) end
            end
        end
    end
    if not next(heads) and Ult.ticker then          -- the party panel is gone
        _SP.LuaCoreTicker:UnRegisterLuaCoreTick_FastTick(Ult.ticker)
        Ult.ticker = nil
    end
end

-- One ticker for the entire panel.
local function track(head)
    heads[head] = true
    if not Ult.ticker then Ult.ticker = _SP.LuaCoreTicker:RegisterLuaCoreTick_FastTick(Ult, tick) end
end

------------------------------------------------------------------ state
local function hide(head)
    local view = views[head]
    if not view or not view.shown then return end
    view.shown, view.ready = false, false
    for _, look in ipairs(view.looks) do
        HUD.show(look.root, false)
        Gauge.restore(look)
    end
end

refresh = function(head, current, maximum, poll)
    if not head.WidgetBP then return end
    current, maximum = tonumber(current), tonumber(maximum)
    if not Ult.enabled or not head.RoleID or head.RoleID == 0 or not head.RoleBaseInfo or not current or not maximum or maximum <= 0
            or head.IsDead or head.IsBanned or head:IsWantedPoster() then
        return hide(head)
    end
    local view = viewOf(head)
    HUD.align(view.item, view.looks)
    local share = math.max(0, math.min(current / maximum, 1))
    local sameRole = view.shown and view.role == head.RoleID
    local seconds, blocked = view.seconds, view.blocked
    if poll or not sameRole or (share == 1) ~= (view.share == 1) then
        local ok, value = pcall(Clock.read, head)
        if not ok then note("depot", value) value = nil end
        seconds = value
        -- On a missing sample drop the old number. A missing result must never
        -- announce the end of a previously observed cooldown.
        if value ~= nil then
            blocked = value > 0
        else
            blocked = sameRole and view.blocked or false
        end
    end
    local ready = current >= maximum and not blocked
    if sameRole and view.share == share and view.seconds == seconds and view.blocked == blocked then return end
    for _, look in ipairs(view.looks) do
        Gauge.paint(look, share, ready, seconds)
    end
    view.seconds, view.blocked = seconds, blocked
    view.shown, view.share, view.ready, view.role = true, share, ready, head.RoleID
end

-- Charge of one character, straight from the game.
local function read(head)
    if not head.RoleID or not head.RoleBaseInfo then return nil end
    local info = UE.USPGameSystemManager.Get(_SP.OwningGameInstance):GetGameSystem(UE.USPCharacterInfoFacade.StaticClass())
    local has, maximum, current = info:GetUltimateAmmoDepotByCharacterID(head.RoleID)
    if has then return current, maximum end
    return nil
end

function Ult.Refresh(head)
    local ok, err = pcall(function()
        track(head)
        local current, maximum = read(head)
        refresh(head, current, maximum, true)
    end)
    if not ok then note("refresh", err) end
end

function Ult.Toggle()
    Ult.enabled = not Ult.enabled
    for head in pairs(heads) do Ult.Refresh(head) end
    say("Ult Ready: " .. (Ult.enabled and "ON" or "OFF"))
end

-- Head: the class of one portrait (lt_Common_MainHead).
function Ult.Install(Head)
    if rawget(Head, "UltReadyInstalled") then return end
    rawset(Head, "UltReadyInstalled", true)

    -- The game calls this on every change of the charge.
    local updateUltimate = Head.UpdateUltimateCD
    Head.UpdateUltimateCD = function(self, current, maximum, ...)
        updateUltimate(self, current, maximum, ...)
        local ok, err = pcall(refresh, self, current, maximum)
        if not ok then note("charge", err) end
    end

    -- Another character in the slot, or a fall or revival: look again.
    local setRole = Head.SetRoleID
    Head.SetRoleID = function(self, ...)
        setRole(self, ...)
        Ult.Refresh(self)
    end
    local updateDeath = Head.UpdateDeathState
    Head.UpdateDeathState = function(self, ...)
        updateDeath(self, ...)
        Ult.Refresh(self)
    end

    local destroy = Head.OnDestroy
    Head.OnDestroy = function(self, ...)
        if views[self] then Gauge.release(views[self].looks) end
        views[self], heads[self] = nil, nil
        return destroy(self, ...)
    end
end

return Ult
