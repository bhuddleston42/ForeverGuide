local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local _, ns = ...

local serviceFlags = {
    bank = "BANKER", banker = "BANKER", auction = "AUCTIONEER", auctioneer = "AUCTIONEER",
    ["auction house"] = "AUCTIONEER", inn = "INNKEEPER", innkeeper = "INNKEEPER",
    flight = "FLIGHT_MASTER", ["flight master"] = "FLIGHT_MASTER", stable = "STABLEMASTER",
    ["stable master"] = "STABLEMASTER", repair = "REPAIR", trainer = "TRAINER",
    transmog = "TRANSMOGRIFIER", vendor = "VENDOR",
}
local factionKeys = { Alliance = "A", Horde = "H" }
local cold

local function normalized(text)
    return (text:lower():gsub(":", " "):gsub("%s+", " "):match("^%s*(.-)%s*$"))
end

local professionTitles = {
    alchemy={"alchemist","alchemy"}, blacksmithing={"blacksmith","blacksmithing"},
    leatherworking={"leatherworker","leatherworking"}, tailoring={"tailor","tailoring"},
    enchanting={"enchanter","enchanting"}, engineering={"engineer","engineering"},
    herbalism={"herbalist","herbalism"}, mining={"miner","mining"},
    skinning={"skinner","skinning"}, cooking={"cook","cooking"},
    fishing={"fisherman","fishing"}, ["first aid"]={"first aid","physician"},
    lockpicking={"lockpicking"},
}
local professionAliases={lw="leatherworking",bs="blacksmithing",eng="engineering",
    alch="alchemy",ench="enchanting",herb="herbalism",fa="first aid",firstaid="first aid"}
for profession,titles in pairs(professionTitles) do
    professionAliases[profession]=profession
    for _,title in ipairs(titles) do professionAliases[title]=profession end
end
local function professionQuery(term)
    local name=term:match("^(.-) trainers?$") or term:match("^trainers? (.+)$") or term
    return professionAliases[name]
end
local function professionTrainer(npc,profession,flags)
    local mask=flags.TRAINER
    if not mask or bit.band(npc.flags or 0,mask)==0 then return false end
    local title=type(npc.title)=="string" and normalized(npc.title) or ""
    -- Generic training is different from choosing a profession specialization.
    if profession=="leatherworking" and (title:find("tribal",1,true) or
        title:find("dragonscale",1,true) or title:find("elemental",1,true)) then return false end
    if profession=="engineering" and (title:find("gnomish",1,true) or title:find("goblin",1,true)) then return false end
    for _,word in ipairs(professionTitles[profession]) do
        if title:find("%f[%a]"..word.."%f[%A]") then return true end
    end
    return false
end

-- SPF keeps all vendor item names (including uncached ones) but only the NPCs
-- friendly to the character who built its last account-wide Nearby catalogue.
local function savedCatalogue(side)
    local saved = ShortestPathForeverDB and ShortestPathForeverDB.nearbyRead
    if not (type(saved) == "table" and type(saved.key) == "string"
        and type(saved.items) == "table" and type(saved.npcs) == "table"
        and type(saved.flags) == "table") then return end
    local key = "\n" .. saved.key .. "\n"
    if not key:find("\nfaction=" .. side .. "\n", 1, true) then return end
    local locale = key:match("\nlocale=([^\n]+)")
    if locale and GetLocale and locale ~= GetLocale() then return end
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        for tag, addon in pairs({ questiedb = "QuestieDB", questie = "Questie", nearby = "ShortestPathForever" }) do
            local version = key:match("\n" .. tag .. "=([^\n]+)")
            local installed = C_AddOns.GetAddOnMetadata(addon, "Version")
            if version and installed and version ~= installed then return end
        end
    end
    return saved
end

local function validSpot(map, x, y)
    return type(map) == "number" and map > 0
        and type(x) == "number" and type(y) == "number"
        and x >= 0 and x <= 1 and y >= 0 and y <= 1 and (x > 0 or y > 0)
end

-- A fresh account, a version change or a faction switch may precede SPF's
-- first saved read. Read the public QuestieDB entities in small frame slices.
local function readCatalogue(db, side)
    local zone = db.Support.Get("ZoneDB")
    local maps = ns.AreaLookup(zone.private, "areaIdToUiMapId")
    local parents = ns.AreaLookup(zone.private, "subZoneToParentZone")
    if not next(maps) then error("no QuestieDB area maps") end
    local flags = db.Enum.npcFlags
    local entries = { items = {}, npcs = {}, flags = flags }
    local vendors, serviceMask = {}, 0
    for _, key in pairs(serviceFlags) do
        serviceMask = bit.bor(serviceMask, flags[key] or 0)
    end
    for _, id in ipairs(db.Item.GetAllIds()) do
        local sold = db.Item.vendors(id)
        if sold and sold[1] then
            local name = db.Item.name(id)
            if name then
                entries.items[id] = { name = name, vendors = sold }
                for _, who in ipairs(sold) do vendors[who] = true end
            end
        end
        coroutine.yield()
    end
    for _, id in ipairs(db.Npc.GetAllIds()) do
        local mask = db.Npc.npcFlags(id) or 0
        if vendors[id] or bit.band(mask, serviceMask) ~= 0 then
            local faction = db.Npc.friendlyToFaction(id)
            if faction == side or faction == "AH" then
                local spots = {}
                for area, positions in pairs(db.Npc.spawns(id) or {}) do
                    local map = maps[area] or maps[parents[area]]
                    for _, position in ipairs(positions) do
                        local x, y = position[1], position[2]
                        if type(x) == "number" and type(y) == "number" and validSpot(map, x / 100, y / 100) then
                            spots[#spots + 1] = { map, x / 100, y / 100 }
                        end
                    end
                end
                local name = db.Npc.name(id)
                if spots[1] and name then
                    entries.npcs[id] = { name = name, title = db.Npc.subName(id), flags = mask, spawns = spots }
                end
            end
        end
        coroutine.yield()
    end
    return entries
end

local function catalogue(side)
    local saved = savedCatalogue(side)
    if saved then
        cold = nil
        return saved
    end
    local db = LibQuestieDB
    if not (db and db.Item and db.Npc and db.Support and db.Enum) then
        return nil, "Enable QuestieDB to search vendor stock."
    end
    local corrected = not (Questie and Questie.API) or Questie.API.isReady == true
    if not cold or cold.side ~= side or cold.corrected ~= corrected then
        local job = { side = side, corrected = corrected }
        cold = job
        local scan = coroutine.create(function() return readCatalogue(db, side) end)
        local function pump()
            if cold ~= job then return end
            local finish = debugprofilestop() + 1
            repeat
                local ok, value = coroutine.resume(scan)
                if not ok then
                    job.failure = "Could not read the QuestieDB vendor catalogue: " .. tostring(value)
                    return
                end
                if coroutine.status(scan) == "dead" then
                    job.result = value
                    return
                end
            until debugprofilestop() >= finish
            C_Timer.After(0, pump)
        end
        C_Timer.After(0, pump)
    end
    return cold.result, cold.failure, not cold.result and not cold.failure
end

local function addSpawns(locations, npc, item)
    if type(npc) ~= "table" or type(npc.name) ~= "string" then return end
    for _, spawn in ipairs(npc.spawns or {}) do
        local map, x, y = spawn[1], spawn[2], spawn[3]
        if validSpot(map, x, y) then
            locations[#locations + 1] = { name = npc.name, map = map, x = x, y = y, item = item }
        end
    end
end

-- Return all eligible spawns. The caller compares them to the player's
-- actual position and starts one route. No search can move an active route.
function ns.FindVendorLocations(query)
    local side = factionKeys[UnitFactionGroup("player")]
    if not side then return {}, "Your faction is not available yet." end
    local read, reason, pending = catalogue(side)
    if not read then return {}, reason, pending end
    local term = normalized(query or "")
    if term == "" then return {}, "Enter an item, vendor or service name." end
    local result = {}
    local profession=professionQuery(term)
    if profession then
        for _,npc in pairs(read.npcs) do
            if professionTrainer(npc,profession,read.flags) then addSpawns(result,npc) end
        end
        return result
    end
    local flag = serviceFlags[term]
    if flag then
        local mask = read.flags[flag]
        for _, npc in pairs(read.npcs) do
            if mask and bit.band(npc.flags or 0, mask) ~= 0 then addSpawns(result, npc) end
        end
        return result
    end
    local exact, partial = {}, {}
    for id, row in pairs(read.items) do
        local name = normalized(row.name)
        if name:find(term, 1, true) or tostring(id) == term then
            for _, vendor in ipairs(row.vendors) do
                if read.npcs[vendor] then
                    local bucket = (name == term or tostring(id) == term) and exact or partial
                    bucket[row.name] = bucket[row.name] or {}
                    bucket[row.name][vendor] = true
                end
            end
        end
    end
    local matches = next(exact) and exact or partial
    local name, vendors = next(matches)
    if name then
        if next(matches, name) then
            local names = {}
            for item in pairs(matches) do names[#names + 1] = item end
            table.sort(names)
            local more = #names > 5 and (" (+" .. (#names - 5) .. " more)") or ""
            return {}, "Be more specific: " .. table.concat(names, ", ", 1, math.min(5, #names)) .. more .. "."
        end
        for id in pairs(vendors) do addSpawns(result, read.npcs[id], name) end
        return result
    end
    for _, npc in pairs(read.npcs) do
        if normalized(npc.name):find(term, 1, true) or (npc.title and normalized(npc.title):find(term, 1, true)) then
            addSpawns(result, npc)
        end
    end
    if #result==0 and ns.RecipeSearchHint then return result,ns.RecipeSearchHint(query) end
    return result
end
