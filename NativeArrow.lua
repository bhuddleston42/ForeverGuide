local adapter = select(2, ...)
if adapter and (adapter.skip or adapter.standalone) then return end
-- RestedXP draws its waypoint, label and distance. Only its arrow artwork is replaced.
local _, ns = ...
local DUI = DaylightUI
local api = DUI and DUI.API
if not (api and DUI.MEDIA and DUI.On and api.GetSetting and api.Accent and api.ClassColor) then return end

local layer, frame, native, art, glow
local active, savedAlpha, lastElement
local size = 44 -- Same base artwork size and additive glow as Daylight's Guide.lua.

local function setting(key)
    local v = api.GetSetting("Quests", "nav." .. key)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

local function paint()
    if not active then return end
    local mode = setting("arrowColorMode")
    local r, g, b
    if mode == "custom" then
        local c = setting("arrowColor")
        if type(c) ~= "table" then c = {0.72, 0.70, 0.66} end
        r, g, b = c[1] or 1, c[2] or 1, c[3] or 1
    elseif mode == "class" then
        r, g, b = api.ClassColor(select(2, UnitClass("player")))
    else
        r, g, b = api.Accent()
    end
    if mode ~= "custom" and mode ~= "class" and DUI.Style and DUI.Style.PaintAccent then
        DUI.Style.PaintAccent(art, 1, "VERTICAL")
    else
        art:SetVertexColor(r, g, b, 1)
    end
    glow:SetShown(setting("arrowGlow") ~= false)
    glow:SetVertexColor(r, g, b, tonumber(setting("arrowGlowAlpha")) or 0.35)
end

local function release()
    if not active then return end
    active = false
    layer:Hide()
    native:SetAlpha(savedAlpha)
    lastElement = nil
end

local function attach(f)
    frame, native = f, f.texture
    layer = CreateFrame("Frame", nil, f)
    layer:SetAllPoints(f)
    layer:EnableMouse(false)
    glow = layer:CreateTexture(nil, "BACKGROUND")
    glow:SetPoint("CENTER")
    glow:SetSize(size * 1.8, size * 1.8)
    glow:SetTexture(DUI.MEDIA .. "glow.png")
    glow:SetBlendMode("ADD")
    art = layer:CreateTexture(nil, "ARTWORK")
    art:SetPoint("CENTER")
    art:SetSize(size, size)
    art:SetTexture(DUI.MEDIA .. "waypoint-arrow.png")
    layer:Hide()
    -- Mirror the exact turn RXP draws, including its reset on another continent.
    -- No interpolation or angle subtraction at the wrap between -pi and +pi.
    hooksecurefunc(native, "SetRotation", function(texture, angle)
        if active and texture == native then art:SetRotation(angle) end
    end)
end

function ns.SetNativeArrowStyle(wanted)
    local f = RXP and RXP.arrowFrame
    if not wanted or not (f and f.texture and f.texture.SetRotation) then
        release()
        return
    end
    if frame ~= f or native ~= f.texture then
        release()
        attach(f)
    end
    if not active then
        savedAlpha = native:GetAlpha()
        layer:SetAlpha(savedAlpha)
        native:SetAlpha(0)
        active = true
        paint()
        art:SetRotation(native.GetRotation and native:GetRotation() or (not f.wrongContinent and f.orientation) or 0)
    end
    if lastElement ~= f.element then
        -- RXP rewrites its own label only when the integer distance changes.
        -- Two successive waypoints can be equally far away.
        lastElement = f.element
        f.distance = -1
    end
    local shown = native:IsShown()
    if layer:IsShown() ~= shown then layer:SetShown(shown) end
end

DUI.On("StyleChanged", paint)
DUI.On("SettingChanged", function(scope)
    if scope == "Quests" or scope == "general" then paint() end
end)
