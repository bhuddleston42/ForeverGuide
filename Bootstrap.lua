-- Both distributions load this same implementation. The compatibility
-- package loads first via OptionalDeps so its original saved data stays authoritative.
local addon, G = ...
local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
local legacy = addon == "BaruisaSPFArrival"
G.skip = _G.GuideStewardOwner ~= nil or (not legacy and loaded and loaded("BaruisaSPFArrival"))
if G.skip then return end
_G.GuideStewardOwner = addon
G.daylight = legacy or not not (DaylightUI and loaded and loaded("DaylightUI_ShortestPathForever"))
G.standalone = not G.daylight
G.version = "0.4.2"
G.host = G.daylight and "Daylight" or EllesmereUI and "EllesmereUI" or
    ForeverForge and ForeverForge.Media and "ForeverForge" or "WoW"

-- The original entry point owns its saved globals. A fresh Guide Steward
-- install stores the same adapter state inside its own account and character DBs.
if G.daylight and not legacy then
    local init=CreateFrame("Frame")
    init:RegisterEvent("ADDON_LOADED")
    init:SetScript("OnEvent",function(_,_,name)
        if name~=addon then return end
        ForeverGuideDB=ForeverGuideDB or {}
        ForeverGuideCharDB=ForeverGuideCharDB or {}
        ForeverGuideDB.daylightWindows=ForeverGuideDB.daylightWindows or {}
        ForeverGuideCharDB.daylight=ForeverGuideCharDB.daylight or {}
        SPFGuideWindowDB=ForeverGuideDB.daylightWindows
        BaruisaSPFArrivalDB=ForeverGuideCharDB.daylight
    end)
end
