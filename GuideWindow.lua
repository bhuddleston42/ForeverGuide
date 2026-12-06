local adapter = select(2, ...)
if adapter and (adapter.skip or adapter.standalone) then return end
-- RXP selects its renderer at startup. Daylight docks its V2 window and uses
-- RXP's collapsed step-list setting to display the active quest cards.
local addon, ns = ...
local requested, explicit, guid, hookedSettings

local function styleWindows(enabled)
    ns.SetClassicGuideDock(enabled)
    ns.SetAuxiliaryWindowStyle(enabled)
end

local function listShown(height)
    return height == nil or height >= 35 -- RXP.settings:IsStepListShown()
end

local function release(entry, owner, undo)
    if not entry.owners[owner] then return end
    entry.owners[owner] = nil
    if next(entry.owners) then
        if undo then print("The shared guide window stays with Daylight while another character uses it.") end
        return
    end
    entry.undone = undo or nil
    entry.pending = "restore"
end

local function importPrevious(db, profiles)
    local old = db.guideWindow
    if not (old and old.profile) then return end
    local entry = profiles[old.profile]
    local adopted = false
    if not entry then
        entry = { owners = {}, v2 = old.v2, completed = old.completed, pending = old.pending }
        profiles[old.profile] = entry
        adopted = true
    elseif not entry.imported and not entry.undone and old.pending ~= "apply" then
        -- A second character can first encounter a profile already changed by
        -- v1.3. Its values are post-migration. The old owner's capture is earlier.
        entry.v2, entry.completed = old.v2, old.completed
        if not entry.dock then entry.pending = nil end
        adopted = true
    end
    if adopted and old.pending ~= "apply" then
        entry.changedV2 = old.v2 and true or nil
        entry.changedCompleted = not old.completed or nil
        -- A shared user may already have restored the dock using values left
        -- by v1.3. Its owner's earlier snapshot is the baseline for undo.
        if entry.dock and entry.changedV2 then entry.dock.v2 = old.v2 end
    end
    if not entry.undone then
        entry.owners[guid] = true
        entry.imported = true
        if old.pending == "restore" or (db.nativeGuideMigration and db.nativeGuideMigration.undone) then
            release(entry, guid, true)
        end
    end
    db.guideWindow = nil
end

local function reconcile()
    local db = BaruisaSPFArrivalDB
    local settings = RXP and RXP.settings
    guid = guid or UnitGUID("player") or (RXPCData and RXPCData.guideProgress and RXPCData.guideProgress.playerGUID)
    if not (guid and db and settings and settings.profile and settings.GetSettingsDB) then return end
    local name = settings.GetSettingsDB()
    if type(name) ~= "string" or name == "" then return end
    if hookedSettings ~= settings and settings.RefreshProfile and hooksecurefunc then
        hooksecurefunc(settings, "RefreshProfile", reconcile)
        hookedSettings = settings
    end
    SPFGuideWindowDB = SPFGuideWindowDB or {}
    local profiles = SPFGuideWindowDB
    importPrevious(db, profiles)

    local enabled = requested
    if enabled == nil then
        local migration = db.nativeGuideMigration
        if not migration then return end
        enabled = not migration.undone
    end
    for key, entry in pairs(profiles) do
        if not enabled or key ~= name then release(entry, guid, not enabled) end
    end
    if not enabled then
        styleWindows(false)
        return
    end
    local entry = profiles[name]
    if entry and entry.undone then
        if not explicit then
            styleWindows(false)
            return
        end
        -- A completed undo ends the old migration. A new request captures
        -- today's preferences. An undo still queued can simply be canceled.
        if not entry.pending then entry = nil else entry.undone = nil end
    end
    if not entry then
        entry = { owners = {} }
        profiles[name] = entry
    end
    if not entry.dock then
        local profile = settings.profile
        entry.dock = {
            beta = profile.enableBetaFeatures,
            v2 = entry.changedV2 and entry.v2 or profile.enableV2Interface,
            height = profile.frameHeight,
        }
    end
    local dock = entry.dock
    -- Already running V2: RXP supports expanding/collapsing its step list
    -- live. Apply this default only once, so a later explicit expansion wins.
    if not dock.applied and not dock.liveLayout and not InCombatLockdown()
        and settings.SetStepListShown and RXP.v2 and RXP.v2.state and RXP.v2.state.guideWindow
        and RXP.v2.IsEnabled and RXP.v2:IsEnabled() then
        if listShown(settings.profile.frameHeight) and settings.profile.frameHeight == dock.height then
            settings:SetStepListShown(false)
            if settings.profile.frameHeight == 10 then dock.changedHeight, dock.liveLayout = true, true end
        else
            dock.liveLayout = true
        end
    end
    entry.pending = not entry.dock.applied and "apply" or nil
    entry.owners[guid] = true
    explicit = false
    styleWindows(true)
    return true
end

function ns.ApplyNativeGuideWindow(force)
    requested = true
    explicit = force or explicit
    return reconcile()
end

function ns.RestoreGuideWindow()
    requested, explicit = false, false
    reconcile()
end

local function writePending()
    local settings = RXP and RXP.settings
    local profileList = RXPSettings and RXPSettings.profiles
    if not (settings and settings.profile and settings.GetSettingsDB and profileList and SPFGuideWindowDB) then return end
    local current = settings.GetSettingsDB()
    for name, entry in pairs(SPFGuideWindowDB) do
        local profile = name == current and settings.profile or profileList[name]
        if not profile then
            -- Deleted profiles have nothing to restore. A later profile using
            -- the same name should start with its own settings.
            SPFGuideWindowDB[name] = nil
        elseif entry.dock or entry.pending == "restore" or entry.pending == "discard" then
            local dock = entry.dock
            -- Release only preferences actually written by v1.3/v1.4. A
            -- completed new migration already owns the runtime renderer.
            if entry.changedV2 and not profile.enableV2Interface and not (dock and dock.applied) then
                profile.enableV2Interface = entry.v2
            end
            if entry.changedCompleted and profile.hideCompletedSteps == true then profile.hideCompletedSteps = entry.completed end
            entry.changedV2, entry.changedCompleted = nil, nil
            if entry.pending == "apply" and dock then
                if not dock.beta and not profile.enableBetaFeatures then
                    profile.enableBetaFeatures, dock.changedBeta = true, true
                end
                if not dock.v2 and not profile.enableV2Interface then
                    profile.enableV2Interface, dock.changedV2 = true, true
                end
                if not dock.liveLayout and listShown(dock.height) and profile.frameHeight == dock.height then
                    profile.frameHeight, dock.changedHeight = 10, true
                end
                dock.applied = true
            elseif entry.pending == "restore" and dock then
                if dock.changedBeta and profile.enableBetaFeatures then profile.enableBetaFeatures = dock.beta end
                if dock.changedV2 and profile.enableV2Interface then profile.enableV2Interface = dock.v2 end
                if dock.changedHeight and profile.frameHeight == 10 then profile.frameHeight = dock.height end
            end
            if entry.pending and not next(entry.owners) and not entry.undone then SPFGuideWindowDB[name] = nil end
            entry.pending = nil
        end
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function(_, event, loaded)
    if event == "ADDON_LOADED" and loaded ~= addon and loaded ~= "RXPGuides" then return end
    reconcile()
    if event == "PLAYER_LOGOUT" then writePending() end
end)
