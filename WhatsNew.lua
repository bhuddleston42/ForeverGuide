-- Generated from CHANGELOG.md by tools/release-notes.cjs --write.
local addon, ns = ...
local notes = {
    {"version", "0.9.1"},
    {"heading", "New"},
    {"item", "Open What's New in settings to read recent changes in game."},
    {"version", "0.9.0"},
    {"item", "RestedXP keeps control of its skip checkboxes. If the dock needs to repair a blank card while you click, it waits until you release the mouse."},
    {"item", "RestedXP Classic and v2 now dock directly in Daylight’s Quest Tracker. Daylight SPF is optional. If you already use it, its travel display and v2 dock stay in place."},
    {"item", "Switch guides with Zygor for Daylight. Docking Zygor pauses directions to hidden RestedXP steps. Manual SPF trips take priority until they end."},
}
function ns.ShowWhatsNew()
    LibStub("StewardProfiles-1.0"):ShowNews(addon, "Guide Steward", notes)
end
