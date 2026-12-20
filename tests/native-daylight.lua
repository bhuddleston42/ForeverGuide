-- Real Guide Steward bootstrap, tracker, guide and routing lifecycle with
-- simulated Daylight, RXP, SPF and optional Zygor frames.
local root=arg[1]
assert(loadfile((arg[2] or root).."/tests/routing-environment.lua"))()
local checks=0
local function check(ok,label) checks=checks+1; assert(ok,label) end
local function load(name,g) assert(loadfile(root.."/"..name..".lua"))("ForeverGuide",g or NS) end
local function noop() end
local make=CreateFrame
function CreateFrame(kind,name,parent)
    local f=make()
    f.parent=parent or UIParent
    f.alpha,f.width,f.height,f.shown,f.scale,f.mouse=1,280,40,true,1,true
    f.points={{"LEFT",UIParent,"LEFT",15,10}}
    function f:GetPoint(i) return unpack(self.points[i]) end
    function f:GetNumPoints() return #self.points end
    function f:SetPoint(...) self.points[#self.points+1]={...} end
    function f:ClearAllPoints() self.points={};self.clears=(self.clears or 0)+1 end
    function f:GetScript(k) return self[k] end
    function f:HookScript(k,fn) self[k]=fn end
    function f:SetSize(w,h) self.width,self.height=w,h end
    function f:Show() self.shown=true end
    function f:Hide() self.shown=false end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function f:IsClampedToScreen() return self.clamped end
    function f:IsMouseEnabled() return self.mouse end
    function f:EnableMouse(v) self.mouse=v end
    for key,field in pairs({Parent="parent",Alpha="alpha",Height="height",Width="width",Scale="scale",
        FrameStrata="strata",ClampedToScreen="clamped",Shown="shown"}) do
        f["Get"..key]=function(self) return self[field] end
        f["Set"..key]=function(self,v) self[field]=v end
    end
    f.SetAllPoints,f.SetClipsChildren=noop,noop
    return f
end
UIParent=CreateFrame()
local t={holder=CreateFrame(),built=true,Queue=noop}
t.content=CreateFrame(nil,nil,t.holder)
t.rowsClip=CreateFrame(nil,nil,t.content)
local q={Tracker=t,Layout={Build=function()return {{y=5}},50,"ready" end}}
local quests={enabled=true,ns=q}
function DaylightUI:GetModule(name) if name=="Quests" then return quests end end
local loaded={}
function IsAddOnLoaded(name) return loaded[name] end
DaylightUI.Plugins={list={}}
for _,name in ipairs({"DaylightSPF","DaylightUI_ShortestPathForever"}) do
    loaded[name]=true
    DaylightUI.Plugins.list[name]={}
    local g={}
    load("Bootstrap",g); load("ClassicDock",g);load("Core",g)
    check(g.daylight and not g.nativeDaylight and not g.standalone and not g.Start and not g.SyncDaylightTracker,"plugin owns dock")
    loaded[name]=nil
    DaylightUI.Plugins.list[name]=nil
    GuideStewardOwner=nil
end
local ui=DaylightUI
DaylightUI=nil
local other={}
load("Bootstrap",other);load("ClassicDock",other)
check(other.standalone and not other.nativeDaylight and not other.SyncDaylightTracker,"no Daylight")
DaylightUI=ui;GuideStewardOwner=nil
loaded.DaylightUI_ShortestPathForever=true
DaylightUI.Plugins.list.DaylightSPF={off=true}
load("Bootstrap")
check(NS.nativeDaylight and NS.standalone and NS.host=="Daylight","ignore importer and refused plugin")
DaylightUI.Plugins.list.DaylightSPF=nil
loaded.DaylightUI_ShortestPathForever=nil
DaylightUI.Style={FontFile=function() return "Daylight font" end, Accent=function()return .27,.44,.87 end}
for _,file in ipairs({"Model","View","Theme","Guide","ClassicDock","GuideView","Arrival","Routing","Core"}) do load(file) end
local w={frame=CreateFrame(),header=CreateFrame(),sizer=CreateFrame(),guideNameFrame=CreateFrame()}
check(NS.Font()=="Daylight font" and NS.Accent()==.27,"native skin")
local cards={frame=CreateFrame(),DoLayout=function(self) self.layouts=(self.layouts or 0)+1 end}
w.frame.scale=.86; w.header.OnMouseDown=noop
local player={activeStepFrame=cards}
RXP.v2={state={guideWindow=w,player={Tester=player}},IsEnabled=function()return true end}
RXP.player={name="Tester"}
RXP.settings.profile.enableV2Interface=true
RXP.arrowFrame=CreateFrame()
local r,z=RXP.arrowFrame,CreateFrame()
Pointer.ArrowFrame=z
NS.views.navigation=CreateFrame()
NS.RegisterBroker,NS.Render,NS.RenderGuide,NS.UpdateBroker=noop,noop,noop,noop
local api=ShortestPathForever.API
api.Guidance=noop
function api.ResumeRestedXP() journey={owner="RestedXP"} end
for _,f in ipairs(frames) do if f.ADDON_LOADED then f:OnEvent("ADDON_LOADED","ForeverGuide") end end
Event("PLAYER_LOGIN");Flush()
local function height()
    local rows,h,ready=q.Layout.Build()
    assert(rows[1].y==h-45 and ready=="ready")
    return h
end
check(not NS.db.compactGuide and NS.db.enabled,"no second copy of the step")
check(w.frame.parent.parent==t.rowsClip and cards.frame.parent==w.frame,"both widgets follow tracker fade")
check(w.frame.savePosition==false and not w.header.OnMouseDown,"suspend floating position writes")
check(height()==144,"exactly one reservation")
local reset=cards.frame.clears
NS.Read();NS.Read();Flush()
check(cards.frame.clears==reset and cards.layouts==1,"stable anchors")
combat=true;cards.frame.height=76;NS.Read()
check(height()==144,"defer geometry in combat")
combat=false;Event("PLAYER_REGEN_ENABLED");Flush()
check(height()==180,"apply new card height")
t.content.width=400;NS.Read()
check(cards.layouts==2,"reflow after resize")
local docked,offered=true,false
ZygorForDaylight={IsDocked=function() return docked end,SetRestedXPDock=function(v) offered=v end}
z.waypoint={};z.alpha=.7
NS.Read();Flush();NS.Read()
check(offered and height()==50 and not cards.frame:IsVisible(),"Zygor takes only slot")
check(not journey and not ShortestPathForeverDB.restedxp and r.alpha==0 and z.alpha==.7,"only Zygor leads")
journey={owner="Daylight Guide Search"}
NS.Read();Flush()
check(journey and z.alpha==0 and not z.mouse and r.alpha==0,"manual SPF detour leads")
z:SetAlpha(.8);check(z.alpha==0,"new alpha held")
journey=nil;NS.Read()
check(z.alpha==.8 and z.mouse,"Zygor restored")
docked=false;NS.Read();Flush();NS.Read()
check(height()==180 and cards.frame:IsVisible(),"return to RXP")
check(journey and journey.owner=="RestedXP" and z.alpha==0,"resume SPF")
local picker=mod.options.pages[1].groups[1].items[2]
picker.set("rxp");Flush();NS.Read()
check(picker.get()=="rxp" and NS.db.provider=="rxp" and r.alpha==1 and z.alpha==0,"native arrow choice")
quests.enabled=false;NS.Read()
check(not offered and height()==50 and w.frame.parent==UIParent and cards.frame.parent==UIParent,"release tracker")
check(w.frame.scale==.86 and w.header.OnMouseDown==noop and w.frame.savePosition==nil,"restore positions and drag")
quests.enabled=true
RXP.v2.IsEnabled=function()return false end
local classic=CreateFrame()
classic.GuideName,classic.BottomFrame,classic.Footer,classic.CurrentStepFrame=CreateFrame(),CreateFrame(),CreateFrame(),CreateFrame()
RXP.RXPFrame=classic
NS.Read()
check(classic.parent.parent==t.rowsClip and height()==136,"Classic shares layout")
classic:Hide();NS.Read()
check(classic.parent==UIParent and height()==50,"release Classic")
RXP=nil;NS.Read()
check(height()==50,"Zygor only")
NS.Command("off");Flush()
check(z.alpha==.8 and not offered,"disable restores companion")
io.write("Passed "..checks.." native Daylight checks.\n")
