local root = arg[1] or "."
local ns = {}
local pending, stopped, destination = {}, false, nil
C_Timer = {After = function(_, fn) table.insert(pending, fn) end}
CreateVector2D = function(x, y) return {GetXY = function() return x, y end} end
C_Map = {
    GetBestMapForUnit = function() return 1413 end,
    GetPlayerMapPosition = function() return CreateVector2D(.461, .73) end,
    GetWorldPosFromMapPos = function(map)
        return 1, CreateVector2D(map == 1413 and 900 or 850, 0)
    end,
}
UnitPosition = function() return 0, 0, 0, 1 end
local camp = {name = "Omusa", map = 1413, x = .4445, y = .5915}
local marsh = {name = "Shardi", map = 1445, x = .3556, y = .3188}
local api = {Navigate = function(_, _, _, _, name) destination = name; return true end}
ShortestPathForever = {API = api}
assert(loadfile(root .. "/SearchRoute.lua"))("ForeverGuide", ns)
ns.IsFlightMasterSearch = function(q) return q == "flight master" end
local function route()
    return ns.RouteToNearest({marsh,camp}, "flight master", function(result)
        assert(result.name == destination)
    end, function() return not stopped end)
end
local function flush()
    while #pending > 0 do table.remove(pending, 1)() end
end
assert(route() == marsh, "geographic fallback for older SPF")
api.EstimateWalks = function(_, _, targets, done)
    local cancelled = false
    table.insert(pending, function()
        if not cancelled then done({targets[1] == camp and 1013 or 1094}) end
    end)
    return function() cancelled = true end
end
destination = nil
route()
flush()
assert(destination == "Omusa", "prefer the shorter walk across zone boundaries")
destination = nil
route()
ns.CancelWalkComparison()
stopped = true
flush()
assert(not destination, "cancelled comparison must not launch a journey")
print("Flight master search passed walking distance, geographic fallback and cancellation.")
