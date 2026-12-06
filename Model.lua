local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local _, G = ...
G.Model = {}
local M = G.Model

function M.Finite(n)
    if canaccessvalue and not canaccessvalue(n) then return false end
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

function M.World(place)
    if type(place) ~= "table" or not M.Finite(place.map)
        or not M.Finite(place.x) or not M.Finite(place.y) then return end
    if place.x<0 or place.x>1 or place.y<0 or place.y>1 then return end
    local map, vector = C_Map.GetWorldPosFromMapPos(place.map, CreateVector2D(place.x, place.y))
    if not (M.Finite(map) and vector) then return end
    local x, y = vector:GetXY()
    if M.Finite(x) and M.Finite(y) then return {map = map, x = x, y = y} end
end

-- One SPF snapshot supplies every navigation field. Never combine RXP text
-- with another owner's direction or measure a straight line as route distance.
function M.Snapshot(journey, guidance, reason)
    if not journey then return {state = reason or "none"} end
    local state = reason or "waiting"
    if state == "paused" and journey.guided then state = "arrived" end
    local result = {
        state = state, title = journey.goal and journey.goal.title or "Destination",
        owner = journey.owner or "Player waypoint", seconds = journey.secondsLeft,
        action = journey.legs and journey.legs[1] and journey.legs[1].text,
    }
    if reason == "paused" then result.seconds = nil end
    if not guidance or guidance.owner ~= journey.owner or guidance.leg ~= journey.index then return result end
    local point = M.World(guidance.point)
    if not point then result.state = "unavailable"; return result end
    result.point, result.suffix, result.state = point, 0, "walking"
    local previous = point
    for i = (guidance.index or 1) + 1, #(guidance.waypoints or {}) do
        local nextPoint = M.World(guidance.waypoints[i])
        if not nextPoint or previous.map ~= nextPoint.map then
            result.suffix = nil
            break
        end
        result.suffix = result.suffix + math.sqrt((nextPoint.x-previous.x)^2 + (nextPoint.y-previous.y)^2)
        previous = nextPoint
    end
    return result
end

function M.Measure(snapshot, x, y, map, facing)
    local p = snapshot and snapshot.point
    if not p or not M.Finite(map) or map ~= p.map or not M.Finite(x) or not M.Finite(y) or not M.Finite(facing) then return end
    local dx, dy = p.x - x, p.y - y
    local angle = (math.atan2(dy, dx) - facing + math.pi) % (2*math.pi) - math.pi
    local distance = snapshot.suffix and math.sqrt(dx*dx + dy*dy) + snapshot.suffix
    return angle, distance
end

function M.Time(seconds)
    if not M.Finite(seconds) or seconds <= 0 then return "" end
    seconds = math.ceil(seconds)
    return string.format("%d:%02d", math.floor(seconds/60), seconds%60)
end
