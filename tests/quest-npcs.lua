local root = arg[1]
local ns = {AreaLookup=function(t, key) return t[key] end}
local side = "Horde"
function UnitFactionGroup() return side end
local now, queue = 0, {}
function debugprofilestop() now = now + 1 return now end
C_Timer = {After=function(_, fn) queue[#queue+1] = fn end}
bit = {bor=function(a,b) return math.max(a,b) end, band=function() return 0 end}

-- Forever QuestieDB NPC 3338 starts and finishes quests. NPC 2211 only
-- finishes quest 492. These are their recorded factions, maps and spawns.
local rows = {
    [3338] = {"Sergra Darkthorn", "H", 17, 52.23, 31.01, {844}, {842}},
    [2211] = {"Captured Mountaineer", "H", 85, 61.94, 51.40, nil, {492}},
    [197]  = {"Marshal McBride", "A", 12, 48.92, 41.61, {7}, {15}},
    [1] = {"Scout", "H", 17, 10, 20, {}, {}},
}
LibQuestieDB = {
    Support={Get=function() return {private={areaIdToUiMapId={[17]=1413,[85]=1420,[12]=1429},subZoneToParentZone={}}} end},
    Enum={npcFlags={}}, Item={GetAllIds=function() return {} end},
    Npc={
        GetAllIds=function() return {3338,2211,197,1} end,
        name=function(id) return rows[id][1] end, subName=function()end,
        friendlyToFaction=function(id) return rows[id][2] end,
        npcFlags=function()return 2 end,
        questStarts=function(id)return rows[id][6] end,
        questEnds=function(id)return rows[id][7] end,
        spawns=function(id)local r=rows[id];return {[r[3]]={{r[4],r[5]}}} end,
    },
}
assert(loadfile(root.."/VendorSearch.lua"))("ForeverGuide", ns)
local function find(q)
    local results, message, pending = ns.FindVendorLocations(q)
    if pending then
        while #queue>0 do table.remove(queue,1)() end
        results, message, pending = ns.FindVendorLocations(q)
    end
    assert(not pending and not message, message)
    return results
end
for _, warm in ipairs({false,true}) do
    if warm then
        ShortestPathForeverDB={nearbyRead={key="faction=H", flags={}, npcs={}, items={}}}
    end
    local matches=find("sergra DARKTHORN")
    assert(#matches==1 and matches[1].map==1413 and matches[1].x==52.23/100)
    assert(find("mountaineer")[1].name=="Captured Mountaineer")
    assert(#find("Marshal McBride")==0 and #find("scout")==0)
    if warm then
        assert(next(ShortestPathForeverDB.nearbyRead.npcs)==nil)
    end
end
side="Alliance"
assert(find("Marshal McBride")[1].map==1429 and #find("Sergra Darkthorn")==0)
print("Passed quest NPC checks with warm and empty catalogues, mixed case, partial names, turn-ins and faction changes.")
