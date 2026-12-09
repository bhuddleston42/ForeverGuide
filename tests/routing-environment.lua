NS={}; SlashCmdList={}; timers={}; delayed={}; frames={}; plans={}; aborts=0
combat=false;isDead=false;worldX=0;worldY=0;worldMap=1457
function print(s) output=s end
C_Timer={After=function(delay,fn) table.insert(delay==0 and timers or delayed,fn) end}
function Flush() local n=0;while #timers>0 do local batch=timers;timers={};for _,fn in ipairs(batch) do fn() end;n=n+1;assert(n<30,'unbounded event work') end end
function Advance() local batch=delayed;delayed={};for _,fn in ipairs(batch) do fn() end;Flush() end
function InCombatLockdown() return combat end
function UnitIsDeadOrGhost() return isDead end
function GetTime() return 1 end
function CreateFrame() local f={};function f:RegisterEvent(e) self[e]=true end;function f:SetScript(k,fn) self[k]=fn end;table.insert(frames,f);return f end
function Event(e) for _,f in ipairs(frames) do if f[e] then f.OnEvent(f,e) end end end
function hooksecurefunc(t,k,fn) local old=t[k];t[k]=function(...) local a,b,c,d=old(...);fn(...);return a,b,c,d end end
DaylightUI={RegisterPlugin=function() end,RegisterModule=function(self,name,def) mod=def;def.db={provider='spf'};def.enabled=true;return def end}
ShortestPathForeverDB={zygor=true,restedxp=true,arrow=true}
ShortestPathForever={API={
 Journey=function() return journey end,
 Cancel=function(owner) if journey and journey.owner==owner then cancelled=owner;journey=nil;if subscriber then subscriber() end;return true end end,
 Subscribe=function(fn) subscriber=fn end,
 Navigate=function(owner,m,x,y,title) journey={owner=owner};return true end,
}}
Settings={GetSetting=function(key) local k=key:gsub('ShortestPathForever_','');return {SetValue=function(_,v) ShortestPathForeverDB[k]=v end} end}
HBD={GetPlayerWorldPosition=function() return worldX,worldY,worldMap end,
 GetWorldCoordinatesFromZone=function(_,x,y,m) return x*1000,y*1000,m end,
 GetZoneSize=function() return 1000,1000 end}
function LibStub(name,silent) if name=='HereBeDragons-2.0' then return HBD end end
function UnitPosition() return worldX,worldY,0,worldMap end
C_Map={GetBestMapForUnit=function() return worldMap end,GetMapInfo=function() return {name='Darnassus'} end,
 GetPlayerMapPosition=function() return {GetXY=function() return worldX/1000,worldY/1000 end} end}
element={zone=1457,x=64,y=21,arrow=true,step={active=true,index=71}}
guide={name='Guide'}
RXP={currentGuide=guide,arrowFrame={element=element},activeWaypoints={element},settings={profile={showEnabled=true}},
 UpdateArrowData=function() end,UpdateMap=function() end,UpdateGotoSteps=function() end,SetStep=function() end}
LibRover={nodes={id={}},Abort=function() aborts=aborts+1 end,
 QueueFindPath=function(_,a,b,c,m,x,y,handler,ext) table.insert(plans,{m=m,x=x,y=y,ext=ext}) end,
 BoatLockDisable=function() end}
ZGV={LibRover=LibRover,db={profile={pathfinding=true,mapicons=true},char={pointsetsmanual={}}},Debug=function() end}
local function noop() end
function UIFrame() return {SetText=noop,SetFont=noop,Hide=noop} end
__CLASS={};zone_aliases={};unusedMarkers={};tinsert=table.insert;max=math.max
function wipe(t) for k in pairs(t) do t[k]=nil end end
table.wipe=wipe
function add_default_data(t) local out={};for k,v in pairs(t) do out[k]=v end;return out end
function waypoint_tostring() return 'waypoint' end
PathFoundHandler=function() end
HBDPins={RemoveMinimapIcon=noop,RemoveWorldMapIcon=noop}
Pointer={waypoints={},nummanual=0,SavedPointsLoaded=true,SavePointsStarted=true,
 ArrowFrame={IsVisible=function() return true end,GetAlpha=function() return 1 end},
 Provider={SoilData=noop},Icons={},frame_minimap_functions={OnUpdate=noop},Debug=noop,
 ClearSet=function(self) if self.ArrowFrame.waypoint and self.ArrowFrame.waypoint.type=='route' then self.ArrowFrame.waypoint=nil end end,
 HideArrow=function(self) self.ArrowFrame.waypoint=nil end,
 ShowArrow=function(self,way) self.ArrowFrame.waypoint=way end,
 GetMapMarker=function(self,m,x,y,data)
   local w={m=m,x=x,y=y,type=data.type,SetIcon=noop,
     frame_minimap=UIFrame(),frame_minimapfar=UIFrame(),frame_worldmap=UIFrame(),frame_taximap=UIFrame()}
   w.frame_worldmap.label=UIFrame();__CLASS[w]='Waypoint';return w
 end}
ZGV.Pointer=Pointer


function Pointer:SetWaypoint(m,x,y,data,arrow)
 if data.cleartype then self:ClearWaypoints(data.type) end
 local w=self:GetMapMarker(m,x,y,data);w.title=data.title
 table.insert(self.waypoints,w);self.nummanual=self.nummanual+1
 table.insert(ZGV.db.char.pointsetsmanual,{m=m,x=x,y=y,title=data.title})
 if arrow~=false then self.DestinationWaypoint=w;self:ShowArrow(w) end
 if data.findpath then self:FindTravelPath(w) end
 return w
end
function Pointer:FindTravelPath(w)
 self.DestinationWaypoint=w;LibRover:Abort('new route','quiet')
 LibRover:QueueFindPath(0,0,0,w.m,w.x,w.y,PathFoundHandler,{waypoint=w})
end
function Pointer:RemoveWaypoint(w)
 for i,v in ipairs(self.waypoints) do if v==w then
  if self.DestinationWaypoint==w then self.DestinationWaypoint=nil;self:HideArrow();self:ClearSet('route') end
  for j,saved in ipairs(ZGV.db.char.pointsetsmanual) do if saved.m==w.m and saved.x==w.x and saved.y==w.y then table.remove(ZGV.db.char.pointsetsmanual,j);break end end
  table.remove(self.waypoints,i);self.nummanual=self.nummanual-1;wipe(w);return
 end end
end
function Pointer:ClearWaypoints(kind)
 for i=#self.waypoints,1,-1 do local w=self.waypoints[i];if w.type==kind then self:RemoveWaypoint(w) end end
end
