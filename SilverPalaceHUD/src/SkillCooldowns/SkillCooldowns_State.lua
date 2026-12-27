-- Read-only. Every rule below is the one the game's own skill bar of that
-- character follows (weapon index and energy depot, thresholds, counts).
-- A reading is { name, share, ready, charged, goal, source, pips, art }:
--   share    fill of the main E bar, 0..1
--   ready    E can be used now
--   charged  its strong form (charged shot, long press, second stage) is ready
--   goal     share at which E becomes usable; nil = never estimate a time
--   pips     one value per lamp of the bar in SkillCooldowns_Art: 0, 1, a fraction or "next"
--   art      the bar to draw when it is not the character's usual one
local State = {}
local FULL = 0.99
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

local function lamps(lit, count)
    local t = {}
    for i = 1, count do t[i] = i <= lit and 1 or 0 end
    return t
end
local function lamp(on) return on and 1 or 0 end
-- the energies are floats: 2.9999 of 3 is three
local function whole(value) return floor(value + 0.001) end

-- e(weapon, depot) returns share and amount, or nil while the game has no answer
local rules = {}

function rules.Munin(e, r)
    r.share = e(4, 101)
    local _, bullets = e(4, 102, true)
    bullets = whole(bullets or 0)
    r.charged = r.share ~= nil and r.share >= FULL
    r.ready = r.charged or bullets >= 1
    r.pips = lamps(bullets, 6)
end

function rules.Gratia(e, r)
    r.share, r.goal = e(0, 999), 1
end

function rules.SuSan(e, r)
    local long, heavy = e(0, 10133001) or 0, e(0, 10133003) or 0
    r.share, r.goal = e(0, 10133002), FULL
    r.charged = long >= FULL
    r.ready = r.charged or (r.share or 0) >= FULL
    r.pips = { lamp(long >= 0.5), lamp(long >= FULL), lamp(heavy >= FULL) }
end

function rules.Alf(e, r, system, active)
    if active and system.WeaponIndex == 1 then r.share = e(1, 10044002) else r.share = e(0, 4001, true) end
    -- six flowers; the face above the bar wakes up with the sixth
    local flowers = whole((e(0, 4003) or 0) * 6)
    r.pips = lamps(flowers, 6)
    r.pips[7] = lamp(flowers >= 6)
end

function rules.Argos(e, r, system)
    r.share, r.goal = e(0, 10072001), 1
    local least = (system.MinSkillThreshold or 0) > 0 and system.MinSkillThreshold or 0.1666666
    r.pips = { lamp((r.share or 0) >= least) }
end

function rules.Ashley(e, r, system, active)
    if active and system.WeaponIndex == 2 then
        r.share, r.goal, r.source = e(0, 15014201), 1, 15014201
    else
        r.share, r.goal = e(0, 15014101), 0.25
        r.ready = (r.share or 0) > 0.25
    end
    r.pips = lamps(whole((e(0, 15014102) or 0) * 5), 5)
end

function rules.Bensen(e, r)
    r.share, r.goal = e(0, 15081001), 0.5
    r.charged = (e(0, 15081002) or 0) >= FULL
end

function rules.Bentham(e, r)
    r.share, r.goal = e(0, 10084001), 0.5
    r.charged = (r.share or 0) >= FULL
    local _, points = e(0, 10082001)
    r.pips = lamps(whole(points or 0), 6)
end

function rules.Cordelia(e, r)
    r.share = e(0, 100)
    local s = r.share or 0
    r.pips = { lamp(s >= 1/3), lamp(s >= 2/3), lamp(s >= FULL) }
end

function rules.Cynthia(e, r)
    r.share = e(0, 106)
    r.pips = { e(0, 101) or 0 }
end

function rules.Faessy(e, r)
    r.share = e(0, 101401)
    -- the shield lights her frame, half of the E bar wakes the face
    r.pips = { e(0, 101403) or 0, lamp((r.share or 0) >= 0.5) }
end

function rules.Firtho(e, r, system)
    r.share = e(0, 101)
    r.goal = (system.MinSkillThreshold or 0) > 0 and system.MinSkillThreshold or 0.55
    r.charged = (r.share or 0) >= FULL
end

function rules.Grimm(e, r)
    r.share, r.goal = e(0, 10054001), 0.5
    r.charged = (r.share or 0) >= FULL
    r.pips = lamps(whole((e(0, 10054002) or 0) * 3), 3)
end

function rules.Gucia(e, r)
    r.share, r.goal = e(0, 1), 1
    r.charged = (e(0, 101) or 0) > 0
    r.ready = r.charged or (r.share or 0) >= 1
    r.pips = { e(0, 102) or 0 }
end

function rules.Lisa(e, r)
    r.share, r.goal = e(0, 10091001), 1
    r.pips = lamps(whole((e(0, 10091002) or 0) * 3), 3)
end

function rules.Lorin(e, r)
    r.share, r.goal = e(0, 10062002), 1
    local beans = whole((e(0, 10062004) or 0) * 2)
    r.charged = beans >= 2
    r.ready = r.charged or (r.share or 0) >= 1
    r.pips = lamps(beans, 2)
end

function rules.Morgane(e, r)
    r.share, r.goal = e(0, 1), 0.6
    r.charged = (r.share or 0) >= FULL
end

function rules.Rex(e, r)
    r.share, r.goal = e(0, 4001), 0.5
    local lit = min(3, ceil((e(0, 4002) or 0) * 3 - 0.001))
    r.charged = lit >= 3 or (r.share or 0) >= FULL
    r.ready = lit >= 3 or (r.share or 0) >= 0.5
    r.pips = lamps(lit, 3)
    if lit < 3 and r.ready then r.pips[lit + 1] = "next" end
end

function rules.Rosy(e, r)
    local petals, amount = e(0, 15042001)
    local thorns = e(0, 101) or 0
    r.charged = thorns > 0
    r.ready = (petals or 0) >= FULL
    -- the game swaps the rose's stem in while the thorns last
    if r.charged then r.share, r.art = thorns, "RosyThorns" else r.share, r.goal = petals, FULL end
    r.pips = lamps(whole(amount or 0), 6)
end

function rules.Skink(e, r)
    r.share = e(0, 1001)
    r.ready = (r.share or 0) > 0
    r.charged = (r.share or 0) >= FULL
end

-- Tinsley loads shells instead of energy. The game only tells the slots of the
-- character on the field, so a reserve keeps what was last seen there. Before
-- that the chambers are drawn empty, as long as her ammo depot is empty too.
local shells = {}
function rules.Tinsley(e, r, _, active, info, id)
    if active then
        local ok, slots = info:GetTinsleyCustomAmmoSlots_CPP()
        if ok and slots then shells[id] = { slots[1] or 0, slots[2] or 0, slots[3] or 0, slots[4] or 0 } end
    end
    local s = shells[id]
    if not s then
        if e(0, 1) ~= 0 then return end
        s = { 0, 0, 0, 0 }
    end
    local loaded, triple = 0, UE.ESPTinsleyAmmoType and UE.ESPTinsleyAmmoType.TripleShot or 2
    r.pips = {}
    for i = 1, 3 do
        if s[i] ~= 0 then loaded = loaded + 1 end
        r.pips[i] = s[i] == triple and "next" or lamp(s[i] ~= 0)
    end
    r.pips[4] = lamp(s[4] ~= 0)
    r.share, r.charged = loaded / 3, s[4] ~= 0
    r.ready = r.charged or s[1] ~= 0
end

function State.forget() shells = {} end

local function reader(info, id, active)
    return function(weapon, depot, ammo)
        local found, current, maximum
        if active then
            if ammo and info.GetWeaponAmmoInfo_CPP then
                found, current, maximum = info:GetWeaponAmmoInfo_CPP(depot, weapon)
            elseif info.GetWeaponDepotAllBulletEnergy_CPP then
                found, current, maximum = info:GetWeaponDepotAllBulletEnergy_CPP(depot, weapon)
            end
        end
        if not found or not maximum or maximum <= 0 then
            found, current, maximum = info:GetWeaponDepotAllEnergyByInstID_CPP(id, weapon, depot)
        end
        if found and type(current) == "number" and type(maximum) == "number" and maximum > 0 then
            return max(0, min(1, current / maximum)), current
        end
    end
end

function State.read(head, info, control, activeID)
    local id = head.RoleID
    local system, name = control:GetSkillSystemByCharID(head.RoleBaseInfo.character_id)
    local rule = name and rules[name]
    if not rule then return nil end
    local active = id == activeID and system ~= nil and system == control.CurSkillSystem
    local r = { name = name }
    rule(reader(info, id, active), r, system or {}, active, info, id)
    if not r.share then return nil end
    -- where the game names no minimum, only the full bar counts as ready
    if r.ready == nil then r.ready = r.share >= (r.goal or FULL) end
    r.ready, r.charged = r.ready == true, r.charged == true
    r.source = r.goal and (r.source or name) or nil
    return r
end

-- A normal skill may recharge through time, strikes, ammo or a mix. Show an
-- approximate number only while the observed progress is increasing steadily.
function State.estimate(s, share, goal, ready, source, dt)
    local last = s.last
    s.last = share
    goal = goal or 1
    local rate = last and dt > 0 and (share - last) / dt or 0
    if not last or s.source ~= source or not source or ready or share >= goal or rate <= 0 or dt > 0.35 then
        s.samples, s.elapsed, s.gain = 0, 0, 0
    elseif s.samples > 0 and math.abs(rate * s.elapsed / s.gain - 1) > 0.18 then
        s.samples, s.elapsed, s.gain = 0, 0, 0
    else
        s.samples = s.samples + 1
        s.elapsed = s.elapsed + dt
        s.gain = s.gain + share - last
    end
    s.source = source
    if s.samples >= 5 and s.elapsed >= 0.55 then
        local seconds = ceil((goal - share) * s.elapsed / s.gain)
        if seconds >= 1 and seconds <= 99 then return seconds end
    end
    return nil
end

return State
