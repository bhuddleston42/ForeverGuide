local source=assert(arg[1])
local pending, output, state, outcome,checks={},{},false,nil,0
local function check(ok,why) assert(ok,why);checks=checks+1 end
local function tick() local fn=table.remove(pending,1);assert(fn,"timer missing");fn() end
local ns={}
SlashCmdList={}
local login={}
function login:RegisterEvent(event) assert(event=="PLAYER_LOGIN") end
function login:UnregisterEvent(event) assert(event=="PLAYER_LOGIN") end
function login:SetScript(script,fn) assert(script=="OnEvent");self.handler=fn end
function CreateFrame() return login end
C_Timer={After=function(_,fn)pending[#pending+1]=fn end}
C_Map={GetMapInfo=function()return {name="Darnassus"}end}
function GetTime()return 10 end
function print(s)output[#output+1]=s end
ns.FindVendorLocations=function()return {{name="Telonis",map=1457,x=.6443,y=.2154}}end
ns.RouteToNearest=function(rows)state=true;outcome=nil;return rows[1]end
ns.SearchRouteStatus=function()return state,outcome end
ns.CancelSearchRoute=function()state=false;outcome="cancelled";return true end
assert(loadfile(source.."/SearchCommand.lua"))("BaruisaSPFArrival",ns)
login:handler("PLAYER_LOGIN")
tick()
check(SLASH_STEWARD_SHORT_DAYLIGHTGUIDEFIND1=="/fd","login registers the quick search command")
local command=assert(SlashCmdList.DAYLIGHTGUIDEFIND)
command("Telonis")
check(#output==1 and output[1]:find("64.4",1,true),"initial result includes the destination coordinates")
tick()
check(#output==1 and #pending==1,"active detour waits without claiming arrival")
state=false;outcome="arrived";tick()
check(#output==2 and output[2]:find("destination reached",1,true),"actual arrival explains why normal navigation resumes")
check(#pending==0,"completed detour stops polling")
command("Telonis");command("cancel");local count=#output;tick()
check(#output==count and #pending==0,"cancelled query cannot announce a stale arrival")
command("Telonis");state=false;outcome="replaced";count=#output;tick()
check(#output==count and #pending==0,"another owner's replacement is not called arrival")
command("Telonis");command("Telonis");state=false;outcome="arrived";count=#output;tick();tick()
check(#output==count+1,"replacement search announces only the current target")
ns.SearchRouteStatus=nil;command("Telonis");count=#output;tick()
check(#output==count,"older SPF without status feedback preserves ordinary search")
io.write("Passed "..checks.." search arrival feedback checks.\n")
