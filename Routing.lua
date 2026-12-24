local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
-- Optional native Zygor travel. RestedXP remains the guide/quest engine.
local ADDON, ns = ...
local SCOPE = "DaylightGuideRouting"
local mode, module = "spf", nil
local owned, targetKey, detour, ended, paused
local changing, queued, waitingCombat, borrowed, quitting
local startupGeneration = 0
local pendingDisable
local spfKey
local hooked = setmetatable({}, { __mode = "k" })
local refresh, schedule

local function report(message)
    print("|cff74dfffGuide Steward|r  " .. message)
end

local function zygor()
    return ZGV or ZygorGuidesViewer
end

local function available()
    local z = zygor()
    local p = z and z.Pointer
    if not (p and p.ArrowFrame and p.SavedPointsLoaded and type(p.SetWaypoint) == "function"
        and type(p.RemoveWaypoint) == "function" and type(p.ClearWaypoints) == "function"
        and type(p.ClearSet) == "function" and type(p.HideArrow) == "function"
        and z.LibRover and type(z.LibRover.Abort) == "function") then
        return nil, "Zygor Guide Viewer is not loaded or its navigator is not ready."
    end
    if not (z.db and z.db.profile and z.db.profile.pathfinding) then
        return nil, "Enable Zygor's travel pathfinding before selecting Zygor routing."
    end
    if z.db.profile.arrowshow == false then
        return nil, "Enable Zygor's navigation arrow before selecting Zygor routing."
    end
    return p
end

local function setSPF(key, value)
    local db = ShortestPathForeverDB
    if type(db) ~= "table" or db[key] == value then return end
    local setting = Settings and Settings.GetSetting and Settings.GetSetting("ShortestPathForever_" .. key)
    if setting and setting.SetValue then setting:SetValue(value) else db[key] = value end
end

local function borrow()
    local db = ShortestPathForeverDB
    if type(db) ~= "table" then return end
    if not borrowed then borrowed = { zygor = db.zygor, restedxp = db.restedxp } end
    -- Otherwise SPF would route to Zygor's own intermediate travel waypoints.
    setSPF("zygor", false)
    setSPF("restedxp", false)
end

local function restore(logout)
    if not borrowed then return end
    local db = ShortestPathForeverDB
    if logout then
        -- Arrival.lua restores its own account-wide restedxp value at logout.
        if db then
            db.zygor = borrowed.zygor
            if ns.standalone then db.restedxp = borrowed.restedxp end
        end
    else
        setSPF("zygor", borrowed.zygor)
        setSPF("restedxp", borrowed.restedxp)
    end
    borrowed = nil
end

-- Arrival.lua saves the character's real choice rather than our temporary override.
function ns.RoutingSavedNavigation(key, current)
    if borrowed and key == "restedxp" then return borrowed.restedxp end
    return current
end

local function removeOwned()
    local z = zygor()
    local p = z and z.Pointer
    local old = owned
    owned = nil
    if not (p and old and old.daylightRouting) then return end
    local wasChanging = changing
    changing = true
    -- Never abort a replacement manual route the player has just created.
    if p.DestinationWaypoint == old then z.LibRover:Abort("Daylight guide cleared", "quiet") end
    p:RemoveWaypoint(old, "Daylight guide cleared")
    changing = wasChanging
end

local function clearEngines()
    local api = ShortestPathForever and ShortestPathForever.API
    if api and api.Cancel then
        for _, owner in ipairs({"Guide Steward","Shortest Path Forever Broker","RestedXP","DaylightUI SPF Guide","Daylight Guide Search"}) do
            api.Cancel(owner)
        end
    end
    removeOwned()
    spfKey = nil
    owned, targetKey, detour, ended, paused = nil, nil, nil, nil, nil
end

local function number(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

local function point(m, x, y)
    return number(m) and m > 0 and m % 1 == 0
        and number(x) and x >= 0 and x <= 1 and number(y) and y >= 0 and y <= 1
end

local function dead()
    return UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")
end

-- Use the actual dock, including Automatic mode and folded guide panels.
-- Older Zygor for Daylight versions expose only the selection and viewer.
local function docked()
    local bridge = ZygorForDaylight
    if not ((ns.daylight or ns.nativeDaylight) and module and module.enabled and bridge and not quitting) then return false end
    if bridge.IsDocked then return bridge.IsDocked() end
    local z = zygor()
    return not not (z and z.Frame and z.Frame.IsShown and z.Frame:IsShown()
        and not z.loading and bridge.UsesZygor and bridge.UsesZygor())
end

local lastDock = false
function ns.SyncGuideDock()
    local active = docked()
    if active ~= lastDock then
        lastDock = active
        schedule()
    end
    return active
end

local function guideTarget()
    if docked() then return end
    local r = RXP
    if not (r and r.currentGuide and r.arrowFrame and not dead()) then return end
    if r.settings and r.settings.profile and r.settings.profile.showEnabled == false then return end
    local e = r.arrowFrame.element
    -- RXP stores percentages. Zygor and our search API take fractions.
    if not (e and e.arrow and number(e.x) and number(e.y) and point(e.zone, e.x/100, e.y/100)
        and e.step and e.step.active and not e.hidden and not e.skip and (not e.generated or e.generated==0)
        and not (e.text and e.completed)
        and not (e.parent and (e.parent.completed or e.parent.skip))) then return end
    -- af.element can retain the previous target after native Hide().
    local current
    for _, v in ipairs(r.activeWaypoints or {}) do if v == e then current = true; break end end
    if not current then return end
    local key = tostring(r.currentGuide) .. ":" .. tostring(e) .. ":" .. e.zone .. ":" .. e.x .. ":" .. e.y
    return { map = e.zone, x = e.x/100, y = e.y/100, title = "RestedXP · Step " .. tostring(e.step.index or "") }, key
end

local function start(destination, key)
    local p, problem = available()
    if not p then return nil, problem end
    borrow()
    changing = true
    removeOwned()
    local ok, result = pcall(p.SetWaypoint, p, destination.map, destination.x, destination.y,
        { type = "manual", title = destination.title, findpath = true, cleartype = true,
          radius = key=="search" and (ns.SearchRadius and ns.SearchRadius() or 3) or nil }, true)
    changing = nil
    if not ok or type(result) ~= "table" then
        targetKey = nil
        return nil, "Zygor could not start this route; RestedXP's arrow remains available."
    end
    result.daylightRouting = true
    owned, targetKey = result, key
    return true
end

local function startSPF(api, destination, key)
    if api and api.Navigate and api.Navigate("Guide Steward", destination.map, destination.x, destination.y, destination.title) then
        spfKey = key
        return true
    end
end

function ns.RouteToCurrentStep()
    if InCombatLockdown() or dead() then return report("Route to the guide step when alive and out of combat.") end
    local destination, key = guideTarget()
    if not destination then
        return report(docked() and "Zygor is guiding the current step." or "The current RestedXP step has no active waypoint.")
    end
    if mode == "rxp" then
        local ok, problem = ns.SetRoutingProvider(module and module.db.travelProvider or "spf")
        if not ok then return report(problem) end
    end
    if mode == "zygor" then
        local ok, problem = start(destination, key)
        if not ok then return report(problem) end
        paused, detour, ended = nil, nil, nil
    elseif not startSPF(ShortestPathForever and ShortestPathForever.API, destination, key) then
        report("Shortest Path Forever could not start a route to this step.")
    end
end

-- In Daylight's native guide layout neither SPF follower owns the RXP step.
-- Use its published waypoint while preserving player-initiated detours.
local function followDaylightStep()
    if not (ns.daylight and module and module.enabled and ns.db and ns.db.enabled
        and DaylightUI_SPFCharDB and DaylightUI_SPFCharDB.rxpPaused
        and ShortestPathForeverDB and ShortestPathForeverDB.restedxp == false) then return end
    local api = ShortestPathForever and ShortestPathForever.API
    if not (api and api.Journey and api.Navigate and api.Cancel) then return end
    local journey, reason = api.Journey()
    if reason == "loading" then return end
    if journey and journey.owner ~= "Guide Steward" then spfKey = nil; return end
    local destination, key = guideTarget()
    if destination then
        if key ~= spfKey then startSPF(api, destination, key) end
    elseif not (RXP and RXP.updateMap) then
        if journey then api.Cancel("Guide Steward") end
        spfKey = nil
    end
end

local function hook(object, name, fn)
    if not object or type(object[name]) ~= "function" then return end
    local methods = hooked[object]
    if not methods then methods = {}; hooked[object] = methods end
    if methods[name] then return end
    methods[name] = true
    hooksecurefunc(object, name, fn)
end

local function installHooks()
    if RXP then
        for _, name in ipairs({ "UpdateArrowData", "UpdateGotoSteps", "UpdateMap", "SetStep" }) do
            hook(RXP, name, schedule)
        end
    end
    local z = zygor()
    local p = z and z.Pointer
    hook(p, "SetWaypoint", function(_, _, _, _, data, arrow)
        if mode ~= "zygor" or changing or arrow == false or not data or data.type ~= "manual" then return end
        paused, detour, ended = true, nil, "replaced"
        if InCombatLockdown() then waitingCombat = true else removeOwned() end
    end)
    hook(p, "RemoveWaypoint", function(_, waypoint)
        if mode ~= "zygor" or changing or waypoint ~= owned then return end
        owned, paused, detour, ended = nil, true, nil, "cancelled"
    end)
    local api = ShortestPathForever and ShortestPathForever.API
    if api and api.Subscribe and not hooked[api] then
        hooked[api] = {}
        api.Subscribe(function(changes)
            if mode == "spf" and (ns.daylight or ns.nativeDaylight) and not changing and changes and
                (changes.ended or changes.started or changes.changed) then schedule() end
            if mode ~= "zygor" or changing or quitting then return end
            local journey = api.Journey and api.Journey()
            if journey then
                paused, detour, ended = true, nil, "spf"
                if InCombatLockdown() then waitingCombat = true else removeOwned() end
            elseif paused and ended == "spf" then
                paused, ended, targetKey = nil, nil, nil
                schedule()
            end
        end)
    end
end

refresh = function()
    if quitting then return end
    installHooks()
    if pendingDisable and not InCombatLockdown() then
        pendingDisable = nil
        local saved = module and module.db and module.db.provider
        ns.SetRoutingProvider("spf")
        if module and module.db then module.db.provider = saved end
        return
    end
    if InCombatLockdown() then waitingCombat = true; return end
    waitingCombat = nil
    local active = docked()
    if ns.nativeDaylight and module and mode=="spf" then
        local api = ns.api
        if active then
            borrow()
            local trip = api and api.Journey and api.Journey()
            if trip and trip.owner=="RestedXP" and api.Cancel then api.Cancel("RestedXP") end
        elseif borrowed then
            restore(false)
            if api and api.ResumeRestedXP and not api.Journey() then api.ResumeRestedXP() end
        end
    end
    if active then
        -- Only retire our own RestedXP follower. A search or a user-created
        -- trip must survive a change of guide, even while SPF is planning.
        local api = ShortestPathForever and ShortestPathForever.API
        if spfKey and api and api.Cancel then
            spfKey = nil
            api.Cancel("Guide Steward")
        end
        if owned and not detour then removeOwned(); targetKey = nil end
        return
    end
    if mode == "spf" then followDaylightStep(); return end
    if mode ~= "zygor" then return end
    local p = available()
    if not p then removeOwned(); return end
    borrow()
    if dead() then removeOwned(); targetKey = nil; return end
    local api = ShortestPathForever and ShortestPathForever.API
    if api and api.Journey and api.Journey() then
        paused, ended = true, "spf"
        removeOwned()
        return
    end
    if paused and ended == "replaced" and not p.DestinationWaypoint then paused, targetKey = nil, nil end
    if paused then removeOwned(); return end
    if detour then return end
    local destination, key = guideTarget()
    if not destination then removeOwned(); targetKey = nil; return end
    if key == targetKey then return end
    local ok, problem = start(destination, key)
    if not ok then report(problem) end
end

schedule = function()
    if queued or quitting then return end
    queued = true
    C_Timer.After(0, function() queued = nil; refresh() end)
end

function ns.RoutingProvider() return mode end

function ns.StartRouting()
    if not ns.standalone or module then return end
    module = {enabled=true, db=ns.db}
    startupGeneration = startupGeneration + 1
    local generation = startupGeneration
    C_Timer.After(0,function() ns.LoadRouting(module,generation,0) end)
end

function ns.StopRouting()
    if not ns.standalone then return end
    startupGeneration = startupGeneration + 1
    module = nil
    removeOwned()
    restore(false)
    mode, targetKey, detour, paused, ended = "spf", nil, nil, nil, nil
end

function ns.ZygorRoutingLeads()
    local z = zygor()
    local a = z and z.Pointer and z.Pointer.ArrowFrame
    return mode == "zygor" and not dead() and (owned ~= nil or (ns.standalone and paused)) and a and a.waypoint ~= nil
        and a.IsVisible and a:IsVisible() and (not a.GetAlpha or a:GetAlpha() > 0) or false
end

function ns.ZygorDetourTitle()
    return detour and detour.title
end

function ns.SetRoutingProvider(value)
    if ns.standalone and not module then return nil, "Enable Guide Steward first." end
    if value ~= "spf" and value ~= "zygor" and value ~= "rxp" then return nil, "Choose RestedXP, SPF or Zygor." end
    if InCombatLockdown() then return nil, "Change routing engines after combat." end
    if value == "zygor" and dead() then return nil, "Select Zygor routing when alive." end
    if value == "zygor" then
        local p, problem = available()
        if not p then return nil, problem end
    end
    changing = true
    restore(false)
    if value ~= "spf" then borrow() end
    if value == "rxp" and ns.daylight and DaylightUI_SPFCharDB and not DaylightUI_SPFCharDB.rxpPaused
        and SlashCmdList.DAYLIGHTUISPF then SlashCmdList.DAYLIGHTUISPF("pause") end
    clearEngines()
    mode = value
    if module and module.db then
        module.db.provider = value
        if value ~= "rxp" then module.db.travelProvider = value end
    end
    changing = nil
    local ui = DaylightUI and DaylightUI.API
    if (ns.daylight or ns.nativeDaylight) and ui and ui.IsOptionsShown and ui.IsOptionsShown() and ui.RefreshOptions then ui.RefreshOptions() end
    if ns.RefreshProviderLabel then ns.RefreshProviderLabel() end
    if ns.standalone and value == "spf" and not docked() then
        local api = ShortestPathForever and ShortestPathForever.API
        if api and api.ResumeRestedXP then api.ResumeRestedXP() end
    end
    schedule()
    return true
end

local function loadSaved(self, generation, tries)
    if generation ~= startupGeneration or quitting or not self.enabled then return end
    local wanted = self.db.provider or "spf"
    if wanted == mode then schedule(); return end
    if InCombatLockdown() then
        C_Timer.After(1, function() loadSaved(self, generation, tries) end)
        return
    end
    local p = wanted == "zygor" and available()
    if wanted == "zygor" and not p and tries < 30 then
        C_Timer.After(1, function() loadSaved(self, generation, tries + 1) end)
        return
    end
    local ok, problem = ns.SetRoutingProvider(wanted)
    if not ok then
        if ns.standalone and mode=="spf" and ns.api and ns.api.ResumeRestedXP and not ns.api.Journey() then ns.api.ResumeRestedXP() end
        report(problem .. " Using existing navigation; /fd routing zygor retries.")
    end
end

ns.LoadRouting = loadSaved
function ns.RoutingCommand(value)
    value = (value or ""):lower():match("^%s*(.-)%s*$")
    if value == "" or value == "status" then
        report("Routing: " .. (mode == "rxp" and "RestedXP arrow" or mode == "zygor" and "Zygor" or "Shortest Path Forever")
            .. (paused and " (guide routing paused; /fd routing resume)." or "."))
    elseif value == "resume" then
        local ok, problem = ns.SetRoutingProvider("rxp")
        if not ok then report(problem) end
    else
        local ok, problem = ns.SetRoutingProvider(value)
        report(ok and ("Guide arrow: " .. (value == "rxp" and "RestedXP" or value == "zygor" and "Zygor" or "Shortest Path Forever")) or problem)
    end
end

function ns.NavigateZygorSearch(map, x, y, title)
    if mode ~= "zygor" then return end
    if InCombatLockdown() then return false, "Start the search detour after combat." end
    if dead() then return false, "Start the search detour when alive." end
    if not point(map, x, y) then return false, "Invalid search destination." end
    local destination = { map = map, x = x, y = y, title = title }
    local ok, problem = start(destination, "search")
    if not ok then return false, problem end
    detour, ended, paused = destination, nil, nil
    return true
end

function ns.CancelZygorSearch()
    if mode ~= "zygor" then return end
    if not detour then return false end
    if InCombatLockdown() then return false end
    removeOwned()
    detour, targetKey, ended = nil, nil, "cancelled"
    schedule()
    return true
end

function ns.ZygorSearchStatus()
    if mode ~= "zygor" then return end
    if not detour then return false, ended end
    if owned and ns.SearchRadius then owned.radius=ns.SearchRadius() end
    -- Only call arrival at the actual destination, never an intermediate ship,
    -- flight or portal point from Zygor's displayed travel route.
    local hbd = LibStub and LibStub("HereBeDragons-2.0", true)
    if hbd and not dead() and not InCombatLockdown() then
        local x, y, instance = hbd:GetPlayerWorldPosition()
        local dx, dy, targetInstance = hbd:GetWorldCoordinatesFromZone(detour.x, detour.y, detour.map)
        if number(x) and number(y) and number(dx) and number(dy) and instance and instance == targetInstance
            and (x - dx)^2 + (y - dy)^2 <= (ns.SearchRadius and ns.SearchRadius() or 3)^2 then
            removeOwned()
            detour, targetKey, ended = nil, nil, "arrived"
            schedule()
            return false, ended
        end
    end
    return true
end

local registered
local function registerOptions()
    if ns.standalone and not ns.nativeDaylight then return end
    if registered or not (DaylightUI and DaylightUI.RegisterPlugin and DaylightUI.RegisterModule) then return end
    registered = true
    local plugin = DaylightUI:RegisterPlugin(ADDON, { needs = { 1, 1 }, title = "Guide Steward", short = "Guide",
        blurb = "Guide display and travel routing with RestedXP, SPF and Zygor." })
    if plugin and plugin.off then return end
    local options = DaylightUI:RegisterModule(SCOPE, {
        plugin = ADDON, label = "Guide routing", defaults = { provider = "spf" },
        options = { pages = { { id = "main", label = "Guide routing", groups = {
            { label = "Travel", items = {
                { type = "button", label = "Guide Steward", text = "Profiles", func = function() if ns.ShowProfiles then ns.ShowProfiles() end end },
                { type = "dropdown", key = "provider", label = "Guide arrow",
                    values = { rxp = "RestedXP", spf = "SPF", zygor = "Zygor" },
                    -- On the standalone engine both panels edit its per-character setting.
                    get = ns.nativeDaylight and function() return mode end or nil,
                    set = ns.nativeDaylight and function(value)
                        local ok, problem = ns.SetRoutingProvider(value)
                        if not ok then report(problem) end
                    end or nil,
                    desc = "RestedXP points directly to the step. Shortest Path Forever (SPF) and Zygor plan travel as your guide advances." },
                { type = "slider", label = "Search arrival distance (yards)", min = 1, max = 50, step = 1,
                    desc = "How close this character gets before /fd ends a search. Ordinary guide routes are unchanged.",
                    get = function() return ns.SearchRadius and ns.SearchRadius() or 3 end,
                    set = function(value) return ns.SetSearchRadius(value) end,
                    default = function() return 3 end },
                ZygorForDaylight and ZygorForDaylight.Option and ZygorForDaylight.Option() or nil,
            } },
            { label = "Guide Steward", items = {
                { type = "button", label = "Release notes", text = "What's New", func = function() if ns.ShowWhatsNew then ns.ShowWhatsNew() end end },
            } },
        } } } },
        OnEnable = function(self)
            if ns.nativeDaylight then ns.trackerDisabled = nil; return end
            pendingDisable = nil
            startupGeneration = startupGeneration + 1
            local generation = startupGeneration
            C_Timer.After(0, function() loadSaved(self, generation, 0) end)
        end,
        OnDisable = function(self)
            if ns.nativeDaylight then
                ns.trackerDisabled = true
                if ns.SyncDaylightTracker then ns.SyncDaylightTracker(false) end
                return
            end
            startupGeneration = startupGeneration + 1
            local api = ShortestPathForever and ShortestPathForever.API
            if ns.ReleaseGuideArrows then ns.ReleaseGuideArrows() end
            if spfKey and api and api.Cancel then api.Cancel("Guide Steward") end
            spfKey = nil
            if mode ~= "spf" then
                if InCombatLockdown() then pendingDisable, waitingCombat = true, true; return end
                local saved = self.db.provider
                ns.SetRoutingProvider("spf")
                self.db.provider = saved
            end
        end,
        OnSettingChanged = function(self, key, value)
            if key ~= "provider" then return end
            local ok, problem = ns.SetRoutingProvider(value)
            if not ok then self.db.provider = mode; report(problem) end
        end,
    })
    if not ns.nativeDaylight then module = options end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
    "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_LOGOUT" }) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGOUT" then
        quitting = true
        -- Remove our transient manual point from Zygor's saved waypoint queue.
        removeOwned()
        restore(true)
        return
    end
    registerOptions()
    if event ~= "PLAYER_REGEN_ENABLED" or waitingCombat then schedule() end
end)
registerOptions()
schedule()
