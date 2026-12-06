local adapter = select(2, ...)
if adapter and (adapter.skip or adapter.standalone) then return end
-- Daylight calls its SPF route takeover "Resume Guide" even while RXP is
-- actively guiding. Keep that button out of the native guide's header.
local _, ns = ...
local header, button, requested, concealed

local function nativeRouting()
    local migration = BaruisaSPFArrivalDB and BaruisaSPFArrivalDB.nativeGuideMigration
    return migration and not migration.undone and DaylightUI_SPFCharDB and DaylightUI_SPFCharDB.rxpPaused
        and ShortestPathForeverDB and ShortestPathForeverDB.restedxp == false
end

local function apply()
    if nativeRouting() then
        if button:IsShown() then
            concealed = true
            button:Hide()
        end
    elseif concealed then
        concealed = false
        if requested and not button:IsShown() then button:Show() end
    end
end

function ns.SyncGuideControls(window)
    window = window or RXPV2GuideWindow
    if not (window and window.guideNameFrame and window.guideSelectButton) then return end
    if header ~= window.guideNameFrame then
        header, button, concealed = window.guideNameFrame, nil, false
    end
    if not button and nativeRouting() then
        -- Daylight creates this anonymous button beside RXP's named guide
        -- selector. Match its two custom methods and anchor, independent of
        -- translated text; skip unfamiliar widgets on a later addon version.
        for _, child in ipairs({header:GetChildren()}) do
            if child ~= window.guideSelectButton and child ~= window.settingsButton
                and type(child.SetTip) == "function" and type(child.SetIcon) == "function"
                and type(child.rxpTooltipText) == "string" then
                local point, relative, side = child:GetPoint(1)
                if point == "RIGHT" and relative == window.guideSelectButton and side == "LEFT" then
                    button, requested = child, child:IsShown()
                    hooksecurefunc(child, "SetShown", function(self, on)
                        if self ~= button then return end
                        requested = on
                        apply()
                    end)
                    break
                end
            end
        end
    end
    if button then apply() end
end

-- Reconcile our own mode switches even when RXP hasn't rebuilt its window.
-- GuideView also calls SyncGuideControls after each normal V2 window update.
local function refresh() ns.SyncGuideControls() end
hooksecurefunc(ns, "ApplyNativeGuideWindow", refresh)
hooksecurefunc(ns, "RestoreGuideWindow", refresh)
