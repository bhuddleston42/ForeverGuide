-- The original Daylight addon loads first via OptionalDeps. A final handoff
-- release yields to us. Earlier versions still own their frames for this login.
local addon, G = ...
local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
local old = "BaruisaSPFArrival"
local previous = _G.GuideStewardOwner
local importing = loaded and loaded(old)
G.skip = previous ~= nil or (importing and not _G.GuideStewardHandoff)
local function hasDaylightSPF()
    -- The old folder can contain just a SavedVariables importer.
    local plugins = DaylightUI and DaylightUI.Plugins and DaylightUI.Plugins.list
    if plugins then
        local current, old = plugins.DaylightSPF, plugins.DaylightUI_ShortestPathForever
        return (current and not current.off) or (old and not old.off)
    end
    return loaded and (loaded("DaylightSPF") or loaded("DaylightUI_ShortestPathForever"))
end
G.daylight = not not (DaylightUI and hasDaylightSPF())
-- G.daylight means Daylight SPF owns navigation. With just Daylight we
-- keep our standalone engine and dock directly in the Quests module.
G.standalone = not G.daylight
G.nativeDaylight = not G.skip and G.standalone and DaylightUI and type(DaylightUI.GetModule)=="function" or false
G.version = "0.9.0"
G.host = (G.daylight or G.nativeDaylight) and "Daylight" or EllesmereUI and "EllesmereUI" or
    ForeverForge and ForeverForge.Media and "ForeverForge" or "WoW"
if not G.skip then _G.GuideStewardOwner = addon end

local function data(value)
    return type(value) == "table" and value or {}
end

-- Use the same live tables on the handoff login so later changes, including
-- PLAYER_LOGOUT writes from older versions, reach the new saved variables.
if (G.daylight or importing) and (not previous or previous == old) then
    local init = CreateFrame("Frame")
    init:RegisterEvent("ADDON_LOADED")
    init:SetScript("OnEvent", function(self, _, name)
        if name ~= addon then return end
        ForeverGuideDB, ForeverGuideCharDB = data(ForeverGuideDB), data(ForeverGuideCharDB)
        local account, character = ForeverGuideDB, ForeverGuideCharDB
        local windows, settings = data(account.daylightWindows), data(character.daylight)
        if importing then
            if not account.importedWindows then
                local original = data(SPFGuideWindowDB)
                for profile, entry in pairs(windows) do
                    if original[profile] == nil then original[profile] = entry end
                end
                windows = original
                account.importedWindows = true
            end
            if not character.importedDaylight then
                if type(BaruisaSPFArrivalDB) == "table" and next(BaruisaSPFArrivalDB) then
                    settings = BaruisaSPFArrivalDB
                end
                character.importedDaylight = true
                self:RegisterEvent("PLAYER_LOGIN")
                self:SetScript("OnEvent", function(_, event)
                    if event == "PLAYER_LOGIN" then
                        print("|cff74dfffGuide Steward|r imported Daylight Guide Navigation for this character. Log out normally to save. Repeat on each Daylight character before removing the old addon.")
                    end
                end)
            end
        end
        account.daylightWindows, character.daylight = windows, settings
        SPFGuideWindowDB, BaruisaSPFArrivalDB = windows, settings
    end)
end
