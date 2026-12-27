local HUD = require("UltReady_Portrait")
local Gauge = {}
local champagne = {0.96, 0.76, 0.42}
local bronze = {0.22, 0.17, 0.105, 0.86}
local parchment = {1, 0.90, 0.69}
local ink = {0.033, 0.024, 0.018, 0.97}

-- The stock ultimate flame is independent of the selected portrait light.
-- Fail open if an update adds any other UI to this container.
local function flamePanel(item)
    local panel = item.CP_Skill
    if panel and panel:GetChildrenCount() == 1 then
        local effects = panel:GetChildAt(0)
        if effects:GetName() == "Panel_BigSkill_Activate"
                and item.NS_Skill_Fire_Loop and item.NS_Skill_Fire_Loop:GetParent() == effects then
            return panel
        end
    end
end

function Gauge.new(item, layout)
    local g = HUD.layer(item, layout, 5.2)
    if layout.key then
        local ok, panel = pcall(flamePanel, item)
        if ok then g.flame = panel end
    end
    HUD.arc(item, g, bronze, champagne)
    -- Only one static stone at the apex. The top arc keeps its original
    -- colour even as the cooldown expires or the character is selected.
    local top = g.cy - g.radius
    g.crown = HUD.shape(item, g.root, g.cx-6.5, top-6.5, 13, 13, 3, 1.8, parchment, ink, 2)
    g.crown:SetRenderTransformAngle(45)
    g.timer = HUD.number(item, g.root, g.cx, top-15, 20, parchment, 2)
    return g
end

function Gauge.paint(g, share, ready, seconds)
    HUD.progress(g, share)
    if seconds ~= g.seconds then
        local counting = seconds and seconds > 0
        if counting then
            local text = seconds <= 2 and string.format("%.2f", seconds)
                or (seconds > 99 and "99+" or tostring(seconds))
            g.timer:SetText(text)
        end
        if counting ~= g.counting then
            HUD.show(g.timer, counting)
            g.counting = counting
        end
        g.seconds = seconds
    end
    if ready ~= g.ready then
        HUD.show(g.crown, ready)
        g.ready = ready
    end
    if not g.visible then
        HUD.show(g.root, true)
        g.visible = true
    end
    if g.flame and g.originalOpacity == nil then
        g.originalOpacity = g.flame:GetRenderOpacity()
        g.flame:SetRenderOpacity(0)
    end
end

function Gauge.restore(g)
    g.visible = false
    if g.originalOpacity ~= nil then
        if g.flame:GetRenderOpacity() == 0 then g.flame:SetRenderOpacity(g.originalOpacity) end
        g.originalOpacity = nil
    end
end

function Gauge.release(layers)
    for _, g in ipairs(layers) do pcall(Gauge.restore, g) end
    HUD.release(layers)
end

return Gauge
