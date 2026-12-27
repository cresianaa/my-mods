local h = heads[2]
local v = V[h]
local function sample(value)
    cds[22]=value
    pump(2,0.1)
    return v.looks[1].timer
end
cds = {}
local timer = sample(1.2)
assert(v.share == 1 and not v.ready and v.looks[1].crown.vis == 1 and v.looks[1].fill.vis == 3)
assert(timer.text == '11' and timer.vis == 3 and v.looks[2].timer.text == '11')
assert(timer.name == 'UTextBlock' and timer.Slot.auto and timer.Slot.align.X == 0.5)
local writes=timer.writes
sample(1.9)
assert(timer.writes==writes, "unchanged seconds should not redraw the label")
assert(sample(8.2).text == '4')
sample(nil)
assert(timer.vis == 1 and not v.ready, 'missing sample cannot signal the end')
assert(sample(9.999).text=='3')
cds[22]=10
pump(1,1/120)
assert(timer.text=='2.00' and v.looks[2].timer.text=='2.00')
cds[22]=10.13
pump(1,1/120)
assert(timer.text=='1.87' and v.looks[2].timer.text=='1.87')
local before=timer.writes
pump(3,1/120)
assert(timer.writes==before and timer.text=='1.87', 'no extrapolation while time is frozen')
cds[22]=10.9
pump(1,1/120)
assert(timer.text=='1.10' and timer.writes==before+1)
cds[22]=11.07
pump(1,1/120)
assert(timer.text=='0.93' and not v.ready)
cds[22]=nil
pump(1,1/120)
assert(timer.vis==1 and not v.ready and v.looks[1].crown.vis==1)
assert(sample(11.99).text=='0.01' and not v.ready)
assert(sample(11.9999).text=='0.01' and not v.ready)
print('ok   hundredths on each frame in the last two seconds, no early zero or interpolation')
sample(12)
assert(v.ready and timer.vis == 1 and v.looks[1].crown.vis == 3 and not v.looks[1].flash)
assert(sample(0).vis == 1 and v.ready)
sample(6)
h:UpdateUltimateCD(40,100)
assert(v.share == 0.4 and timer.vis == 3 and not v.ready)
sample(12)
assert(not v.ready and timer.vis == 1, 'elapsed alone cannot fill energy')
h:UpdateUltimateCD(100,100)
assert(v.ready)
h.CharacterOperatorSystem.GetCurRoleID=function() return 22 end
sample(9)
assert(timer.text == '5' and not v.ready, 'foreground clock wins')
local original = h.UseController.GetOtherSubModule
local elapsed=6.5
h.UseController.GetOtherSubModule=function(_,name)
    if name == 'SkillUI' then
        return {GetCurrentSkillSystem=function() return {OverrideUltSkillCD=function() return true,elapsed,8 end} end}
    end
end
assert(sample(9).text=='1.50' and not v.ready)
elapsed=7.98
pump(1,1/60)
assert(timer.text=='0.02')
elapsed=0
sample(9)
assert(v.ready and timer.vis == 1, 'override suppresses ordinary timer')
print('ok   foreground override also uses fractional seconds')
h.UseController.GetOtherSubModule=original
h.CharacterOperatorSystem.GetCurRoleID=nil
sample(9)
assert(timer.text == '3')
U.Toggle()
assert(v.looks[1].root.vis == 1 and v.looks[2].root.vis == 1)
U.Toggle()
assert(not v.ready and timer.vis == 3)
h:UpdateHealth(0,100)
assert(v.looks[1].root.vis == 1 and not v.shown)
h:UpdateHealth(60,100)
assert(timer.text == '3' and timer.vis == 3)
assert(sample(11).text=='1.00')
U.Toggle()
assert(v.looks[1].root.vis==1 and v.looks[2].root.vis==1)
U.Toggle()
assert(v.looks[1].root.vis==3 and v.looks[2].root.vis==3 and timer.text=='1.00' and timer.vis==3)
sample(12)
cds=nil
toasts={}
print('ok   clock, crown, overrides, bench, death and toggle')
