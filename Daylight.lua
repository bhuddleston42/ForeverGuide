local addon,G=...
if G.skip or not G.daylight then return end
-- The Daylight SPF plugin already owns the actual arrow and travel prompt.
-- Only the optional instruction text and broker need our shared view.
local nextRead=0
function G.RefreshDaylight()
    if not G.db or not RXP then return end
    local now=GetTime()
    if now<nextRead then return end
    nextRead=now+.4
    local api=ShortestPathForever and ShortestPathForever.API
    local journey=api and api.Journey and api.Journey()
    if journey then
        local point,reason
        if api.Guidance then point,reason=api.Guidance() end
        G.snapshot=G.Model.Snapshot(journey,point,reason)
        G.snapshot.step,G.snapshot.target,G.snapshot.wholeStep=G.RoutedStep(journey)
    else
        G.snapshot={state="none"}
    end
    G.RefreshGuideView()
end

function G.Command(input)
    if not G.db then return end
    local cmd=(input or ""):lower():match("^%s*(%S*)")
    if cmd=="routing" or cmd=="find" then
        return SlashCmdList.DAYLIGHTGUIDEFIND(cmd=="find" and input:gsub("^%s*%S+%s*","") or input)
    elseif cmd=="resume" then
        if G.RoutingProvider()=="zygor" then return G.RoutingCommand("resume") end
        G.CancelSearchRoute()
        local api=ShortestPathForever and ShortestPathForever.API
        if api and api.ResumeRestedXP then return api.ResumeRestedXP() end
    elseif cmd=="guide" then return G.ShowNativeGuide()
    elseif cmd=="compact" or cmd=="move" or cmd=="prompt" then
        if not G.views.guide then G.CreateCompact() end
        if cmd=="compact" then G.db.compactGuide=not G.db.compactGuide;G.moving=false
        else G.moving=not G.moving end
        G.views.guide:EnableMouse(G.moving)
        nextRead=0
        G.RefreshDaylight()
    elseif cmd=="status" then G.RoutingCommand("status")
    elseif DaylightUI and DaylightUI.API and DaylightUI.API.OpenOptions then
        DaylightUI.API.OpenOptions("plugin:"..addon)
    else G.RoutingCommand("status") end
end
local frame=CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent",function()
    if type(BaruisaSPFArrivalDB)~="table" or not RXP then return end
    local db=BaruisaSPFArrivalDB
    db.steward=db.steward or {compactGuide=false}
    G.db,G.char=db.steward,db.steward
    G.db.enabled=true
    if G.db.compactGuide then G.CreateCompact() end
    G.RegisterBroker()
end)
SLASH_FOREVERGUIDE1="/fguide"
SlashCmdList.FOREVERGUIDE=G.Command
SLASH_FOREVERGUIDEPROMPT1="/fghearthmove"
SlashCmdList.FOREVERGUIDEPROMPT=function() G.Command("move") end
