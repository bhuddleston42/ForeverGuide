local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
-- Keep travel modes visible when Daylight dresses SPF's arrow as a pointer.
-- Read the public journey; the route, actions, caption and frame remain native.
local _, ns = ...
local states = setmetatable({}, { __mode = "k" })
local lastDisplay, lastRead, mode = nil, -math.huge, nil
local RECHECK = 0.2

local function plain(value)
    return not (issecretvalue and issecretvalue(value)) and value or nil
end

local function release(state)
    if not state or not state.active then return end
    state.active = false
    state.icon:Hide()
    state.pointer:SetAlpha(state.alpha)
end

local function findPointer(display)
    if ns.standalone and display.art then return display.art, display end
    local dui = DaylightUI
    if not (dui and type(dui.MEDIA) == "string" and display.GetChildren) then return end
    local file = (dui.MEDIA .. "waypoint-arrow.png"):lower()
    -- Only the known skin's immediate child layers, never the screen's frames.
    for _, child in ipairs({ display:GetChildren() }) do
        if not (child.IsForbidden and child:IsForbidden()) and child.GetRegions then
            for _, region in ipairs({ child:GetRegions() }) do
                local texture = region.GetTexture and plain(region:GetTexture())
                if type(texture) == "string" and texture:lower() == file then return region, child end
            end
        end
    end
end

local function attach(display)
    local pointer, parent = findPointer(display)
    if not pointer then return end
    local state = { pointer = pointer, parent = parent }
    local icon = parent:CreateTexture(nil, "OVERLAY")
    state.icon = icon
    icon:SetPoint("CENTER", pointer, "CENTER")
    icon:SetVertexColor(1, 1, 1, 1)
    icon:SetRotation(0)
    icon:Hide()
    -- Inherit the existing layer's arrival/fade/scale behavior. Only suppress
    -- the pointer texture, leaving Daylight's glow and the native caption alone.
    hooksecurefunc(pointer, "SetAlpha", function(_, alpha)
        alpha = plain(alpha)
        if state.active and not state.writing and type(alpha) == "number" then
            state.alpha = alpha
            state.writing = true
            pointer:SetAlpha(0)
            state.writing = false
        end
    end)
    states[display] = state
    return state
end

local function artwork(state, kind)
    if state.kind == kind then return true end
    if kind == "zeppelin" then
        -- Reference the installed provider's own icon; no artwork is bundled.
        state.icon:SetTexture("Interface\\AddOns\\ShortestPathForever\\media\\Zeppelin")
        state.icon:SetTexCoord(0, 1, 0, 1)
        state.icon:SetSize(36, 36)
    else
        local atlas
        if kind == "boat" then atlas = "flightmasterferry"
        elseif kind == "flight" then
            local side = UnitFactionGroup("player")
            atlas = side == "Alliance" and "taxinode_alliance" or side == "Horde" and "taxinode_horde" or "taxinode_neutral"
        end
        local info = atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
        if not info or not state.icon.SetAtlas then return false end
        local width, height = plain(info.width), plain(info.height)
        if type(width) ~= "number" or type(height) ~= "number" or width <= 0 or height <= 0 then return false end
        state.icon:SetAtlas(atlas, false)
        local fit = 36 / math.max(width, height)
        state.icon:SetSize(width * fit, height * fit)
    end
    state.kind = kind
    return true
end

local function travelMode()
    if ns.ZygorRoutingLeads and ns.ZygorRoutingLeads() then return end
    local api = ShortestPathForever and ShortestPathForever.API
    if not (api and type(api.Active) == "function" and type(api.Journey) == "function") then return end
    local ok, active = pcall(api.Active)
    if not ok or active ~= true then return end
    local valid, journey = pcall(api.Journey)
    if not valid or type(journey) ~= "table" or journey.guided ~= true or type(journey.legs) ~= "table" then return end
    -- Journey() trims finished legs: [1] is current, even when index is > 1.
    local leg = journey.legs[1]
    local kind = type(leg) == "table" and leg.mode
    if kind == "boat" or kind == "flight" or kind == "zeppelin" then return kind end
end

function ns.TransportVisible(display)
    return states[display] and states[display].active
end

function ns.SyncTransportArrow(display, castPrompt)
    if lastDisplay ~= display then
        release(lastDisplay and states[lastDisplay])
        lastDisplay, lastRead = display, -math.huge
    end
    if not display then return end
    local state = states[display]
    local now = GetTime()
    -- Arrival's existing display sync calls us; no extra timer or OnUpdate.
    if now - lastRead >= RECHECK then
        lastRead, mode = now, travelMode()
        if not state and mode then state = attach(display) end
    end
    if not state then return end
    local prompt = castPrompt and castPrompt:IsVisible() and plain(castPrompt:GetEffectiveAlpha())
    if not mode or display.arrival or (type(prompt) == "number" and prompt > 0)
        or (ns.ZygorRoutingLeads and ns.ZygorRoutingLeads()) or not artwork(state, mode) then
        release(state)
        return
    end
    if not state.active then
        local alpha = plain(state.pointer:GetAlpha())
        if type(alpha) ~= "number" then return end
        state.alpha, state.active = alpha, true
        state.writing = true
        state.pointer:SetAlpha(0)
        state.writing = false
        state.icon:Show()
    end
end
