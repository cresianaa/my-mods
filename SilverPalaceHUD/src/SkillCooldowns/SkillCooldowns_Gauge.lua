local HUD = require("SkillCooldowns_Portrait")
local Strip = require("SkillCooldowns_Strip")
local Gauge = {}
local ice = {0.83, 0.95, 1}

function Gauge.new(item, layout)
    local g = HUD.layer(item, layout)
    g.layout = layout
    -- The time ends where the bar ends, below the stock number key.
    local k = layout.radius / 55.5
    g.timer = HUD.number(item, g.root, g.cx - 4*k, g.cy + 73*k, 16, ice, 2)
    g.timer.Slot:SetAlignment(UE.FVector2D(1, 0.5))
    return g
end

function Gauge.paint(g, r, eta)
    if eta and eta ~= g.eta then g.timer:SetText("~" .. eta .. "s") end
    g.eta = eta
    HUD.show(g.timer, eta ~= nil)
    if g.view then Strip.paint(g.view, r) end
    HUD.show(g.root, g.view ~= nil)
end

return Gauge
