-- Recreate the observed tilt of each portrait at several HUD scales, with
-- no cached geometry until after the first layout pass.
local lib = UE.USlateBlueprintLibrary
local scale, angle, painted, skew
UE.USlateBlueprintLibrary = {
    GetLocalSize = function() return {X=painted and 130 or 0} end,
    LocalToAbsolute = function(_, p)
        local x,y = scale*(p.X+skew*p.Y), scale*p.Y
        return {X=210+x*math.cos(angle)-y*math.sin(angle), Y=810+x*math.sin(angle)+y*math.cos(angle)}
    end,
}
for _,name in ipairs({"SkillCooldowns","UltReady"}) do
    if src(name.."_Gauge") then
        local HUD = require(name.."_Portrait")
        local Gauge = require(name.."_Gauge")
        local paint = Gauge.paint
        local item = {HealthBar=widget("health"),CP_HealthBar_Select=widget("selected")}
        for _,layout in ipairs(HUD.layouts) do
            item[layout.health]:GetParent().GetCachedGeometry = function() return {} end
        end
        for _,factor in ipairs({0.4,0.604,0.8,1.2}) do
            scale = factor
            for _,tilt in ipairs({8,9,0}) do
                painted, angle, skew = false, math.rad(-tilt), tilt==0 and 0 or 0.035
                local layers = HUD.build(item,Gauge.new)
                assert(not layers.aligned)
                painted = true
                HUD.align(item,layers)
                for i,g in ipairs(layers) do
                    local layout = HUD.layouts[i]
                    local cs,sn=math.cos(math.rad(g.root.angle)),math.sin(math.rad(g.root.angle))
                    local shear=g.root.shear and math.tan(math.rad(g.root.shear.X)) or 0
                    local x=UE.USlateBlueprintLibrary.LocalToAbsolute({}, {X=cs,Y=sn})
                    local y=UE.USlateBlueprintLibrary.LocalToAbsolute({}, {X=-sn+cs*shear,Y=cs+sn*shear})
                    assert(math.abs(x.Y-810)<0.001 and math.abs(y.X-210)<0.001, "parent skew")
                    assert(g.root.Slot.p.X==layout.x and g.root.Slot.p.Y==layout.y)
                    if name=="SkillCooldowns" then
                        -- the time: below the key prompt, left of the end of the bar, off the portrait
                        local x,y=g.timer.Slot.p.X-g.cx,g.timer.Slot.p.Y-g.cy
                        assert(g.timer.Font.Size*scale>=6.4 and g.timer.Slot.align.X==1 and g.timer.Font.OutlineSettings.OutlineSize==2)
                        assert(x<=0 and y-9>=layout.radius+4)
                        Gauge.paint(g,{share=0.86,ready=false},12)
                        assert(g.timer.text=="~12s" and g.timer.vis==3 and g.root.vis==1,'no bar yet')
                        Gauge.paint(g,{share=0.86,ready=true},nil)
                        assert(g.timer.vis==1)
                    else
                        local backing, line = g.arc.kids[1], g.arc.kids[2]
                        local inner = g.radius - backing.Brush.OutlineSettings.Width
                        assert(math.abs(inner-layout.radius-4.1)<0.001, "keep the inner edge fixed")
                        local weight = 5.2
                        assert(line.Brush.OutlineSettings.Width==weight and g.fill.kids[1].Brush.OutlineSettings.Width==weight)
                        assert((inner-layout.radius)*scale >= 1.5, 'arc over HP')
                        assert(line.Brush.OutlineSettings.Width*scale >= 1.6, 'hairline')
                        assert(g.timer.Font.Size >= 18 and g.timer.Font.OutlineSettings.OutlineSize == 2)
                        local prev = 0
                        for step = 0,100 do
                            paint(g,step/100,false,nil)
                            if step == 0 then assert(g.fill.vis==1)
                            else
                                assert(g.clip.s.X>prev and g.clip.s.X<=g.width)
                                prev=g.clip.s.X
                            end
                        end
                        assert(prev==g.width)
                        assert(g.arc.Slot.p.Y+g.depth < g.cy)
                        assert(g.radius-g.crown.Slot.s.X/math.sqrt(2) >= layout.radius+2)
                        Gauge.paint(g,1,false,100)
                        assert(g.timer.text=="99+" and g.crown.vis==1)
                        Gauge.paint(g,1,false,1.2)
                        assert(g.timer.text=="1.20" and g.timer.Font.Size==20)
                        Gauge.paint(g,1,true,0)
                        assert(g.crown.vis==3 and g.timer.vis==1 and not g.flash)
                    end
                end
                HUD.release(layers)
            end
        end
        print('ok   '..name..' portrait angles, scale, HP clearance and native labels')
    end
end
UE.USlateBlueprintLibrary = lib
