local api, actions = {}, {}
local journey={owner="Quest",goal={map=1,x=2,y=3,title="Test"}}
ShortestPathForever={API={Journey=function() return journey end}}
local map,button,ghost,shift,alt,command,cleared,travel
function LibStub() return {NewDataObject=function(_,name,o) assert(name=="Guide Steward") button=o return o end} end
function UnitIsGhost() return ghost end
function InCombatLockdown() return false end
function IsShiftKeyDown() return shift end
function IsControlKeyDown() return false end
function IsAltKeyDown() return alt end
ForeverCore={OpenMap=function(id) map=id return true end,ContextMenu=function(frame,build)
    actions={}
    build(frame,{CreateTitle=function() end,CreateDivider=function() end,
        CreateButton=function(_,label,fn)actions[label]=fn end})
end}
SlashCmdList={SHORTESTPATHFOREVER=function(arg)command=arg end}
ShortestPathForeverClearJourneyButton={GetScript=function()return function()cleared=true end end}
for _,name in ipairs({"TravelToPin","TravelToTrackedQuest"}) do
    _G["ShortestPathForever"..name.."Button"]={GetScript=function()return function()travel=name end end}
end
api.db={enabled=true}
api.Command=function(cmd)command=cmd end
api.RouteToCurrentStep=function()travel="step" end
assert(loadfile(arg[1].."/Broker.lua"))("ForeverGuide",api)
api.RegisterBroker()
local function right() button.OnClick({},"RightButton") end
right();assert(command=="options")
alt=true;button.OnClick({},"LeftButton");assert(map==1)
shift=true;right()
actions["Route to my map pin"]();assert(travel=="TravelToPin")
actions["Route to my tracked quest"]();assert(travel=="TravelToTrackedQuest")
actions["Route to current RestedXP step"]();assert(travel=="step")
actions["Journey stops"]();assert(command=="stops")
actions["Shortest Path Forever settings"]();assert(command=="")
journey.goal.x=9
actions["Clear journey"]();assert(not cleared)
right();ghost=true;actions["Clear journey"]();assert(not cleared)
right();assert(not actions["Clear journey"])
ghost=false;right();actions["Clear journey"]();assert(cleared)
journey=nil;right();assert(not actions["Clear journey"])
print("PASS journey menu, map, settings, current step and guarded clear")
