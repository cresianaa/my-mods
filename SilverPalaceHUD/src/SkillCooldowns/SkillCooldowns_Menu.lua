-- The menu behind Ctrl + Delete: which characters wear their skill bar.
-- Portraits in circles, the team on the field first, then everyone in the game. A
-- click on a portrait hides or shows that character; the small circle beside it is
-- the second gauge (bullets, flowers, ...) and switches on its own. Hidden is grey.
local HUD = require("SkillCooldowns_Portrait")
local Art = require("SkillCooldowns_Art")
local Strip = require("SkillCooldowns_Strip")
local Options = require("SkillCooldowns_Options")
local Menu = {}

-- the game counts who asked for the mouse pointer; this is our name there
local OWNER = "SkillCooldowns"
local LAYER = 900

-- lengths are pixels of a 1080p screen
local WIDTH, COLUMNS, STEP, ROW = 1010, 10, 95, 104
local TEAM, TEAM_STEP, SMALL = 104, 156, 76
local GOLD, GREY, WHITE = {0.80, 0.62, 0.34}, {0.16, 0.16, 0.18}, {1, 0.95, 0.84}
local INK, DEEP, NONE = {0.010, 0.011, 0.017, 0.965}, {0.022, 0.024, 0.036, 1}, {0, 0, 0, 0}
local TEXT, FAINT = {0.92, 0.82, 0.62}, {0.42, 0.42, 0.47}

local open
Menu.log = function() end

------------------------------------------------------------------ who is in it
local function owned(players, id)
    local ok, inst = pcall(players.GetInstIDByCharacterID, players, id, nil, true)
    return ok and type(inst) == "number" and inst > 0
end

-- The team in its order and all characters by number. The detective exists twice in
-- the game's list, once per appearance: the player's own is the one that counts.
function Menu.roster(panel, control)
    local players, names = panel.PlayerDetailModule, control.CharacterID2SystemName
    local team, mine = {}, {}
    for i = 1, 4 do
        local head = panel.HeadControllerList[i]
        local data = head and not head.IsBanned and head.RoleBaseInfo
        local name = data and names[data.character_id]
        local path = name and Art.bars[name] and data:GetTeamHeadIcon()
        if path and not mine[name] then
            team[#team + 1] = { name = name, path = path }
            mine[name] = path
        end
    end
    local ids, all, seen = {}, {}, {}
    for id, name in pairs(names) do
        if Art.bars[name] then ids[#ids + 1] = id end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local name = names[id]
        local data = players:GetCharacterData(id)
        local path = data and data:GetTeamHeadIcon()
        local entry = seen[name]
        if path and not entry then
            entry = { name = name, path = path, id = id }
            all[#all + 1], seen[name] = entry, entry
        elseif path and owned(players, id) and not owned(players, entry.id) then
            entry.path, entry.id = path, id
        end
    end
    for _, entry in ipairs(all) do entry.path = mine[entry.name] or entry.path end
    return team, all
end

------------------------------------------------------------------ pieces
local function visible(widget, how)
    widget:SetVisibility(UE.ESlateVisibility[how])
end

local function canvas(m, parent, x, y, w, h, z)
    local c = UE.NewObject(UE.UCanvasPanel, m.host)
    HUD.place(parent, c, x, y, w, h, z)
    visible(c, "SelfHitTestInvisible")
    return c
end

-- An invisible button. It must not take the keyboard away from the game: the key
-- that closes the menu is read there.
local function button(m, parent, x, y, w, h, z, act)
    local b = UE.NewObject(UE.UButton, m.host)
    pcall(function() b.IsFocusable = false end)
    b:SetBackgroundColor(UE.FLinearColor(1, 1, 1, 0))
    HUD.place(parent, b, x, y, w, h, z)
    visible(b, "Visible")
    if act then
        m.events[#m.events + 1] = _SP.DelegateEntry:RegisterMulticastCPPDelegate(b.OnClicked, m, function()
            -- the click runs inside the button: work follows at the next tick
            if open == m then m.clicks[#m.clicks + 1] = act end
        end)
    end
    return b
end

local function text(m, x, y, size, tint, words, z)
    local label = HUD.number(m.host, m.root, x, y, math.max(6, math.floor(size * m.k + 0.5)), tint, 1)
    label.Slot:SetZOrder(z or 5)
    label:SetText(words)
    HUD.show(label, true)
    return label
end

-- a circle whose rim tells on, off and "the mouse is here"
local function circle(m, x, y, d, z, stroke, act)
    local k = m.k
    local c = { box = canvas(m, m.root, (x - d/2) * k, (y - d/2) * k, d * k, d * k, z) }
    local function rim(tint, layer, fill)
        return HUD.shape(m.host, c.box, 0, 0, d*k, d*k, layer, d*k/2, fill or NONE, tint, stroke * k)
    end
    rim(DEEP, 0, DEEP)
    c.inner = canvas(m, c.box, 0, 0, d * k, d * k, 1)
    c.on, c.off, c.over = rim(GOLD, 2), rim(GREY, 2), rim(WHITE, 3)
    HUD.show(c.over, false)
    c.box:SetRenderTransformPivot(UE.FVector2D(0.5, 0.5))
    c.button = button(m, c.box, 0, 0, d*k, d*k, 4, act)
    m.circles[#m.circles + 1] = c
    return c
end

local function light(c, on)
    if c.lit == on then return end
    c.lit = on
    HUD.show(c.on, on)
    HUD.show(c.off, not on)
    if c.face then c.face:GetDynamicMaterial():SetScalarParameterValue("Desaturation", on and 0 or 1) end
    c.inner:SetRenderOpacity(on and 1 or 0.38)
end

local function refresh(m)
    for _, t in ipairs(m.tokens) do
        light(t.portrait, Options.shows(t.name))
        if t.badge then light(t.badge, Options.shows(t.name, "extra")) end
    end
end

-- A hidden character hides everything. Switching a second gauge on again works
-- alone: only the bullets, for example.
local function flipCharacter(name)
    local on = not Options.shows(name)
    Options.set(name, "bar", on)
    if Art.extra[name] then Options.set(name, "extra", on) end
end
local function flipExtra(name)
    Options.set(name, "extra", not Options.shows(name, "extra"))
end

local function face(m, c, d, path)
    local texture = UE.UObject.Load(path)
    if not texture then return end
    local k, edge = m.k, d * 0.045
    local image = UE.NewObject(UE.UImage, m.host)
    image:SetBrushFromMaterial(m.material)
    HUD.place(c.inner, image, edge*k, edge*k, (d - 2*edge)*k, (d - 2*edge)*k, 1)
    image:GetDynamicMaterial():SetTextureParameterValue("BaseTexture", texture)
    c.face, c.lit = image, nil
end

local function token(m, entry, x, y, d)
    local name = entry.name
    local t = { name = name, portrait = circle(m, x, y, d, 1, d > 90 and 2.4 or 2, function() flipCharacter(name) end) }
    m.tokens[#m.tokens + 1] = t
    m.work[#m.work + 1] = function() face(m, t.portrait, d, entry.path) end
    if Art.extra[name] then
        local size = d * 0.40
        t.badge = circle(m, x + d * 0.37, y + d * 0.37, size, 2, 1.6, function() flipExtra(name) end)
        m.emblems[name] = m.emblems[name] or { spots = {} }
        table.insert(m.emblems[name].spots, { circle = t.badge, size = size })
    end
end

-- One emblem per character serves both of its small circles.
local function emblems(m)
    local jobs = {}
    for name, e in pairs(m.emblems) do
        m.work[#m.work + 1] = function() jobs[name] = Strip.emblem(m.host, name, m.root) end
    end
    m.work[#m.work + 1] = function() m.wait = 3 end       -- the textures travel to the graphics card
    for name, e in pairs(m.emblems) do
        m.work[#m.work + 1] = function()
            local largest = 0
            for _, s in ipairs(e.spots) do largest = math.max(largest, s.size) end
            local target = Strip.engrave(m.host, jobs[name], math.max(16, math.ceil(largest * m.screen * 0.9)))
            for _, s in ipairs(e.spots) do
                local image, edge = UE.NewObject(UE.UImage, m.host), s.size * 0.14
                image:SetBrushResourceObject(target)
                local side = (s.size - 2*edge) * m.k
                HUD.place(s.circle.inner, image, edge * m.k, edge * m.k, side, side, 1)
            end
        end
    end
end

------------------------------------------------------------------ opening and closing
function Menu.isOpen() return open ~= nil end

function Menu.close()
    local m = open
    if not m then return end
    open = nil
    if m.pointer then pcall(function() _SP.SPUtil.ShowMouseCursor(false, OWNER) end) end
    for _, id in ipairs(m.events) do
        pcall(function() _SP.DelegateEntry:UnRegisterCppMulticastDelegate(id) end)
    end
    pcall(function() m.host:RemoveFromParent() end)
end

local function build(m, team, all)
    local lib, world = UE.UWidgetLayoutLibrary, _SP.GetWorld()
    local view, dpi = lib.GetViewportSize(world), lib.GetViewportScale(world)
    if not dpi or dpi <= 0 then dpi = 1 end
    m.screen = math.min(view.Y / 1080, view.X / (WIDTH + 60))
    m.k = m.screen / dpi
    local k, w, h = m.k, view.X / dpi, view.Y / dpi
    local rows = math.ceil(#all / COLUMNS)
    local height = 346 + rows * ROW
    local shade = HUD.shape(m.host, m.screenRoot, 0, 0, w, h, 0, 0, {0, 0, 0, 0.5})
    HUD.show(shade, true)
    button(m, m.screenRoot, 0, 0, w, h, 1, Menu.close)
    m.root = canvas(m, m.screenRoot, w/2 - WIDTH*k/2, h/2 - height*k/2, WIDTH*k, height*k, 2)
    HUD.shape(m.host, m.root, 0, 0, WIDTH*k, height*k, 0, 16*k, INK, {0.42, 0.33, 0.19}, 1.6*k)
    HUD.shape(m.host, m.root, 7*k, 7*k, (WIDTH - 14)*k, (height - 14)*k, 0, 11*k, NONE, {0.10, 0.085, 0.06}, 1*k)
    button(m, m.root, 0, 0, WIDTH*k, height*k, 0)        -- clicks beside a circle stay in the menu

    local middle = WIDTH / 2
    local function line(y, half)
        HUD.shape(m.host, m.root, (middle - half)*k, y*k, 2*half*k, math.max(1, 1.2*k), 1, 0, {0.30, 0.235, 0.135, 1})
    end
    text(m, middle*k, 40*k, 24, TEXT, "SKILL BARS")
    text(m, middle*k, 68*k, 12, FAINT, "Click a portrait to hide or show its skill bar")
    line(90, 420)
    text(m, middle*k, 112*k, 13, TEXT, "ACTIVE TEAM")
    for i, entry in ipairs(team) do
        token(m, entry, middle + (i - (#team + 1) / 2) * TEAM_STEP, 184, TEAM)
    end
    line(258, 420)
    text(m, middle*k, 280*k, 13, TEXT, "ALL CHARACTERS")
    for i, entry in ipairs(all) do
        local row, column = (i - 1) // COLUMNS, (i - 1) % COLUMNS
        local count = math.min(COLUMNS, #all - row * COLUMNS)
        token(m, entry, middle + (column - (count - 1) / 2) * STEP, 344 + row * ROW, SMALL)
    end
    text(m, middle*k, (height - 26)*k, 11, FAINT, "Small circle: second gauge, like bullets or flowers      Ctrl + Delete: close")
    local x = circle(m, WIDTH - 34, 34, 30, 3, 1.4, Menu.close)
    light(x, true)
    text(m, (WIDTH - 34)*k, 33*k, 13, TEXT, "X", 4)
    emblems(m)
    refresh(m)
end

-- panel is the party panel; a second one of its portrait widgets hosts the menu,
-- because a new window needs a widget class and this one is always loaded.
function Menu.open(panel, control)
    if open then return end
    local item = panel.HeadControllerList[1].WidgetBP
    local material = item.Image_HeadIcon:GetDynamicMaterial()
    local team, all = Menu.roster(panel, control)
    if #all == 0 then return end
    local m = { events = {}, clicks = {}, circles = {}, tokens = {}, work = {}, emblems = {}, wait = 0 }
    m.material = material.Parent or material
    local world = _SP.GetWorld()
    m.host = UE.UWidgetBlueprintLibrary.Create(world, item:GetClass(), UE.UGameplayStatics.GetPlayerController(world, 0))
    m.screenRoot = UE.NewObject(UE.UCanvasPanel, m.host)
    m.host.WidgetTree.RootWidget = m.screenRoot
    visible(m.screenRoot, "SelfHitTestInvisible")
    visible(m.host, "SelfHitTestInvisible")
    open = m
    local ok, err = pcall(function()
        build(m, team, all)
        m.host:AddToViewport(LAYER)
        m.pointer = true
        _SP.SPUtil.ShowMouseCursor(true, OWNER)
    end)
    if not ok then
        Menu.close()
        error(err, 0)
    end
end

-- every frame while it is open; pictures arrive in small portions
function Menu.tick()
    local m = open
    if not m then return end
    if #m.clicks > 0 then
        local clicks = m.clicks
        m.clicks = {}
        for _, act in ipairs(clicks) do act() end
        if open ~= m then return end
        refresh(m)
        Options.save()
    end
    if m.wait > 0 then
        m.wait = m.wait - 1
    else
        for _ = 1, 2 do
            local job = m.wait == 0 and table.remove(m.work, 1)
            if job then
                -- one picture that a game update removed must not cost the menu
                local ok, err = pcall(job)
                if not ok then Menu.log(err) end
                refresh(m)
            end
        end
    end
    for _, c in ipairs(m.circles) do
        local over = c.button:IsHovered() == true
        if c.hover ~= over then
            c.hover = over
            HUD.show(c.over, over)
            local s = over and 1.05 or 1
            c.box:SetRenderScale(UE.FVector2D(s, s))
        end
    end
end

return Menu
