local root = arg[1]
local account, char = {enabled=false, daylightWindows={other=2}}, {provider="spf"}
local function login(old, owner, db, windows, settings)
    local env = setmetatable({
        DaylightUI={}, ForeverGuideDB=account, ForeverGuideCharDB=db,
        SPFGuideWindowDB=windows, BaruisaSPFArrivalDB=settings,
        GuideStewardOwner=owner, GuideStewardHandoff=old and not owner,
        C_AddOns={IsAddOnLoaded=function(id) return id~="BaruisaSPFArrival" or old end},
    }, {__index=_G})
    env._G=env
    local frame={RegisterEvent=function()end, SetScript=function(self,_,fn) self.fn=fn end}
    env.CreateFrame=function() return frame end
    local g={}
    setfenv(assert(loadfile(root.."/Bootstrap.lua")),env)("ForeverGuide",g)
    frame:fn("ADDON_LOADED","ignored")
    frame:fn("ADDON_LOADED","ForeverGuide")
    assert(g.skip == (owner~=nil))
    assert(env.GuideStewardOwner==(owner or "ForeverGuide"))
    return env
end
local oldWindows={profile={x=70}}
local oldSettings={enabled=false,point=8,steward={compactGuide=false}}
local first=login(true,"BaruisaSPFArrival",char,oldWindows,oldSettings)
assert(char.importedDaylight and account.importedWindows and not account.enabled)
assert(char.daylight==oldSettings and char.provider=="spf" and not char.daylight.steward.compactGuide)
assert(account.daylightWindows==oldWindows and oldWindows.other==2)
first.BaruisaSPFArrivalDB.point=9
first.SPFGuideWindowDB.profile.x=80
local after=login(false,nil,char)
assert(after.BaruisaSPFArrivalDB.point==9 and after.SPFGuideWindowDB.profile.x==80)
local other={}
local nextAlt=login(true,nil,other,{profile={x=50}},{point=6})
assert(nextAlt.SPFGuideWindowDB.profile.x==80 and other.daylight.point==6)
assert(login(true,nil,char,{},{point=3}).BaruisaSPFArrivalDB.point==9)
account={}
local fresh={}
login(false,nil,fresh)
assert(not fresh.importedDaylight and not account.importedWindows and fresh.daylight)
print("PASS Guide Steward import, logout, rerun, second character and clean install")
