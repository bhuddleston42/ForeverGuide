local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local _,G=...
local MAX_TARGET_OFFSET = 7

local function ActiveWaypoint(guide, target)
    local step = target and target.step
    local index = step and step.index
    local parent = target and target.parent
    return guide and guide.steps and G.Model.Finite(index) and index >= 1 and index % 1 == 0
        and guide.steps[index] == step and step.active and not step.tip
        and target.arrow and not target.hidden and not target.skip
        and (not target.generated or target.generated == 0)
        and not (type(parent) == "table" and (parent.completed or parent.skip))
        and not (target.text and target.completed)
        and G.Model.Finite(target.x) and G.Model.Finite(target.y)
end

local function MatchesGoal(target, goal)
    -- SPF projects its goal back to a UI map, which can differ from the RXP
    -- map. Compare world positions instead of map IDs and percentages.
    local waypoint = G.Model.World({map = target.zone, x = target.x / 100, y = target.y / 100})
    return waypoint and goal.map == waypoint.map
        and (goal.x - waypoint.x)^2 + (goal.y - waypoint.y)^2 <= MAX_TARGET_OFFSET^2
end

function G.RoutedStep(journey)
    if not journey or (journey.owner ~= "RestedXP" and journey.owner ~= "Guide Steward") or not journey.goal then return end
    local rxp = G.GetRXP()
    local guide = rxp and rxp.currentGuide
    local goal = G.Model.World(journey.goal)
    if not (guide and goal) then return end

    local target = rxp.arrowFrame and rxp.arrowFrame.element
    if not (ActiveWaypoint(guide, target) and MatchesGoal(target, goal)) then
        target = nil
        -- RXP can select another target before SPF publishes the new route.
        -- Resolve the still-active SPF goal using the active waypoint list.
        for _, candidate in ipairs(rxp.activeWaypoints or {}) do
            if ActiveWaypoint(guide, candidate) and MatchesGoal(candidate, goal) then
                if target and target.step ~= candidate.step then return end
                target = target or candidate
            end
        end
    end
    if not target then return end

    -- A lone .goto can have no text of its own. Its step's instructions are
    -- safe to use when all the step's eligible waypoints are at that spot.
    local step = target.step
    for _, candidate in ipairs(step.elements or {}) do
        if candidate ~= target and ActiveWaypoint(guide, candidate) and not MatchesGoal(candidate, goal) then
            return step.index, target, false
        end
    end
    return step.index, target, true
end

-- Read only RXP's processed guide instructions; navigation never reads its
-- arrow labels, bearing or distance. Keep the engine rendering its own text.
function G.ReadGuide()
    local rxp=G.GetRXP()
    local state=rxp and rxp.v2 and rxp.v2.state
    local player=state and state.player and rxp.player and state.player[rxp.player.name]
    if player and player.activeStepItems and rxp.settings and rxp.settings.profile
        and rxp.settings.profile.enableV2Interface then
        local lines={}
        for _,card in ipairs(player.activeStepItems) do
            for i=1,card.activeElementRows or 0 do
                local row=card.elementRows and card.elementRows[i]
                local step=row and (row.step or (row.element and row.element.step))
                local text=row and row.text and row.text:GetText()
                if step and step.index and rxp.currentGuide and rxp.currentGuide.steps
                    and rxp.currentGuide.steps[step.index]==step and row:IsShown()
                    and type(text)=="string" and (not canaccessvalue or canaccessvalue(text)) and text:match("%S") then
                    lines[#lines+1]={text=text,step=step.index,objective=row.element}
                end
            end
        end
        G.guideLineCount=#lines
        return lines
    end
    local root=rxp and rxp.RXPFrame or _G.RXPFrame
    local pool=root and root.CurrentStepFrame and root.CurrentStepFrame.framePool
    local guide=rxp and rxp.currentGuide
    local steps={}
    if type(pool)=="table" and guide then
        for _,frame in pairs(pool) do
            if frame.step and frame.index and frame:IsShown()
                and guide.steps and guide.steps[frame.index]==frame.step then
                steps[#steps+1]=frame
            end
        end
    end
    table.sort(steps,function(a,b) return a.index<b.index end)
    G.StyleGuideSteps(rxp, steps)
    local lines={}
    for _,step in ipairs(steps) do
        for index,element in ipairs(step.elements or {}) do
            local text=element.text and element.text:GetText()
            if element:IsShown() and element:GetAlpha()>0 and type(text)=="string"
                and (not canaccessvalue or canaccessvalue(text)) and text:match("%S") then
                local objective = element.element or (step.step.elements and step.step.elements[index])
                lines[#lines+1]={text=text,step=step.index,objective=objective}
            end
        end
    end
    G.guideLineCount=#lines
    return lines
end

local function UsesV2(v2, profile)
    return v2 and (v2.IsEnabled and v2:IsEnabled() or not v2.IsEnabled and profile.enableV2Interface)
end

-- RXP clears all points before trying saved anchors under pcall. If the
-- previous UI supplied that anchor, the guide (and its attached steps)
-- can be shown but have no position. Leave valid docks and visibility alone.
local function RecoverAnchor(frame, steps)
    if G.daylight or not frame or not frame.GetNumPoints or frame:GetNumPoints() ~= 0 then return end
    frame:SetPoint("LEFT", UIParent, "LEFT", 0, 35)
    if steps and steps.ScrollToActive then steps:ScrollToActive() end
end

function G.RecoverGuideAnchor()
    local rxp = G.GetRXP()
    local profile = rxp and rxp.settings and rxp.settings.profile
    if not profile then return end
    local v2 = rxp.v2
    if UsesV2(v2, profile) then
        local window = v2.state and v2.state.guideWindow
        if window then RecoverAnchor(window.frame, window.guideSteps) end
    else
        RecoverAnchor(rxp.RXPFrame or _G.RXPFrame)
    end
end

function G.ShowNativeGuide()
    local rxp = G.GetRXP()
    local profile = rxp and rxp.settings and rxp.settings.profile
    local frame = rxp and (rxp.RXPFrame or _G.RXPFrame)
    if not profile then return false end
    local v2 = rxp.v2
    local modern = UsesV2(v2, profile)
    if not modern and not frame then return false end
    if profile.showEnabled == false then
        -- Re-enable RXP through its own toggle so its other windows refresh.
        if not rxp.settings.ToggleActive then return false end
        rxp.settings.ToggleActive()
    end
    profile.hideGuideWindow = false
    local window = modern and v2.GetGuideWindow and v2:GetGuideWindow()
    if window then RecoverAnchor(window.frame) elseif not modern then RecoverAnchor(frame) end
    local expanded = false
    if rxp.settings.SetStepListShown and rxp.settings.IsStepListShown and not rxp.settings:IsStepListShown() then
        rxp.settings:SetStepListShown(true)
        expanded = rxp.settings:IsStepListShown()
    end
    if modern and v2.UpdateGuideWindow then
        -- SetStepListShown already rebuilds the entire V2 list on expansion.
        local steps = window and window.guideSteps
        if expanded and steps and steps.ScrollToActive then
            steps:ScrollToActive()
        else
            v2:UpdateGuideWindow(true)
        end
        if window and window.frame and window.frame.Raise then window.frame:Raise() end
    elseif not modern then
        frame:Show()
        if frame.Raise then frame:Raise() end
    end
    local events = v2 and v2.events
    if events and events.Trigger then
        events:Trigger("GuideWindowRefresh", "visibility", true)
    end
    return true
end

local function RelatedToWaypoint(objective, target)
    if not (objective and target) then return false end
    if objective == target or objective.parent == target then return true end
    local parent = target.parent
    return type(parent) == "table" and (objective == parent or objective.parent == parent)
end

local function NavigationInstructions(snapshot, instructions)
    if not snapshot or (snapshot.state == "none" and not snapshot.owner) then return instructions end
    local routed = {}
    if snapshot.owner == "RestedXP" and snapshot.step then
        for _, instruction in ipairs(instructions) do
            if instruction.step == snapshot.step
                and (snapshot.wholeStep or RelatedToWaypoint(instruction.objective, snapshot.target)) then
                routed[#routed + 1] = instruction
            end
        end
    end
    return routed
end

function G.RefreshGuideView()
    if not G.views.guide and not G.daylight then return end
    if G.nativeDaylight and G.SyncGuideDock() then
        G.RenderGuide({})
        G.UpdateBroker(G.snapshot, {}, {})
        return
    end
    local instructions = G.ReadGuide()
    local snapshot=G.snapshot
    local detour=G.ZygorDetourTitle and G.ZygorDetourTitle()
    if detour then
        snapshot={owner="Zygor",title=detour,state="walking"}
    elseif not snapshot or not snapshot.owner or snapshot.state=="none" then
        local rxp=G.GetRXP()
        local target=rxp and rxp.arrowFrame and rxp.arrowFrame.element
        if ActiveWaypoint(rxp and rxp.currentGuide,target) then
            local step,waypoint,whole=G.RoutedStep({owner="RestedXP",goal={map=target.zone,x=target.x/100,y=target.y/100}})
            if step then snapshot={owner="RestedXP",step=step,target=waypoint,wholeStep=whole,state="waiting"} end
        end
    end
    local routed = NavigationInstructions(snapshot, instructions)
    G.RenderGuide(routed)
    G.UpdateBroker(snapshot, instructions, routed)
end
