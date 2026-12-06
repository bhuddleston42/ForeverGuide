local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local _, G = ...
G.themeName = "Forever Guide" -- Preserve saved RestedXP theme IDs.
local nativeThemeName = "WoW Forever Native"
local goldBorder = "Interface/AddOns/RXPGuides/Textures/GoldAssistant/rxp-borders"

local function IsForeverGuideTheme(name)
    return name == G.themeName or name == nativeThemeName
end
local nativeInsets, nativeBanners = {}, {}
local headerAccent
local skinHooked
local windowLayout
local stepStyles = {}
local PANEL_TOP = -12
local SECTION_GAP = 7

function G.GetRXP()
    local ace = LibStub and LibStub("AceAddon-3.0",true)
    return _G.RXP or (ace and ace:GetAddon("RXPGuides",true))
end

function G.PrepareRXP()
    local rxp=G.GetRXP()
    local profile=rxp and rxp.settings and rxp.settings.profile
    if not profile then return false end
    if not G.char.rxpBackup then
        G.char.rxpBackup={}
        for _,key in ipairs({"showEnabled","hideGuideWindow"}) do
            G.char.rxpBackup[key]={present=profile[key]~=nil,value=profile[key]}
        end
        -- The old frameless skin turns off RXP's real guide. Its native SPF
        -- follower requires showEnabled, so restore that engine setting once.
        profile.showEnabled=true
        profile.hideGuideWindow=false
    end
    -- Keep the selected renderer even when a Daylight character shares this profile.
    return true
end

function G.RestoreRXP()
    local rxp=G.GetRXP()
    local profile=rxp and rxp.settings and rxp.settings.profile
    for key,saved in pairs(G.char.rxpBackup or {}) do
        local ours=key=="showEnabled"
        if key~="enableV2Interface" and profile and profile[key]==ours then
            if saved.present then profile[key]=saved.value else profile[key]=nil end
        end
    end
    G.char.rxpBackup=nil
end

local function SavePoints(frame)
    local points = {}
    for index = 1, frame:GetNumPoints() do points[index] = {frame:GetPoint(index)} end
    return points
end

local function RestorePoints(frame, points)
    frame:ClearAllPoints()
    for _, point in ipairs(points) do
        frame:SetPoint(point[1], point[2], point[3], point[4], point[5])
    end
end

local function StretchAcross(frame, edge, relative, relativeEdge, inset, y)
    frame:ClearAllPoints()
    frame:SetPoint(edge.."LEFT", relative, relativeEdge.."LEFT", inset, y)
    frame:SetPoint(edge.."RIGHT", relative, relativeEdge.."RIGHT", -inset, y)
end

function G.RefreshNativeWindowLayout()
    local layout = windowLayout
    if not layout or InCombatLockdown() then return end
    local root, header, steps, list, footer = layout.root, layout.header, layout.steps, layout.list, layout.footer

    if not layout.enabled then
        if not layout.original then return end
        for frame, points in pairs(layout.original) do RestorePoints(frame, points) end
        if layout.clamp then root:SetClampRectInsets(unpack(layout.clamp)) end
        if layout.iconSize then header.icon:SetSize(unpack(layout.iconSize)) end
        layout.background:Hide()
        layout.divider:Hide()
        layout.original, layout.shift, layout.clamp, layout.iconSize = nil, nil, nil, nil
        if root.SetStepFrameAnchor then root.SetStepFrameAnchor() end
        return
    end

    if not layout.original then
        layout.original = {
            [header] = SavePoints(header), [steps] = SavePoints(steps),
            [list] = SavePoints(list), [footer] = SavePoints(footer),
        }
        if root.GetClampRectInsets and root.SetClampRectInsets then
            layout.clamp = {root:GetClampRectInsets()}
        end
        if header.icon then
            layout.iconSize = {header.icon:GetSize()}
            header.icon:SetSize(25, 25)
        end
        StretchAcross(header, "BOTTOM", root, "TOP", 3, PANEL_TOP)
        layout.background:Show()
        layout.stepsNeedAnchor = true
    end

    if layout.stepsNeedAnchor then
        layout.stepsNeedAnchor = false
        StretchAcross(steps, "TOP", header, "BOTTOM", 0, -SECTION_GAP)
    end

    local height = steps:IsShown() and steps:GetHeight() or 0
    if not G.Model.Finite(height) then return end
    local shift = -PANEL_TOP + SECTION_GAP - 3
    if height > 0 then shift = shift + height + SECTION_GAP end
    layout.divider:SetShown(height > 0)
    if shift == layout.shift then return end
    layout.shift = shift

    -- RXP owns the scroll viewport height and stores it on resize. Translate
    -- both of its edges equally so the active steps add room above the list.
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT", root, "TOPLEFT", 3, -3 - shift)
    list:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -3, 14 - shift)
    StretchAcross(footer, "BOTTOM", root, "BOTTOM", 3, -shift)
    if layout.clamp then
        local left, right, top, bottom = unpack(layout.clamp)
        root:SetClampRectInsets(left, right, math.max(top, header:GetHeight() + PANEL_TOP), math.min(bottom, -shift))
    end
end

local function SetNativeWindowLayout(root, enabled)
    if not windowLayout and enabled then
        local header, steps, list, footer = root.GuideName, root.CurrentStepFrame, root.BottomFrame, root.Footer
        if not (header and steps and list and footer) then return end
        local layout = {root = root, header = header, steps = steps, list = list, footer = footer}
        windowLayout = layout
        layout.background = root:CreateTexture(nil, "BACKGROUND", nil, -7)
        layout.background:SetPoint("TOPLEFT", header, "TOPLEFT")
        layout.background:SetPoint("BOTTOMRIGHT", footer, "BOTTOMRIGHT")
        layout.background:SetColorTexture(.022, .027, .035, .97)
        layout.background:Hide()
        layout.divider = list:CreateTexture(nil, "ARTWORK")
        layout.divider:SetPoint("TOPLEFT", list, "TOPLEFT", 7, 0)
        layout.divider:SetPoint("TOPRIGHT", list, "TOPRIGHT", -7, 0)
        layout.divider:SetHeight(1)
        layout.divider:SetColorTexture(1, 1, 1, .13)
        layout.divider:Hide()

        local function QueueRefresh()
            if not layout.enabled or layout.pending then return end
            layout.pending = true
            C_Timer.After(0, function()
                layout.pending = false
                G.RefreshNativeWindowLayout()
            end)
        end
        steps:HookScript("OnSizeChanged", QueueRefresh)
        steps:HookScript("OnShow", QueueRefresh)
        steps:HookScript("OnHide", QueueRefresh)
        hooksecurefunc(steps, "SetPoint", function(_, _, relative, edge)
            if relative ~= header or (edge ~= "BOTTOMLEFT" and edge ~= "BOTTOMRIGHT") then
                layout.stepsNeedAnchor = true
                QueueRefresh()
            end
        end)
    end
    if windowLayout then
        windowLayout.enabled = enabled
        G.RefreshNativeWindowLayout()
    end
end

local function HideStepStyle(style)
    if style.number then
        style.number:SetShown(style.numberWasShown)
        style.number = nil
    end
    style.caption:Hide()
    style.background:Hide()
    style.accent:Hide()
end

local function CreateStepStyle(row)
    local style = {}
    style.background = row:CreateTexture(nil, "BORDER")
    style.background:SetAllPoints(row)
    style.background:SetColorTexture(.067, .084, .104, .97)
    style.accent = row:CreateTexture(nil, "ARTWORK")
    style.accent:SetPoint("TOPLEFT", row, "TOPLEFT")
    style.accent:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT")
    style.accent:SetWidth(2)
    style.caption = row:CreateFontString(nil, "OVERLAY")
    -- Classic RXP reserves the first ten units of each row above its text.
    style.caption:SetPoint("TOPLEFT", row, "TOPLEFT", 8, 3)
    style.caption:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, 3)
    style.caption:SetHeight(12)
    style.caption:SetFont(G.Font(), 9, "OUTLINE")
    style.caption:SetJustifyH("LEFT")
    style.caption:SetMaxLines(1)
    return style
end

function G.StyleGuideSteps(rxp, rows)
    if not (windowLayout and windowLayout.enabled) or InCombatLockdown() then return end
    local current = rxp and rxp.GetGuideProgress and rxp.GetGuideProgress()
    local routed = G.snapshot and G.snapshot.step
    local r, g, b = G.Accent()
    local visible = {}
    for _, row in ipairs(rows) do
        local index = row.index
        if row.number and G.Model.Finite(index) and index >= 1 and index % 1 == 0 and not row.step.tip then
            local style = stepStyles[row]
            if not style then
                style = CreateStepStyle(row)
                stepStyles[row] = style
            end
            visible[row] = true
            if not style.number then
                style.number = row.number
                style.numberWasShown = row.number:IsShown()
            end
            if row.number:IsShown() then row.number:Hide() end

            local isCurrent = index == current
            local isRouted = index == routed and not isCurrent
            local stepLabel = ("Step %d"):format(index)
            local caption = stepLabel
            if isCurrent then caption = caption .. " · Current" end
            if isRouted then caption = caption .. " · Route" end
            local title = row.step.title
            if type(title) == "string" and (not canaccessvalue or canaccessvalue(title))
                and title ~= stepLabel and title:match("%S") then caption = caption .. " · " .. title end

            style.caption:SetText(caption)
            if isCurrent then style.caption:SetTextColor(r, g, b, 1)
            elseif isRouted then style.caption:SetTextColor(.52, .89, .94, 1)
            else style.caption:SetTextColor(.72, .77, .82, 1) end
            style.caption:Show()
            style.background:SetShown(isCurrent)
            style.accent:SetColorTexture(r, g, b, 1)
            style.accent:SetShown(isCurrent)
        end
    end
    for row, style in pairs(stepStyles) do
        if not visible[row] and style.number then HideStepStyle(style) end
    end
end

local function StyleClassicWindow(rxp)
    local frame = rxp.RXPFrame
    if not (frame and frame.backdrop) then return end
    local active = rxp.activeTheme and rxp.activeTheme.name == G.themeName
        and G.db.theme and G.db.enabled
    local classic = not (rxp.v2 and rxp.v2.IsGuideWindowEnabled and rxp.v2:IsGuideWindowEnabled())
    active = active and classic
    if active then
        -- RXP also uses these backdrops for its current-step and target frames.
        for _, key in ipairs({"edge", "guideName"}) do
            local backdrop = frame.backdrop[key]
            if backdrop then
                if not nativeInsets[backdrop] then nativeInsets[backdrop] = {value = backdrop.insets} end
                backdrop.edgeFile = nil
                backdrop.insets = nil
            end
        end
        for _, panel in pairs({frame.GuideName, frame.Footer}) do
            local banner = panel.bg
            if banner then
                if nativeBanners[banner] == nil then nativeBanners[banner] = banner:GetAlpha() end
                banner:SetAlpha(0)
            end
        end
        local classIcon = frame.GuideName and frame.GuideName.classIcon
        if classIcon then
            if nativeBanners[classIcon] == nil then nativeBanners[classIcon] = classIcon:GetAlpha() end
            classIcon:SetAlpha(0)
        end
        if not headerAccent and frame.GuideName then
            local header = frame.GuideName
            headerAccent = header:CreateTexture(nil, "OVERLAY")
            headerAccent:SetPoint("TOPLEFT", header, "TOPLEFT")
            headerAccent:SetPoint("TOPRIGHT", header, "TOPRIGHT")
            headerAccent:SetHeight(1)
        end
        if headerAccent then
            local r, g, b = G.Accent()
            headerAccent:SetColorTexture(r, g, b, 1)
            headerAccent:Show()
        end
    else
        -- Loading the selected RXP theme has already restored its edges.
        for backdrop, saved in pairs(nativeInsets) do backdrop.insets = saved.value end
        for banner, alpha in pairs(nativeBanners) do banner:SetAlpha(alpha) end
        nativeInsets, nativeBanners = {}, {}
        if headerAccent then headerAccent:Hide() end
        for _, style in pairs(stepStyles) do HideStepStyle(style) end
    end
    SetNativeWindowLayout(frame, active)
end

local function ReloadNativeTheme(rxp, profile)
    rxp:LoadActiveTheme()
    local live = profile.enableThemeLiveReload
    profile.enableThemeLiveReload = true
    rxp:ReloadTheme()
    profile.enableThemeLiveReload = live
    if rxp.UpdateGuideFontSize then rxp.UpdateGuideFontSize() end
end

function G.ApplyTheme()
    local rxp = G.GetRXP()
    local profile = rxp and rxp.settings and rxp.settings.profile
    if not (profile and type(rxp.RegisterTheme)=="function") then return false end
    if profile.enableV2Interface then return true end
    if not skinHooked then
        hooksecurefunc(rxp, "LoadActiveTheme", function() StyleClassicWindow(rxp) end)
        skinHooked = true
    end
    if not IsForeverGuideTheme(profile.activeTheme) then
        G.char.themeBackup = {activeTheme=profile.activeTheme or "RXP Blue",live=profile.enableThemeLiveReload==true}
    end
    if G.db.themeStyle == "native" then
        local previous = G.char.themeBackup and G.char.themeBackup.activeTheme
        local base = rxp.themes and (rxp.themes[previous] or rxp.themes["RXP Blue"])
        local theme = {}
        for key, value in pairs(base or {}) do theme[key] = value end
        theme.name, theme.displayName, theme.author = nativeThemeName, nativeThemeName, "Guide Steward"
        theme.applicable = true
        theme.edges = {edge=goldBorder,guideName=goldBorder}
        if G.host=="EllesmereUI" then
            theme.font=G.Font()
            theme.background={.10,.072,.045,.94}
            theme.bottomFrameBG={.14,.10,.06,.96}
            theme.bottomFrameHighlight={.29,.19,.08,.95}
        end
        rxp:RegisterTheme(theme)
        profile.activeTheme = nativeThemeName
    else
        local r,g,b = G.Accent()
        rxp:RegisterTheme({
        name=G.themeName, displayName="Guide Steward", author="Guide Steward", applicable=true, version=2,
        background=G.palette and G.palette.panel or {.022,.027,.035,.97},
        bottomFrameBG=G.palette and G.palette.header or {.048,.056,.069,.95},
        bottomFrameHighlight={.06+r*.16,.07+g*.16,.085+b*.16,1}, mapPins={r,g,b,1},
        bgTextures={edge="Interface\\Buttons\\WHITE8X8",guideName="Interface\\Buttons\\WHITE8X8",bottom="Interface\\Buttons\\WHITE8X8"},
        tooltip=string.format("|cff%02x%02x%02x",math.floor(r*255),math.floor(g*255),math.floor(b*255)),
        texturePath="Interface/AddOns/RXPGuides/Textures/DarkMode/",headerTexture="rxp-banner",
        textColor={1,1,1},font=G.Font(),
        })
        profile.activeTheme = G.themeName
    end
    ReloadNativeTheme(rxp, profile)
    return true
end

function G.RestoreTheme(logout)
    local rxp=G.GetRXP()
    local profile=rxp and rxp.settings and rxp.settings.profile
    local backup=G.char.themeBackup
    if profile and IsForeverGuideTheme(profile.activeTheme) then
        local previous = backup and backup.activeTheme
        profile.activeTheme = previous and not IsForeverGuideTheme(previous) and previous or "RXP Blue"
        if not logout then ReloadNativeTheme(rxp, profile) end
    end
    G.char.themeBackup=nil
end
