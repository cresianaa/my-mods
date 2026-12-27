-- The skill bar of every character, rebuilt from the game's own textures with the
-- positions and sizes of the game's own widgets. SkillCooldowns_Strip bends it
-- around the portrait; nothing is shipped with the mod.
--
-- Coordinates are the game's bar pixels: x runs along the bar, y down, 0,0 is the
-- middle of the coloured part.
--   layer = { texture, x, y, w, h, tint, flip }        x, y = centre
--           cut = {x, y, w, h} takes a part of the texture, in texels
--   bar   = { from, to    ends of the drawing, mapped to the ends of the arc
--             knots       {x, u, x, u}: gives a hilt more room than the plain part
--             rise        HUD units outward per bar pixel
--             low         bar pixels reaching below the middle line
--             off, lit    the frame: E not ready / ready
--             fill        { layers }, hue = colours along the bar, a, b = ends
--             lamps       one per value of State's pips }
--   lamp  = bent:   { off = {layers}, on = {layers}, next = {layers} }
--           sprite: { u = place along the arc 0..1 (or x, in bar pixels), lift = distance from the middle
--             line, w, h = sheet in texels, size = height in HUD units, turn =
--             degrees from the drawing's direction to outward, or false = upright,
--             fill = {top, bottom} for a vessel; its layers are placed on the sheet
--             from the top left: { texture, x, y, w, h, tint, dx, dy, dw, dh } }
local Art = {}
local ROOT = "/Game/UI/Common/Atlas/Sprites/CommonSubModule/Character_skills/CharacterUI_Assets/CharacterSkills_"

local EFFECTS = "/Game/UI/VX/VX_Demo/VX_CharacterSkill/Texture/"

function Art.path(name)
    return (name:find("T_UIFX_", 1, true) and EFFECTS or ROOT) .. name .. "." .. name:match("[^/]+$")
end

-- sRGB hex to linear colour
local function hex(s)
    local t = {}
    for i = 1, 3 do
        local v = tonumber(s:sub(2*i - 1, 2*i), 16) / 255
        t[i] = v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055)^2.4
    end
    return t
end
local function hue(...)
    local t = {}
    for i, s in ipairs({...}) do t[i] = hex(s) end
    return t
end

local function sprite(w, h, size, turn, off, on, x, y, offTint, onTint)
    return { w = w, h = h, size = size, turn = turn,
        off = { { off, x, y, w, h, offTint } }, on = { { on, x, y, w, h, onTint } } }
end
-- the same sprite at several places
local function row(base, lift, ...)
    local t = {}
    for i, u in ipairs({...}) do
        t[i] = setmetatable({ u = u, lift = lift }, { __index = base })
    end
    return t
end

local bars = {}
Art.bars = bars

------------------------------------------------------------------ the player's team
bars.Munin = {
    from = -292, to = 292, knots = {-255, 0.10, 280, 0.965}, rise = 0.50, low = 12,
    off = { { "Munin/T_WuninSkill_Bg01", 0, 0, 600, 56 } },
    lit = { { "Munin/T_WuninSkill_Highlight", 0, 0, 600, 56 } },
    fill = { { "Bentham/T_Benthamkills_BarBg02", 3, 1, 548, 12, cut = {2, 0, 200, 12} },
        hue = hue("cfc6f2", "e4e0fa", "ffffff"), a = -271, b = 277 },
}
local shell = sprite(32, 32, 17.5, 135, "Munin/T_WuninSkill_Bullet02", "Munin/T_WuninSkill_Bullet02", 8, 8, {2.4, 2.4, 1.5}, {95, 110, 62})
bars.Munin.lamps = row(shell, 17.5, 0.115, 0.182, 0.249, 0.316, 0.383, 0.45)

bars.Gratia = {
    from = -273, to = 274, knots = {-160, 0.30, 215, 0.88}, rise = 0.46, low = 22,
    off = { { "Gratia/T_GratiaSkill_Skill_Bar_Bg", 0, -8.5, 560, 80 } },
    lit = { { "Gratia/T_GratiaSkill_Skill_Bar_Bg", 0, -8.5, 560, 80, {1.7, 2.6, 3.2} },
        { "Gratia/T_GratiaSkill_Circle_1", -213, -4, 60, 60 } },
    fill = { { "Gratia/T_GratiaSkill_Skill_Bar", 43, 0, 430, 12 }, hue = hue("5fb4e4", "8fd0f0", "c4ecff"), a = -168, b = 254 },
}

bars.SuSan = {
    from = -292, to = 292, knots = {-270, 0.055, 270, 0.945}, rise = 0.46, low = 12,
    off = { { "Susan/T_SusanSkills_Bg01", 0, 0, 596, 32 } },
    lit = { { "Susan/T_SusanSkills_Bg01", 0, 0, 596, 32, {3.2, 2.6, 4} } },
    fill = { { "Faessy/T_FaessySkills_Bar_White", 0, 0, 560, 12 }, hue = hue("f0c0d8", "d8ccff", "e6f0ff"), a = -278, b = 278 },
}
local function wing(side, name, tint)
    return { name, side * 143, -29, name:find("Bg02") and 252 or 240, name:find("Bg02") and 52 or 36, tint, side > 0 }
end
bars.SuSan.lamps = {
    { off = { wing(-1, "Susan/T_SusanSkills_Bg02") }, on = { wing(-1, "Susan/T_SusanSkills_Bar04") } },
    { off = { wing(1, "Susan/T_SusanSkills_Bg02") }, on = { wing(1, "Susan/T_SusanSkills_Bar02") } },
    { u = 0.5, lift = 24, w = 68, h = 80, size = 30, turn = 0,
        off = { { "Susan/T_SusanSkills_Bar03", 0, 0, 68, 80 } },
        on = { { "Susan/T_SusanSkills_Bar03", 0, 0, 68, 80, hex("e9d6ff"), solid = true }, { "Susan/T_SusanSkills_Bar03", 0, 0, 68, 80, nil, 15, 22, 38, 45 } } },
}

local function chamber(first, x, light)
    if first then
        return { { light and "Tinsley/T_TinsleySkills_Bg_Light01" or "Tinsley/T_TinsleySkills_Bg01", x, 0, light and 128 or 144, light and 36 or 52 } }
    end
    return { { light and "Tinsley/T_TinsleySkills_Bg_Light02" or "Tinsley/T_TinsleySkills_Bg02", x, 0, light and 100 or 120, light and 28 or 44 } }
end
local function shells(first, x, triple)
    local t, name = {}, "Tinsley/T_TinsleySkills_Bullet01"
    if triple then
        t[1] = { name, x - 11, -20, 90, 29, {0.5, 0.5, 0.5} }
        t[2] = { name, x - 8, -10, 101, 32, {0.7, 0.7, 0.7} }
    end
    t[#t + 1] = { name, x + (first and 8 or 2), 0, 112, 36 }
    return t
end
bars.Tinsley = {
    from = -296, to = 305, rise = 0.50, low = 25, knots = {-166, 0.23, -50, 0.41, 58, 0.58, 165, 0.75},
    off = { chamber(true, -226)[1], chamber(false, -104)[1], chamber(false, 6)[1], { "Tinsley/T_TinsleySkills_Bg03", 106, 0, 136, 40 },
        { "Tinsley/T_TinsleySkills_Weapon03", 200, -10, 112, 60 }, { "Tinsley/T_TinsleySkills_Weapon02", 219, 9, 104, 44 },
        { "Tinsley/T_TinsleySkills_Weapon04", 250, -15, 40, 52 }, { "Tinsley/T_TinsleySkills_Weapon01", 278, -18, 88, 84 } },
    lamps = {
        { off = {}, on = shells(true, -226), next = shells(true, -226, true) },
        { off = {}, on = shells(false, -104), next = shells(false, -104, true) },
        { off = {}, on = shells(false, 6), next = shells(false, 6, true) },
        { off = {}, on = { { "Tinsley/T_TinsleySkills_Bullet02", 118, 0, 156, 36 } } },
    },
}

------------------------------------------------------------------ everyone else
bars.Argos = {
    from = -299, to = 298, knots = {-184, 0.30, 262, 0.94}, rise = 0.44, low = 18,
    off = { { "Argos/T_ArgosSkill_Bg01", 0, -10, 608, 68 } },
    lit = { { "Argos/T_ArgosSkill_BgLight_01", 0.2, -10.8, 621.3, 84.5 } },
    fill = { { "Argos/T_ArgosSkill_BarWhite", 45.5, -1.2, 484, 16 }, hue = hue("2fa9ba", "6fdfea", "cdf6ff"), a = -197, b = 287 },
    lamps = { sprite(28, 28, 13, 0, "Argos/T_ArgosSkill_Flower01", "Argos/T_ArgosSkill_Flower02", 2, 2) },
}
bars.Argos.lamps[1].x, bars.Argos.lamps[1].lift = -116, 0

local function sword(value, i, x, w, h, flip)
    return { value = value, x = x - 14, lift = 23, w = w, h = h, size = h * 0.23, turn = 0, back = true, flip = flip,
        off = { { "Ashley/T_AshleySkills_Sword0" .. i, 0, 0, w, h, {2.5, 2.5, 2.5} } }, on = { { "Ashley/T_AshleySkills_Sword_Light0" .. i, 0, 0, w, h } } }
end
bars.Ashley = {
    from = -348, to = 279, knots = {-195, 0.30, 242, 0.93}, rise = 0.36, low = 31,
    off = { { "Ashley/T_AshleySkills_Bg01", -35, -11, 640, 96 } },
    lit = { { "Ashley/T_AshleySkills_Bg02", -36, -11, 640, 96 } },
    fill = { { "Ashley/T_AshleySkills_Bar", -1, 0, 512, 56 }, a = -243, b = 243 },
    lamps = { sword(1, 1, 0, 76, 152), sword(2, 2, -59, 36, 92, true), sword(2, 2, 57, 36, 92), sword(3, 3, -95, 32, 92, true),
        sword(3, 3, 96, 32, 92), sword(4, 4, -150, 52, 104, true), sword(4, 4, 150, 52, 104), sword(5, 5, -202, 76, 116, true),
        sword(5, 5, 202, 76, 116) },
}

bars.Bentham = {
    from = -290, to = 321, knots = {-268, 0.045, 200, 0.74, 283, 0.93}, rise = 0.44, low = 13,
    off = { { "Bentham/T_Benthamkills_BarBg01", 15, -21.4, 644, 104 } },
    lit = { { "Bentham/T_Benthamkills_BarBg01", 15, -21.4, 644, 104, {2.2, 2.6, 4.6} } },
    fill = { { "Bentham/T_Benthamkills_BarBg02", -142, 0, 276, 12, nil, true }, { "Bentham/T_Benthamkills_BarBg02", 146, 0, 276, 12 },
        hue = hue("7f9be0", "a3baf4", "d0dcff"), a = -280, b = 284 },
}
bars.Bentham.lamps = row(sprite(36, 20, 9.5, -90, "Bentham/T_Benthamkills_Beans01", "Bentham/T_Benthamkills_Beans02", 0, 0), 14.5,
    0.05, 0.125, 0.20, 0.275, 0.35, 0.425)

bars.Cordelia = {
    from = -318, to = 292, knots = {-171, 0.38, 270, 0.945}, rise = 0.40, low = 17,
    off = { { "Cordelia/T_CordeliaSkills_Bg", 4, -24.5, 588, 92 } },
    lit = { { "Cordelia/T_CordeliaSkills_Bg", 4, -24.5, 588, 92, {3.4, 2, 2.2} } },
    fill = { { "Cordelia/T_CordeliaSkills_White", 55, 0, 452, 12 }, hue = hue("a82a44", "e2506c", "ff9f92"), a = -171, b = 281 },
    lamps = {
        sprite(28, 52, 19, 0, "Cordelia/T_CordeliaSkills_AMark01", "Cordelia/T_CordeliaSkills_AMark02", 0, 0, {0.45, 0.45, 0.5}),
        sprite(36, 52, 19, 0, "Cordelia/T_CordeliaSkills_BMark01", "Cordelia/T_CordeliaSkills_BMark02", 0, 0, {0.45, 0.45, 0.5}),
        { u = 0.10, lift = 9, w = 88, h = 88, size = 30, turn = 0,
            off = { { "Cordelia/T_CordeliaSkills_ElectricSaw01", 0, 0, 88, 88 }, { "Cordelia/T_CordeliaSkills_ElectricSaw05", 0, 0, 76, 76, nil, 6, 6, 76, 76 } },
            on = { { "Cordelia/T_CordeliaSkills_ElectricSaw07", 0, 0, 76, 76, nil, 6, 6, 76, 76 }, { "Cordelia/T_CordeliaSkills_ElectricSaw04", 0, 0, 76, 76, nil, 6, 6, 76, 76 } } },
    },
}
bars.Cordelia.lamps[1].x, bars.Cordelia.lamps[2].x = -20, 130

local slab = "Lisa/T_LisaSkills_BarBg_B_White02"
local function plate(x, y, w, h, tint) return { slab, x, y, w, h, tint, cut = {8, 3, 166, 10} } end

bars.Cynthia = {
    from = -309, to = 308, knots = {-285, 0.085, 285, 0.915}, rise = 0.42, low = 24,
    off = { { "Cynthia/T_CynthiaSkills_Bg01", 0, -6, 628, 72 } },
    lit = { { "Cynthia/T_CynthiaSkills_Bg01", 0, -6, 628, 72, {1.8, 2.1, 1.9} } },
    fill = { { "Faessy/T_FaessySkills_Bar_White", 0, 0, 556, 11 }, hue = hue("ff7a3c", "ffae62", "ffe2a6"), a = -278, b = 278 },
    -- the bottle hangs at the end of her bar; here it stands on it
    lamps = { { u = 0.5, lift = 23, w = 76, h = 120, size = 34, turn = false, fill = {46, 110},
        off = { { "Cynthia/T_CynthiaSkills_Bottle_Bg", 0, 0, 64, 88, nil, 4, 31, 64, 88 }, { "Cynthia/T_CynthiaSkills_Bottle_Cap", 0, 0, 72, 52, nil, 3, 2, 72, 52 } },
        on = { { "Cynthia/T_CynthiaSkills_Bottle_Bg", 0, 0, 64, 88, nil, 4, 31, 64, 88 }, { slab, 8, 3, 166, 10, hex("ff8a3e"), 13, 44, 46, 66 },
            { "Cynthia/T_CynthiaSkills_Stars01", 0, 0, 16, 16, nil, 24, 62, 24, 24 }, { "Cynthia/T_CynthiaSkills_Bottle_Cap", 0, 0, 72, 52, nil, 3, 2, 72, 52 } } } },
}

bars.Faessy = {
    from = -305, to = 305, knots = {-262, 0.095, 262, 0.905}, rise = 0.46, low = 12,
    off = { { "Faessy/T_FaessySkills_BarFrame", 0, -12, 620, 56 } },
    -- her wings and flowers light up with the shield, not with E
    lit = { { "Faessy/T_FaessySkills_BarB", 0, -12, 644, 84 } }, wake = 1,
    fill = { { "Faessy/T_FaessySkills_Bar_White", 0, 0, 560, 12 }, hue = hue("6fd4f0", "a6ecfb", "d8faff"), a = -279, b = 279 },
    lamps = { false, { u = 0.5, lift = 20, w = 104, h = 70, size = 24, turn = false,
        off = { { "Faessy/T_FaessySkills_Emoji01", 2, 1, 104, 70 } }, on = { { "Faessy/T_FaessySkills_EmojiLight01", 9, 14, 104, 70 } } } },
}

bars.Firtho = {
    from = -298, to = 297, knots = {-246, 0.17, 262, 0.93}, rise = 0.48, low = 18,
    off = { { "Firtho/T_FirthoSkills_Bg01", 0, 1, 616, 56 } },
    lit = { { "Firtho/T_FirthoSkills_Border", 0, 1, 596, 36, {1, 0.62, 0.7} } },
    fill = { { "Firtho/T_FirthoSkills_Bg02", 20, 0, 532, 12 }, hue = hue("8e1f47", "d63a68", "ff86a0"), a = -246, b = 286 },
}

bars.Grimm = {
    from = -296, to = 295, knots = {-196, 0.29, 262, 0.94}, rise = 0.44, low = 19,
    off = { { "Grimm/T_GrimmSkills_Bg", 0, -7, 600, 64 } },
    lit = { { "Grimm/T_GrimmSkills_Frame_Highlight", 0.6, -6.7, 592, 52 } },
    fill = { { "Grimm/T_GrimmSkills_BarBg01", 44.5, 0, 480, 12 }, hue = hue("e6c04e", "fbe06a", "fff6ae"), a = -195, b = 285 },
    top = { { "Grimm/T_GrimmSkills_SeparLine", 44, 0, 10, 16, {0.6, 0.6, 0.6} } },
}
bars.Grimm.lamps = row(sprite(20, 40, 18, 0, "Grimm/T_Grimmkills_Bullet01", "Grimm/T_Grimmkills_Bullet02", 2, 2, {0.42, 0.42, 0.5}), 17, 0.60, 0.695, 0.79)

bars.Gucia = {
    from = -288, to = 289, knots = {-262, 0.055, 262, 0.945}, rise = 0.48, low = 12,
    off = { { "Lorin/T_LorinSkill_BarBlack", 0, 0, 548, 16 }, { "Gucia/T_GuciaSkills_BarBg", 0, 0, 592, 36 } },
    lit = { { "Lorin/T_LorinSkill_BarBlack", 0, 0, 548, 16 }, { "Gucia/T_GuciaSkills_BarBg", 0, 0, 592, 36, {2.6, 3, 1.1} } },
    fill = { { "Gucia/T_GuciaSkills_Bg01", 0, 0, 544, 20 }, a = -272, b = 272 },
    lamps = { { u = 0.5, lift = 27, w = 96, h = 150, size = 42, turn = false, fill = {38, 98},
        off = { { "Gucia/T_GuciaSkills_BottleBg", 4, 6, 96, 150 } },
        on = { { "Gucia/T_GuciaSkills_BottleBg", 4, 6, 96, 150, {2.6, 3.2, 0.8} }, { "Lorin/T_LorinSkill_Bean", 7, 7, 34, 34, {0.55, 1, 0.5}, 36, 50, 34, 46 } } } },
}

bars.Alf = {
    from = -292, to = 292, knots = {-262, 0.075, 262, 0.925}, rise = 0.50, low = 12,
    off = { { "Alf/T_AlfSkill_Fight_Bar_Bg", 0, -2, 592, 32 } },
    lit = { { "Alf/T_AlfSkill_Fight_Bar_Bg", 0, -2, 592, 32, {1.25, 1.9, 1.5} } },
    fill = { { "Alf/T_AlfSkill_Fight_Bar", -1, 0, 544, 16 }, hue = hue("ff9fa8", "ffb8c0", "ffdce0"), a = -273, b = 271 },
}
bars.Alf.lamps = row({ w = 40, h = 40, size = 13, turn = 0, off = { { "Alf/T_AlfSkill_Fight_Point_Dark", 0, 0, 24, 24, {3, 2.4, 2.6}, 2, 2, 36, 36 } },
    on = { { "Alf/T_AlfSkill_Flower", 0, 0, 40, 40 } } }, 13.5, 0.48, 0.565, 0.65, 0.735, 0.82, 0.905)
bars.Alf.lamps[7] = { u = 0.22, lift = 20, w = 116, h = 80, size = 25, turn = false,
    off = { { "Alf/T_AlfSkill_Fight_Emote_Dark", 0, 0, 116, 80 } }, on = { { "Alf/T_AlfSkill_Fight_Bar_Emote", 28, 17, 116, 80 } } }

bars.Lorin = {
    from = -288, to = 289, knots = {-262, 0.05, 112, 0.60}, rise = 0.42, low = 26,
    off = { { "Lorin/T_LorinSkill_BarBlack", -54, -0.5, 436, 16 }, { "Lorin/T_LorinSkill_BeanBg", 191, -2.5, 68, 16 }, { "Lorin/T_LorinSkill_BarBg01", 0, -3.5, 592, 72 } },
    lit = { { "Lorin/T_LorinSkill_BarBlack", -54, -0.5, 436, 16 }, { "Lorin/T_LorinSkill_BeanBg", 191, -2.5, 68, 16 }, { "Lorin/T_LorinSkill_BarBg02", 0, -3.5, 592, 72, {1.5, 1.45, 1.2} } },
    fill = { { "Lorin/T_LorinSkill_Bar01_White", -55, 0, 432, 12 }, hue = hue("ffcf5a", "ffe67a", "fffbb0"), a = -271, b = 161 },
    lamps = { { x = 183, lift = 1.2, w = 34, h = 34, size = 13, turn = 0, off = {}, on = { { "Lorin/T_LorinSkill_Bean", 7, 7, 34, 34 } } },
        { x = 216.5, lift = 1.2, w = 34, h = 34, size = 13, turn = 0, off = {}, on = { { "Lorin/T_LorinSkill_Bean", 7, 7, 34, 34 } } } },
}

bars.Morgane = {
    from = -286, to = 284, knots = {-160, 0.31}, rise = 0.42, low = 30,
    off = { { "Morgane/T_MorganeSkills_Bg01", 0, 0, 584, 72 } },
    lit = { { "Morgane/T_MorganeSkills_Bg04", -2, 0, 616, 100 } },
    fill = { { "Morgane/T_MorganeSkills_Bg_White", -1.3, 0, 616, 100 }, hue = hue("a862c4", "e27fdc", "ffd2f6"), a = -285, b = 283 },
}

bars.Rex = {
    from = -290, to = 290, knots = {-22, 0.46, 22, 0.54}, rise = 0.52, low = 17,
    off = { { "Rex/T_RexSkills_Bg_Black", -145, 0, 290, 40, {2, 2, 2.2}, true }, { "Rex/T_RexSkills_Bg_White", -145, 0, 290, 40, nil, true },
        { "Rex/T_RexSkills_Bg_Black", 145, 0, 290, 40, {2, 2, 2.2} }, { "Rex/T_RexSkills_Bg_White", 145, 0, 290, 40 },
        { "Rex/T_RexSkills_Chain01", 0, 0, 50, 44, {7, 7, 7.5} } },
    fill = { { "Rex/T_RexSkills_Bg_Half", -145, 0, 290, 40, nil, true }, { "Rex/T_RexSkills_Bg_Half", 145, 0, 290, 40 }, a = -275, b = 275 },
    -- from half energy on the game paints both sticks red
    hot = { { "Rex/T_RexSkills_RedBg_Half", -145, 0, 290, 40, nil, true }, { "Rex/T_RexSkills_RedBg_Half", 145, 0, 290, 40 }, a = -275, b = 275 },
}
local star = sprite(42, 42, 22, 0, "Rex/T_RexSkills_Beans01", "Rex/T_RexSkills_Beans04", 9, 9, {9, 9, 10})
star.next = { { "Rex/T_RexSkills_Beans03", 9, 9, 42, 42 } }
bars.Rex.lamps = row(star, 19, 0.36, 0.5, 0.64)

-- six stems with a petal each; the rose itself replaces them while the thorns last
bars.Rosy = { from = -291, to = 291, rise = 0.62, low = 11, off = {}, lamps = {} }
for i = 1, 6 do
    local x = -291 + (i - 1) * 97
    bars.Rosy.off[i] = { "RedRose/T_RosySkill_EnergyBar_Outline", x + 34, 0, 68, 20, {3, 3, 3.2} }
    bars.Rosy.lamps[i] = { value = i, off = {}, on = { { "RedRose/T_RosySkill_EnergyBar", x + 34, 0, 68, 20 } } }
    local petal = sprite(28, 26, 13, 0, "RedRose/T_RosySkill_Petals03_1", "RedRose/T_RosySkill_Petals03_2", 8, 8, {3.4, 3, 3.2})
    petal.value, petal.x, petal.lift = i, x + 82, 1.5
    bars.Rosy.lamps[i + 6] = petal
end
bars.RosyThorns = {
    from = -309, to = 325, knots = {-232, 0.24}, rise = 0.40, low = 34,
    off = { { "RedRose/T_RosySkill_Bg01", 0, -6, 674, 100, {3, 2.4, 2.4} } },
    fill = { { "RedRose/T_RosySkill_Bg02", 0, -6, 674, 100 }, a = -309, b = 325 },
}

bars.Skink = {
    from = -302, to = 300, knots = {-262, 0.10, -90, 0.355, 90, 0.645, 260, 0.90}, rise = 0.40, low = 19,
    off = { { "Skink/T_SkinkSkills_Bg01", -1, -23, 612, 96 } },
    lit = { { "Skink/T_UIFX_Skink_OutGlow_01", 0, -23.3, 620, 104, {0.1, 1.2, 0.95} } },
    fill = { { "Faessy/T_FaessySkills_Bar_White", -236, 0, 88, 12, cut = {0, 0, 88, 12} }, { "Faessy/T_FaessySkills_Bar_White", 236, 0, 96, 12, cut = {464, 0, 96, 12} },
        plate(-142, 0, 88, 12), plate(-48, 0, 88, 12), plate(46, 0, 88, 12), plate(140, 0, 88, 12),
        hue = hue("4fcfd0", "7ae9ea", "c6fbec"), a = -281, b = 283 },
}

-- her charger: E fills the cylinder, the three loads wait above it
bars.Lisa = {
    from = -136, to = 138, knots = {-45, 0.32, 115, 0.90}, rise = 0.44, low = 24,
    off = { { "Lisa/T_LisaSkills_Border_A", 1, -6, 274, 60, cut = {44, 1, 274, 60} } },
    lit = { { "Lisa/T_LisaSkills_Border_A", 1, -6, 274, 60, {1.7, 2.8, 1.5}, cut = {44, 1, 274, 60} } },
    fill = { plate(35, 0, 156, 22), hue = hue("7fc9a6", "a9df8f", "dcf59a"), a = -43, b = 113 },
    lamps = {},
}
for i = 1, 3 do
    local x = -78 + (i - 1) * 78
    bars.Lisa.lamps[i] = { off = { { "Lisa/T_LisaSkills_BarBg0" .. i, x, -48, 78, 26 } }, on = { { "Lisa/T_LisaSkills_BarBg0" .. i, x, -48, 78, 26, {2.4, 3.4, 2} }, plate(x, -48.5, 66, 11, hex("d6f58a")) } }
end

-- no bar of his own ships with the game yet: the plain frame the others share
bars.Bensen = {
    from = -292, to = 292, knots = {-270, 0.055, 270, 0.945}, rise = 0.46, low = 12,
    off = { { "Susan/T_SusanSkills_Bg01", 0, 0, 596, 32 } },
    lit = { { "Susan/T_SusanSkills_Bg01", 0, 0, 596, 32, {3.6, 3.4, 2.8} } },
    fill = { { "Faessy/T_FaessySkills_Bar_White", 0, 0, 560, 12 }, hue = hue("a9c3d6", "cfe2ee", "f4fbff"), a = -278, b = 278 },
}

-- Characters with a second gauge of its own energy beside the E bar. The menu can
-- hide it without the bar; the value is the picture on its small button: a lamp of
-- the bar, or a drawing of its own where the lamp is too faint at that size.
local arrow = { "Susan/T_SusanSkills_Bar03", 0, 0, 68, 80, hex("e9d6ff"), solid = true }
Art.extra = { Munin = 1, Ashley = 1, Bentham = 1, Cynthia = 1, Faessy = 2, Grimm = 1, Gucia = 1, Alf = 1, Lorin = 1, Rex = 1,
    SuSan = { w = 68, h = 80, on = { arrow, arrow, arrow, arrow, { "Susan/T_SusanSkills_Bar03", 0, 0, 68, 80, nil, 15, 22, 38, 45 } } },
    -- her three loads
    Lisa = { w = 60, h = 60, on = { { slab, 8, 3, 166, 10, hex("dcf59a"), 2, 6, 56, 12 }, { slab, 8, 3, 166, 10, hex("a9df8f"), 2, 24, 56, 12 },
        { slab, 8, 3, 166, 10, hex("7fc9a6"), 2, 42, 56, 12 } } } }
return Art
