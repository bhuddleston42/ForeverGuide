local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local _, ns = ...
local OWNER = "Daylight Guide Search"

local function readable(value)
    return not (issecretvalue and issecretvalue(value))
end

local function number(value)
    return readable(value) and type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function coordinates(position)
    if readable(position) and position then
        local x, y = position:GetXY()
        if number(x) and number(y) then return x, y end
    end
end

local function worldPosition(map, x, y)
    if not C_Map.GetWorldPosFromMapPos or not CreateVector2D then return end
    local instance, position = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x, y))
    local worldX, worldY = coordinates(position)
    if number(instance) and worldX then return worldX, worldY, instance end
end

local function playerPosition()
    local here = {}
    local map = C_Map.GetBestMapForUnit("player")
    if number(map) then
        here.map = map
        here.x, here.y = coordinates(C_Map.GetPlayerMapPosition(map, "player"))
        if here.x and C_Map.GetMapWorldSize then
            local w, h = C_Map.GetMapWorldSize(map)
            if number(w) and number(h) and w > 0 and h > 0 then here.width, here.height = w, h end
        end
    end
    local x, y, _, instance = UnitPosition("player")
    if number(x) and number(y) and number(instance) then
        here.worldX, here.worldY, here.instance = x, y, instance
    elseif here.x then
        here.worldX, here.worldY, here.instance = worldPosition(map, here.x, here.y)
    end
    return here
end

-- World-map axes and UnitPosition have the same order. Zone-map fractions can
-- only be compared on their own map; use its width and height to recover yards.
local function distanceSquared(here, location)
    local x, y, instance = worldPosition(location.map, location.x, location.y)
    if instance and here.instance then
        if instance ~= here.instance then return nil, false, true end
        return (x - here.worldX)^2 + (y - here.worldY)^2, true
    end
    if location.map == here.map and here.x then
        local dx, dy = location.x - here.x, location.y - here.y
        if here.width then return (dx * here.width)^2 + (dy * here.height)^2, true end
        return dx^2 + dy^2, false
    end
end

local function valid(location)
    return type(location) == "table" and type(location.name) == "string" and location.name ~= ""
        and number(location.map) and location.map > 0 and location.map % 1 == 0
        and number(location.x) and location.x >= 0 and location.x <= 1
        and number(location.y) and location.y >= 0 and location.y <= 1
end

local function continent(map)
    local types = Enum and Enum.UIMapType
    if not types then return end
    for _ = 1, 12 do
        local info = map and C_Map.GetMapInfo(map)
        if not info or info.mapType == types.Dungeon then return end
        if info.mapType == types.Continent then return map, info.name end
        if not info.parentMapID or info.parentMapID == 0 or info.parentMapID == map then return end
        map = info.parentMapID
    end
end

-- World coordinates from different continents have no shared distance scale.
-- Break ties consistently without running SPF's travel planner for every seller.
local function precedes(a, b)
    if a.name ~= b.name then return a.name < b.name end
    if a.map ~= b.map then return a.map < b.map end
    if a.x ~= b.x then return a.x < b.x end
    return a.y < b.y
end

local function nearest(locations, here)
    local best, bestDistance, bestInYards
    local overseas
    for _, location in ipairs(locations) do
        if valid(location) then
            local distance, inYards, otherWorld = distanceSquared(here, location)
            if distance then
                local prefer = not best or (inYards and not bestInYards)
                if best and inYards == bestInYards then
                    prefer = distance < bestDistance or (distance == bestDistance and location.name < best.name)
                end
                if prefer then best, bestDistance, bestInYards = location, distance, inYards end
            elseif otherWorld then
                overseas = overseas or {}
                overseas[#overseas + 1] = location
            end
        end
    end
    if best or not overseas then return best end
    local home = continent(here.map)
    if not home then return end
    local regions, chosenRegion, services = {}, nil, {}
    for _, location in ipairs(overseas) do
        if regions[location.map] == nil then
            local id, name = continent(location.map)
            regions[location.map] = id and id ~= home and name or false
        end
        local region = regions[location.map]
        if region then
            if type(location.item) == "string" then
                if not best or precedes(location, best) then best, chosenRegion = location, region end
            else
                services[#services + 1] = { location = location, region = region }
            end
        end
    end
    table.sort(services, function(a, b) return precedes(a.location, b.location) end)
    return best, chosenRegion, services
end

-- A held stop keeps SPF guiding through its ordinary arrival distance.
-- Release only our stop, using SPF's same-world distance to the final goal.
local held
function ns.SearchRadius()
    local r=ns.db and ns.db.searchRadius
    return number(r) and r>=1 and r<=50 and r%1==0 and r or 3
end

function ns.SetSearchRadius(yards)
    if not ns.db or not number(yards) or yards%1~=0 or yards<1 or yards>50 then return false end
    ns.db.searchRadius=yards
    return true
end

local function navigate(best, overseas, api, useZygor)
    local title = best.name
    local kind
    if type(best.item) == "string" and best.item ~= "" then
        title, kind = best.item .. " - " .. best.name, "vendor"
    end
    if overseas then title = title .. " (" .. overseas .. ")" end
    if useZygor then
        local ok, problem = ns.NavigateZygorSearch(best.map, best.x, best.y, title)
        if ok then return best end
        return nil, problem
    end
    local canHold = type(api.NavigateRoute)=="function" and type(api.JourneyState)=="function"
        and type(api.CurrentStop)=="function" and type(api.Cancel)=="function"
    local accepted
    if canHold then
        local stops={{map=best.map,x=best.x,y=best.y,title=title,kind=kind,hold=true}}
        local prior=api.JourneyState()
        accepted=api.NavigateRoute(OWNER,stops)
        -- An identical point handed over by another owner keeps its old hold
        -- flag. Resubmit as owner so SPF compares the stop options as well.
        if accepted and prior and prior.busy and prior.owner~=OWNER and api.CurrentStop(OWNER) then
            api.NavigateRoute(OWNER,stops)
        end
    else
        accepted=api.Navigate(OWNER, best.map, best.x, best.y, title, kind)
    end
    if accepted then
        held=canHold and api or nil
        -- SPF can transfer a stop at identical coordinates without replacing its old label.
        if api.RenameStop then api.RenameStop(OWNER, 1, title) end
        return best
    end
    return nil, "Shortest Path Forever could not start a journey to " .. title .. "."
end

-- World-plane distance cannot rank services across continents. SPF's public,
-- read-only estimate includes available transport; evaluate at most one unique
-- destination per frame, as required by its API. The selected routing engine
-- still owns the actual journey. A new command invalidates every pending step.
local function overseasService(services, here, query, api, useZygor, ready, current)
    if #services == 1 then return navigate(services[1].location, services[1].region, api, useZygor) end
    if not ready or not current or not api or type(api.Estimate) ~= "function" or not here.x then
        return nil, "Known locations for " .. query .. " are outside your continent, but travel estimates are unavailable. Search for a specific NPC by name."
    end
    local index, best, seconds, seen = 0, nil, nil, {}
    local function step()
        if not current() or useZygor ~= (ns.RoutingProvider and ns.RoutingProvider() == "zygor" or false) then return end
        index = index + 1
        local candidate = services[index]
        if not candidate then
            if best then ready(navigate(best.location, best.region, api, useZygor))
            else ready(nil, "Known locations for " .. query .. " are outside your continent, but no travel route could be estimated.") end
            return
        end
        local location = candidate.location
        local key = ("%d:%.8f:%.8f"):format(location.map, location.x, location.y)
        if not seen[key] then
            seen[key] = true
            local ok, value = pcall(api.Estimate, here.map, here.x, here.y, location.map, location.x, location.y)
            if ok and number(value) and value >= 0 and (not seconds or value < seconds) then
                best, seconds = candidate, value
            end
        end
        C_Timer.After(0, step)
    end
    C_Timer.After(0, step)
    return nil, nil, true
end

local cancelWalk
function ns.CancelWalkComparison()
    if cancelWalk then cancelWalk(); cancelWalk = nil end
end

-- Taxi access is a walk to the departure NPC. Compare nearby walks first,
-- then consider any remaining NPC whose straight-line distance could beat them.
local function nearestFlightMaster(locations, here, api, useZygor, ready, current, fallback)
    local candidates = {}
    for _, location in ipairs(locations) do
        if valid(location) then
            local distance, yards = distanceSquared(here, location)
            if distance and yards then
                candidates[#candidates + 1] = {location = location, distance = distance}
            end
        end
    end
    if #candidates < 2 then return navigate(fallback, nil, api, useZygor) end
    table.sort(candidates, function(a, b)
        if a.distance == b.distance then return precedes(a.location, b.location) end
        return a.distance < b.distance
    end)
    local index, best, bestCost = 1, nil, math.huge
    local function compare()
        if not current() or useZygor ~= (ns.RoutingProvider and ns.RoutingProvider() == "zygor" or false) then return end
        local candidate = candidates[index]
        if not candidate or candidate.distance > bestCost * bestCost then
            ready(navigate(best or fallback, nil, api, useZygor))
            return
        end
        index = index + 1
        local location = candidate.location
        local function finish(costs)
            cancelWalk = nil
            if not current() then return end
            local cost = costs and costs[1]
            if number(cost) and cost >= 0 and (cost < bestCost or (cost == bestCost and precedes(location, best))) then
                best, bestCost = location, cost
            end
            C_Timer.After(0, compare)
        end
        local cancel, reason = api.EstimateWalks(OWNER, here, {location}, finish)
        cancelWalk = cancel
        if not cancel then
            if reason == "invalid" then C_Timer.After(0, compare)
            else ready(navigate(best or fallback, nil, api, useZygor)) end
        end
    end
    compare()
    return nil, nil, true
end

function ns.RouteToNearest(locations, query, ready, current)
    query = query or "this search"
    local api = ShortestPathForever and ShortestPathForever.API
    local useZygor = ns.RoutingProvider and ns.RoutingProvider() == "zygor" or false
    if not useZygor and (not api or type(api.Navigate) ~= "function") then return nil, "Shortest Path Forever is unavailable." end
    if not locations or #locations == 0 then return nil, "No known locations for " .. query .. "." end
    local here = playerPosition()
    if not here.instance and not here.x then return nil, "Your current location is unavailable." end
    local best, overseas, services = nearest(locations, here)
    if not best and services and #services > 0 then
        return overseasService(services, here, query, api, useZygor, ready, current)
    end
    if not best then return nil, "No known location for " .. query .. " on your current map or continent." end
    if not overseas and here.x and ready and current and api and type(api.EstimateWalks) == "function"
        and ns.IsFlightMasterSearch and ns.IsFlightMasterSearch(query) then
        return nearestFlightMaster(locations, here, api, useZygor, ready, current, best)
    end
    return navigate(best, overseas, api, useZygor)
end

function ns.CancelSearchRoute()
    if ns.RoutingProvider and ns.RoutingProvider() == "zygor" then return ns.CancelZygorSearch() end
    local api = ShortestPathForever and ShortestPathForever.API
    return api and type(api.Cancel) == "function" and api.Cancel(OWNER) == true or false
end

-- Read the owner's result rather than guessing arrival from distance or a
-- different guide's arrow. Older SPF releases can omit this optional feedback.
function ns.SearchRouteStatus()
    if ns.RoutingProvider and ns.RoutingProvider() == "zygor" then return ns.ZygorSearchStatus() end
    local api = ShortestPathForever and ShortestPathForever.API
    if not api or type(api.CurrentStop) ~= "function" or (held~=api and type(api.Ended)~="function") then return end
    local current,why=api.CurrentStop(OWNER)
    if current then
        if held==api then
            local state=api.JourneyState()
            if state and state.owner==OWNER and not state.blocked and not state.preview
                and number(state.distance) and state.distance>=0 and state.distance<=ns.SearchRadius()
                and not InCombatLockdown() and not UnitIsDeadOrGhost("player") and not UnitOnTaxi("player")
                and api.Cancel(OWNER) then
                held=nil
                return false,"arrived"
            end
        end
        return true
    end
    if held==api and why=="loading" then return true end
    held=nil
    return false, api.Ended and api.Ended(OWNER)
end
