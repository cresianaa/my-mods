-- Native Slate geometry. Each package gets its own copy so either mod works alone.
local HUD = {}
HUD.layouts = {
    { health = "HealthBar",          x = 1.7, y = 0.3, radius = 55.5, key = true },
    { health = "CP_HealthBar_Select", x = -5,  y = -3,  radius = 64 },
}

function HUD.show(widget, visible)
    widget:SetVisibility(visible and UE.ESlateVisibility.HitTestInvisible or UE.ESlateVisibility.Collapsed)
end

-- Child coordinates are relative to the top left of the local canvas.
function HUD.place(parent, child, x, y, w, h, z)
    local slot = parent:AddChild(child)
    local anchor = UE.FAnchors()
    anchor.Minimum, anchor.Maximum = UE.FVector2D(0, 0), UE.FVector2D(0, 0)
    slot:SetAnchors(anchor)
    slot:SetAlignment(UE.FVector2D(0, 0))
    slot:SetPosition(UE.FVector2D(x, y))
    slot:SetSize(UE.FVector2D(w, h))
    slot:SetZOrder(z)
    HUD.show(child, true)
    return slot
end

-- The panel tilts individual portraits by different amounts. Center the
-- layer on the portrait so correcting its rotation never shifts the arc.
local defaultStroke = 4.2
function HUD.layer(item, layout, stroke)
    -- Grow a heavier outline outward, keeping the same gap above the HP ring.
    stroke = stroke or defaultStroke
    local radius = layout.radius + 11.5 + (stroke - defaultStroke)
    local root = UE.NewObject(UE.UCanvasPanel, item)
    HUD.show(root, false)
    root:SetRenderTransformAngle(9)
    return {
        root = root, radius = radius, stroke = stroke, cx = radius, cy = radius + 32,
        size = UE.FVector2D(2*radius, 2*(radius+32)),
        position = UE.FVector2D(layout.x, layout.y),
    }
end

local function orientation(item)
    local lib = UE.USlateBlueprintLibrary
    if not lib then return 9 end
    for _, layout in ipairs(HUD.layouts) do
        local geo = item[layout.health]:GetParent():GetCachedGeometry()
        if lib.GetLocalSize(geo).X > 0 then
            local o = lib.LocalToAbsolute(geo, UE.FVector2D(0, 0))
            local x = lib.LocalToAbsolute(geo, UE.FVector2D(100, 0))
            local y = lib.LocalToAbsolute(geo, UE.FVector2D(0, 100))
            local a, b, c, d = x.X-o.X, x.Y-o.Y, y.X-o.X, y.Y-o.Y
            if a > 1 and d > 1 and math.abs(b) < d and math.abs(c) < a then
                -- The panel also skews Y. Undo that shear after leveling X,
                -- or the top stone and bottom meter drift in opposite directions.
                local angle = math.atan(-b, d)
                local sn, cs = math.sin(angle), math.cos(angle)
                local shear = math.atan(a*sn-c*cs, a*cs+c*sn)
                return math.deg(angle), math.deg(shear)
            end
        end
    end
end

function HUD.align(item, layers)
    if layers.aligned then return end
    local ok, angle, shear = pcall(orientation, item)
    -- Newly constructed panels do not have Slate geometry until first paint.
    if ok and not angle then return end
    if ok then
        for _, layer in ipairs(layers) do
            layer.root:SetRenderTransformAngle(angle)
            if shear and math.abs(shear) > 0.01 then
                layer.root:SetRenderShear(UE.FVector2D(shear, 0))
            end
        end
    end
    layers.aligned = true
end

local function slate(rgba)
    local color = UE.FSlateColor()
    color.SpecifiedColor = UE.FLinearColor(rgba[1], rgba[2], rgba[3], rgba[4] or 1)
    return color
end

-- A rounded box brush draws a solid or an outline without a resource object.
function HUD.shape(item, parent, x, y, width, height, z, radius, fill, edge, stroke)
    local brush = UE.FSlateBrush()
    brush.DrawAs = UE.ESlateBrushDrawType.RoundedBox
    brush.TintColor = slate(fill)
    local shape = brush.OutlineSettings
    shape.CornerRadii = UE.FVector4(radius, radius, radius, radius)
    shape.RoundingType = UE.ESlateBrushRoundingType.FixedRadius
    shape.Width = stroke or 0
    shape.Color = slate(edge or fill)
    if edge then pcall(function() shape.bUseBrushTransparency = false end) end
    local box = UE.NewObject(UE.UBorder, item)
    box:SetBrush(brush)
    local slot = HUD.place(parent, box, x, y, width, height, z)
    return box, slot
end

local clear = {0,0,0,0}
local ink = {0.012, 0.012, 0.016, 0.88}
local inset = 1.6

local function window(item, parent, x, y, width, height, z)
    local panel = UE.NewObject(UE.UCanvasPanel, item)
    panel:SetClipping(UE.EWidgetClipping.ClipToBounds)
    local slot = HUD.place(parent, panel, x, y, width, height, z)
    return panel, slot
end

-- Clip a fixed circular outline twice. The first window picks the visible
-- section of the rim, the second reveals a fraction of its angular span.
function HUD.arc(item, layer, track, tint, lowerStart, lowerEnd)
    local r, stroke = layer.radius, layer.stroke
    local mid = r - inset - stroke/2
    local left, y, width, depth, start, finish
    if lowerStart then
        start, finish = math.rad(lowerStart), math.rad(lowerEnd)
        left, y = mid*math.sin(start), 0
        width, depth = mid*math.sin(finish)-left, r
    else
        left, y, width, depth = -r, -r, 2*r, 0.46*r
        finish = math.acos((r-depth)/mid)
        start = -finish
    end
    local arc = window(item, layer.root, layer.cx+left, layer.cy+y, width, depth, 0)
    local function ring(parent, radius, color, weight, z)
        return HUD.shape(item, parent, -left-radius, -y-radius, 2*radius, 2*radius,
            z, radius, clear, color, weight)
    end
    ring(arc, r, ink, stroke+2*inset, 0)
    ring(arc, r-inset, track, stroke, 1)
    local fill, clip = window(item, arc, 0, 0, width, depth, 2)
    ring(fill, r-inset, tint, stroke, 0)
    layer.arc, layer.fill, layer.clip = arc, fill, clip
    layer.left, layer.width, layer.depth = left, width, depth
    layer.mid, layer.startAngle, layer.endAngle = mid, start, finish
end

function HUD.progress(layer, share)
    if share == layer.share then return end
    HUD.show(layer.fill, share > 0)
    if share > 0 then
        local angle = layer.startAngle + share*(layer.endAngle-layer.startAngle)
        local w = share >= 1 and layer.width or layer.mid*math.sin(angle)-layer.left
        layer.clip:SetSize(UE.FVector2D(w, layer.depth))
    end
    layer.share = share
end

function HUD.number(item, parent, x, y, size, tint, outline)
    local label = UE.NewObject(UE.UTextBlock, item)
    -- Copy the typeface into a separate font. The stock swap timer is never edited.
    local font = label.Font
    pcall(function()
        local source = item.TextBlock_CD and item.TextBlock_CD.Font
        if source and source.FontObject then
            font.FontObject = source.FontObject
            font.TypefaceFontName = source.TypefaceFontName
        end
    end)
    font.Size = size
    local shadow = UE.FLinearColor(0.009, 0.007, 0.006, 0.94)
    pcall(function()
        font.OutlineSettings.OutlineSize = outline or 2
        font.OutlineSettings.OutlineColor = shadow
    end)
    label:SetFont(font)
    label:SetColorAndOpacity(slate(tint))
    -- A single font outline stays legible without a second, offset glyph.
    pcall(function() label:SetShadowOffset(UE.FVector2D(0, 0)) end)
    local slot = HUD.place(parent, label, x, y, 1, 1, 8)
    slot:SetAutoSize(true)
    slot:SetAlignment(UE.FVector2D(0.5, 0.5))
    HUD.show(label, false)
    return label
end

-- Keep partially constructed widgets out of the live panel if a game update
-- changes the available UI bindings.
function HUD.build(item, constructor)
    local layers = {}
    for i, layout in ipairs(HUD.layouts) do
        local layer = constructor(item, layout)
        layers[i] = layer
    end
    for i, layout in ipairs(HUD.layouts) do
        local layer = layers[i]
        local bar = item[layout.health]
        local slot = bar:GetParent():AddChild(layer.root)
        local anchor = UE.FAnchors()
        anchor.Minimum, anchor.Maximum = UE.FVector2D(0.5, 0.5), UE.FVector2D(0.5, 0.5)
        slot:SetAnchors(anchor)
        slot:SetAlignment(UE.FVector2D(0.5, 0.5))
        slot:SetSize(layer.size)
        slot:SetPosition(layer.position)
        slot:SetZOrder(bar.Slot:GetZOrder() + 1)
    end
    HUD.align(item, layers)
    return layers
end

function HUD.release(layers)
    for _, layer in ipairs(layers) do
        pcall(function() layer.root:RemoveFromParent() end)
    end
end

return HUD
