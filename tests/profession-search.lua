local source=assert(arg[1])
local ns={}
function UnitFactionGroup()return "Alliance"end
function UnitPosition()return 640,210,0,1 end
function CreateVector2D(x,y)return {GetXY=function()return x,y end}end
bit={band=function(a,b)return math.floor(a/b)%2==1 and b or 0 end}
C_Map={GetBestMapForUnit=function()return 1457 end,
 GetPlayerMapPosition=function()return CreateVector2D(.64,.21)end,
 GetWorldPosFromMapPos=function(map,p)local x,y=p:GetXY();local base=map==1457 and 0 or 10000;return 1,CreateVector2D(base+x*1000,base+y*1000)end,
 GetMapInfo=function(map)return {name=map==1457 and "Darnassus" or "Feralas"}end}
local goal
ShortestPathForever={API={Navigate=function(owner,map,x,y,name)goal={owner=owner,map=map,name=name};return true end}}
-- Actual name/title/flag/coordinate records from SPF's saved QuestieDB catalogue.
local npcs={
 [4212]={name="Telonis",title="Artisan Leatherworker",flags=19,spawns={{1457,.6443,.2154}}},
 [11081]={name="Faldron",title="Expert Leatherworker",flags=19,spawns={{1457,.6477,.2182}}},
 [11083]={name="Darianna",title="Journeyman Leatherworker",flags=19,spawns={{1457,.6444,.2087}}},
 [7870]={name="Caryssia Moonhunter",title="Tribal Leatherworking Trainer",flags=19,spawns={{1444,.8942,.4655}}},
 [4225]={name="Saenorion",title="Leatherworking Supplies",flags=6,spawns={{1457,.6369,.2228}}},
 [7866]={name="Peter Galen",title="Master Dragonscale Leatherworker",flags=19,spawns={{1447,.3759,.6542}}},
}
ShortestPathForeverDB={nearbyRead={key="faction=A",flags={TRAINER=16,VENDOR=4},items={},npcs=npcs}}
assert(loadfile(source.."/VendorSearch.lua"))("BaruisaSPFArrival",ns)
assert(loadfile(source.."/SearchRoute.lua"))("BaruisaSPFArrival",ns)
local checks=0
local function check(ok,why)assert(ok,why);checks=checks+1 end
for _,query in ipairs({"leatherworking trainer","leatherworking","leatherworker","lw","lw trainer","leatherworking trainers","trainer leatherworking"})do
 local results=assert(ns.FindVendorLocations(query))
 check(#results==3,query.." includes the three Darnassus trainers and excludes suppliers/specializers")
 local nearest=assert(ns.RouteToNearest(results,query))
 check(nearest.map==1457 and goal.map==1457,query.." chooses Darnassus rather than Feralas")
end
check(ns.FindVendorLocations("tribal leatherworking trainer")[1].name=="Caryssia Moonhunter","explicit specialization search remains available")
check(ns.FindVendorLocations("Telonis")[1].name=="Telonis","exact NPC name search remains available")
check(ns.FindVendorLocations("leatherworking supplies")[1].name=="Saenorion","explicit supplies search is separate")
npcs[9]={name="Engineer",title="Expert Engineer",flags=16,spawns={{1457,.6,.2}}}
npcs[10]={name="Goblin Specialist",title="Goblin Engineering Trainer",flags=16,spawns={{1457,.6,.2}}}
check(#ns.FindVendorLocations("engineering trainer")==1,"generic engineering excludes specialization trainers")
npcs[11]={name="Tailor",title="Journeyman Tailor",flags=16,spawns={{1457,.6,.2}}}
check(ns.FindVendorLocations("tailoring trainer")[1].name=="Tailor","profession noun and activity variants are recognized")
ShortestPathForever.API.CurrentStop=function(owner)assert(owner=="Daylight Guide Search");return 1 end
ShortestPathForever.API.Ended=function(owner)assert(owner=="Daylight Guide Search");return "arrived",123 end
local active,why=ns.SearchRouteStatus()
check(active==true and why==nil,"active owner-scoped search does not read a stale ended result")
ShortestPathForever.API.CurrentStop=function()end
active,why=ns.SearchRouteStatus()
check(active==false and why=="arrived","completion feedback uses SPF's owner-scoped arrival result")
ShortestPathForever.API.Ended=nil
check(ns.SearchRouteStatus()==nil,"older SPF without Ended does not affect routing")
print("Passed "..checks.." profession trainer lookup checks.")
