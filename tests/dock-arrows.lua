-- Run the installed Arrival and Routing modules against the same live frames.
local source = assert(arg[1])
assert(loadfile((arg[2] or source).."/tests/routing-environment.lua"))()
local output = io.write
local count = 0
local function check(value, label) assert(value,label); count=count+1 end
local function frame(f)
    f.alpha, f.shown, f.mouse = 1, true, true
    function f:IsVisible() return self.shown end
    function f:IsForbidden() return false end
    function f:GetAlpha() return self.alpha end
    f.GetEffectiveAlpha=f.GetAlpha
    function f:SetAlpha(v) self.alpha=v end
    function f:IsMouseEnabled() return self.mouse end
    function f:EnableMouse(v) self.mouse=v end
    return f
end
local z,r=frame(Pointer.ArrowFrame),frame(RXP.arrowFrame)
local spf=frame({Arrow={},Icon={},Distance={},ArrivalTitle={},ArrivalLines={},MoverHint={}})
local cast=frame({Icon={},Action={},GetPoint=function()return "TOP",spf end})
spf.mouse, spf.shown, cast.shown=false,false,false
UIParent={GetNumChildren=function()return 2 end,GetChildren=function()return spf,cast end}
local dock=false
ZygorForDaylight={IsDocked=function()return dock end,UsesZygor=function()return true end}
ZGV.Frame={IsShown=function()return dock end}
local now=1
function GetTime()return now end
local api=ShortestPathForever.API
local listeners={}
local suppressed, switches=false,0
function api.Subscribe(cb) listeners[#listeners+1]=cb end
local function notify()
    spf.shown=journey~=nil and not suppressed
    for _,cb in ipairs(listeners)do cb({changed=true}) end
end
function api.Active() return journey~=nil end
function api.Guidance() if journey then return {} end end
function api.CurrentStop(name) if journey and journey.owner==name then return 1 end end
function api.SetArrowShown(owner, shown)
    assert(owner=="ForeverGuide")
    suppressed=not shown
    spf.shown=journey~=nil and shown
    switches=switches+1
    return true
end
function api.Navigate(owner) journey={owner=owner};notify();return true end
api.NavigateRoute=api.Navigate
function api.Cancel(owner)
    if api.CurrentStop(owner) then journey=nil;notify();return true end
end
local function tick()
    now=now+.4
    for _,f in ipairs(frames)do if f.OnUpdate then f:OnUpdate(.4) end end
    Flush()
end
NS.daylight=true
NS.db={enabled=true}
assert(loadfile(source.."/Arrival.lua"))("ForeverGuide",NS)
assert(loadfile(source.."/Routing.lua"))("ForeverGuide",NS)
for _,f in ipairs(frames) do function f:UnregisterEvent(event) self[event]=nil end end
Event("PLAYER_LOGIN");tick()
check(api.CurrentStop("Guide Steward"),"initial RestedXP follower")
local waypoint={type="route"}
z.alpha=.8
z.waypoint=waypoint
dock=true
tick();tick()
check(not journey and not spf.shown and z.alpha==.8 and r.alpha==0,"docked Zygor must stop the hidden RestedXP route")
element.x=40;RXP.UpdateMap();tick()
check(not journey,"hidden guide event cannot restart SPF")
api.Navigate("Daylight Guide Search");tick()
check(spf.shown and z.alpha==0 and not z.mouse and r.alpha==0,"visible manual detour takes priority")
z:SetAlpha(.6)
check(z.alpha==0 and z.waypoint==waypoint,"preserve live waypoint and mask external alpha")
api.Cancel("Daylight Guide Search");tick()
check(z.alpha==.6 and z.mouse and z.waypoint==waypoint,"restore latest alpha and mouse")
api.Navigate("Zygor");tick()
check(journey.owner=="Zygor" and suppressed and not spf.shown and z.alpha==.6,"duplicate automatic route yields")
local changed=switches
for i=1,40 do tick() end
check(switches==changed,"no repeated SPF writes")
z.waypoint=nil;tick()
check(not suppressed and spf.shown,"fallback if Zygor loses its waypoint")
z.waypoint=waypoint;tick()
check(suppressed,"Zygor returns")
cast.shown=true;tick()
check(not suppressed and z.alpha==0,"transport action stays accessible")
cast.shown=false;tick()
check(suppressed and z.alpha==.6,"transport cleared")
api.Navigate("DaylightUI SPF");tick()
check(spf.shown and not suppressed and z.alpha==0,"a manual trip replaces a suppressed guide journey")
dock=false;tick()
check(journey.owner=="DaylightUI SPF","undock preserves a manual trip")
api.Cancel("DaylightUI SPF");tick();tick()
check(api.CurrentStop("Guide Steward") and spf.shown and z.alpha==0,"restore SPF on undock")
combat=true;dock=true;tick()
check(journey and suppressed and z.alpha==.6,"combat changes display only")
combat=false;Event("PLAYER_REGEN_ENABLED");tick()
check(not journey and not suppressed,"deferred handoff after combat")
ZygorForDaylight.IsDocked=nil
RXP.SetStep();tick()
check(not journey,"previous dock version")
dock=false;tick()
check(api.CurrentStop("Guide Steward"),"previous dock closed")
NS.SetRoutingProvider("zygor");tick()
check(Pointer.nummanual==1,"Zygor can route RestedXP")
dock=true;tick()
check(Pointer.nummanual==0,"release our RestedXP waypoint on dock")
check(NS.NavigateZygorSearch(1457,.1,.1,"Search"),"Zygor search")
tick();RXP.SetStep();tick()
check(Pointer.nummanual==1 and Pointer.DestinationWaypoint.title=="Search","preserve Zygor search")
api.Navigate("RestedXP");tick()
Event("PLAYER_LOGOUT")
check(not suppressed and r.alpha==1 and z.mouse,"release masks on logout")
output(count.." dock arrow checks passed\n")
