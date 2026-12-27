-- What the player switched off in the menu, kept in Saved/SkillCooldowns/hidden.txt.
-- One word per line: "Munin" hides that character's bar, "Munin.extra" the second
-- gauge beside it. A missing or empty file shows everything.
local Options = {}
local FILE = "SkillCooldowns/hidden.txt"
local hidden

local function key(name, part)
    return part == "extra" and name .. ".extra" or name
end

local function load()
    hidden = {}
    local ok, text = pcall(function()
        return _SP.LoadManager:LoadFileToString(FILE, "SkillCooldowns", _SP.PathUtil.DirectoryType.Saved)
    end)
    if ok and type(text) == "string" then
        for word in text:gmatch("[%w_%.]+") do hidden[word] = true end
    end
end

function Options.shows(name, part)
    if not hidden then load() end
    return not hidden[key(name, part)]
end

function Options.set(name, part, shown)
    if not hidden then load() end
    hidden[key(name, part)] = not shown or nil
end

function Options.save()
    local list = {}
    for word in pairs(hidden or {}) do list[#list + 1] = word end
    table.sort(list)
    _SP.LoadManager:SaveStringToFile(FILE, table.concat(list, "\n") .. "\n", _SP.PathUtil.DirectoryType.Saved)
end

-- read the file again at the next question
function Options.forget() hidden = nil end

return Options
