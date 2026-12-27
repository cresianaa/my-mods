-- Swap Ready for Silver Palace.
-- Greys out a party portrait while the game would refuse a swap to that character.
-- Purely cosmetic: it asks the game the same question the swap key asks, and only
-- changes how the portraits are drawn. Nothing is sent to the game servers.
-- Ctrl + Home turns it off and on. It is always on when the game starts.

local Swap = { VERSION = "1.1.1", enabled = true }

local TOGGLE_KEY = "Home"        -- together with Ctrl
local FADE_TIME = 0.08          -- seconds from colour to grey and back
local GREY_OPACITY = 0.45       -- of the portrait when fully grey
local RULES_EVERY = 0.25        -- seconds between checks of the slow-changing story rules
local LOG_FILE = "SwapReady/log.txt"

local states = setmetatable({}, { __mode = "k" })       -- portrait controller -> { grey, rule, material }
local errors = 0

local function note(where, err)
    errors = errors + 1
    if errors > 5 then return end
    pcall(function()
        _SP.LoadManager:SaveStringToFile(LOG_FILE, "Swap Ready " .. Swap.VERSION .. "\n" .. where .. ": " .. tostring(err) .. "\n",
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

-- The checks of CharacterOperatorSystem:ChangeCharacter, in its order.
local function canSwapTo(operator, index, state, checkRules)
    if operator.bSwitchCharacterDisabled or operator:IsSwitchCooldownActive() then return false end
    if checkRules or state.rule == nil then state.rule = operator:CanSwitchInCharacter(index) ~= false end
    -- The game's own index starts at 0. Without it the answer is about the first character.
    return state.rule and operator.RoleManager:CanChangeCharacter(index - 1) == true
end

local function draw(head, state)
    local item = head.WidgetBP
    local material = item.Image_HeadIcon:GetDynamicMaterial()
    if material then
        material:SetScalarParameterValue("Desaturation", head.IsDead and 1 or state.grey)
    end
    item.Role:SetRenderOpacity(1 - (1 - GREY_OPACITY) * state.grey)
end

local function update(list, dt)
    local operator = list.CharacterOperatorSystem
    if not operator or not operator.RoleManager or not list.HeadControllerList then return end
    list.SwapReadyRules = (list.SwapReadyRules or 0) - dt
    local checkRules = list.SwapReadyRules <= 0
    if checkRules then list.SwapReadyRules = RULES_EVERY end
    local current = operator:GetCurRoleIndex()
    -- In a wanted poster fight led by one character these keys call support skills, not swaps.
    local poster = list.bIsWantedPoster and list.WantedPosterGameplayModule
    local noSwaps = poster and poster:GetWPMainControlOrNot()

    for _, head in pairs(list.HeadControllerList) do
        local index = head.RoleIndex
        if head.WidgetBP and index then
            local state = states[head]
            if not state then
                state = { grey = 0 }
                states[head] = state
            end
            if state.role ~= head.RoleID then state.role, state.rule = head.RoleID, nil end
            local goal = 0
            -- The character on the field, empty slots and the fallen keep the game's own look.
            if Swap.enabled and not noSwaps and index >= 1 and index ~= current and not head.IsDead and not head.IsBanned and head.RoleBaseInfo
                and not canSwapTo(operator, index, state, checkRules) then
                goal = 1
            end
            local before = state.grey
            if before ~= goal then
                local step = dt / FADE_TIME
                state.grey = goal > before and math.min(before + step, 1) or math.max(before - step, 0)
            end
            -- While grey it is set again every frame: the game resets it on every health update.
            if state.grey > 0 or before > 0 then draw(head, state) end
        end
    end
end

function Swap.Toggle()
    Swap.enabled = not Swap.enabled         -- the portraits fade back by themselves
    say("Swap Ready: " .. (Swap.enabled and "ON" or "OFF"))
end

local function tick(list, dt)
    local ok, err = pcall(function() if togglePressed() then Swap.Toggle() end end)
    if not ok then note("key", err) end
    ok, err = pcall(update, list, tonumber(dt) or 0)
    if not ok then note("tick", err) end
end

local function start(list)
    if list.SwapReadyTick then return end
    list.SwapReadyTick = _SP.LuaCoreTicker:RegisterLuaCoreTick_FastTick(list, tick)
end

local function stop(list)
    if not list.SwapReadyTick then return end
    _SP.LuaCoreTicker:UnRegisterLuaCoreTick_FastTick(list.SwapReadyTick)
    list.SwapReadyTick = nil
end

Swap.Start, Swap.Stop = start, stop

-- List: the class of the party panel (c_UMG_MainHeadList_New_V2).
function Swap.Install(List)
    if rawget(List, "SwapReadyInstalled") then return end
    rawset(List, "SwapReadyInstalled", true)
    local initialize, unInitialize = List.OnInitialize, List.OnUnInitialize
    List.OnInitialize = function(self, ...)
        initialize(self, ...)
        local ok, err = pcall(start, self)
        if not ok then note("start", err) end
    end
    List.OnUnInitialize = function(self, ...)
        local ok, err = pcall(stop, self)
        if not ok then note("stop", err) end
        return unInitialize(self, ...)
    end
end

return Swap
