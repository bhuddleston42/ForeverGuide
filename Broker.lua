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
    tooltip:AddLine("Left-click opens RestedXP", .85, .85, .85)
    tooltip:AddLine("Right-click opens Guide Steward settings", .85, .85, .85)
    tooltip:AddLine("Shift-left-click uses the RestedXP arrow", .85, .85, .85)
    tooltip:AddLine("Ctrl-left-click routes to the current step", .85, .85, .85)
end

function Guide.RegisterBroker()
    if broker then return end
    broker = LDB:NewDataObject("Forever Guide", { -- Preserve existing broker positions.
        type = "data source",
        label = name,
        icon = "Interface\\Icons\\INV_Misc_Map_01",
        text = UpdateText(),
        OnTooltipShow = ShowTooltip,
        OnClick = function(_, button)
            if button == "LeftButton" then
                if IsShiftKeyDown() then
                    Guide.Command("resume")
                elseif IsControlKeyDown() then
                    Guide.RouteToCurrentStep()
                else
                    Guide.Command("guide")
                end
            elseif button == "RightButton" then
                Guide.Command("options")
            end
        end,
    })
end

function Guide.UpdateBroker(snapshot, guideInstructions, currentInstructions)
    route, instructions, routedInstructions = snapshot, guideInstructions, currentInstructions
    if broker then broker.text = UpdateText() end
end
