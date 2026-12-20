local adapter = select(2, ...)
if adapter and (adapter.skip or (adapter.standalone and not adapter.nativeDaylight)) then return end

local function number(n)
    return not (issecretvalue and issecretvalue(n)) and type(n) == "number"
        and n == n and math.abs(n) < math.huge
end

local function plain(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

-- Each guide can be masked independently. Keep the latest alpha requested
-- by the addon and restore its original mouse behavior on handoff.
local function newMask()
    local hiddenArrow, restoreAlpha, mouseClicks, mouseMotion, mouseEnabled
    local painting = false
    local arrowFrames = setmetatable({}, { __mode = "k" })
    local function releaseMouse(arrow)
        if arrow and mouseEnabled ~= nil then
            if mouseClicks ~= nil and mouseMotion ~= nil then
                arrow:SetMouseClickEnabled(mouseClicks)
                arrow:SetMouseMotionEnabled(mouseMotion)
            else
                arrow:EnableMouse(mouseEnabled)
            end
        end
        mouseClicks, mouseMotion, mouseEnabled = nil, nil, nil
    end

    local function releaseArrow()
        if not hiddenArrow then return end
        local arrow, alpha = hiddenArrow, restoreAlpha
        hiddenArrow, restoreAlpha = nil, nil
        if arrow and number(alpha) then
            painting = true
            arrow:SetAlpha(alpha)
            painting = false
        end
        releaseMouse(arrow)
    end

    local function paintHidden()
        if not hiddenArrow then return end
        painting = true
        hiddenArrow:SetAlpha(0)
        painting = false
    end

    local function mask(arrow, native)
        if type(arrow) ~= "table" or type(arrow.SetAlpha) ~= "function"
            or type(arrow.GetAlpha) ~= "function" or type(hooksecurefunc) ~= "function" then
            releaseArrow()
            return
        end
        if hiddenArrow ~= arrow then
            releaseArrow()
            local alpha = arrow:GetAlpha()
            if not number(alpha) then return end
            if not arrowFrames[arrow] then
                hooksecurefunc(arrow, "SetAlpha", function(self, requested)
                    if painting or hiddenArrow ~= self then return end
                    if number(requested) then restoreAlpha = requested end
                    paintHidden()
                end)
                arrowFrames[arrow] = true
            end
            hiddenArrow, restoreAlpha = arrow, alpha
        end
        -- These frames now overlap. An invisible mover must pass the mouse
        -- through to the visible travel icon's tooltip and secure click button.
        if native and mouseEnabled == nil and arrow.IsMouseEnabled and arrow.EnableMouse
            and not (arrow.IsProtected and arrow:IsProtected()) then
            mouseEnabled = arrow:IsMouseEnabled()
            if arrow.IsMouseClickEnabled and arrow.IsMouseMotionEnabled
                and arrow.SetMouseClickEnabled and arrow.SetMouseMotionEnabled then
                mouseClicks, mouseMotion = arrow:IsMouseClickEnabled(), arrow:IsMouseMotionEnabled()
            end
            if mouseEnabled or mouseClicks or mouseMotion then arrow:EnableMouse(false) end
        elseif not native and mouseEnabled ~= nil then
            releaseMouse(arrow)
        end
        local current = plain(arrow:GetAlpha())
        if current and current ~= 0 then paintHidden() end
    end

    return {mask=mask, release=releaseArrow, active=function() return hiddenArrow ~= nil end}
end

local rxpMask, zygorMask = newMask(), newMask()
-- The built-in Daylight display renders SPF itself. Share the reversible
-- guide masks without installing the external plugin's navigation hooks.
if adapter and adapter.nativeDaylight then
    function adapter.NativeArrowMasks(rxp, zygor)
        if rxp then rxpMask.mask(rxp,true) else rxpMask.release() end
        if zygor then zygorMask.mask(zygor,true) else zygorMask.release() end
    end
    return
end
-- Arrival limits and single-arrow ownership through SPF's public route API.
local ADDON, ns = ...
ns = ns or {}
local POINT, AREA = 1, 15
local REVISION = 2
local ready, wrapper, wrappedAPI
local syncArrows, watchArrows
local attempts = 0
local frame = CreateFrame("Frame")

-- SPF stores these two settings account-wide. Forever Guide changes both for
-- its own display on other characters. Borrow them for this Daylight session.
local previousNavigation
local function setNavigation(key, value)
    local spf = ShortestPathForeverDB
    if not spf or spf[key] == value then return end
    local setting = Settings and Settings.GetSetting and Settings.GetSetting("ShortestPathForever_" .. key)
    if setting then setting:SetValue(value) else spf[key] = value end
end

local function loadNavigation()
    local spf = ShortestPathForeverDB
    if previousNavigation or type(spf) ~= "table" or not RXP then return end
    local saved = BaruisaSPFArrivalDB.navigation
    if type(saved) ~= "table" then saved = {} end
    previousNavigation = { arrow = spf.arrow, restedxp = spf.restedxp }
    setNavigation("restedxp", saved.restedxp == true)
    setNavigation("arrow", saved.arrow ~= false)
end

local function saveNavigation()
    if not previousNavigation then return end
    local spf = ShortestPathForeverDB
    local restedxp = ns.RoutingSavedNavigation and ns.RoutingSavedNavigation("restedxp", spf.restedxp)
    if not ns.RoutingSavedNavigation then restedxp = spf.restedxp end
    BaruisaSPFArrivalDB.navigation = { arrow = spf.arrow, restedxp = restedxp }
    -- Only restore the shared data at logout. Starting routes here would
    -- cause the departing character to save a route owned by the other UI.
    spf.arrow, spf.restedxp = previousNavigation.arrow, previousNavigation.restedxp
    previousNavigation = nil
end

local function copy(t)
    local result = {}
    for k, v in pairs(t) do result[k] = v end
    return result
end

local function cap(radius, limit)
    if radius == nil then return limit end
    if not number(radius) or radius < 0 then return radius end
    return math.min(radius, limit)
end

local function limitStop(stop)
    if type(stop) ~= "table" or stop.hold ~= true then return stop end
    local db = BaruisaSPFArrivalDB
    -- Daylight SPF describes farming regions with shapes or a broad objective radius.
    -- A single NPC/object objective has the same close-range policy as a turn-in.
    local area = type(stop.shapes) == "table" and next(stop.shapes) ~= nil
        or (stop.kind == "objective" and number(stop.radius) and stop.radius > 15)
    local radius = cap(stop.radius, area and db.area or db.point)
    local result = radius ~= stop.radius and copy(stop) or nil
    if result then result.radius = radius end
    if type(stop.shapes) == "table" then
        local shapes
        for k, shape in pairs(stop.shapes) do
            if type(shape) == "table" then
                local r = cap(shape.radius, db.area)
                -- Leave malformed entries for SPF's validator, rather than repairing them.
                if shape.radius ~= nil and r ~= shape.radius then
                    shapes = shapes or copy(stop.shapes)
                    shapes[k] = copy(shape)
                    shapes[k].radius = r
                end
            end
        end
        if shapes then
            result = result or copy(stop)
            result.shapes = shapes
        end
    end
    return result or stop
end

local function limitStops(owner, stops)
    if not ready or not BaruisaSPFArrivalDB.enabled then return stops end
    if issecretvalue and issecretvalue(owner) then return stops end
    if owner ~= "DaylightUI SPF" and owner ~= "DaylightUI SPF Guide" then return stops end
    if type(stops) ~= "table" then return stops end
    local result
    for k, stop in pairs(stops) do
        local replacement = limitStop(stop)
        if replacement ~= stop then
            result = result or copy(stops)
            result[k] = replacement
        end
    end
    return result or stops
end

local function hook()
    local api = ShortestPathForever and ShortestPathForever.API
    if not api or type(api.NavigateRoute) ~= "function" then return false end
    if api == wrappedAPI and api.NavigateRoute == wrapper then
        if watchArrows then watchArrows(api) end
        return true
    end
    local original = api.NavigateRoute
    wrapper = function(owner, stops, ...)
        return original(owner, limitStops(owner, stops), ...)
    end
    api.NavigateRoute = wrapper
    wrappedAPI = api
    if watchArrows then watchArrows(api) end
    return true
end

local function say(message)
    print("|cff66ccffSPF Arrival|r: " .. message)
end

-- Daylight reads followQuest during its Login callback and resumes it two seconds later.
-- Apply the per-character preference before Daylight can capture that quest.
local function enableNative(automatic)
    local db, bridge = BaruisaSPFArrivalDB, DaylightUI_SPFCharDB
    if not RXP or type(db) ~= "table" then return end
    if automatic and db.nativeGuideMigration then
        if not db.nativeGuideMigration.undone and ns.ApplyNativeGuideWindow then ns.ApplyNativeGuideWindow(false) end
        return
    end
    if type(bridge) ~= "table" then
        bridge = {}
        DaylightUI_SPFCharDB = bridge
    end
    db.navigation = type(db.navigation) == "table" and db.navigation or {}
    local nav = db.navigation
    local old = db.nativeGuideMigration
    local migrating = not old or old.undone
    if migrating then
        old = { paused = bridge.rxpPaused, arrow = nav.arrow, restedxp = nav.restedxp }
        db.nativeGuideMigration = old
        if not bridge.rxpPaused then
            -- Daylight uses the same saved slot for the guide and a manually
            -- followed quest. Snapshot it once before Pause can clear it.
            old.followQuest = bridge.followQuest
            bridge.followQuest = nil
        end
    end
    nav.restedxp, nav.arrow = false, true
    if previousNavigation then
        setNavigation("restedxp", false)
        setNavigation("arrow", true)
    end
    if not automatic and SlashCmdList.DAYLIGHTUISPF then
        SlashCmdList.DAYLIGHTUISPF("pause")
        -- An adopted quest follow can outlive the guide driver. Only its
        -- own route may end here. Explicit /path destinations have another owner.
        local api = ShortestPathForever and ShortestPathForever.API
        if migrating and old.followQuest and api and api.CurrentStop and api.Cancel
            and api.CurrentStop("DaylightUI SPF") then api.Cancel("DaylightUI SPF") end
    end
    bridge.rxpPaused = true
    if ns.ApplyNativeGuideWindow then ns.ApplyNativeGuideWindow(not automatic) end
    return true
end

local function undoNative()
    local db = BaruisaSPFArrivalDB
    local old, bridge = db.nativeGuideMigration, DaylightUI_SPFCharDB
    if not old or old.undone or type(bridge) ~= "table" then return false end
    old.undone = true
    if ns.RestoreGuideWindow then ns.RestoreGuideWindow() end
    bridge.rxpPaused = old.paused
    if old.followQuest and not bridge.followQuest then bridge.followQuest = old.followQuest end
    db.navigation.arrow, db.navigation.restedxp = old.arrow, old.restedxp
    if previousNavigation then
        setNavigation("restedxp", old.restedxp == true)
        setNavigation("arrow", old.arrow ~= false)
    end
    return true
end

-- The Daylight bridge can release RXP's arrow during a vendor/quest transition
-- while its quest journey still leads. Keep that native arrow transparent until
-- SPF yields. Use a separate alpha layer so the bridge retains ownership of its
-- texture/text visibility. Do not change guide progress or either destination.
local rxpTables = setmetatable({}, { __mode = "k" })
local subscriptions = setmetatable({}, { __mode = "k" })

local suppressedAPI
local function deferSPF(api)
    if suppressedAPI == api then return end
    local old = suppressedAPI
    suppressedAPI = api
    if old then old.SetArrowShown(ADDON, true) end
    if api and not api.SetArrowShown(ADDON, false) then suppressedAPI = nil end
end

function ns.ReleaseGuideArrows()
    deferSPF(nil)
    zygorMask.release()
    rxpMask.release()
end

-- The route owner and guide pause state do not tell us which arrow is on
-- screen (for example a /spfnear detour, or Daylight's in-combat fallback).
local display, castPrompt, childCount
local function findDisplays()
    if castPrompt then return end
    local count = UIParent:GetNumChildren()
    if count == childCount then return end
    childCount = count
    local children = { UIParent:GetChildren() }
    if not display then
        for _, f in ipairs(children) do
            if not f:IsForbidden() and rawget(f, "Arrow") and rawget(f, "Icon")
                and rawget(f, "Distance") and rawget(f, "ArrivalTitle")
                and rawget(f, "ArrivalLines") and rawget(f, "MoverHint") then
                display = f
                break
            end
        end
    end
    if not display then return end
    -- SPF creates the Hearthstone/teleport prompt on first use. It is a
    -- sibling of the direction arrow, anchored to it even while that arrow hides.
    for _, f in ipairs(children) do
        if not f:IsForbidden() and rawget(f, "Icon") and rawget(f, "Action") and not rawget(f, "Distance") then
            local ok, _, anchor = pcall(f.GetPoint, f, 1)
            if ok and plain(anchor) == display then
                castPrompt = f
                return
            end
        end
    end
end

local function visible(f)
    if not f or not f:IsVisible() then return false end
    local alpha = plain(f:GetEffectiveAlpha())
    return number(alpha) and alpha > 0
end

-- Daylight fades its arrow and transport prompt over 0.25s. Mask only that
-- handoff after a real display was seen; a stalled route cannot blank RXP.
local HANDOFF = 0.30
local detour, lastDisplay, scanDisplays = false, nil, true
local releaseBy
local function nativeGuideActive()
    local db, bridge = BaruisaSPFArrivalDB, DaylightUI_SPFCharDB
    return db and db.nativeGuideMigration and not db.nativeGuideMigration.undone
        and bridge and bridge.rxpPaused and ShortestPathForeverDB
        and ShortestPathForeverDB.restedxp == false
end

-- These SPF journeys follow a guide. All other owners, including manual
-- destinations and Guide Steward searches, keep priority while visible.
local function followsGuide(api)
    if not (api and api.SetArrowShown and api.CurrentStop) then return false end
    return api.CurrentStop("Guide Steward") or api.CurrentStop("RestedXP")
        or api.CurrentStop("DaylightUI SPF Guide") or api.CurrentStop("Zygor")
end

local guideJourney
local function readDetour(api)
    guideJourney = followsGuide(api)
    local native = nativeGuideActive() and ShortestPathForeverDB.arrow ~= false
    local was = detour
    detour, scanDisplays = false, true
    if native and type(api.Active) == "function" and type(api.Guidance) == "function" then
        local ok, active = pcall(api.Active)
        if ok then
            scanDisplays = active or UnitIsDeadOrGhost("player")
            if active then
                local hasAnswer, point, reason = pcall(api.Guidance)
                detour = hasAnswer and (point ~= nil or reason == "cast" or (was and reason == "loading"))
            end
        end
    end
    if not detour then lastDisplay = nil end
    if scanDisplays then
        releaseBy = nil
    elseif rxpMask.active() and not releaseBy then
        releaseBy = GetTime() + HANDOFF
    end
end

local function spfLeads()
    if not ready or not UIParent then return false end
    if not scanDisplays and (not rxpMask.active() or not releaseBy or GetTime() >= releaseBy) then return false end
    if visible(display) or visible(castPrompt) then
        lastDisplay = detour and GetTime() or nil
        return true
    end
    return lastDisplay ~= nil and GetTime() - lastDisplay < HANDOFF
end

syncArrows = function()
    local rxp = RXP
    local arrow = type(rxp) == "table" and rxp.arrowFrame
    local native = arrow and nativeGuideActive()
    local dock = ns.SyncGuideDock and ns.SyncGuideDock()
    local z = ZGV or ZygorGuidesViewer
    local za = z and z.Pointer and z.Pointer.ArrowFrame
    local hasPoint = za and za.waypoint and za.IsVisible and za:IsVisible()
    if (arrow or hasPoint) and ready and UIParent and (native or scanDisplays or rxpMask.active()) then findDisplays() end
    local moving = native and display and display.IsMouseEnabled and display:IsMouseEnabled() and visible(display)
    if moving then releaseBy = GetTime() + HANDOFF end
    local api = ShortestPathForever and ShortestPathForever.API
    local preferZygor = dock and hasPoint and not moving and not UnitIsDeadOrGhost("player")
        and not visible(castPrompt) and guideJourney
    if preferZygor then zygorMask.release() end
    deferSPF(preferZygor and visible(za) and api or nil)
    local travel = moving or (not suppressedAPI and spfLeads())
    if not travel and zygorMask.active() and (dock or ns.RoutingProvider and ns.RoutingProvider() == "zygor") then
        zygorMask.release()
    end
    local routed = ns.ZygorRoutingLeads and ns.ZygorRoutingLeads()
    local leads = arrow and (travel or dock or routed)
    if ns.SyncArrowPosition then ns.SyncArrowPosition(display, castPrompt, native and arrow or nil) end
    if ns.SyncTransportArrow then ns.SyncTransportArrow(display, castPrompt) end
    if ns.SetNativeArrowStyle then ns.SetNativeArrowStyle(native and not leads or false) end
    if leads then rxpMask.mask(arrow, native) else rxpMask.release() end
    -- Keep Zygor's waypoint and path intact. HideArrow would discard both.
    if hasPoint and (travel or (not dock and not routed and ZygorForDaylight
        and ns.RoutingProvider and ns.RoutingProvider() ~= "zygor"
        and arrow and arrow.GetEffectiveAlpha and visible(arrow) and not UnitIsDeadOrGhost("player"))) then
        zygorMask.mask(za, true)
    else
        zygorMask.release()
    end
end

watchArrows = function(api)
    if type(api.Subscribe) == "function" and not subscriptions[api] then
        local ok = pcall(api.Subscribe, function()
            readDetour(api)
            syncArrows()
        end)
        if ok then subscriptions[api] = true end
    end
    local rxp = RXP
    if type(rxp) == "table" and type(hooksecurefunc) == "function" and not rxpTables[rxp] then
        rxpTables[rxp] = true
        for _, method in ipairs({ "UpdateGotoSteps", "UpdateMap", "SetStep" }) do
            if type(rxp[method]) == "function" then hooksecurefunc(rxp, method, syncArrows) end
        end
    end
    readDetour(api)
    syncArrows()
end

local function retry()
    if hook() then return end
    attempts = attempts + 1
    if attempts < 200 then
        C_Timer.After(0.1, retry)
    else
        say("SPF's route API is not ready. /spfarrival status can retry.")
    end
end

local function start()
    if ready then return end
    local db = type(BaruisaSPFArrivalDB) == "table" and BaruisaSPFArrivalDB or {}
    BaruisaSPFArrivalDB = db
    if db.revision ~= REVISION then
        if db.point == 5 then db.point = POINT end
        db.revision = REVISION
    end
    if db.enabled == nil then db.enabled = false end
    if not number(db.point) or db.point < 1 or db.point > 100 then db.point = POINT end
    if not number(db.area) or db.area < 1 or db.area > 200 then db.area = AREA end
    db.singleArrow = nil -- obsolete per-character switch
    ready = true
    enableNative(true)
    loadNavigation()
    retry()
end

SLASH_BARUISASPFARRIVAL1 = "/spfarrival"
SlashCmdList.BARUISASPFARRIVAL = function(message)
    if not ready then start() end
    message = (message or ""):lower():match("^%s*(.-)%s*$")
    local db = BaruisaSPFArrivalDB
    if message == "native" then
        if enableNative(false) then
            hook()
            say("RestedXP guides your quests. SPF handles your detours.")
        else
            say("Load RestedXP before choosing native guide navigation.")
        end
    elseif message == "undo" then
        if undoNative() then
            hook()
            say("Previous guide settings restored. Reload to finish applying them.")
        else
            say("There is no native guide change to undo.")
        end
    elseif message == "off" then
        db.enabled = false
        syncArrows()
        say("Arrival limits off. New Daylight SPF routes use their original arrival distances.")
    elseif message == "on" then
        db.enabled = true
        hook()
        say("Arrival limits on for the next Daylight SPF route.")
    elseif message == "single on" or message == "single off" then
        say("The navigation arrows share the display automatically.")
    elseif message == "" or message == "status" then
        local installed = hook()
        say(string.format("Arrival limits %s; precise destinations %g yd; farming areas %g yd; route hook %s.",
            db.enabled and "on" or "off", db.point, db.area, installed and "ready" or "waiting"))
        if DaylightUI_SPFCharDB and DaylightUI_SPFCharDB.rxpPaused and ShortestPathForeverDB
            and ShortestPathForeverDB.restedxp == false then say("RestedXP directs its guide. SPF is available for detours.") end
    else
        local point, area = message:match("^(%d+%.?%d*)%s+(%d+%.?%d*)$")
        point, area = tonumber(point), tonumber(area)
        if not (point and area and point >= 1 and point <= 100 and area >= 1 and area <= 200) then
            say("/spfarrival native or undo selects guide routing. Use on, off, status or 1 15 for arrival limits.")
            return
        end
        db.point, db.area = point, area
        say("Distances saved for the next Daylight SPF route.")
    end
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_DEAD")
frame:RegisterEvent("PLAYER_ALIVE")
frame:RegisterEvent("PLAYER_UNGHOST")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON then
        BaruisaSPFArrivalDB = type(BaruisaSPFArrivalDB) == "table" and BaruisaSPFArrivalDB or {}
        enableNative(true)
    elseif event == "PLAYER_LOGIN" then start()
    elseif event == "PLAYER_LOGOUT" then ready = false; ns.ReleaseGuideArrows(); saveNavigation()
    elseif ready and event == "ADDON_LOADED" and name == "RXPGuides" then enableNative(true); loadNavigation(); hook()
    elseif ready then hook(); syncArrows() end
end)
if IsLoggedIn and IsLoggedIn() then start() end

-- Daylight fades its frame with a cached SetAlpha method outside SPF journey events.
if UIParent then frame:SetScript("OnUpdate", function()
    if not ready then return end
    syncArrows()
    if ns.RefreshDaylight then ns.RefreshDaylight() end
end) end

-- BEGIN STEWARD SHORT COMMANDS 20261203
do
    local specs = {{target="BARUISASPFARRIVAL",aliases={"/sa","/sfa"},label="SPF arrival controls",fallback="/spfarrival"}}
    local function occupied(alias)
        local upper=alias:upper()
        for _,name in ipairs({"hash_SlashCmdList","hash_EmoteTokenList","hash_ChatTypeInfoList"}) do
            local cache=_G[name]
            if type(cache)=="table" and cache[upper]~=nil then return true end
        end
        -- Pending addon aliases and native secure/emote aliases may not yet
        -- have been imported into the client's dispatch caches.
        for name,value in pairs(_G) do
            if type(name)=="string" and (name:match("^SLASH_") or name:match("^EMOTE%d+_CMD%d+$"))
                and type(value)=="string" and not (issecretvalue and issecretvalue(value))
                and value:lower()==alias then return true end
        end
        return false
    end
    local done=false
    local function register()
        if done then return end
        done=true
        for _,spec in ipairs(specs) do
            local handler=SlashCmdList[spec.target]
            if type(handler)~="function" and type(hash_SlashCmdList)=="table" then
                handler=hash_SlashCmdList[spec.fallback:upper()]
            end
            -- An intentionally inactive companion must stay inactive.
            if type(handler)=="function" then
                local key="STEWARD_SHORT_"..spec.target
                local index,first=1,nil
                for _,alias in ipairs(spec.aliases) do
                    if not occupied(alias) then
                        _G["SLASH_"..key..index]=alias
                        first=first or alias;index=index+1
                    end
                end
                if first then
                    -- Globals precede the handler: native SlashCmdList may
                    -- import aliases immediately through its metatable.
                    SlashCmdList[key]=handler
                    if spec.chosen then spec.chosen(first) end
                elseif #spec.fallback>4 then
                    print(spec.label..": short commands are in use; use "..spec.fallback..".")
                end
            end
        end
    end
    local frame=CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent",function(self)
        self:UnregisterEvent("PLAYER_LOGIN")
        C_Timer.After(0,register)
    end)
    if IsLoggedIn and IsLoggedIn() then C_Timer.After(0,register) end
end
-- END STEWARD SHORT COMMANDS 20261203
