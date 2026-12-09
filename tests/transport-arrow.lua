-- Public journey transport-icon regression checks.
local source=assert(arg[1]);local total=0
local setup="NS={};clock=0;reads=0;active=true;provider=false;side='Alliance';hooks=0;made=0;journey={guided=true,index=7,legs={{mode='boat'},{mode='walk'}}};unpack=unpack or table.unpack\nfunction Check(v,why)assert(v,why);Count=(Count or 0)+1 end\nfunction GetTime()return clock end\nfunction UnitFactionGroup()return side end\nDaylightUI={MEDIA='Interface/AddOns/DaylightUI/Media/'}\nNS.ZygorRoutingLeads=function()return provider end\nShortestPathForever={API={Active=function()return active end,Journey=function()reads=reads+1;return journey end}}\nlocal atlases={flightmasterferry={width=32,height=32},taxinode_alliance={width=40,height=20},taxinode_horde={width=20,height=40},taxinode_neutral={width=32,height=32}}\nC_Texture={GetAtlasInfo=function(name)return not missingAtlas and atlases[name]end}\nfunction Region(file)local r={file=file,alpha=.8,shown=true,rotation=.7};function r:GetTexture()return self.file end;function r:SetTexture(f)self.file=f;self.atlas=nil end;function r:SetAtlas(a)self.atlas=a end;function r:SetAlpha(a)self.alpha=a end;function r:GetAlpha()return self.alpha end;function r:Hide()self.shown=false end;function r:Show()self.shown=true end;function r:SetSize(w,h)self.w,self.h=w,h end;function r:SetPoint(...)self.point={...}end;function r:SetVertexColor(...)self.color={...}end;function r:SetRotation(a)self.rotation=a end;function r:SetTexCoord(...)self.coords={...}end;return r end\nfunction Layer()local l={regions={},alpha=.4};function l:IsForbidden()return false end;function l:GetRegions()return unpack(self.regions)end;function l:CreateTexture()made=made+1;local r=Region();self.regions[#self.regions+1]=r;self.newIcon=r;return r end;return l end\nfunction Display()local d={arrival=false,caption='7:15 - 16 yd',alpha=.7,scale=1.3};d.layer=Layer();d.pointer=Region(DaylightUI.MEDIA..'waypoint-arrow.png');d.glow=Region(DaylightUI.MEDIA..'glow.png');d.layer.regions={d.glow,d.pointer};function d:GetChildren()return self.layer end;return d end\nfunction hooksecurefunc(o,k,fn)local old=o[k];o[k]=function(self,...)old(self,...);fn(self,...)end;hooks=hooks+1 end\nD=Display();P={alpha=0,shown=false};function P:IsVisible()return self.shown end;function P:GetEffectiveAlpha()return self.alpha end\nfunction Sync(dt)clock=clock+(dt or .21);NS.SyncTransportArrow(D,P)end\n"
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("Sync();local i=D.layer.newIcon;Check(i.shown and i.atlas=='flightmasterferry','boat symbol');Check(D.pointer.alpha==0 and D.glow.alpha==.8,'pointer alone masked');Check(i.w==36 and i.h==36 and i.rotation==0,'upright icon');Check(D.caption=='7:15 - 16 yd' and D.alpha==.7 and D.scale==1.3 and D.layer.alpha==.4,'native text, opacity and geometry retained')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("journey.legs[1].mode='flight';Sync();local i=D.layer.newIcon;Check(i.atlas=='taxinode_alliance' and i.w==36 and i.h==18,'alliance flight atlas aspect')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("journey.legs[1].mode='flight';side='Horde';Sync();Check(D.layer.newIcon.atlas=='taxinode_horde' and D.layer.newIcon.w==18 and D.layer.newIcon.h==36,'horde flight')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("journey.legs[1].mode='flight';side='Neutral';Sync();Check(D.layer.newIcon.atlas=='taxinode_neutral','neutral flight')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("journey.legs[1].mode='zeppelin';Sync();Check(D.layer.newIcon.file=='Interface\\\\AddOns\\\\ShortestPathForever\\\\media\\\\Zeppelin','zeppelin file reference');Check(D.layer.newIcon.coords[1]==0 and D.layer.newIcon.coords[2]==1,'full image coordinates')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("Sync();D.pointer:SetAlpha(.35);Check(D.pointer.alpha==0,'mask persists while transport active');journey.legs[1].mode='walk';Sync();Check(not D.layer.newIcon.shown and D.pointer.alpha==.35,'native alpha restored')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("journey.legs={{mode='walk'},{mode='boat'}};Sync();Check(made==0 and D.pointer.alpha==.8,'no premature boat symbol')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("Sync();D.arrival=true;Sync(0);Check(not D.layer.newIcon.shown and D.pointer.alpha==.8,'arrival released immediately')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("Sync();P.shown=true;P.alpha=1;P.action='native secure action';Sync(0);Check(not D.layer.newIcon.shown and D.pointer.alpha==.8 and P.action=='native secure action','cast prompt untouched');P.shown=false;Sync();Check(D.layer.newIcon.shown,'transport resumes after prompt')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("Sync();provider=true;Sync(0);Check(not D.layer.newIcon.shown and D.pointer.alpha==.8,'yield immediately to native Zygor')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("Sync();active=false;Sync();Check(not D.layer.newIcon.shown and D.pointer.alpha==.8,'cancel release')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("Sync();ShortestPathForever.API.Journey=function()error('loading')end;Sync();Check(not D.layer.newIcon.shown and D.pointer.alpha==.8,'provider error contained')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("missingAtlas=true;Sync();Check(not D.layer.newIcon.shown and D.pointer.alpha==.8,'no blank arrow if client lacks art')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("D.pointer.file='other skin';Sync();Check(made==0 and hooks==0 and D.pointer.alpha==.8,'no changes to other skin')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("local saved=D.pointer.file;D.pointer.file='missing';Sync();D.pointer.file=saved;Sync();Check(made==1 and D.layer.newIcon.shown,'late skin found');local old=D;D=Display();Sync();Check(old.pointer.alpha==.8 and not old.layer.newIcon.shown and D.layer.newIcon.shown,'new frame takes over cleanly');NS.SyncTransportArrow(nil);Check(D.pointer.alpha==.8 and not D.layer.newIcon.shown,'nil display cleanup')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("Sync();local initial=reads;for i=1,200 do Sync(.001)end;Check(reads<=initial+1 and made==1 and hooks==1,'no per-frame journey copies or duplicate regions')")),env)()
total=total+(env.Count or 0)
end
do
local env=setmetatable({},{__index=_G});env._G=env
setfenv(assert(loadstring(setup.."")),env)()
setfenv(assert(loadfile(source.."/TransportArrow.lua")),env)("BaruisaSPFArrival",env.NS)
setfenv(assert(loadstring("Sync();journey.guided=false;Sync();Check(not D.layer.newIcon.shown,'paused journey');journey.guided=true;journey.legs[1].mode='teleport';Sync();Check(not D.layer.newIcon.shown and D.pointer.alpha==.8,'teleport icon remains native prompt')")),env)()
total=total+(env.Count or 0)
end
print("Passed "..total.." transport icon assertions.")
