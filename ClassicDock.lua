local adapter = select(2, ...)
if adapter and (adapter.skip or (adapter.standalone and not adapter.nativeDaylight)) then return end
-- Both RXP renderers share one reservation in the quest list. When
-- Daylight SPF supplies the V2 dock, we handle only the Classic renderer.
local _, ns = ...
local enabled, attached, queued, clip, parked
local layouts, watched = {}, {}
local heading
local backdropPieces = {"TopLeftCorner","TopRightCorner","BottomLeftCorner","BottomRightCorner",
    "TopEdge","BottomEdge","LeftEdge","RightEdge","Center"}

local function queue()
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = nil
        ns.RefreshClassicGuideDock()
    end)
end

local function points(frame)
    local saved = {}
    for i = 1, frame:GetNumPoints() do saved[i] = {frame:GetPoint(i)} end
    return saved
end

local function restorePoints(frame, saved)
    frame:ClearAllPoints()
    for _, p in ipairs(saved) do frame:SetPoint(unpack(p)) end
end

local function reserve(dock, height)
    if height == dock.height then return end
    dock.height = height
    dock.tracker.Queue(false)
end

-- Keep the native header hit area, step frames, quest text and checkboxes.
-- Only their decoration changes while they are inside Daylight's tracker.
local function fade(saved, region)
    if not region then return end
    if saved[region] == nil then saved[region] = region:GetAlpha() end
    if region:GetAlpha() ~= 0 then region:SetAlpha(0) end
end

local function clearChrome(s, frame, style)
    local shell = style.GetShell and style.GetShell(frame)
    fade(s.alpha, shell)
    -- The stock border and fill can also be present when DUI_Skins is off.
    for _, key in ipairs(backdropPieces) do
        fade(s.alpha, frame[key])
    end
end

local function restoreStyle(s)
    for region, alpha in pairs(s.alpha) do region:SetAlpha(alpha) end
    for fs, font in pairs(s.fonts) do fs:SetFont(unpack(font)) end
    if s.badge then s.badge:SetAlpha(s.badgeAlpha) end
    if s.label then s.label:SetTextColor(unpack(s.color)) end
end

local function dressFont(s, fs, file, size)
    if not (fs and file and size) then return false end
    local oldFile, oldSize, flags = fs:GetFont()
    if not oldFile or (oldFile == file and math.abs(oldSize - size) < 0.05) then return false end
    if not s.fonts[fs] then s.fonts[fs] = {oldFile, oldSize, flags} end
    fs:SetFont(file, size, flags)
    return true
end

local function paintGuide(d)
    local q, style = d.quests, DaylightUI.Style
    if not (q.Look and style and d.tracker.Look) then return end
    local look = d.tracker.Look()
    local header, guide = d.root.GuideName, RXP.currentGuide
    local slot = q.MEDIA and q.MEDIA.font
    if not heading then
        heading = CreateFrame("Frame", nil, header)
        heading:EnableMouse(false)
        heading.logo = heading:CreateTexture(nil, "ARTWORK")
        heading.logo:SetPoint("LEFT", heading, "LEFT", 4, 3)
        heading.logo:SetSize(17, 17)
        heading.label = style.Text(heading, 12, "LEFT", slot)
        heading.label:SetWordWrap(false)
        heading.label:SetPoint("LEFT", heading.logo, "RIGHT", 4, 0)
        heading.label:SetPoint("RIGHT", heading, "RIGHT", -25, 2)
        heading.rule = heading:CreateTexture(nil, "ARTWORK")
        heading.rule:SetTexture("Interface\\Buttons\\WHITE8X8")
        heading.rule:SetPoint("BOTTOMLEFT", heading, "BOTTOMLEFT", 3, 6)
        heading.rule:SetPoint("BOTTOMRIGHT", heading, "BOTTOMRIGHT", -3, 6)
        heading.rule:SetHeight(2)
    end
    if heading:GetParent() ~= header then heading:SetParent(header) end
    if d.heading ~= heading then
        heading:ClearAllPoints()
        heading:SetAllPoints(header)
        heading:Show()
        d.heading = heading
    end
    -- RXP's Footer.text is actually parented to GuideName, so it remains
    -- visible over the steps even when the entire Footer has been parked.
    for _, key in ipairs({"bg", "icon", "classIcon", "text"}) do fade(d.style.alpha, header[key]) end
    fade(d.style.alpha, d.root.Footer.text)
    clearChrome(d.style, header, style)
    heading.logo:SetTexture(header.icon and header.icon:GetTexture())
    local nativeTitle = header.text and header.text:GetText()
    local title = nativeTitle and nativeTitle:match("^[^\n]+") or guide.displayname or guide.name
    style.SetTextSize(heading.label, look.s.header)
    q.Look.PaintText(heading.label, look, "header", string.upper(title or ""))
    q.Look.PaintTexture(heading.rule, look, "headerLine", 0.9)

    local file = style.FontFile(slot)
    local progress = RXP.GetGuideProgress and RXP.GetGuideProgress()
    local reflow = false
    for i, card in ipairs(d.root.CurrentStepFrame.framePool or {}) do
        local step = d.root.activeSteps and d.root.activeSteps[i]
        local s = d.cardStyles[card]
        if step and not step.tip then
            if not s then
                s = {alpha = {}, fonts = {}}
                d.cardStyles[card] = s
            end
            -- These cards already live inside the real tracker background.
            -- Its own box setting, border and opacity cover their reserved space.
            clearChrome(s, card, style)
            local badge = card.number
            if badge then
                local sticky = step.sticky and (not step.title or step.title == "")
                if sticky then
                    -- UpdateText writes the localized "Step N" even when RXP
                    -- leaves an untitled sticky step's badge at zero alpha.
                    s.badge, s.badgeAlpha = badge, 0
                    badge:SetAlpha(1)
                else
                    s.badge = nil
                end
                reflow = dressFont(s, badge.text, file, look.s.zone) or reflow
                if badge.text and step.index == progress then
                    if not s.label then
                        s.label, s.color = badge.text, {badge.text:GetTextColor()}
                    end
                    badge.text:SetTextColor(style.Accent())
                elseif s.label then
                    s.label:SetTextColor(unpack(s.color))
                    s.label = nil
                end
            end
            for _, element in ipairs(card.elements or {}) do
                reflow = dressFont(s, element.text, file, look.s.objective) or reflow
            end
        elseif s then
            -- RXP reuses these same cards for tips, including their native
            -- theme and badge visibility. A new step owns its own alpha.
            if step ~= s.step then s.badge = nil end
            restoreStyle(s)
            d.cardStyles[card] = nil
        end
        if s then s.step = step end
    end
    return reflow
end

-- The two V2 widgets are normally independent. Keep the active cards
-- under the header so visibility and Daylight's tracker fade reach both.
local function restoreV2(d)
    for frame, scripts in pairs(d.scripts) do
        frame:SetScript("OnMouseDown", scripts[1])
        frame:SetScript("OnMouseUp", scripts[2])
    end
    for _, saved in ipairs(d.frames) do
        local f = saved.frame
        f:SetParent(saved.parent)
        f:SetScale(saved.scale)
        f:SetWidth(saved.width)
        f:SetClampedToScreen(saved.clamped)
        f:SetFrameStrata(saved.strata)
        restorePoints(f, saved.points)
        f.savePosition = saved.save
    end
    restoreStyle(d.style)
    ns.nativeCardsDocked = nil
    if d.cards and d.cards.DoLayout then d.cards:DoLayout() end
    if d.window.RefreshLayout then d.window:RefreshLayout() end
end

local function takeFrame(d, f, parent)
    d.frames[#d.frames+1] = {frame=f, parent=f:GetParent(), scale=f:GetScale(),
        width=f:GetWidth(), points=points(f), save=f.savePosition,
        clamped=f:IsClampedToScreen(), strata=f:GetFrameStrata()}
    f.savePosition = false
    f:SetClampedToScreen(false)
    f:SetParent(parent)
    f:SetFrameStrata(parent:GetFrameStrata())
    if not watched[f] then
        watched[f] = true
        f:HookScript("OnSizeChanged", queue)
        f:HookScript("OnShow", queue)
        f:HookScript("OnHide", queue)
    end
end

local function pin(f, parent, side, x, y)
    if f:GetScale() ~= 1 then f:SetScale(1) end
    local function matches(i, edge, dx)
        local point, relative, at, left, top = f:GetPoint(i)
        return point == "TOP"..edge and relative == parent and at == side..edge
            and math.abs(left-dx)<.05 and math.abs(top-y)<.05
    end
    if f:GetNumPoints()==2 and matches(1,"LEFT",x) and matches(2,"RIGHT",-x) then return end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", parent, side.."LEFT", x, y)
    f:SetPoint("TOPRIGHT", parent, side.."RIGHT", -x, y)
end

local function detach()
    local d = attached
    if not d then return end
    attached = nil
    if d.window then
        restoreV2(d)
        d.tracker.Queue(false)
        return
    end
    if d.heading then d.heading:Hide() end
    restoreStyle(d.style)
    for _, s in pairs(d.cardStyles) do restoreStyle(s) end
    -- Restore the original geometry before letting RXP save frame positions.
    local r = d.root
    r:SetParent(d.parent)
    r:SetFrameStrata(d.strata)
    r:SetScale(d.scale)
    r:SetClampedToScreen(d.clamped)
    r:SetSize(d.width, d.rootHeight)
    restorePoints(r, d.points)
    restorePoints(r.GuideName, d.headerPoints)
    restorePoints(r.CurrentStepFrame, d.cardPoints)
    r.CurrentStepFrame.anchor = d.anchor
    r.BottomFrame:SetParent(d.bottomParent)
    r.Footer:SetParent(d.footerParent)
    if d.cogParent then r.Footer.cog:SetParent(d.cogParent) end
    r:EnableMouse(d.mouse)
    for frame, scripts in pairs(d.scripts) do
        frame:SetScript("OnMouseDown", scripts[1])
        frame:SetScript("OnMouseUp", scripts[2])
    end
    for frame, parent in pairs(d.tips) do frame:SetParent(parent) end
    for i, frame in ipairs(r.CurrentStepFrame.framePool or {}) do
        local step = r.activeSteps and r.activeSteps[i]
        if not (step and step.tip) then frame:SetFrameStrata(d.strata) end
    end
    r.savePosition = d.savePosition
    clip:Hide()
    d.tracker.Queue(false)
end

local function wrap(layout)
    if layouts[layout] then return end
    local build = layout.Build
    layout.Build = function(...)
        local blocks, height, ready = build(...)
        local d = attached
        if d and d.layout == layout and d.height > 0 then
            for _, block in ipairs(blocks) do block.y = block.y + d.height end
            height = height + d.height
        end
        return blocks, height, ready
    end
    layouts[layout] = true
end

local function anchor(frame, target, side)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", target, side .. "LEFT")
    frame:SetPoint("TOPRIGHT", target, side .. "RIGHT")
end

local function placeCards(d)
    local cards = d.root.CurrentStepFrame
    local _, relative, side = cards:GetPoint(1)
    if relative ~= d.root.GuideName or side ~= "BOTTOMLEFT" then
        anchor(cards, d.root.GuideName, "BOTTOM")
    end
    cards.anchor = "BOTTOM"
    -- A tip is a special RXP window positioned in screen coordinates. Keep
    -- it outside the scrolling clip, and return recycled frames to the pool.
    for i, frame in ipairs(cards.framePool or {}) do
        local step = d.root.activeSteps and d.root.activeSteps[i]
        if step and step.tip then
            if not d.tips[frame] then
                d.tips[frame] = frame:GetParent()
                frame:SetParent(UIParent)
            end
        else
            if d.tips[frame] then
                frame:SetParent(d.tips[frame])
                d.tips[frame] = nil
            end
            local strata = clip:GetFrameStrata()
            if frame:GetFrameStrata() ~= strata then frame:SetFrameStrata(strata) end
        end
    end
end

local function watch(root, tracker)
    if not watched[root] then
        watched[root] = true
        root:HookScript("OnShow", queue)
        root:HookScript("OnHide", queue)
        root.CurrentStepFrame:HookScript("OnSizeChanged", queue)
        root.CurrentStepFrame:HookScript("OnShow", queue)
        root.CurrentStepFrame:HookScript("OnHide", queue)
        if root.SetStepFrameAnchor then hooksecurefunc(root, "SetStepFrameAnchor", queue) end
        if root.CurrentStepFrame.UpdateText then hooksecurefunc(root.CurrentStepFrame, "UpdateText", queue) end
    end
    if not watched[tracker.content] then
        watched[tracker.content] = true
        tracker.content:HookScript("OnSizeChanged", queue)
        tracker.holder:HookScript("OnShow", queue)
        tracker.holder:HookScript("OnHide", queue)
    end
end

local function attach(root, layout, tracker, quests)
    local cards, header = root.CurrentStepFrame, root.GuideName
    local d = {
        root = root, layout = layout, tracker = tracker, height = 0, tips = {}, scripts = {},
        quests = quests, style = {alpha = {}, fonts = {}}, cardStyles = {},
        parent = root:GetParent(), points = points(root), savePosition = root.savePosition,
        strata = root:GetFrameStrata(), cogParent = root.Footer.cog and root.Footer.cog:GetParent(),
        scale = root:GetScale(), clamped = root:IsClampedToScreen(), mouse = root:IsMouseEnabled(),
        width = root:GetWidth(), rootHeight = root:GetHeight(),
        headerPoints = points(header), cardPoints = points(cards), anchor = cards.anchor,
        bottomParent = root.BottomFrame:GetParent(), footerParent = root.Footer:GetParent(),
    }
    wrap(layout)
    if not clip then
        clip = CreateFrame("Frame")
        clip:SetClipsChildren(true)
        parked = CreateFrame("Frame")
        parked:Hide()
    end
    clip:SetParent(tracker.rowsClip)
    anchor(clip, tracker.content, "TOP")
    clip:Show()
    attached = d
    root.savePosition = false
    root:SetParent(clip)
    root:SetFrameStrata(clip:GetFrameStrata())
    root:SetScale(1)
    root:SetClampedToScreen(false)
    anchor(root, clip, "TOP")
    anchor(header, root, "TOP")
    root.BottomFrame:SetParent(parked)
    root.Footer:SetParent(parked)
    if d.cogParent then root.Footer.cog:SetParent(root.Footer) end
    root:EnableMouse(false)
    for _, frame in ipairs({root, cards, header}) do
        d.scripts[frame] = {frame:GetScript("OnMouseDown"), frame:GetScript("OnMouseUp")}
        frame:SetScript("OnMouseDown", nil)
        frame:SetScript("OnMouseUp", nil)
    end
    header:SetScript("OnMouseDown", function(_, button)
        if button == "RightButton" and root.DropDownMenu then root.DropDownMenu() end
    end)
    return d
end

local v2Slot, otherGuide
local function dockV2(rxp, t, layout)
    local state = rxp.v2.state
    local w = state and state.guideWindow
    local f = w and w.frame
    local player = state and state.player and rxp.player and state.player[rxp.player.name]
    local cards = player and player.activeStepFrame
    local body = cards and cards.frame
    local d = attached
    if d and (d.window ~= w or d.tracker ~= t or d.cards ~= cards or d.layout ~= layout) then
        detach()
        d = nil
    end
    if not (f and t.content:GetWidth()>1) then detach(); return end
    if not d then
        d = {window=w, root=f, tracker=t, layout=layout, height=0, cards=cards,
            style={alpha={}, fonts={}}, frames={}, scripts={}}
        wrap(layout)
        attached = d
        if not v2Slot then v2Slot = CreateFrame("Frame") end
        v2Slot:SetParent(t.rowsClip)
        v2Slot:ClearAllPoints()
        v2Slot:SetAllPoints(t.content)
        takeFrame(d, f, v2Slot)
        if body then takeFrame(d, body, f) end
        -- Leave guide selection, settings, step links and the list interactive.
        for _,handle in pairs({f,w.header,w.guideNameFrame,w.sizer}) do
            if not d.scripts[handle] then
                d.scripts[handle] = {handle:GetScript("OnMouseDown"),handle:GetScript("OnMouseUp")}
                handle:SetScript("OnMouseDown",nil)
                handle:SetScript("OnMouseUp",nil)
            end
        end
        fade(d.style.alpha,w.sizer)
    end
    -- RXP's header and live cards normally have separate parents. Keep
    -- them together while hidden so the cards cannot float over Zygor.
    v2Slot:SetShown(not otherGuide)
    if otherGuide or not f:IsShown() then reserve(d,0); return end
    pin(f,t.content,"TOP",3,-3)
    if body then pin(body,f,"BOTTOM",2,-4) end
    ns.nativeCardsDocked = true
    local width = t.content:GetWidth()
    local style = DaylightUI.Style
    local look = t.Look and t.Look()
    if w.guideName and style and style.FontFile and look and look.s then
        dressFont(d.style, w.guideName, style.FontFile(), look.s.header)
    end
    if d.widthMeasured ~= width then
        d.widthMeasured = width
        if w.RefreshLayout then w:RefreshLayout() end
        if body and cards.DoLayout then cards:DoLayout() end
        if ns.CheckDockedCards then ns.CheckDockedCards() end
    end
    local extra = body and body:IsShown() and (body:GetHeight()+4) or 0
    reserve(d,math.ceil(f:GetHeight()+extra+10))
end

function ns.RefreshClassicGuideDock()
    if InCombatLockdown() then return end
    local rxp = RXP or (ns.GetRXP and ns.GetRXP())
    local v2 = rxp and rxp.v2
    local check = v2 and (v2.IsEnabled or v2.IsGuideWindowEnabled)
    local root = rxp and rxp.RXPFrame
    local mod = DaylightUI and DaylightUI:GetModule("Quests")
    local q = mod and mod.enabled and mod.ns
    local t, layout = q and q.Tracker, q and q.Layout
    if enabled and t and t.Build and not watched[t] then
        watched[t] = true
        hooksecurefunc(t, "Build", queue)
    end
    if enabled and rxp and rxp.LoadGuide and not watched[rxp] then
        watched[rxp] = true
        hooksecurefunc(rxp, "LoadGuide", queue)
    end
    if not (enabled and rxp and t and t.built and t.holder and t.content and t.rowsClip
        and t.Queue and layout and layout.Build) then detach(); return end
    local modern = check and check(v2)
    if ns.nativeDaylight and modern then
        dockV2(rxp,t,layout)
        return
    end
    if attached and attached.window then detach() end
    if otherGuide or modern or not ((check or ns.nativeDaylight) and root and root.CurrentStepFrame
        and root.GuideName and root.Footer and root.BottomFrame) then detach(); return end
    watch(root, t)
    if not (rxp.currentGuide and not rxp.currentGuide.hidewindow and root:IsShown() and (ns.nativeDaylight or t.holder:IsVisible())) then
        detach()
        return
    end
    if attached and (attached.root ~= root or attached.tracker ~= t) then detach() end
    local d = attached or attach(root, layout, t, q)
    placeCards(d)
    local width = t.content:GetWidth()
    local reflow = paintGuide(d)
    if d.widthMeasured ~= width or reflow then
        d.widthMeasured = width
        if root.CurrentStepFrame.UpdateText then root.CurrentStepFrame.UpdateText() end
    end
    local cards = root.CurrentStepFrame
    local height = math.ceil(root.GuideName:GetHeight() + (cards:IsShown() and math.max(0, cards:GetHeight()) or 0) + 6)
    clip:SetHeight(height)
    reserve(d, height)
end

function ns.SetClassicGuideDock(value)
    enabled = value == true
    ns.RefreshClassicGuideDock()
end

-- Called from the existing guide read loop. A module or a V2 card
-- container can appear after login without an ADDON_LOADED notification.
if ns.nativeDaylight then
    function ns.SyncDaylightTracker(active)
        local bridge = ZygorForDaylight
        local mod = active and DaylightUI:GetModule("Quests")
        local t = mod and mod.enabled and mod.ns and mod.ns.Tracker
        local ready = t and t.built and t.holder and t.holder:IsShown() and t.content and t.rowsClip and t.Queue
            and mod.ns.Layout and mod.ns.Layout.Build and true or false
        if bridge and bridge.SetRestedXPDock then bridge.SetRestedXPDock(ready) end
        otherGuide = bridge and bridge.IsDocked and bridge.IsDocked()
        enabled = ready
        if enabled or attached then ns.RefreshClassicGuideDock() end
    end
end

local events = CreateFrame("Frame")
for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED"}) do
    events:RegisterEvent(event)
end
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_,event)
    if event=="PLAYER_LOGOUT" then
        -- The frames are being discarded. RXP has already saved its own
        -- positions and may have removed profile defaults by this point.
        enabled = false
    else queue() end
end)
