local adapter = select(2, ...)
if adapter and (adapter.skip or (adapter.standalone and not adapter.nativeDaylight)) then return end
-- RXP owns the cards and their content. Keep the optional list's focus and
-- recover a settled active-card layout whose children have lost their rects.
local _, ns = ...
local hooked, guide, progress, pending, queued

local function managed()
    if ns and ns.nativeDaylight then return ns.nativeCardsDocked end
    local migration = BaruisaSPFArrivalDB and BaruisaSPFArrivalDB.nativeGuideMigration
    return migration and not migration.undone
end

local cardQueued, cardLayingOut, cardResolving, afterClick
local cardWatched = setmetatable({}, {__mode="k"})
local cardPositionWatched = setmetatable({}, {__mode="k"})
local cardLastAttempt = setmetatable({}, {__mode="k"})
local queueCards

local function plainNumber(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return type(value)=="number" and value==value and value or nil
end

local function resolveRegion(region)
    if not region or type(region.GetRect)~="function" then return end
    if region.IsShown and not region:IsShown() then return end
    local positioned=region.GetTop and plainNumber(region:GetTop())~=nil
    if positioned then
        if type(region.IsRectValid)~="function" then return end
        local valid=region:IsRectValid()
        if not (issecretvalue and issecretvalue(valid)) and valid==true then return end
    end
    -- GetTop can stay nil after the anchors were restored. GetRect asks the
    -- modern client to resolve the actual rect, without clearing anchors again.
    pcall(region.GetRect,region)
end

local function resolveCardRegions(player)
    local container=player and player.activeStepFrame
    local frame,content=container and container.frame,container and container.content
    if not (frame and content and frame:IsVisible()) then return end
    resolveRegion(frame:GetParent());resolveRegion(frame);resolveRegion(content)
    for _,item in ipairs(player.activeStepItems or {}) do
        local child=item.frame
        if child and child:IsShown() and child:GetParent()==content then
            resolveRegion(child);resolveRegion(item.card);resolveRegion(item.title);resolveRegion(item.content)
            for _,row in ipairs(item.elementRows or {}) do resolveRegion(row);resolveRegion(row.text) end
        end
    end
end

local function resolveCards(player)
    if cardResolving then return end
    cardResolving=true
    pcall(resolveCardRegions,player)
    cardResolving=nil
end

local function watchCardPosition(container)
    if cardPositionWatched[container] or type(container.SetPoint)~="function" then return end
    cardPositionWatched[container]=true
    hooksecurefunc(container,"SetPoint",function(self)
        if cardResolving or not managed() then return end
        local state=RXP and RXP.v2 and RXP.v2.state
        local player=state and state.player and RXP.player and state.player[RXP.player.name]
        if not player or player.activeStepFrame~=self then return end
        local frame=self.frame
        local clip=frame and frame:GetParent()
        if not (clip and clip.DoesClipChildren and clip:DoesClipChildren() and frame.GetNumPoints
            and frame:GetNumPoints()==2) then return end
        local left,right
        for i=1,2 do
            local point,relative,side=frame:GetPoint(i)
            if relative~=clip or point~=side then return end
            if point=="TOPLEFT" then left=true elseif point=="TOPRIGHT" then right=true else return end
        end
        -- Daylight has finished docking/repositioning the cards. Resolve now,
        -- before hover/scroll measurement can consume an invalid child rect.
        if left and right then
            resolveCards(player)
            -- A scrollbar drag or animated tracker resize can finish after the
            -- last RXP refresh, with no further mouse event on the cards.
            queueCards()
        end
    end)
end

local function watchCardInput(frame)
    if not frame or cardWatched[frame] or not frame.HookScript then return end
    cardWatched[frame]=true
    -- Adding a mouse script can turn a decorative region into a hit target.
    -- Observe only input that RXP or the dock already handles.
    if not frame.GetScript then return end
    for _,event in ipairs({"OnEnter","OnLeave","OnMouseWheel"}) do
        if frame:GetScript(event) then frame:HookScript(event,queueCards) end
    end
end

-- Only compare screen positions in a real Daylight clip. A card outside
-- it can have a perfectly valid top while every visible card is missing.
local function viewport(clip)
    if not (clip and clip.DoesClipChildren and clip:DoesClipChildren() and clip.GetBottom) then return end
    local top,bottom=plainNumber(clip:GetTop()),plainNumber(clip:GetBottom())
    if top and bottom and top-bottom>1 then return top,bottom end
end

local function intersects(face,clip,top,bottom)
    local y=plainNumber(face:GetTop())
    if not y then return false end
    if not top or not face.GetBottom then return true end
    local base=plainNumber(face:GetBottom())
    if not base then return true end
    if face.GetEffectiveScale and clip.GetEffectiveScale then
        local a,b=plainNumber(face:GetEffectiveScale()),plainNumber(clip:GetEffectiveScale())
        if not a or not b or b<=0 then return true end
        y,base=y*a/b,base*a/b
    end
    return y>bottom and base<top and y>base
end

local function checkCards()
    cardQueued=nil
    if cardLayingOut or not managed() then return end
    local rxp=RXP
    local state=rxp and rxp.v2 and rxp.v2.state
    local player=state and state.player and rxp.player and state.player[rxp.player.name]
    local container=player and player.activeStepFrame
    local frame,content=container and container.frame,container and container.content
    if not (frame and content and frame:IsVisible() and type(container.DoLayout)=="function") then return end
    watchCardPosition(container)
    resolveCards(player)
    local clip=frame:GetParent()
    watchCardInput(frame)
    -- Daylight's wheel-only overlay is a sibling of RXP's active-card frame.
    -- Hook its existing handler; leave the native scrolling implementation intact.
    if clip and clip.GetChildren then
        for _,child in ipairs({clip:GetChildren()}) do
            if child~=frame and child.GetScript and type(child:GetScript("OnMouseWheel"))=="function" then
                watchCardInput(child)
            end
        end
    end
    if not (plainNumber(frame:GetTop()) and plainNumber(content:GetTop()) and
        (plainNumber(content:GetWidth()) or 0)>1) then return end
    local top,bottom=viewport(clip)
    local count,resolved=0,false
    for _,item in ipairs(player.activeStepItems or {}) do
        local child=item.frame
        if child and child:IsShown() and child:GetParent()==content then
            watchCardInput(child)
            for _,row in ipairs(item.elementRows or {}) do
                -- The skip icon appears directly above the checkbox on hover.
                -- It must never take mouse focus from the button beneath it.
                watchCardInput(row.hoverFrame)
            end
            local face=top and item.card or child
            if face:IsShown() then
                count=count+1
                if intersects(face,clip,top,bottom) then resolved=true end
            end
        end
    end
    if resolved then return end
    if count==0 then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if IsMouseButtonDown and IsMouseButtonDown("LeftButton") then afterClick=true;return end
    local now=GetTime()
    local last=cardLastAttempt[container]
    if last and now-last<1 then return end
    cardLastAttempt[container]=now
    cardLayingOut=true
    -- Use RXP's own layout. Do not replace content, move the viewport, change
    -- the guide step, clear an intentional fold, or reset a scrolling offset.
    -- Follow RXP's ReconcileActiveStepItems layout order without rebuilding
    -- the guide, broadcasting progress or changing the selected step.
    if pcall(container.DoLayout,container) then
        for _,item in ipairs(player.activeStepItems or {}) do
            local child=item.frame
            if child and child:IsShown() and child:GetParent()==content and type(item.LayoutElements)=="function" then
                pcall(item.LayoutElements,item)
            end
        end
    end
    resolveCards(player)
    cardLayingOut=nil
end

queueCards=function()
    if cardQueued or cardLayingOut or cardResolving or not managed() then return end
    cardQueued=true
    -- Let normal RXP/skin/scroll layouts and the renderer settle first. A
    -- temporary invalid rect during ClearAllPoints must not trigger a repair.
    C_Timer.After(0,function() C_Timer.After(0,checkCards) end)
end

if ns then ns.CheckDockedCards = queueCards end

local function selectRow(rows, steps, index)
    local current, otherActive, upcoming, last
    for _, row in ipairs(rows) do
        if not row.hidden then
            last = row
            if row.index == index then current = row end
            if not upcoming and row.index >= index then upcoming = row end
            if steps[row.index] and steps[row.index].active then
                if not otherActive or math.abs(index - row.index) < math.abs(index - otherActive.index) then
                    otherActive = row
                end
            end
        end
    end
    -- Only a real progress/active row gets the badge. A nearby row can be a
    -- scroll destination when RXP hides every active step from its full list.
    local marked = current or otherActive
    for _, row in ipairs(rows) do row.current = row == marked end
    return marked or upcoming or last
end

local function cancel()
    pending = nil
end

local function focus()
    queued = nil
    if not (pending and managed()) then return end
    local state = hooked and hooked.state
    local w = state and state.guideWindow
    local list = w and w.guideSteps
    local sc = list and list.scroll
    local sf = sc and sc.scrollframe
    if not (sf and list.frame:IsVisible() and sf:GetHeight() > 1 and list.items and list.rows) then return end
    -- RXP measures the marked row. If it hides all active rows, use the
    -- rendered positions of the next visible row after Daylight's rewrap.
    for i, row in ipairs(list.rows) do
        local item = list.items[i]
        if not row.hidden and item then
            if row.index == pending then
                local offset = row.current and list.activeOffset
                if not offset and list.content and item.frame then
                    local top, rowTop = list.content:GetTop(), item.frame:GetTop()
                    if top and rowTop then offset = top - rowTop end
                end
                if offset and not sc.noScrollbar then
                    sc:ScrollToOffset(offset)
                    pending = nil
                elseif list.rowsHeight and list.rowsHeight <= sf:GetHeight() then
                    pending = nil -- the whole list already fits
                end
                return
            end
        end
    end
end

local function schedule()
    if not (pending and not queued) then return end
    queued = true
    -- Daylight rewraps rows one frame after RXP creates or resizes the list.
    C_Timer.After(0, function() C_Timer.After(0, focus) end)
end

local function attach()
    local rxp = RXP
    local v2 = rxp and rxp.v2
    if not (v2 and v2.BuildGuideStepsSnapshot and v2.UpdateGuideWindow and v2 ~= hooked) then return end
    hooked = v2
    local build = v2.BuildGuideStepsSnapshot
    function v2:BuildGuideStepsSnapshot(includeRows, ...)
        local snapshot = build(self, includeRows, ...)
        local currentGuide = rxp.currentGuide
        if not (managed() and includeRows ~= false and snapshot and snapshot.rows and currentGuide and currentGuide.steps) then
            guide, progress, pending = nil, nil, nil
            return snapshot
        end
        local index = rxp.GetGuideProgress()
        if not index then return snapshot end
        local row = selectRow(snapshot.rows, currentGuide.steps, index)
        if row and (pending or guide ~= currentGuide or progress ~= index) then
            guide, progress, pending = currentGuide, index, row.index
        end
        return snapshot
    end
    local watched
    hooksecurefunc(v2, "UpdateGuideWindow", function()
        local w = v2.state and v2.state.guideWindow
        if ns and ns.SyncGuideControls then ns.SyncGuideControls(w) end
        local sc = w and w.guideSteps and w.guideSteps.scroll
        local sf = sc and sc.scrollframe
        if sf and sf ~= watched then
            watched = sf
            sf:HookScript("OnShow", schedule)
            sf:HookScript("OnSizeChanged", schedule)
            sf:HookScript("OnMouseWheel", cancel)
        end
        schedule()
        queueCards()
    end)
    if type(v2.UpdateActiveStepsFrame)=="function" then hooksecurefunc(v2,"UpdateActiveStepsFrame",queueCards) end
    queueCards()
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("GLOBAL_MOUSE_DOWN")
events:RegisterEvent("GLOBAL_MOUSE_UP")
events:SetScript("OnEvent", function(_, event, name)
    if event == "GLOBAL_MOUSE_UP" then
        if afterClick then afterClick=nil;queueCards() end
    elseif event == "GLOBAL_MOUSE_DOWN" then
        -- A scrollbar drag is a deliberate scroll, even during the first layout.
        local w = pending and hooked and hooked.state and hooked.state.guideWindow
        if w and w.frame and w.frame:IsMouseOver() then cancel() end
    elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then queueCards()
    elseif event == "PLAYER_LOGIN" or name == "RXPGuides" then attach() end
end)
attach()
