local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local _, ns = ...

-- Mailbox game-object IDs from the Forever flavor of QuestieDB. Read the actual
-- spawns from the active database so corrections and translations apply immediately.
-- Looking up just these IDs avoids decoding every world object's name on a search.
local mailboxIDs = {
    32349, 142075, 142089, 142093, 142094, 142095, 142102, 142103, 142109,
    142110, 142111, 142117, 142119, 143981, 143982, 143983, 143984, 143985,
    143986, 143987, 143988, 143989, 143990, 144011, 144112, 144125, 144126,
    144127, 144128, 144129, 144130, 144131, 144179, 153578, 153716, 157637,
    163313, 163645, 164618, 164840, 171556, 171699, 171752, 173047, 173221,
    176319, 176324, 176404, 177044, 178864, 179895, 179896, 180451, 181236,
    181380, 181381, 181639, 182567, 182939, 182946, 183167, 184085, 184147,
    184148, 184652, 184944, 185477, 186230, 186629, 556646, 556693, 560880,
    560881, 560883, 560884, 560885, 560886, 560887, 560888, 560901, 561073,
    561074, 561075, 602722, 642744, 642745, 644436, 644437, 644438, 644439,
    644440, 644441, 644488, 650428, 650577, 650593, 650666, 651604, 652323,
    652324, 655669, 656700, 656748, 658827, 658919, 658920, 658921, 658922,
    658923, 658924, 658925, 658926, 658927, 658970, 659159, 659816, 659829,
    659837, 696264, 696265, 696266, 696267, 696268, 696269, 696270, 696271,
    696272, 696273, 696274, 696275, 696276, 696277, 696278, 696279, 696280,
    696281, 696374, 696434, 696607, 696751, 703257, 703896,
}

-- Some Forever objects have no faction template. Use the settlement's
-- services for known sites; an unknown mailbox is never assumed friendly.
local capitalSide = {
    [1519] = "Alliance", [1537] = "Alliance", [1657] = "Alliance",
    [1497] = "Horde", [1637] = "Horde", [1638] = "Horde",
}
local settlementSide = {
    [181236] = "Both", -- Light's Hope Chapel
    [556646] = "Horde", [556693] = "Alliance", -- Tarren Mill, Southshore
    [560880] = "Alliance", [560881] = "Alliance", [560883] = "Alliance",
    [560884] = "Alliance", [560885] = "Alliance", [560886] = "Alliance",
    [560887] = "Alliance", [560888] = "Alliance", [560901] = "Alliance",
    [561073] = "Alliance", [561074] = "Alliance", [561075] = "Alliance",
    [651604] = "Alliance", -- Dalaran and its approach in Alterac
    [602722] = "Both", [655669] = "Both", -- Mount Hyjal
    [652323] = "Both", [652324] = "Both", [703257] = "Both", -- Zephras Isle
    [656700] = "Both", [656748] = "Both", -- Booty Bay
    [658827] = "Horde", -- Mulgore
    [659816] = "Both", [659829] = "Horde", [659837] = "Alliance", -- Riverglades
}

local function usable(id, area, template, enemies, side)
    if template == 0 then return true end
    local mask = template and enemies[template]
    if mask then
        -- EnemyGroup flags: player faction (Alliance 2, Horde 4) and monsters (8).
        return bit.band(mask, side == "Alliance" and 10 or 12) == 0
    end
    local settlement = capitalSide[area] or settlementSide[id]
    return settlement == side or settlement == "Both"
end

-- ZoneDB exposes area lookups as numeric tables or literal table strings.
-- Overlay Forever's map corrections after decoding the base lookup.
function ns.AreaLookup(zone, field)
    local lookup = {}
    for _, key in ipairs({ field, field .. "Override" }) do
        local values = zone[key]
        if type(values) == "string" then
            local literals = values:gsub("%-%-[^\n]*", "")
            for id, value in literals:gmatch("%[%s*(%d+)%s*%]%s*=%s*(%d+)") do
                lookup[tonumber(id)] = tonumber(value)
            end
        elseif type(values) == "table" then
            for id, value in pairs(values) do
                if type(id) == "number" and type(value) == "number" then lookup[id] = value end
            end
        end
    end
    return lookup
end

local areaMaps, source
function ns.FindMailboxes()
    local side = UnitFactionGroup("player")
    if side ~= "Alliance" and side ~= "Horde" then
        return {}, "Your faction is not available yet."
    end
    local db = _G.LibQuestieDB
    if not (db and db.Object and db.Object.spawns and db.Object.factionID and db.Support and db.Support.Get) then
        return {}, "Enable QuestieDB to search for mailboxes."
    end
    local zones = db.Support.Get("ZoneDB")
    local refs = db.Support.Get("QuestieDB")
    if not (zones and zones.private and refs and refs.factionTemplate) then
        return {}, "QuestieDB's map and faction data is not ready."
    end
    if source ~= zones.private then
        areaMaps = ns.AreaLookup(zones.private, "areaIdToUiMapId")
        if not next(areaMaps) then return {}, "QuestieDB's area maps are not ready." end
        source = zones.private
    end
    local candidates, names, seen = {}, {}, {}
    for _, id in ipairs(mailboxIDs) do
        local spawns = db.Object.spawns(id)
        if spawns then
            local template = db.Object.factionID(id)
            for area, points in pairs(spawns) do
                local map = areaMaps[area]
                if map and map > 0 and usable(id, area, template, refs.factionTemplate, side) then
                    if not names[map] then
                        local info = C_Map.GetMapInfo(map)
                        local label = MINIMAP_TRACKING_MAILBOX or "Mailbox"
                        names[map] = info and info.name and (label .. " (" .. info.name .. ")") or label
                    end
                    for _, point in ipairs(points) do
                        local x, y = point[1], point[2]
                        if type(x) == "number" and type(y) == "number" and x >= 0 and x <= 100 and y >= 0 and y <= 100 and (x > 0 or y > 0) then
                            local key = map .. ":" .. x .. ":" .. y
                            if not seen[key] then
                                seen[key] = true
                                candidates[#candidates + 1] = {name = names[map], map = map, x = x / 100, y = y / 100}
                            end
                        end
                    end
                end
            end
        end
    end
    return candidates
end
