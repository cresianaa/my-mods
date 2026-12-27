-- Bends the character's own skill bar around the portrait, outside the HP ring.
--
-- The game's textures carry no mip levels, so using them directly at this size
-- looks like coloured noise. Each picture is painted once: the layers go on a
-- flat sheet, a mesh bends that sheet, and the result is halved to screen size.
-- After that a portrait only shows, hides and clips finished pictures.
local HUD = require("SkillCooldowns_Portrait")
local Art = require("SkillCooldowns_Art")
local Strip = {}

-- HUD units around the centre of a reserve portrait (radius 55.5)
local PORTRAIT = 55.5
local BOX = { x = -36, y = -54, w = 150, h = 170 }
local START, FINISH = 64, 178            -- degrees from the top, clockwise
local CLEAR, NEAREST = 57.8, 64.5        -- inner limit; closest middle line
-- bar pixels on the flat sheet beyond the ends, above and below the middle line
local PAD, HIGH, LOW = 24, 84, 52
local STEP, INK = 3, 1.5
-- painted at FINE times the screen size, halved until SHARP times is left: more
-- would make thin lines flicker again, because the game does not smooth them
local FINE, SHARP, LIMIT = 5, 1.2, 5
local ALL, WHITE = {0, 0, 1, 1}, {1, 1, 1}
Strip.BOX, Strip.CLEAR, Strip.START, Strip.FINISH = BOX, CLEAR, START, FINISH

local function vec(x, y) return UE.FVector2D(x, y) end
local function rgba(c, a) return UE.FLinearColor(c[1], c[2], c[3], a or 1) end

------------------------------------------------------------------ geometry
local function knots(bar)
    if bar.xs then return bar.xs, bar.us end
    local xs, us, k = { bar.from }, { 0 }, bar.knots or {}
    for i = 1, #k, 2 do xs[#xs + 1], us[#us + 1] = k[i], k[i + 1] end
    xs[#xs + 1], us[#us + 1] = bar.to, 1
    bar.xs, bar.us = xs, us
    return xs, us
end

-- bar pixel to degrees; the first and last stretch continue beyond the ends
function Strip.angle(bar, x)
    local xs, us = knots(bar)
    local i = 1
    while i < #xs - 1 and x > xs[i + 1] do i = i + 1 end
    local u = us[i] + (x - xs[i]) * (us[i + 1] - us[i]) / (xs[i + 1] - xs[i])
    return START + u * (FINISH - START)
end

function Strip.radius(bar)
    return math.max(NEAREST, CLEAR + bar.low * bar.rise)
end

function Strip.spot(bar, lamp)
    local degrees = lamp.u and START + lamp.u * (FINISH - START) or Strip.angle(bar, lamp.x)
    local a, r = math.rad(degrees), Strip.radius(bar) + (lamp.lift or 0)
    return r * math.sin(a), -r * math.cos(a), lamp.turn and degrees + lamp.turn or 0
end

-- the angle at which a filling of the given share ends
function Strip.cut(bar, share)
    local fill = bar.fill
    return Strip.angle(bar, fill.a + share * (fill.b - fill.a))
end

local function columns(bar)
    local xs, all = knots(bar), {}
    local ends = { bar.from - PAD }
    for i = 2, #xs - 1 do ends[#ends + 1] = xs[i] end
    ends[#ends + 1] = bar.to + PAD
    for i = 1, #ends - 1 do
        local a, b = ends[i], ends[i + 1]
        local n = math.max(1, math.ceil((Strip.angle(bar, b) - Strip.angle(bar, a)) / STEP))
        for k = 0, n - 1 do all[#all + 1] = a + (b - a) * k / n end
    end
    all[#all + 1] = ends[#ends]
    return all
end

local function shade(fill, x)
    local hue = fill and fill.hue
    if not hue then return rgba(WHITE) end
    local p = math.max(0, math.min(1, (x - fill.a) / (fill.b - fill.a))) * (#hue - 1) + 1
    local i = math.min(#hue - 1, math.floor(p))
    local t, a, b = p - i, hue[i], hue[i + 1]
    return UE.FLinearColor(a[1] + (b[1]-a[1])*t, a[2] + (b[2]-a[2])*t, a[3] + (b[3]-a[3])*t, 1)
end

-- the bent sheet as triangles, in pixels of a picture with q pixels per unit
local function mesh(bar, q, fill)
    local list = UE.TArray(UE.FCanvasUVTri)
    local middle, last = Strip.radius(bar), nil
    local outer, inner = middle + HIGH * bar.rise, middle - LOW * bar.rise
    local width = bar.to - bar.from + 2 * PAD
    for _, x in ipairs(columns(bar)) do
        local a = math.rad(Strip.angle(bar, x))
        local s, c, u = math.sin(a), math.cos(a), (x - bar.from + PAD) / width
        local now = { color = shade(fill, x),
            out = vec((outer*s - BOX.x) * q, (-outer*c - BOX.y) * q), outUV = vec(u, 0),
            on = vec((inner*s - BOX.x) * q, (-inner*c - BOX.y) * q), onUV = vec(u, 1) }
        if last then
            local t = UE.FCanvasUVTri()
            t.V0_Pos, t.V1_Pos, t.V2_Pos = last.out, now.out, last.on
            t.V0_UV, t.V1_UV, t.V2_UV = last.outUV, now.outUV, last.onUV
            t.V0_Color, t.V1_Color, t.V2_Color = last.color, now.color, last.color
            list:Add(t)
            t = UE.FCanvasUVTri()
            t.V0_Pos, t.V1_Pos, t.V2_Pos = now.out, now.on, last.on
            t.V0_UV, t.V1_UV, t.V2_UV = now.outUV, now.onUV, last.onUV
            t.V0_Color, t.V1_Color, t.V2_Color = now.color, now.color, last.color
            list:Add(t)
        end
        last = now
    end
    return list
end

------------------------------------------------------------------ painting
-- Render targets belong to the portrait widget, never to the world: a widget
-- outlives a map change and must not hold the old world in memory.
local function sheet(owner, w, h, color)
    local K, none = UE.UKismetRenderingLibrary, color or UE.FLinearColor(0, 0, 0, 0)
    local target = K.CreateRenderTarget2D(owner, w, h, UE.ETextureRenderTargetFormat.RTF_RGBA8_SRGB, none, false)
    assert(target, "no render target")
    K.ClearRenderTarget2D(owner, target, none)
    return target
end

local function draw(owner, target, job)
    local K, context = UE.UKismetRenderingLibrary, UE.FDrawToRenderTargetContext()
    local canvas = K.BeginDrawCanvasToRenderTarget(owner, target, nil, vec(0, 0), context)
    local ok, err = pcall(job, canvas)
    K.EndDrawCanvasToRenderTarget(owner, context)
    if not ok then error(err, 0) end
end

local function stamp(canvas, texture, x, y, w, h, uv, color, mode, turn)
    canvas:K2_DrawTexture(texture, vec(x, y), vec(w, h), vec(uv[1], uv[2]), vec(uv[3], uv[4]), color,
        mode, turn or 0, vec(0.5, 0.5))
end

local function release(targets)
    for _, t in ipairs(targets) do pcall(UE.UKismetRenderingLibrary.ReleaseRenderTarget2D, t) end
end

-- A tint cannot recolour black art. Cut its outline out of a white sheet, then
-- that cut-out out of a coloured one: the coloured outline stays.
local function outline(owner, texture, uv, w, h, color, spare)
    local mode, white = UE.EBlendMode.BLEND_AlphaHoldout, rgba(WHITE)
    local hole, cast = sheet(owner, w, h, white), sheet(owner, w, h, rgba(color))
    spare[#spare + 1], spare[#spare + 2] = hole, cast
    draw(owner, hole, function(canvas) stamp(canvas, texture, 0, 0, w, h, uv, white, mode) end)
    draw(owner, cast, function(canvas) stamp(canvas, hole, 0, 0, w, h, ALL, white, mode) end)
    return cast
end

-- Puts layers on a flat sheet. Copying keeps the texture's own transparency; only
-- a layer that lies on an earlier one is blended.
local function compose(owner, w, h, parts, spare)
    local target, blend = sheet(owner, w, h), UE.EBlendMode
    spare[#spare + 1] = target
    for _, p in ipairs(parts) do
        if p.solid then
            p.texture = outline(owner, p.texture, p.uv, math.ceil(p.w), math.ceil(p.h), p.tint, spare)
            p.uv, p.tint = ALL, nil
        end
    end
    draw(owner, target, function(canvas)
        for i, p in ipairs(parts) do
            local mode = blend.BLEND_Opaque
            for k = 1, i - 1 do
                local o = parts[k]
                if p.x < o.x + o.w and o.x < p.x + p.w and p.y < o.y + o.h and o.y < p.y + p.h then
                    mode = blend.BLEND_Translucent
                end
            end
            stamp(canvas, p.texture, p.x, p.y, p.w, p.h, p.uv, rgba(p.tint or WHITE), mode)
        end
    end)
    return target
end

local function region(texture, x, y, w, h, flip)
    local tw, th = texture:Blueprint_GetSizeX(), texture:Blueprint_GetSizeY()
    x, y, w, h = x or 0, y or 0, w or tw, h or th
    if flip then return { (x + w)/tw, y/th, -w/tw, h/th } end
    return { x/tw, y/th, w/tw, h/th }
end

-- the layers of a bar on their flat sheet
local function flat(owner, bar, layers, textures, spare)
    local parts = {}
    for i, l in ipairs(layers) do
        local t, c = textures[l[1]], l.cut or {}
        parts[i] = { texture = t, uv = region(t, c[1], c[2], c[3], c[4], l[7]), tint = l[6], solid = l.solid,
            x = l[2] - l[4]/2 - bar.from + PAD, y = l[3] - l[5]/2 + HIGH, w = l[4], h = l[5] }
    end
    return compose(owner, math.ceil(bar.to - bar.from + 2*PAD), HIGH + LOW, parts, spare)
end

-- an exact half averages four texels, which keeps thin lines smooth
local function shrink(owner, target, w, h, halves, spare)
    while halves > 0 and w % 2 == 0 and h % 2 == 0 do
        w, h, halves = w // 2, h // 2, halves - 1
        local small, large = sheet(owner, w, h), target
        draw(owner, small, function(canvas) stamp(canvas, large, 0, 0, w, h, ALL, rgba(WHITE), UE.EBlendMode.BLEND_Opaque) end)
        spare[#spare + 1] = large
        target = small
    end
    return target
end

local MARGIN = 3
local function sprite(owner, lamp, layers, textures, spare)
    local parts = {}
    for i, l in ipairs(layers) do
        local t = textures[l[1]]
        parts[i] = { texture = t, uv = region(t, l[2], l[3], l[4], l[5]), tint = l[6], solid = l.solid,
            x = MARGIN + (l[7] or 0), y = MARGIN + (l[8] or 0), w = l[9] or lamp.w, h = l[10] or lamp.h }
    end
    return compose(owner, lamp.w + 2*MARGIN, lamp.h + 2*MARGIN, parts, spare)
end

-- One picture of the bar: every source is bent or placed, with a dark edge below
-- it if asked for. sources = { { layers, lamp, fill } }
local function paint(owner, job, sources, edge)
    local bar, q, textures, spare = job.bar, job.q, job.textures, {}
    local blend, white = UE.EBlendMode, rgba(WHITE)
    local w, h = 4 * math.ceil(BOX.w * q / 4), 4 * math.ceil(BOX.h * q / 4)
    local stamps = {}
    for _, s in ipairs(sources) do
        local lamp = s.lamp
        if lamp and lamp.w then
            local x, y, turn = Strip.spot(bar, lamp)
            local k = lamp.size / lamp.h * q
            local sw, sh = (lamp.w + 2*MARGIN) * k, (lamp.h + 2*MARGIN) * k
            stamps[#stamps + 1] = { t = sprite(owner, lamp, s.layers, textures, spare), w = sw, h = sh,
                x = (x - BOX.x) * q - sw/2, y = (y - BOX.y) * q - sh/2, turn = turn, uv = lamp.flip and {1, 0, -1, 1} or ALL }
        else
            local plain, bent = flat(owner, bar, s.layers, textures, spare), sheet(owner, w, h)
            spare[#spare + 1] = bent
            local net = s.fill and mesh(bar, q, s.fill) or job.mesh or mesh(bar, q)
            if not s.fill then job.mesh = net end
            draw(owner, bent, function(canvas) canvas:K2_DrawTriangle(plain, net) end)
            stamps[#stamps + 1] = { t = bent, x = 0, y = 0, w = w, h = h, uv = ALL }
        end
    end
    local target = sheet(owner, w, h)
    draw(owner, target, function(canvas)
        for i, s in ipairs(stamps) do
            if edge then
                local e, dark = INK * q, UE.FLinearColor(0, 0, 0, 0.55)
                for k = 0, 7 do
                    stamp(canvas, s.t, s.x + e*math.cos(k*math.pi/4), s.y + e*math.sin(k*math.pi/4), s.w, s.h,
                        s.uv, dark, blend.BLEND_Translucent, s.turn)
                end
            end
            stamp(canvas, s.t, s.x, s.y, s.w, s.h, s.uv, white,
                (edge or i > 1) and blend.BLEND_Translucent or blend.BLEND_Opaque, s.turn)
        end
    end)
    local size, halves = q, 0
    while size / 2 >= SHARP * job.screen do size, halves = size / 2, halves + 1 end
    target = shrink(owner, target, w, h, halves, spare)
    release(spare)
    return target
end

------------------------------------------------------------------ the menu's small pictures
local function hold(item, job, resource)
    local holder = UE.NewObject(UE.UImage, item)
    holder:SetBrushResourceObject(resource)
    job.keep:AddChild(holder)
end

-- The lit drawing of a second gauge alone. Loading and painting are two steps for
-- the same reason as below: the texture data arrives later.
function Strip.emblem(item, name, parent)
    local pick = Art.extra[name]
    local lamp = type(pick) == "table" and pick or Art.bars[name].lamps[pick]
    local job = { lamp = lamp, textures = {}, keep = UE.NewObject(UE.UCanvasPanel, item) }
    HUD.place(parent, job.keep, 0, 0, 1, 1, 0)
    HUD.show(job.keep, false)
    for _, l in ipairs(lamp.on) do
        if not job.textures[l[1]] then
            local texture = UE.UObject.Load(Art.path(l[1]))
            assert(texture, "missing texture " .. l[1])
            job.textures[l[1]] = texture
            hold(item, job, texture)
        end
    end
    return job
end

-- a square of size x size pixels, painted four times as large
function Strip.engrave(item, job, size)
    local spare, lamp, side = {}, job.lamp, 4 * size
    local plain = sprite(item, lamp, lamp.on, job.textures, spare)
    local target = sheet(item, side, side)
    local w, h = lamp.w + 2*MARGIN, lamp.h + 2*MARGIN
    local k = side / math.max(w, h)
    draw(item, target, function(canvas)
        stamp(canvas, plain, (side - w*k) / 2, (side - h*k) / 2, w*k, h*k, ALL, rgba(WHITE), UE.EBlendMode.BLEND_Opaque)
    end)
    target = shrink(item, target, side, side, 2, spare)
    release(spare)
    job.textures = nil
    return target
end

-- pixels per HUD unit; 1080p is 0.6
local function density(item)
    local scale
    pcall(function()
        local lib = UE.USlateBlueprintLibrary
        for _, layout in ipairs(HUD.layouts) do
            local geo = item[layout.health]:GetParent():GetCachedGeometry()
            if lib.GetLocalSize(geo).X > 0 then
                local a, b = lib.LocalToAbsolute(geo, vec(0, 0)), lib.LocalToAbsolute(geo, vec(100, 0))
                scale = math.max(scale or 0, math.sqrt((b.X-a.X)^2 + (b.Y-a.Y)^2) / 100)
            end
        end
    end)
    return math.max(0.4, math.min(1.5, scale or 0.6))
end

------------------------------------------------------------------ preparing
-- The pictures a bar needs. Everything that never changes becomes one picture,
-- two when the menu can hide the lamps without the bar.
local function plan(bar, split)
    local tasks, back, front, marks = {}, {}, {}, {}
    local function add(key, sources, edge)
        if #sources > 0 then tasks[#tasks + 1] = { key = key, sources = sources, edge = edge } end
    end
    if #bar.off > 0 then front[1] = { layers = bar.off } end
    for i, lamp in pairs(bar.lamps or {}) do
        if lamp then
            local list = lamp.back and back or split and marks or front
            if #lamp.off > 0 then list[#list + 1] = { layers = lamp.off, lamp = lamp } end
            -- without a dark drawing below it the lit one brings its own edge
            add("on" .. i, { { layers = lamp.on, lamp = lamp } }, #lamp.off == 0)
            if lamp.next then add("next" .. i, { { layers = lamp.next, lamp = lamp } }, #lamp.off == 0) end
        end
    end
    add("back", back, true)
    add("base", front, true)
    add("marks", marks, true)
    if bar.lit then add("lit", { { layers = bar.lit } }) end
    if bar.fill then add("fill", { { layers = bar.fill, fill = bar.fill } }) end
    if bar.hot then add("hot", { { layers = bar.hot, fill = bar.hot } }) end
    if bar.top then add("top", { { layers = bar.top } }) end
    return tasks
end

-- Loads the textures of a bar. Painting waits for the next updates, when their
-- data has reached the graphics card. Until then a hidden panel in the live
-- widget keeps textures and finished pictures from being collected.
function Strip.prepare(item, name, parent)
    local bar = Art.bars[name]
    local job = { bar = bar, split = Art.extra[name] ~= nil, pictures = {}, textures = {}, wait = 3 }
    job.keep = UE.NewObject(UE.UCanvasPanel, item)
    HUD.place(parent, job.keep, 0, 0, 1, 1, 0)
    HUD.show(job.keep, false)
    local ok, err = pcall(function()
        assert(bar, "no bar for " .. tostring(name))
        job.queue = plan(bar, job.split)
        for _, task in ipairs(job.queue) do
            for _, s in ipairs(task.sources) do
                for _, l in ipairs(s.layers) do
                    if not job.textures[l[1]] then
                        local texture = UE.UObject.Load(Art.path(l[1]))
                        assert(texture, "missing texture " .. l[1])
                        job.textures[l[1]] = texture
                        hold(item, job, texture)
                    end
                end
            end
        end
    end)
    if not ok then Strip.fail(job, err) end
    return job
end

-- A changed game version must not cost the display: a plain arc replaces the art.
function Strip.fail(job, err)
    job.failed, job.done, job.textures, job.queue, job.mesh = tostring(err), true, nil, {}, nil
end

-- Paints one picture per call; true when all are done.
function Strip.work(item, job)
    if job.done then return true end
    if job.wait > 0 then
        job.wait = job.wait - 1
        return false
    end
    -- pictures fit the larger portrait on the field; both sizes share them
    if not job.q then
        job.screen = density(item) * HUD.layouts[2].radius / PORTRAIT
        job.q = math.min(LIMIT, FINE * job.screen)
    end
    local task = table.remove(job.queue, 1)
    if not task then
        job.done, job.textures, job.mesh = true, nil, nil
        return true
    end
    local ok, target = pcall(paint, item, job, task.sources, task.edge)
    if ok then
        job.pictures[task.key] = target
        hold(item, job, target)
    else
        Strip.fail(job, target)
    end
    return job.done == true
end

------------------------------------------------------------------ on the portrait
local REACH = 130
local function image(item, parent, target, x, y, k, z)
    local im = UE.NewObject(UE.UImage, item)
    im:SetBrushResourceObject(target)
    HUD.place(parent, im, x, y, BOX.w * k, BOX.h * k, z)
    return im
end

-- A picture behind a half plane that turns about the centre of the portrait.
local function sweep(item, view, target, z)
    local k, reach = view.k, REACH * view.k
    local window = UE.NewObject(UE.UCanvasPanel, item)
    window:SetClipping(UE.EWidgetClipping.ClipToBounds)
    HUD.place(view.main, window, view.cx, view.cy - reach, reach, 2 * reach, z)
    window:SetRenderTransformPivot(vec(0, 0.5))
    local im = image(item, window, target, BOX.x * k, reach + BOX.y * k, k, 0)
    im:SetRenderTransformPivot(vec(-BOX.x / BOX.w, -BOX.y / BOX.h))
    HUD.show(window, false)
    return { window = window, image = im }
end

local function reveal(s, bar, share)
    if s.share == share then return end
    s.share = share
    HUD.show(s.window, share > 0)
    if share <= 0 then return end
    local turn = (share >= 1 and 215 or Strip.cut(bar, share)) - 180
    s.window:SetRenderTransformAngle(turn)
    s.image:SetRenderTransformAngle(-turn)
end

-- A vessel shows its lit drawing through a window that opens from below.
local function vessel(item, view, lamp, target, z, parent)
    local k = view.k
    local _, y = Strip.spot(view.bar, lamp)
    local unit = lamp.size / lamp.h
    local v = { top = y + (lamp.fill[1] - lamp.h/2) * unit, bottom = y + (lamp.fill[2] - lamp.h/2) * unit }
    local window = UE.NewObject(UE.UCanvasPanel, item)
    window:SetClipping(UE.EWidgetClipping.ClipToBounds)
    v.slot = HUD.place(parent, window, view.cx + BOX.x*k, view.cy + BOX.y*k, BOX.w*k, BOX.h*k, z)
    v.inner = image(item, window, target, 0, 0, k, 0)
    v.window = window
    HUD.show(window, false)
    return v
end

local function level(view, v, share)
    HUD.show(v.window, share > 0)
    if share <= 0 then return end
    local k = view.k
    local y = share >= 1 and BOX.y or v.bottom - share * (v.bottom - v.top)
    v.slot:SetPosition(vec(view.cx + BOX.x*k, view.cy + y*k))
    v.slot:SetSize(vec(BOX.w*k, (BOX.y + BOX.h - y)*k))
    v.inner.Slot:SetPosition(vec(0, (BOX.y - y)*k))
end

-- Builds the finished bar on one portrait layer (reserve or on field).
function Strip.build(item, layer, layout, job)
    local view = { bar = job.bar, split = job.split, cx = layer.cx, cy = layer.cy, k = layout.radius / PORTRAIT, lamps = {} }
    view.panel = UE.NewObject(UE.UCanvasPanel, item)
    HUD.place(layer.root, view.panel, 0, 0, layer.size.X, layer.size.Y, 4)
    HUD.show(view.panel, false)
    if job.failed then
        view.plain = { root = view.panel, cx = layer.cx, cy = layer.cy, radius = layer.radius, stroke = layer.stroke }
        HUD.arc(item, view.plain, {0.105, 0.15, 0.17, 0.85}, {0.64, 0.85, 0.94}, 5, 45)
        return view
    end
    local bar, k, pictures = job.bar, view.k, job.pictures
    -- lamps behind the bar, the bar itself, lamps before it
    local function sheetOf(z)
        local panel = UE.NewObject(UE.UCanvasPanel, item)
        HUD.place(view.panel, panel, 0, 0, layer.size.X, layer.size.Y, z)
        return panel
    end
    view.behind, view.main, view.front = sheetOf(0), sheetOf(1), sheetOf(2)
    local function whole(key, z, parent)
        if not pictures[key] then return nil end
        return image(item, parent or view.main, pictures[key], view.cx + BOX.x*k, view.cy + BOX.y*k, k, z)
    end
    whole("back", 0, view.behind)
    whole("base", 2)
    whole("marks", 2, view.front)
    if bar.wake then
        view.wake = sweep(item, view, pictures.lit, 3)
    else
        view.lit = whole("lit", 3)
        if view.lit then HUD.show(view.lit, false) end
    end
    if bar.fill then view.fill = sweep(item, view, pictures.fill, 4) end
    if bar.hot then view.hot = sweep(item, view, pictures.hot, 4) end
    whole("top", 5)
    for i, lamp in pairs(bar.lamps or {}) do
        if lamp then
            local l, z, parent = { index = lamp.value or i }, lamp.back and 1 or 6, lamp.back and view.behind or view.front
            if lamp.fill then
                l.vessel = vessel(item, view, lamp, pictures["on" .. i], z, parent)
            else
                l.on, l.next = whole("on" .. i, z, parent), whole("next" .. i, z, parent)
                HUD.show(l.on, false)
                if l.next then HUD.show(l.next, false) end
            end
            view.lamps[#view.lamps + 1] = l
        end
    end
    return view
end

-- r.bar and r.extra are the player's choice: the bar, and its second gauge
function Strip.paint(view, r)
    local main = r.bar ~= false
    if view.plain then
        HUD.show(view.panel, main)
        return HUD.progress(view.plain, r.share)
    end
    local extra = main
    if view.split then extra = r.extra ~= false end
    if view.mainShown ~= main or view.extraShown ~= extra then
        HUD.show(view.main, main)
        HUD.show(view.behind, extra)
        HUD.show(view.front, extra)
        view.mainShown, view.extraShown = main, extra
    end
    local bar, values = view.bar, r.pips or {}
    if view.lit and view.ready ~= r.ready then HUD.show(view.lit, r.ready) end
    view.ready = r.ready
    if view.wake then reveal(view.wake, bar, extra and tonumber(values[bar.wake]) or 0) end
    local hot = view.hot and r.ready
    if view.fill then reveal(view.fill, bar, hot and 0 or r.share) end
    if view.hot then reveal(view.hot, bar, hot and r.share or 0) end
    for _, l in ipairs(view.lamps) do
        local v = values[l.index] or 0
        if l.value ~= v then
            l.value = v
            if l.vessel then
                level(view, l.vessel, tonumber(v) or 0)
            else
                HUD.show(l.on, v == "next" and not l.next or v ~= "next" and v > 0)
                if l.next then HUD.show(l.next, v == "next") end
            end
        end
    end
end

return Strip
