local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local _, ns = ...
local serial, watching = 0, 0
local shortCommand = "/duifind"

local function report(message)
    print("|cff74dfffGuide Steward|r  " .. message)
end

local function watchArrival(token, label)
    if watching ~= token or not ns.SearchRouteStatus then return end
    local active, ended = ns.SearchRouteStatus()
    if active then
        C_Timer.After(0.5, function() watchArrival(token, label) end)
    elseif ended == "arrived" then
        report(label .. ": destination reached. Search detour complete; normal navigation resumed.")
    end
end

local function search(query, token, deadline)
    if serial ~= token then return end
    local locations, problem, pending
    if query:lower() == "mailbox" or query:lower() == "mailboxes" then
        locations, problem = ns.FindMailboxes()
    else
        locations, problem, pending = ns.FindVendorLocations(query)
    end
    if pending then
        if GetTime() < deadline then
            C_Timer.After(0.3, function() search(query, token, deadline) end)
        else
            report("The search catalogue is still loading. Try your search again in a moment.")
        end
        return
    end
    if problem then report(problem); return end
    local function ready(destination, reason)
        if serial ~= token then return end
        if not destination then report(reason); return end
        local info = C_Map.GetMapInfo(destination.map)
        local label = destination.item and (destination.item .. " at " .. destination.name) or destination.name
        report(("%s — %s (%.1f, %.1f)"):format(label, info and info.name or tostring(destination.map),
            destination.x * 100, destination.y * 100))
        -- A failed lookup or a routing status query leaves the prior detour active.
        watching=token
        C_Timer.After(0.5, function() watchArrival(token, label) end)
    end
    local destination, reason, selecting = ns.RouteToNearest(locations, query, ready, function() return serial == token end)
    if selecting then report("Comparing routes to known " .. query .. " locations...")
    else ready(destination, reason) end
end

local function handle(input)
    local query = (input or ""):match("^%s*(.-)%s*$")
    if query == "" or query:lower() == "help" then
        report(("%s mailbox  ·  %s <vendor item>  ·  %s cancel"):format(shortCommand, shortCommand, shortCommand))
        report(shortCommand .. " <NPC name>  ·  Find a quest giver, turn-in NPC or service")
        report(shortCommand .. " radius [1-50|reset]  ·  Search arrival in yards (default 3)")
        if ns.RoutingCommand then report(shortCommand .. " routing spf|zygor|status|resume") end
        return
    end
    local lower=query:lower()
    if lower=="radius" or lower:match("^radius%s+") then
        local value=lower:match("^radius%s+(.+)$")
        if value then
            local yards=value=="reset" and 3 or tonumber(value)
            if not yards or yards%1~=0 or yards<1 or yards>50 then
                report("Choose 1 to 50 whole yards or use " .. shortCommand .. " radius reset.")
                return
            end
            if not ns.db then report("Guide settings are still loading.") return end
            ns.SetSearchRadius(yards)
            if ns.RefreshSearchRadius then ns.RefreshSearchRadius() end
            local api=ns.daylight and DaylightUI and DaylightUI.API
            if api and api.RefreshOptions and api.IsOptionsShown and api.IsOptionsShown() then api.RefreshOptions() end
        end
        report(("Search arrival distance: %d yd."):format(ns.SearchRadius()))
        return
    end
    local engine = query:lower():match("^routing%s*(.*)$")
    if (query:lower() == "routing" or query:lower():match("^routing%s+")) and ns.RoutingCommand then
        serial = serial + 1
        if ns.CancelWalkComparison then ns.CancelWalkComparison() end
        ns.RoutingCommand(engine)
        return
    end
    serial = serial + 1
    if ns.CancelWalkComparison then ns.CancelWalkComparison() end
    if query:lower() == "cancel" then
        report(ns.CancelSearchRoute() and "Search detour cleared." or "No active search detour.")
        return
    end
    search(query, serial, GetTime() + 30)
end

SLASH_DAYLIGHTGUIDEFIND1 = "/duifind"
SlashCmdList.DAYLIGHTGUIDEFIND = handle

-- BEGIN STEWARD SHORT COMMANDS 20261203
do
    local specs = {{target="DAYLIGHTGUIDEFIND",aliases={"/fd","/df"},label="Guide Navigation",fallback="/duifind",chosen=function(alias) shortCommand=alias end}}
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
