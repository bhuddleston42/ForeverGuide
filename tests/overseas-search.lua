-- Cross-continent service lookup and routing handoff regressions.
local source=assert(arg[1])
local setup="NS={};SlashCmdList={};frames={};timers={};delayed={};output={};plans={};estimates={};ticks=0;alive=true;provider='spf';hereMap=1439;hereX=.4;hereY=.5;hereInstance=1;Enum={UIMapType={Continent=2,Zone=3,Dungeon=4}};unpack=unpack or table.unpack\nfunction Check(ok,why)assert(ok,why);Count=(Count or 0)+1 end\nfunction print(s)output[#output+1]=s end\nfunction UnitFactionGroup()return 'Alliance'end\nfunction UnitPosition()return 400,500,0,hereInstance end\nfunction GetTime()return 1 end\nfunction IsLoggedIn()return true end\nfunction CreateVector2D(x,y)return{GetXY=function()return x,y end}end\nfunction CreateFrame()local f={};function f:RegisterEvent()end;function f:UnregisterEvent()end;function f:SetScript()end;return f end\nC_Timer={After=function(delay,fn)table.insert(delay==0 and timers or delayed,fn)end}\nfunction Tick()ticks=ticks+1;local batch=timers;timers={};local before=#estimates;for _,fn in ipairs(batch)do fn()end;Check(#estimates-before<=1,'one estimate per frame')end\nfunction Flush()local guard=0;while #timers>0 do Tick();guard=guard+1;assert(guard<100)end end\nC_Map={GetBestMapForUnit=function()return hereMap end,GetPlayerMapPosition=function()if hereX then return CreateVector2D(hereX,hereY)end end,\n GetMapWorldSize=function()return 1000,1000 end,\n GetWorldPosFromMapPos=function(map,pos)if map==777 then return end;return map==1439 and 1 or 0,pos end,\n GetMapInfo=function(map)if map==1439 then return {name='Darkshore',mapType=3,parentMapID=10} elseif map==10 then return {name='Kalimdor',mapType=2} elseif map==20 then return {name='Eastern Kingdoms',mapType=2} elseif map==2521 then return {name='Zephras Isle',mapType=2} elseif map==88 then return {name='Dungeon',mapType=4,parentMapID=20} elseif map~=777 then return {name='City',mapType=3,parentMapID=20} end end}\nfunction Place(name,map,x)return {name=name,map=map,x=x or .4,y=.5}end\nlocations={Place('A slow',1453,.4),Place('Z fast',1455,.5),Place('Unreachable',2521,.6)}\nShortestPathForever={API={Navigate=function(owner,map,x,y,title,kind)plans[#plans+1]={engine='spf',map=map,x=x,title=title,kind=kind};return accepted~=false end,\n Estimate=function(a,b,c,m,x,y)Check(a==hereMap and b==.4 and c==.5,'origin snapshot');estimates[#estimates+1]={map=m,x=x,tick=ticks};if m==2521 then return nil,'unreachable'end;return m==1455 and 20 or 100 end}}\nNS.RoutingProvider=function()return provider end\nNS.NavigateZygorSearch=function(map,x,y,title)plans[#plans+1]={engine='zygor',map=map,x=x,title=title};return accepted~=false,'Zygor refused'end\nNS.CancelSearchRoute=function()return true end\nNS.FindVendorLocations=function()return locations end\nfunction Ready(best,reason)result=best;problem=reason;callbacks=(callbacks or 0)+1 end\nfunction Current()return alive end\n"
local total=0
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."local a,b,p=NS.RouteToNearest(locations,'mage trainer',Ready,Current);Check(p and not a and #plans==0,'selection is deferred');Flush();Check(result.name=='Z fast' and #plans==1 and plans[1].map==1455,'estimated winner beats alphabetical');Check(plans[1].title:find('Eastern Kingdoms',1,true),'overseas label');Check(callbacks==1 and #estimates==3,'one result per query')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."provider='zygor';NS.RouteToNearest(locations,'mage trainer',Ready,Current);Flush();Check(result.name=='Z fast' and plans[1].engine=='zygor' and #plans==1,'native engine retained')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."locations[#locations+1]=Place('Local',1439,.41);local r=NS.RouteToNearest(locations,'mage trainer',Ready,Current);Check(r.name=='Local' and #estimates==0 and #plans==1,'no overseas planning when local match exists')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."local r=NS.RouteToNearest({locations[1]},'A slow',Ready,Current);Check(r.name=='A slow' and #estimates==0 and #plans==1,'explicit target needs no ranking')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."NS.RouteToNearest(locations,'mage trainer',Ready,Current);Tick();alive=false;Flush();Check(#plans==0 and not callbacks and #estimates==1,'nothing routes after cancellation')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."SlashCmdList.DAYLIGHTGUIDEFIND('mage trainer');Tick();SlashCmdList.DAYLIGHTGUIDEFIND('cancel');Flush();Check(#plans==0,'cancel stops asynchronous selection')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."NS.RouteToNearest(locations,'mage trainer',Ready,Current);Tick();provider='zygor';Flush();Check(#plans==0 and not callbacks,'native provider switch stops unfinished selection')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."SlashCmdList.DAYLIGHTGUIDEFIND('mage trainer');Tick();locations={Place('New local',1439,.42)};SlashCmdList.DAYLIGHTGUIDEFIND('innkeeper');Flush();Check(#plans==1 and plans[1].title=='New local','only new query routes')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."NS.RoutingCommand=function()provider='zygor'end;SlashCmdList.DAYLIGHTGUIDEFIND('mage trainer');Tick();SlashCmdList.DAYLIGHTGUIDEFIND('routing zygor');Flush();Check(#plans==0,'engine change cancels pending selection')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."locations[#locations+1]=Place('Z same location',1455,.5);NS.RouteToNearest(locations,'mage trainer',Ready,Current);Flush();Check(#estimates==3 and result.name=='Z fast','deduplicated location ranking')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."ShortestPathForever.API.Estimate=function()return nil,'unreachable'end;NS.RouteToNearest(locations,'mage trainer',Ready,Current);Flush();Check(not result and problem:find('no travel route',1,true) and #plans==0,'honest no-route message')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."ShortestPathForever.API.Estimate=function(a,b,c,m)if m==1453 then error('bad')elseif m==1455 then return -1 else return 0/0 end end;NS.RouteToNearest(locations,'mage trainer',Ready,Current);Flush();Check(not result and callbacks==1 and #plans==0,'error does not invent a reachable target')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."ShortestPathForever.API.Estimate=function(a,b,c,m)return m==1455 and 0 or 10 end;NS.RouteToNearest(locations,'mage trainer',Ready,Current);Flush();Check(result.name=='Z fast','zero wins')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."ShortestPathForever.API.Estimate=nil;local r,why=NS.RouteToNearest(locations,'mage trainer',Ready,Current);Check(not r and why:find('estimates are unavailable',1,true) and #plans==0,'no arbitrary overseas target')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."hereX=nil;local r,why=NS.RouteToNearest(locations,'mage trainer',Ready,Current);Check(not r and why:find('estimates are unavailable',1,true),'origin required')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."local r=NS.RouteToNearest({Place('Dungeon',88),Place('Unknown',777)},'mage trainer',Ready,Current);Check(not r and #plans==0 and #timers==0,'unsupported maps not routed')")),env)()
 total=total+(env.Count or 0)
end
do
 local env=setmetatable({},{__index=_G});env._G=env
 setfenv(assert(loadstring(setup.."")),env)()
 setfenv(assert(loadfile(source.."/SearchRoute.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadfile(source.."/SearchCommand.lua")),env)("BaruisaSPFArrival",env.NS)
 setfenv(assert(loadstring("Flush();".."for _,l in ipairs(locations)do l.item='Recipe'end;local r=NS.RouteToNearest(locations,'recipe',Ready,Current);Check(r.name=='A slow' and plans[1].kind=='vendor' and #estimates==0,'existing vendor fallback unchanged')")),env)()
 total=total+(env.Count or 0)
end
print("Passed "..total.." overseas service assertions.")
