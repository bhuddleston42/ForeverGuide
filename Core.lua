local adapter = select(2, ...)
if adapter and (adapter.skip or adapter.daylight) then return end
local ADDON, G = ...
_G.ForeverGuide = G
G.version=G.version or "0.6.0"
local watcher=CreateFrame("Frame")
local elapsed,readElapsed=0,0
local setup,subscribed=false,false
local overrides={arrow=false,compass=false,restedxp=true,restedxpHideArrow=true,journey=true,guideStops=true,arrowDirect=false}
local conflicts={"EUI-RestedXP","BeautifulRestedXP","BeautifulRestedXP_Skin","EUI_RestedXP_Skin"}
local arrowAlpha

function G.Print(text) print("|cff0dd29fGuide Steward:|r "..text) end
local function Loaded(name)
    local fn=C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return fn and fn(name)
end
function G.Conflict()
    for _,name in ipairs(conflicts) do if Loaded(name) then return name end end
end

function G.ConfigureSPF()
    local db=_G.ShortestPathForeverDB
    if type(db)~="table" then return false end
    G.char.spfBackup=G.char.spfBackup or {}
    for key,value in pairs(overrides) do
        if not G.char.spfBackup[key] then G.char.spfBackup[key]={present=db[key]~=nil,value=db[key]} end
        db[key]=value
    end
    return true
end

function G.RestoreSPF()
    local db=_G.ShortestPathForeverDB
    if type(db)=="table" then
        for key,saved in pairs(G.char.spfBackup or {}) do
            -- Preserve settings the user changed independently while we were active.
            if db[key]==overrides[key] then
                if saved.present then db[key]=saved.value else db[key]=nil end
            end
        end
    end
    G.char.spfBackup=nil
end

local function HideRXPArrow(hide)
    local rxp=G.GetRXP()
    local frame=rxp and rxp.arrowFrame
    if not frame then return end
    if hide then
        if not arrowAlpha then arrowAlpha={frame=frame,value=frame:GetAlpha()} end
        frame:SetAlpha(0)
    elseif arrowAlpha then
        arrowAlpha.frame:SetAlpha(arrowAlpha.value)
        arrowAlpha=nil
    end
end

function G.Read()
    if not G.api then return end
    local docked = G.nativeDaylight and G.SyncGuideDock()
    if G.SyncDaylightTracker then G.SyncDaylightTracker(not G.trackerDisabled) end
    local journey,reason=G.api.Journey()
    local guidance,why=G.api.Guidance()
    G.snapshot=G.Model.Snapshot(journey,guidance,reason or why)
    G.snapshot.step, G.snapshot.target, G.snapshot.wholeStep = G.RoutedStep(journey)
    if G.snapshot.owner=="Guide Steward" and G.snapshot.step then G.snapshot.owner="RestedXP" end
    local route = G.snapshot
    if route.state == "arrived" and route.owner == "RestedXP" and route.target then
        -- SPF also reports "paused" when a journey has no active guidance.
        -- Use a direct bearing to the same goal if we are still outside it.
        local goal = G.Model.World(journey.goal)
        local x,y,_,map = UnitPosition("player")
        local radius = route.target.radius
        if not G.Model.Finite(radius) or radius < 10 then radius = 10 end
        if goal and map == goal.map and G.Model.Finite(x) and G.Model.Finite(y)
            and (x-goal.x)^2 + (y-goal.y)^2 > radius^2 then
            route.state, route.point, route.suffix = "direct", goal, 0
        end
    end
    local zygor = G.RoutingProvider() == "zygor"
    local following = G.ZygorRoutingLeads()
    if docked and journey and (journey.owner=="RestedXP" or journey.owner=="Zygor") then
        -- A hidden guide can still have a live SPF waypoint during handoff.
        G.snapshot = {state="none"}
    elseif following and not (G.nativeDaylight and journey) then
        G.snapshot = {state="none"}
    end
    if G.nativeDaylight then
        local rxp = G.GetRXP()
        local z = ZGV or ZygorGuidesViewer
        local za = z and z.Pointer and z.Pointer.ArrowFrame
        local travel = G.snapshot.state~="none" and not (route.state=="arrived" and route.owner=="RestedXP")
        local hideRXP = docked or travel or following or G.RoutingProvider()=="spf"
        local hideZ = travel or (not docked and not following and ZygorForDaylight
            and rxp and rxp.arrowFrame and rxp.arrowFrame:IsVisible() and not hideRXP)
        G.NativeArrowMasks(hideRXP and rxp and rxp.arrowFrame, hideZ and za and za.waypoint and za)
    elseif G.RoutingProvider()=="rxp" and not journey then
        G.snapshot={state="none"}
        HideRXPArrow(false)
    else
        HideRXPArrow(not zygor or following or journey~=nil)
    end
    G.Render(G.snapshot)
    G.RefreshGuideView()
end

function G.Start()
    if setup or not G.db or not G.db.enabled then return end
    local conflict=G.Conflict()
    if conflict then
        if not G.warned then G.Print("Disable "..conflict.." and reload to use the replacement. No settings were changed.");G.warned=true end
        return
    end
    local api=_G.ShortestPathForever and _G.ShortestPathForever.API
    if type(api)~="table" or type(api.Journey)~="function" or type(api.Guidance)~="function" then return end
    G.api=api
    -- Daylight can be running Zygor on its own. Respect a closed RXP
    -- window and never change its profile just to register the tracker.
    if not G.nativeDaylight and not G.PrepareRXP() then return end
    G.RecoverGuideAnchor()
    if not G.ConfigureSPF() then return end
    if not G.views.navigation then G.CreateViews() end
    if not G.nativeDaylight then
        if G.db.theme then
            if not G.ApplyTheme() then return end
        else
            G.RestoreTheme()
        end
    end
    setup=true
    G.StartRouting()
    if not subscribed and type(api.Subscribe)=="function" then
        api.Subscribe(function() if setup then G.Read() end end)
        subscribed=true
    end
    local journey,reason=api.Journey()
    if not (G.nativeDaylight and G.SyncGuideDock()) and not journey and reason~="loading" and (not G.db.provider or G.db.provider=="spf") and type(api.ResumeRestedXP)=="function" then api.ResumeRestedXP() end
    G.Read()
end

local function Stop()
    setup=false
    G.StopRouting()
    if G.SyncDaylightTracker then G.SyncDaylightTracker(false) end
    if G.NativeArrowMasks then G.NativeArrowMasks() end
    G.moving=false
    HideRXPArrow(false)
    if not G.nativeDaylight then G.RestoreTheme();G.RestoreRXP() end
    G.RestoreSPF()
    for _,frame in pairs(G.views) do frame:Hide() end
    G.UpdateBroker()
end

local options, themeCheckbox, themeChoices
local providerNames={spf="SPF",zygor="Zygor",rxp="RestedXP"}
function G.RefreshProviderLabel()
    if options then options.TitleText:SetText("Guide Steward · "..providerNames[G.RoutingProvider()]) end
end
local function RefreshThemeOptions()
    if not themeCheckbox then return end
    themeCheckbox:SetChecked(G.db.theme)
    for mode, choice in pairs(themeChoices) do
        choice:SetChecked((G.db.themeStyle or "guide")==mode)
    end
end

local function Options()
    if not options then
        options=CreateFrame("Frame","ForeverGuideOptions",UIParent,"BasicFrameTemplateWithInset")
        options:SetSize(350,518);options:SetPoint("CENTER");options:SetFrameStrata("DIALOG")
        local function Button(label,y,fn)
            local b=CreateFrame("Button",nil,options,"UIPanelButtonTemplate")
            b:SetSize(300,26);b:SetPoint("TOP",0,y);b:SetText(label);b:SetScript("OnClick",fn)
        end
        Button("Move displays",-40,function() G.Command("move"); options:Hide() end)
        Button("Use RestedXP arrow",-76,function() G.Command("resume") end)
        Button("Toggle yards / metres",-112,function() G.db.metres=not G.db.metres;G.Read() end)
        if G.nativeDaylight then
            Button("Route to current RestedXP step",-148,function() G.RouteToCurrentStep() end)
            Button("Guide routing",-184,function()
                if DaylightUI.API and DaylightUI.API.OpenOptions then
                    options:Hide()
                    DaylightUI.API.OpenOptions("plugin:"..ADDON)
                end
            end)
        else
            themeCheckbox=CreateFrame("CheckButton","ForeverGuideThemeCheckbox",options,"UICheckButtonTemplate")
            themeCheckbox:SetPoint("TOPLEFT",25,-148)
            local label=themeCheckbox:CreateFontString(nil,"ARTWORK","GameFontNormal")
            label:SetPoint("LEFT",themeCheckbox,"RIGHT",2,0)
            label:SetText("Theme")
            themeCheckbox:SetScript("OnClick",function(self)
                G.db.theme=not not self:GetChecked()
                if G.db.theme then G.ApplyTheme() else G.RestoreTheme() end
                RefreshThemeOptions()
            end)
            themeChoices={}
            local function ThemeChoice(mode, name, text, x)
                local choice=CreateFrame("CheckButton",name,options,"UIRadioButtonTemplate")
                choice:SetPoint("TOPLEFT",x,-182)
                local caption=choice:CreateFontString(nil,"ARTWORK","GameFontNormal")
                caption:SetPoint("LEFT",choice,"RIGHT",4,0)
                caption:SetText(text)
                choice:SetScript("OnClick",function()
                    G.db.themeStyle=mode
                    G.db.theme=true
                    G.ApplyTheme()
                    RefreshThemeOptions()
                end)
                themeChoices[mode]=choice
            end
            ThemeChoice("guide","ForeverGuideClassicThemeChoice","Guide Steward",42)
            ThemeChoice("native","ForeverGuideNativeThemeChoice","WoW Forever Native",161)
        end
        Button("Reset display positions",-220,function() G.ResetPositions() end)
        Button("Print navigation status",-256,function() G.Command("status") end)
        Button("Toggle compact guide instructions",-292,function() G.Command("compact") end)
        Button(ZygorForDaylight and "Show guide window" or "Show RXP window",-328,function() G.Command("guide") end)
        Button("Follow guide with SPF",-364,function() G.RoutingCommand("spf") end)
        Button("Follow guide with Zygor",-400,function() G.RoutingCommand("zygor") end)
        local label=options:CreateFontString(nil,"ARTWORK","GameFontNormal")
        label:SetPoint("TOPLEFT",26,-441)
        local slider=CreateFrame("Slider",nil,options,"OptionsSliderTemplate")
        slider:SetPoint("TOPLEFT",26,-466)
        slider:SetWidth(219)
        slider:SetMinMaxValues(1,50)
        slider:SetValueStep(1)
        slider:SetObeyStepOnDrag(true)
        if slider.Low then slider.Low:SetText("1") end
        if slider.High then slider.High:SetText("50") end
        slider.tooltipText="Distance for this character’s /fd searches only. Default 3 yards."
        local updating=false
        function G.RefreshSearchRadius()
            local yards=G.SearchRadius()
            updating=true
            slider:SetValue(yards)
            updating=false
            label:SetText(("Search arrival distance   %d yd"):format(yards))
        end
        slider:SetScript("OnValueChanged",function(_,value)
            if updating then return end
            local yards=math.floor(value+.5)
            if G.SetSearchRadius(yards) then label:SetText(("Search arrival distance   %d yd"):format(yards)) end
        end)
        local reset=CreateFrame("Button",nil,options,"UIPanelButtonTemplate")
        reset:SetSize(70,24)
        reset:SetPoint("TOPRIGHT",-25,-462)
        reset:SetText("Reset")
        reset:SetScript("OnClick",function() G.SetSearchRadius(3) G.RefreshSearchRadius() end)
        options.radiusSlider,options.radiusReset=slider,reset
        if G.ShowProfiles then
            options:SetHeight(556)
            Button("Profiles",-511,G.ShowProfiles)
            if not G.nativeDaylight and ZygorForDaylight and ZygorForDaylight.Option then
                options:SetHeight(592)
                Button("Embedded guide settings",-547,function()
                    options:Hide()
                    DaylightUI.API.OpenOptions("plugin:ZygorForDaylight")
                end)
            end
            G.RefreshProfileOptions=function()
                RefreshThemeOptions()
                G.RefreshSearchRadius()
            end
        end
    end
    G.RefreshProviderLabel()
    RefreshThemeOptions()
    G.RefreshSearchRadius()
    options:Show()
end

function G.Command(message)
    local cmd=(message or ""):lower():match("^%s*(%S*)")
    if cmd=="routing" or cmd=="find" then
        return SlashCmdList.DAYLIGHTGUIDEFIND(cmd=="find" and message:gsub("^%s*%S+%s*","") or message)
    end
    if cmd=="off" and InCombatLockdown() then G.Print("Disable after combat.");return end
    if cmd=="off" then G.db.enabled=false;Stop();G.Print("Disabled; previous settings restored. Reload to refresh SPF's native display.");return end
    if cmd=="on" then G.db.enabled=true;G.Start();return end
    if cmd=="status" then
        local s=G.snapshot or {}
        G.Print("v"..G.version.." · "..(setup and "active" or "inactive").." · "..(G.Conflict() or "no competing display").." · "..(s.owner or "no owner").." · "..(s.title or s.state or "no journey").." · guide lines "..(G.guideLineCount or 0))
        return
    end
    if not setup then G.Print("Not active. Disable competing RXP skins, enable Guide Steward, then reload.");return end
    if cmd=="move" or cmd=="prompt" then G.Move()
    elseif cmd=="guide" then
        if ZygorForDaylight and ZygorForDaylight.Open and ZygorForDaylight.Open() then return end
        if not G.ShowNativeGuide() then G.Print("The RestedXP window is not available yet.") end
    elseif cmd=="compact" then
        G.db.compactGuide=not G.db.compactGuide
        G.RefreshGuideView()
    elseif cmd=="reset" then G.ResetPositions()
    elseif cmd=="resume" then
        return G.RoutingCommand("resume")
    else Options() end
end
SLASH_FOREVERGUIDE1="/fguide"
SlashCmdList.FOREVERGUIDE=G.Command
-- Compatibility for the mover we previously patched into SPF. Our named
-- prompt keeps its own anchor; no SPF source modification is needed.
SLASH_FOREVERGUIDEPROMPT1="/fghearthmove"
SlashCmdList.FOREVERGUIDEPROMPT=function() G.Command("move") end

watcher:SetScript("OnEvent",function(_,event,name)
    if event=="ADDON_LOADED" and name==ADDON then
        ForeverGuideDB=type(ForeverGuideDB)=="table" and ForeverGuideDB or {}
        ForeverGuideCharDB=type(ForeverGuideCharDB)=="table" and ForeverGuideCharDB or {}
        G.char=ForeverGuideCharDB
        if not G.char.preferences then
            G.char.preferences={}
            for _,key in ipairs({"enabled","theme","themeStyle","metres","compactGuide"}) do
                G.char.preferences[key]=ForeverGuideDB[key]
            end
            if G.host=="ForeverForge" then G.char.preferences.themeStyle="guide" end
        end
        G.db=G.char.preferences
        if G.db.provider~="zygor" and not (G.nativeDaylight and G.db.provider=="rxp") then G.db.provider="spf" end
        if G.db.enabled==nil then G.db.enabled=true end
        if G.db.theme==nil then G.db.theme=true end
        if G.db.compactGuide==nil then G.db.compactGuide=not G.nativeDaylight end
        G.RegisterBroker()
        -- Configure before SPF's deferred initialization builds any frames.
        if G.db.enabled and not G.Conflict() then G.ConfigureSPF() end
    elseif event=="PLAYER_LOGOUT" then
        if G.NativeArrowMasks then G.NativeArrowMasks() end
        if setup and not G.nativeDaylight then G.RestoreTheme(true);G.RestoreRXP() end
        G.RestoreSPF()
    elseif event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        G.Start()
        if setup and event=="PLAYER_ENTERING_WORLD" then G.RecoverGuideAnchor() end
        if setup then G.Read() end
        if event=="PLAYER_REGEN_ENABLED" then G.RefreshNativeWindowLayout() end
    end
end)
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_LOGOUT"}) do watcher:RegisterEvent(event) end
watcher:SetScript("OnUpdate",function(_,dt)
    elapsed,readElapsed=elapsed+dt,readElapsed+dt
    if not setup then
        if readElapsed>=1 then readElapsed=0;G.Start() end
        return
    end
    if readElapsed>=.25 then readElapsed=0;G.Read() end
    if elapsed>=.05 then elapsed=0;G.Render(G.snapshot) end
end)
