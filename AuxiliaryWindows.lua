local adapter = select(2, ...)
if adapter and (adapter.skip or adapter.standalone) then return end
-- Active Items and Active Targets use the same RXP mini-window in both guide modes.
-- All new artwork follows the native frames, including their visibility and scale.
local _, ns = ...
local dui = DaylightUI
local states, hooked = {}, {}
local panelParts = {}
local wanted, queued, revision = false, false, 0
local refresh

local function queue()
    if queued or InCombatLockdown() then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        if not InCombatLockdown() then refresh() end
    end)
end

local function repaint()
    revision = revision + 1
    queue()
end

local function mask(s, region)
    if not region or not region.GetAlpha then return end
    if s.masked[region] == nil then s.masked[region] = region:GetAlpha() end
    if region:GetAlpha() ~= 0 then region:SetAlpha(0) end
end

local function maskChrome(s, frame, kit)
    mask(s, frame.rxpBackground)
    mask(s, frame.rxpBorder)
    mask(s, frame.rxpShadow)
    local shell = kit and kit.ShellOf and kit.ShellOf(frame) or dui.Style.GetShell(frame)
    if shell and shell.lite then
        mask(s, shell.bg)
        for _, edge in ipairs(shell.edges) do mask(s, edge) end
    else
        mask(s, shell)
    end
end

local sides = {
    {"TOPLEFT", "TOPRIGHT"}, {"BOTTOMLEFT", "BOTTOMRIGHT"},
    {"TOPLEFT", "BOTTOMLEFT"}, {"TOPRIGHT", "BOTTOMRIGHT"},
}

local function dressButtons(s, buttons, changed)
    for _, button in ipairs(buttons or {}) do
        local edges = s.buttons[button]
        if not edges then
            edges = {}
            for i, side in ipairs(sides) do
                local edge = button:CreateTexture(nil, "OVERLAY", nil, 2)
                edge:SetPoint(side[1], button, side[1])
                edge:SetPoint(side[2], button, side[2])
                edges[i] = edge
            end
            s.buttons[button] = edges
        end
        if changed or not edges.painted then
            local px = dui.Pixel.Px(button, 2)
            local color = dui.Style.BORDER
            for i, edge in ipairs(edges) do
                edge:SetColorTexture(color[1], color[2], color[3], 1)
                if i <= 2 then edge:SetHeight(px) else edge:SetWidth(px) end
                edge:Show()
            end
            edges.painted = true
        end
    end
end

local function makeState(w, quests)
    local s = {masked = {}, buttons = {}}
    s.surface = CreateFrame("Frame", nil, w.frame)
    s.surface:SetAllPoints(w.frame)
    s.surface:SetFrameLevel(w.frame:GetFrameLevel())
    s.surface:EnableMouse(false)
    dui.Style.Shell(s.surface, {window = "Quests", look = "Quests", panel = true})
    s.label = dui.Style.Text(w.title, 12, "LEFT", quests.MEDIA.font)
    s.label:SetPoint("LEFT", w.title, "LEFT", 0, 0)
    s.label:SetWordWrap(false)
    s.rule = w.title:CreateTexture(nil, "OVERLAY")
    s.rule:SetTexture("Interface\\Buttons\\WHITE8X8")
    s.rule:SetPoint("TOPLEFT", w.frame, "TOPLEFT", 5, -11)
    s.rule:SetPoint("TOPRIGHT", w.frame, "TOPRIGHT", -5, -11)
    s.rule:SetHeight(2)
    return s
end

local function dress(w, quests, look, kit)
    if not (w and w.title and w.title.text and w.frame) then return end
    local s = states[w]
    if not s then
        s = makeState(w, quests)
        states[w] = s
        panelParts[w.frame], panelParts[w.title] = true, true
    end
    if not hooked[w] then
        hooked[w] = true
        hooksecurefunc(w, "UpdateSubTheme", repaint)
        hooksecurefunc(w, "SetTitle", queue)
        w.frame:HookScript("OnShow", queue)
        w.frame:HookScript("OnSizeChanged", queue)
    end
    maskChrome(s, w.frame, kit)
    maskChrome(s, w.title, kit)
    mask(s, w.title.text)
    local text = w.title.text:GetText() or ""
    local width = math.max(1, w.frame:GetWidth() - 10)
    local scale = w.frame:GetEffectiveScale()
    local changed = s.revision ~= revision or s.scale ~= scale
    if changed or text ~= s.text or width ~= s.width then
        local size = look.s.header
        dui.Style.SetTextSize(s.label, size)
        quests.Look.PaintText(s.label, look, "header", string.upper(text))
        local measured = s.label:GetStringWidth()
        if measured > width then dui.Style.SetTextSize(s.label, size * width / measured) end
        quests.Look.PaintTexture(s.rule, look, "headerLine", 0.9)
        s.label:Show()
        s.rule:Show()
        s.revision, s.scale, s.text, s.width = revision, scale, text, width
    end
    local hide = RXP.settings.profile[w.hideBackgroundSetting]
    s.surface:SetShown(look.db.box == true and not hide)
    dressButtons(s, w.buttonList, changed)
    dressButtons(s, w.friendlyTargetButtons, changed)
    dressButtons(s, w.enemyTargetButtons, changed)
end

local function restore(s)
    if s.revision == nil then return end
    for region, alpha in pairs(s.masked) do region:SetAlpha(alpha) end
    wipe(s.masked)
    s.label:Hide()
    s.rule:Hide()
    s.surface:Hide()
    for _, edges in pairs(s.buttons) do
        for _, edge in ipairs(edges) do edge:Hide() end
        edges.painted = nil
    end
    s.revision = nil
end

local function watchUpdates(owner, create, update)
    if not owner or hooked[owner] or not owner[create] or not owner[update] then return end
    hooked[owner] = true
    hooksecurefunc(owner, create, queue)
    hooksecurefunc(owner, update, queue)
end

refresh = function()
    local mod = wanted and dui:GetModule("Quests")
    local q = mod and mod.enabled and mod.ns
    if not (q and q.Tracker and q.Tracker.Look and q.Tracker.mod and q.Tracker.mod.db
        and q.Look and q.MEDIA and RXP and RXP.settings and RXP.settings.profile) then
        for _, s in pairs(states) do restore(s) end
        return
    end
    watchUpdates(RXP, "CreateActiveItemFrame", "UpdateItemFrame")
    watchUpdates(RXP.targeting, "CreateTargetFrame", "UpdateTargetFrame")
    local look = q.Tracker.Look()
    local kit = dui.Skins and dui.Skins.Kit and dui.Skins.Kit()
    -- Daylight can create a shell a frame after RXP's theme callback.
    if kit and kit.Shell and not hooked[kit] then
        hooked[kit] = true
        hooksecurefunc(kit, "Shell", function(frame)
            if wanted and panelParts[frame] then queue() end
        end)
    end
    local items = RXP.activeItemWindow
    local targets = RXP.targeting and RXP.targeting.activeTargetWindow
    for w, s in pairs(states) do
        if w ~= items and w ~= targets then
            restore(s)
            states[w], panelParts[w.frame], panelParts[w.title] = nil, nil, nil
        end
    end
    dress(items, q, look, kit)
    dress(targets, q, look, kit)
end

function ns.SetAuxiliaryWindowStyle(on)
    if wanted == on then return end
    wanted = on
    repaint()
end

local events = CreateFrame("Frame")
for _, name in ipairs({"ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "UI_SCALE_CHANGED"}) do
    events:RegisterEvent(name)
end
events:SetScript("OnEvent", repaint)
dui.On("StyleChanged", repaint)
dui.On("SettingChanged", function(scope)
    if scope == "Quests" or scope == "general" or scope == "Skins" then repaint() end
end)
