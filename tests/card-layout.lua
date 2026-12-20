local root=assert(arg[1],"pass addon source folder")
local timers,frames={},{}
local Frame={};Frame.__index=Frame
local function make(parent,top)
    local f=setmetatable({parent=parent,top=top,shown=true,scripts={},children={},width=242,height=123},Frame)
    frames[#frames+1]=f
    if parent then parent.children[#parent.children+1]=f end
    return f
end
function Frame:SetScript(k,fn)self.scripts[k]=fn end
function Frame:GetScript(k)return self.scripts[k] end
function Frame:HookScript(k,fn)
    local old=self.scripts[k]
    self.scripts[k]=function(...)if old then old(...)end;fn(...)end
end
function Frame:RegisterEvent()end
function Frame:GetParent()return self.parent end
function Frame:GetChildren()return unpack(self.children)end
function Frame:GetTop()return self.top end
function Frame:GetWidth()return self.width end
function Frame:GetHeight()return self.height end
function Frame:IsShown()return self.shown end
function Frame:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible())end
function CreateFrame()return make()end
function hooksecurefunc(owner,key,fn)
    local old=owner[key]
    owner[key]=function(...)local result=old(...);fn(...);return result end
end
C_Timer={After=function(_,fn)timers[#timers+1]=fn end}
local function nextFrame()
    local pending=timers;timers={}
    for _,fn in ipairs(pending)do fn()end
end
local function settle()nextFrame();nextFrame()end
local now,combat=1,false
function GetTime()return now end
function InCombatLockdown()return combat end
BaruisaSPFArrivalDB={nativeGuideMigration={}}
local clip=make(nil,856.66)
local frame=make(clip,858.66);frame.height=305
frame:SetScript("OnEnter",function()end)
frame:SetScript("OnLeave",function()end)
local content=make(frame,850.66)
local wheel=make(clip,856.66)
local wheelCalls=0
wheel:SetScript("OnMouseWheel",function(_,delta)wheelCalls=wheelCalls+delta end)
local items={}
for i=1,3 do
    local card=make(content,nil);card.height=({38,163,87})[i]
    local row=make(card);local hover=make(row);local button=make(row);button.rxpHoverFrame=make(button)
    row.hoverFrame=hover;row.button=button
    hover:SetScript("OnEnter",function()end)
    items[i]={frame=card,elementRows={row}}
end
local layouts=0
local failLayout=false
local container={frame=frame,content=content,scrollOffset=61}
function container:DoLayout()
    layouts=layouts+1
    if failLayout then error("synthetic layout failure")end
    local y=content.top-3
    for _,item in ipairs(items)do item.frame.top=y;y=y-item.frame.height-3 end
    RXP.v2:UpdateActiveStepsFrame() -- native callbacks must not recursively repair
end
local player={activeStepFrame=container,activeStepItems=items}
RXP={player={name="Fixture"},v2={state={player={Fixture=player}},
    BuildGuideStepsSnapshot=function()return {rows={}}end,UpdateGuideWindow=function()end,UpdateActiveStepsFrame=function()end}}
local ns={}
assert(loadfile(root.."/GuideView.lua"))("BaruisaSPFArrival",ns)
local checks=0
local function check(ok,message)assert(ok,message);checks=checks+1 end
local function breakCards()for _,item in ipairs(items)do item.frame.top=nil end end
local function event(script,...)
    assert(script,"expected hooked native input handler")
    script(nil,...)
end
nextFrame();check(layouts==0,"first-frame transient layout is left alone")
nextFrame();check(layouts==1 and items[1].frame.top~=nil,"shown cards without rects get a native layout recovery")
local skip=items[1].elementRows[1].button
check(not next(skip.rxpHoverFrame.scripts) and not next(skip.scripts),"skip button and its noninteractive icon stay under RXP control")
check(not wheel.scripts.OnEnter and not wheel.scripts.OnLeave,"wheel-only overlay remains transparent to pointer motion")
check(container.scrollOffset==61 and frame.parent==clip and frame.height==305,"recovery preserves viewport, offset and root geometry")
RXP.v2:UpdateGuideWindow();settle();check(layouts==1,"healthy refresh does not relayout")
breakCards();items[2].frame.top=700
event(wheel.scripts.OnMouseWheel,-1);settle()
check(layouts==1 and wheelCalls==-1,"partial clipping preserves native scrolling without a repair")
breakCards();now=3
event(wheel.scripts.OnMouseWheel,1)
event(frame.scripts.OnEnter);event(frame.scripts.OnLeave)
check(#timers==1,"wheel and hover coalesce into one settled check")
nextFrame();check(layouts==1,"input waits for native layout to settle")
nextFrame();check(layouts==2 and wheelCalls==0,"wheel-driven missing positions recover and original wheel handler still runs")
breakCards();now=5;event(items[3].elementRows[1].hoverFrame.scripts.OnEnter);settle()
check(layouts==3,"hover on a later step's text is observed even when earlier steps were healthy")
breakCards();now=7;frame.shown=false;RXP.v2:UpdateGuideWindow();settle()
check(layouts==3,"hidden or intentionally folded card container stays hidden")
frame.shown=true;clip.shown=false;RXP.v2:UpdateGuideWindow();settle()
check(layouts==3,"folded parent viewport is not reopened")
clip.shown=true;combat=true;RXP.v2:UpdateGuideWindow();settle()
check(layouts==3,"layout changes defer in combat")
combat=false
local events=frames[#frames]
events.scripts.OnEvent(nil,"PLAYER_REGEN_ENABLED");settle()
check(layouts==4,"leaving combat retries the observed invalid layout")
breakCards();now=9;content.top=nil;RXP.v2:UpdateGuideWindow();settle()
check(layouts==4,"unresolved parent geometry is not mistaken for broken card layout")
content.top=850.66;BaruisaSPFArrivalDB.nativeGuideMigration.undone=true
RXP.v2:UpdateGuideWindow();settle();check(layouts==4,"unmanaged renderer is not changed")
BaruisaSPFArrivalDB.nativeGuideMigration.undone=nil;player.activeStepItems={}
RXP.v2:UpdateGuideWindow();settle();check(layouts==4,"no active cards do not create placeholder content")
player.activeStepItems=items;now=11;failLayout=true
RXP.v2:UpdateGuideWindow();settle();check(layouts==5,"native layout failure stays bounded")
RXP.v2:UpdateGuideWindow();settle();check(layouts==5 and #timers==0,"failed recovery cannot create a self-sustaining timer loop")
now=13;failLayout=false;event(wheel.scripts.OnMouseWheel,1);settle()
check(layouts==6 and items[1].frame.top~=nil,"later input can retry after a failed native layout")
breakCards();now=15
RXP.v2:UpdateGuideWindow();nextFrame()
for _,item in ipairs(items)do item.frame.top=700 end
nextFrame();check(layouts==6,"ordinary delayed rendering resolves before intervention")
breakCards();items[1].frame.shown=false;items[2].frame.shown=false;items[3].frame.shown=false
RXP.v2:UpdateGuideWindow();settle();check(layouts==6,"explicitly hidden cards are not made visible")
check(container.scrollOffset==61 and RXP.player.name=="Fixture","guide identity and user's scroll offset are never changed")
-- Model a modern-client rect cache: stored anchors survive, GetTop remains nil,
-- and GetRect resolves against the now-positioned parent. Re-running layout
-- alone cannot be treated as proof that the native renderer resolved a rect.
local rectReads,hoverCalls=0,0
function Frame:GetNumPoints()return #(self.points or {})end
function Frame:GetPoint(i)return unpack(self.points[i or 1])end
function Frame:DoesClipChildren()return self.clips==true end
function Frame:IsRectValid()return self.top~=nil end
local function enableRect(region,seed)
    region.rectSeed=seed
    region.GetRect=function(self)
        rectReads=rectReads+1
        if self.rectError then error("synthetic native rect error")end
        if self.parent and self.parent.top==nil then return end
        if self==frame and self:GetNumPoints()~=2 then return end
        self.top=self.rectSeed
        return 0,self.top-self.height,self.width,self.height
    end
end
local function invalidateRects()
    content.top=nil
    for _,item in ipairs(items)do item.frame.top=nil end
end
clip.shown=true;clip.clips=true;clip.top=856.66;frame.shown=true;frame.top=858.66
content.top=850.66
frame.points={{"TOPLEFT",clip,"TOPLEFT",2,0},{"TOPRIGHT",clip,"TOPRIGHT",-2,0}}
enableRect(frame,858.66);enableRect(content,850.66)
for i,item in ipairs(items)do item.frame.shown=true;enableRect(item.frame,847-(i-1)*100);item.frame.top=item.frame.rectSeed end
function container:SetPoint(point,...)
    for i,stored in ipairs(frame.points)do if stored[1]==point then frame.points[i]={point,...};return end end
    frame.points[#frame.points+1]={point,...}
end
local layoutBefore,readsBefore=layouts,rectReads
now=20;RXP.v2:UpdateGuideWindow();settle()
check(rectReads==readsBefore and layouts==layoutBefore,"healthy resolved rectangles do not need layout or native rect work")
frame.points={};frame.top=nil;invalidateRects()
check(frame:GetNumPoints()==0 and frame:GetTop()==nil,"native ClearAllPoints semantics remain immediate")
container:SetPoint("TOPLEFT",clip,"TOPLEFT",2,0)
check(frame:GetTop()==nil and items[1].frame:GetTop()==nil,"incomplete docking anchors do not force a partial rectangle")
container:SetPoint("TOPRIGHT",clip,"TOPRIGHT",-2,0)
check(frame:GetTop()~=nil and content:GetTop()~=nil and items[1].frame:GetTop()~=nil and layouts==layoutBefore,
    "completed native docking resolves stored child anchors without another layout")
local oldEnter=frame.scripts.OnEnter
frame:SetScript("OnEnter",function(...)
    hoverCalls=hoverCalls+1;invalidateRects();oldEnter(...)
end)
event(frame.scripts.OnEnter);settle()
check(hoverCalls==1 and items[1].frame:GetTop()~=nil and layouts==layoutBefore,
    "reload-to-hover rect invalidation resolves through GetRect instead of a destructive re-layout")
for i=1,100 do event(frame.scripts.OnEnter)end
check(#timers==1,"rapid mouseover changes coalesce instead of creating per-frame polling")
settle();check(hoverCalls==101 and layouts==layoutBefore,"repeated hover keeps cards positioned without repeated native layouts")
combat=true;event(frame.scripts.OnEnter);settle()
check(items[1].frame:GetTop()~=nil and layouts==layoutBefore,"read-only rectangle resolution also works during combat")
combat=false
items[1].frame.top=847;items[2].frame.top=nil;RXP.v2:UpdateGuideWindow();settle()
check(items[2].frame:GetTop()~=nil and layouts==layoutBefore,"one unresolved card is fixed even when another card already has geometry")
local offsetBefore=container.scrollOffset
event(wheel.scripts.OnMouseWheel,-1);settle()
check(container.scrollOffset==offsetBefore and frame.points[1][5]==0,"rectangle resolution leaves native scroll and anchor offsets untouched")
clip.shown=false;invalidateRects();readsBefore=rectReads;RXP.v2:UpdateGuideWindow();settle()
check(rectReads==readsBefore and not clip:IsShown(),"an intentional hidden/folded viewport is not measured or reopened")
clip.shown=true
BaruisaSPFArrivalDB.nativeGuideMigration.undone=true
readsBefore=rectReads;container:SetPoint("TOPRIGHT",clip,"TOPRIGHT",-2,0)
check(rectReads==readsBefore,"unmanaged/native renderer changes are not intercepted")
BaruisaSPFArrivalDB.nativeGuideMigration.undone=nil
frame.points={{"TOPLEFT",clip,"TOPLEFT",2,0},{"TOPRIGHT",clip,"TOPRIGHT",-2,0}}
player.activeStepFrame={};readsBefore=rectReads;container:SetPoint("TOPRIGHT",clip,"TOPRIGHT",-2,0)
check(rectReads==readsBefore,"a recycled/inactive container cannot alter the current player's layout")
player.activeStepFrame=container
frame.points={{"BOTTOMLEFT",clip,"BOTTOMLEFT",0,0}};readsBefore=rectReads
container:SetPoint("BOTTOMRIGHT",clip,"BOTTOMRIGHT",0,0)
check(rectReads==readsBefore,"non-docked/native orientation anchors remain entirely native")
frame.points={{"TOPLEFT",clip,"TOPLEFT",2,0},{"TOPRIGHT",clip,"TOPRIGHT",-2,0}}
items[2].frame.top=nil;items[2].frame.rectError=true;combat=true
RXP.v2:UpdateGuideWindow();settle()
check(items[2].frame.top==nil and #timers==0 and layouts==layoutBefore,"a native rectangle error stays bounded without combat layout writes")
items[2].frame.rectError=nil;RXP.v2:UpdateGuideWindow();settle();combat=false
check(items[2].frame.top~=nil,"later input can resolve a rectangle after a native read failure")
check(container.scrollOffset==61 and frame.parent==clip and RXP.player.name=="Fixture","hover repair preserves guide identity and layout ownership")
-- A resolved frame can be completely above the scrolling viewport while
-- the visible step has lost its anchors. No new guide step arrives here.
function Frame:GetBottom() if self.top then return self.top-self.height end end
local elementLayouts=0
for _,item in ipairs(items)do
    item.frame.GetRect=nil
    function item:LayoutElements()elementLayouts=elementLayouts+1 end
end
now=30;breakCards();items[1].frame.top=950
event(wheel.scripts.OnMouseWheel,1);settle()
check(layouts==layoutBefore+1 and items[2].frame.top,"an offscreen card cannot mask unresolved visible steps")
check(elementLayouts==3,"native element pass follows native container layout")
now=32;breakCards();items[2].frame.top=clip:GetBottom()+1
event(frame.scripts.OnLeave);settle()
check(layouts==layoutBefore+1,"even one pixel of visible card preserves the scroll")
now=34;for _,item in ipairs(items)do item.frame.top=600 end
container:SetPoint("TOPRIGHT",clip,"TOPRIGHT",-2,0)
settle()
check(layouts==layoutBefore+2,"a final dock outside the viewport gets a settled check without hover")
now=36
for _,item in ipairs(items) do item.card=make(item.frame,nil) end
RXP.v2:UpdateActiveStepsFrame();settle()
check(layouts==layoutBefore+3,"positioned outer frames with no resolved card faces are blank")
for _,item in ipairs(items) do item.card=nil end
now=38;breakCards();items[1].frame.top=920;combat=true
event(frame.scripts.OnEnter);settle()
check(layouts==layoutBefore+3,"offscreen recovery defers in combat")
combat=false;events.scripts.OnEvent(nil,"PLAYER_REGEN_ENABLED");settle()
check(layouts==layoutBefore+4 and container.scrollOffset==61 and #timers==0,"recover in place without a timer loop")
now=40
function Frame:GetEffectiveScale()return self.scale or 1 end
for _,item in ipairs(items)do item.frame.scale=2;item.frame.top=425 end
RXP.v2:UpdateGuideWindow();settle()
check(layouts==layoutBefore+4,"same visible area at a different effective scale stays untouched")
now=42
for _,item in ipairs(items)do item.frame.scale=1;item.card=make(item.frame,nil);item.card.shown=false end
RXP.v2:UpdateGuideWindow();settle()
check(layouts==layoutBefore+4,"intentionally hidden card faces stay hidden")
local pressed=true
function IsMouseButtonDown()return pressed end
for _,item in ipairs(items)do item.card=nil end
breakCards();RXP.v2:UpdateActiveStepsFrame();settle()
check(layouts==layoutBefore+4,"no repair between mouse down and the native skip click")
pressed=false;events.scripts.OnEvent(nil,"GLOBAL_MOUSE_UP","LeftButton");settle()
check(layouts==layoutBefore+5,"a genuinely blank viewport recovers after mouse release")
print("Passed "..checks.." active-card layout and native-rect hover checks.")
