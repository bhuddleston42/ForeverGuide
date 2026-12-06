local adapter = select(2, ...)
if adapter and (adapter.skip or adapter.standalone) then return end
-- RXP's mover is the visual reference in native guide mode. SPF keeps its own
-- scale, frame parent, bindings, and saved mover position.
local _, ns = ...
local states = setmetatable({}, { __mode = "k" })
local display, prompt, guide
local refreshingCast, lastX, lastTop, lastScale
local castCenterX, castCenterY

local function number(value)
    return not (issecretvalue and issecretvalue(value)) and type(value) == "number"
end

local function place(s)
    s.writing = true
    s.frame:ClearAllPoints()
    s.frame:SetPoint(s.point, s.relative, s.relativePoint, s.x, s.y)
    s.writing = false
end

local function savedMover()
    local db = ShortestPathForeverDB
    if db then return db.arrowX, db.arrowY end
end

local function saveMove(s, reset)
    if not (s.placing and s.frame == display and guide) then return end
    s.moverX, s.moverY = savedMover()
    if reset then
        -- RXP's ResetArrowPosition also enables navigation. Reset only its
        -- location, using the same TOP point as its native reset.
        guide:ClearAllPoints()
        guide:SetPoint("TOP", UIParent, "TOP", 0, 0)
    else
        local x, y = display:GetCenter()
        local gx, gy = guide:GetCenter()
        local scale, guideScale = display:GetEffectiveScale(), guide:GetEffectiveScale()
        if not (number(x) and number(y) and number(scale) and number(guideScale) and guideScale > 0) then return end
        x, y = x * scale / guideScale, y * scale / guideScale
        if number(gx) and number(gy) and math.abs(x - gx) < 0.01 and math.abs(y - gy) < 0.01 then return end
        guide:ClearAllPoints()
        guide:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
    end
    place(s) -- also respects RXP's own screen-edge clamp at the new position
    if RXP and RXP.settings and RXP.settings.SaveFramePositions then RXP.settings:SaveFramePositions() end
end

local function trackPlacement(s, moving)
    if not s.moverHooks and s.frame.HookScript then
        s.moverHooks = true
        hooksecurefunc(s.frame, "EnableMouse", function(self)
            if s.relative and display == self then trackPlacement(s, self:IsMouseEnabled()) end
        end)
        s.frame:HookScript("OnDragStop", function() saveMove(s) end)
        s.frame:HookScript("OnKeyDown", function(_, key)
            if s.placing and (key == "UP" or key == "DOWN" or key == "LEFT" or key == "RIGHT") then
                local x, y = savedMover()
                if x ~= s.moverX or y ~= s.moverY then saveMove(s) end
            end
        end)
        s.frame:HookScript("OnMouseUp", function(_, key)
            if key == "RightButton" then saveMove(s, true) end
        end)
    end
    if moving and not s.placing then
        s.placing = true
        s.moverX, s.moverY = savedMover()
    elseif s.placing then
        -- SPF can finish a fine drag when the frame hides, without OnDragStop.
        local x, y = savedMover()
        if x ~= s.moverX or y ~= s.moverY then saveMove(s, x == nil and y == nil) end
        if not moving then
            s.placing = false
            place(s)
        end
    end
end

local function borrow(frame, point, relative, relativePoint, x, y)
    local s = states[frame]
    if not s then
        s = { frame = frame }
        states[frame] = s
        -- SPF may re-anchor itself when its tracker grows or its scale changes.
        -- Keep the latest native position for the mover's next use.
        hooksecurefunc(frame, "SetPoint", function(self)
            if s.relative and not s.writing then
                s.saved = { self:GetPoint(1) }
                if not s.placing then place(s) end
            end
        end)
    end
    if not s.relative then
        if not frame:GetPoint(1) then return end
        s.saved = { frame:GetPoint(1) }
        s.clamped = frame:IsClampedToScreen()
        -- RXP clamps a 32-unit box. Let the larger SPF box centre its artwork
        -- at that same point, including at the edge of the screen.
        if s.clamped then frame:SetClampedToScreen(false) end
    elseif s.point == point and s.relative == relative and s.relativePoint == relativePoint
        and s.x == x and s.y == y then
        return
    end
    s.point, s.relative, s.relativePoint, s.x, s.y = point, relative, relativePoint, x, y
    place(s)
end

local function restore(frame)
    local s = frame and states[frame]
    if not (s and s.relative) then return end
    s.relative = nil
    s.placing = false
    frame:ClearAllPoints()
    frame:SetPoint(unpack(s.saved))
    if s.clamped then frame:SetClampedToScreen(true) end
    s.saved = nil
end

local function updateCastButton(frame)
    -- SPF copies the prompt's current screen position to its private secure
    -- click button. Ask its own out-of-combat handler to refresh that snapshot.
    local event = frame:GetScript("OnEvent")
    if event then
        refreshingCast = true
        local ok, err = pcall(event, frame, "PLAYER_REGEN_ENABLED")
        refreshingCast = false
        if not ok then error(err, 0) end
    end
end

local function stop()
    if not display then return end
    local oldPrompt = prompt
    restore(prompt)
    restore(display)
    display, prompt, guide = nil, nil, nil
    lastX, lastTop, lastScale, castCenterX, castCenterY = nil, nil, nil, nil, nil
    if oldPrompt and oldPrompt:IsShown() and not InCombatLockdown() then updateCastButton(oldPrompt) end
end

function ns.SyncArrowPosition(spf, cast, rxp)
    if refreshingCast then return end
    local locked = InCombatLockdown()
    local casting = cast and cast:IsShown()
    -- SPF freezes its secure action in a fight. Keep the artwork over the
    -- last clickable position even if the guide mover or its profile changes.
    if locked and casting then
        if display == spf and guide and castCenterX then
            local scale = display:GetEffectiveScale()
            if number(scale) and scale > 0 then
                borrow(display, "CENTER", UIParent, "BOTTOMLEFT", castCenterX / scale, castCenterY / scale)
            end
        end
        return
    end
    if display ~= spf or prompt ~= cast or guide ~= rxp then
        stop()
    end
    if not (spf and rxp) then return end
    display, prompt, guide = spf, cast, rxp
    borrow(display, "CENTER", guide, "CENTER", 0, 0)
    if states[display].relative then trackPlacement(states[display], display:IsMouseEnabled()) end
    if prompt then
        -- Daylight draws the casting artwork at display.Icon's centre. SPF
        -- locates its 36-unit secure click button by the prompt's TOP edge.
        -- Keep display as the relative frame so Daylight can still identify it.
        borrow(prompt, "TOP", display, "CENTER", 0, 18)
    end
    if casting then
        local x, top, scale = prompt:GetCenter(), prompt:GetTop(), prompt:GetEffectiveScale()
        if number(x) and number(top) and number(scale) and scale > 0
            and (x ~= lastX or top ~= lastTop or scale ~= lastScale) then
            lastX, lastTop, lastScale = x, top, scale
            castCenterX, castCenterY = x * scale, (top - 18) * scale
            updateCastButton(prompt)
        end
    else
        lastX, lastTop, lastScale, castCenterX, castCenterY = nil, nil, nil, nil, nil
    end
end
