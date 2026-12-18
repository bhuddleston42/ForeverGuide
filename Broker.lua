local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local _, Guide = ...
local LDB = LibStub("LibDataBroker-1.1")
local name = "Guide Steward"
local broker, route, instructions, routedInstructions
local statuses = {
    arrived = "At destination",
    cast = "Travel action required",
    disabled = "Guidance disabled",
    loading = "Planning route…",
    none = "No active route",
    paused = "Route paused",
    unavailable = "Position unavailable",
    waiting = "Waiting for guidance",
    walking = "Following route",
}

local function PlainText(text)
    return (text:gsub("|T.-|t", ""):gsub("|A.-|a", "")
        :gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        :gsub("%s+", " "):match("^%s*(.-)%s*$"))
end

local function ShortLabel(text)
    local count = 0
    for start in text:gmatch("()[^\128-\191]") do
        count = count + 1
        if count > 32 then return text:sub(1, start - 1) .. "…" end
    end
    return text
end

local function UpdateText()
    if not Guide.db.enabled then return "Guide off" end
    if route and route.state == "loading" then return statuses.loading end
    if route and route.state == "cast" then return ShortLabel(PlainText(route.action or statuses.cast)) end
    if route and route.owner and route.owner ~= "RestedXP" then
        return ShortLabel(PlainText(route.title or "Waypoint"))
    end
    if routedInstructions then
        for _, instruction in ipairs(routedInstructions) do
            local label = PlainText(instruction.text)
            if label ~= "" then return ShortLabel(label) end
        end
    end
    if route and route.step then return ("Step %d"):format(route.step) end
    if route and route.owner == "RestedXP" then return "RestedXP route" end
    return "Guide Steward"
end

local function CurrentJourney()
    local api = ShortestPathForever and ShortestPathForever.API
    if api and api.Journey then return api.Journey() end
end

local function ShowMap()
    local journey = CurrentJourney()
    local map = journey and journey.goal and journey.goal.map
    if InCombatLockdown() then return print("Guide Steward: Open the map after combat.") end
    if ForeverCore and ForeverCore.OpenMap and ForeverCore.OpenMap(map) then return end
    if C_Map and C_Map.OpenWorldMap then C_Map.OpenWorldMap(map) end
end

local function JourneyMenu(frame)
    local open = ForeverCore and ForeverCore.ContextMenu or MenuUtil and MenuUtil.CreateContextMenu
    if not open then return print("Guide Steward: Enable ForeverCore for the journey menu.") end
    local journey = CurrentJourney()
    local goal = journey and journey.goal
    local owner, map, x, y = journey and journey.owner, goal and goal.map, goal and goal.x, goal and goal.y
    local function handler(action)
        local button = _G["ShortestPathForever"..action.."Button"]
        return button and button:GetScript("OnClick")
    end
    open(frame, function(_, menu)
        menu:CreateTitle(goal and goal.title or "Shortest Path Forever")
        menu:CreateButton("Show on world map", ShowMap)
        local function add(label, action)
            local fn = handler(action)
            if fn then menu:CreateButton(label, function() fn() end) end
        end
        add("Route to my map pin", "TravelToPin")
        add("Route to my tracked quest", "TravelToTrackedQuest")
        menu:CreateButton("Route to current RestedXP step", function() Guide.RouteToCurrentStep() end)
        local command = SlashCmdList.SHORTESTPATHFOREVER
        if command then
            menu:CreateButton("Journey stops", function() command("stops") end)
            menu:CreateButton("Shortest Path Forever settings", function() command("") end)
        end
        local clear = handler("ClearJourney")
        if clear and goal and not UnitIsGhost("player") then
            menu:CreateDivider()
            menu:CreateButton("Clear journey", function()
                local current = CurrentJourney()
                local target = current and current.goal
                if target and current.owner == owner and target.map == map and target.x == x
                    and target.y == y and not UnitIsGhost("player") then
                    clear()
                else
                    print("Guide Steward: The journey changed. Open the menu again.")
                end
            end)
        end
    end)
end

local function ShowTooltip(tooltip)
    tooltip:AddLine(name, Guide.Accent())
    if not Guide.db.enabled then
        tooltip:AddLine("Guide Steward is off.", .85, .85, .85)
    elseif route then
        if route.owner and route.owner ~= "RestedXP" and route.title then
            tooltip:AddLine(route.title, 1, 1, 1, true)
        end
        tooltip:AddLine(statuses[route.state] or statuses.waiting, .80, .80, .80)
        if route.step then tooltip:AddDoubleLine("RXP step", tostring(route.step), .85, .85, .85, 1, 1, 1) end
        local x, y, _, map = UnitPosition("player")
        local _, distance = Guide.Model.Measure(route, x, y, map, GetPlayerFacing())
        if distance then
            local unit = Guide.db.metres and " m" or " yd"
            tooltip:AddDoubleLine("Distance", math.floor(distance + .5) .. unit, .85, .85, .85, 1, 1, 1)
        end
        local eta = Guide.Model.Time(route.seconds)
        if eta ~= "" then tooltip:AddDoubleLine("ETA", eta, .85, .85, .85, 1, 1, 1) end
        if route.state == "cast" and route.action then tooltip:AddLine(route.action, 1, .83, .35, true) end
    end
    if instructions and #instructions > 0 then
        tooltip:AddLine(" ")
        tooltip:AddLine("RestedXP instructions", .68, .88, 1)
        for index = 1, math.min(#instructions, 6) do
            tooltip:AddLine(instructions[index].text, 1, 1, 1, true)
        end
    end
    tooltip:AddLine(" ")
    local action = ZygorForDaylight and ZygorForDaylight.ActionLabel and ZygorForDaylight.ActionLabel()
    tooltip:AddLine(action or "Left-click opens RestedXP", .85, .85, .85)
    tooltip:AddLine("Right-click opens Guide Steward settings", .85, .85, .85)
    tooltip:AddLine("Shift-left-click uses the RestedXP arrow", .85, .85, .85)
    tooltip:AddLine("Ctrl-left-click routes to the current step", .85, .85, .85)
    tooltip:AddLine("Alt-left-click shows the destination map", .85, .85, .85)
    tooltip:AddLine("Shift-right-click opens the journey menu", .85, .85, .85)
end

function Guide.RegisterBroker()
    if broker then return end
    broker = LDB:NewDataObject(name, {
        type = "data source",
        label = name,
        icon = "Interface\\Icons\\INV_Misc_Map_01",
        text = UpdateText(),
        OnTooltipShow = ShowTooltip,
        OnClick = function(frame, button)
            if button == "LeftButton" then
                if IsShiftKeyDown() then
                    Guide.Command("resume")
                elseif IsControlKeyDown() then
                    Guide.RouteToCurrentStep()
                elseif IsAltKeyDown() then
                    ShowMap()
                else
                    Guide.Command("guide")
                end
            elseif button == "RightButton" then
                if IsShiftKeyDown() then JourneyMenu(frame) else Guide.Command("options") end
            end
        end,
    })
end

function Guide.UpdateBroker(snapshot, guideInstructions, currentInstructions)
    route, instructions, routedInstructions = snapshot, guideInstructions, currentInstructions
    if broker then broker.text = UpdateText() end
end
