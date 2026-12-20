local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local addonName,G=...
local views={}
G.views=views
local NAV_TOP = -35
local GUIDE_GAP = 7
local GUIDE_LINE_LIMIT = 2
function G.Accent()
    if G.nativeDaylight and DaylightUI.Style and DaylightUI.Style.Accent then
        return DaylightUI.Style.Accent()
    end
    if G.palette and G.palette.accent then
        local a=G.palette.accent
        return a[1],a[2],a[3]
    end
    if G.host=="EllesmereUI" and G.db and G.db.themeStyle=="native" then return 1,.82,.25 end
    local c=EllesmereUI and EllesmereUI.ELLESMERE_GREEN
    return c and c.r or .05,c and c.g or .82,c and c.b or .62
end
function G.Font()
    if G.nativeDaylight and DaylightUI.Style and DaylightUI.Style.FontFile then
        return DaylightUI.Style.FontFile()
    end
    if G.daylight and DaylightUI and type(DaylightUI.FONT)=="string" then return DaylightUI.FONT end
    if G.host=="ForeverForge" then
        local media=ForeverForge.Media
        local path=ForeverForge.GlobalFontPath and ForeverForge.GlobalFontPath()
        if not path and media.FontFor then path=media:FontFor("body",G.look or media.look) end
        if path then return path end
    end
    if EllesmereUI and type(EllesmereUI.GetFontPath)=="function" then
        local ok,path=pcall(EllesmereUI.GetFontPath)
        if ok and type(path)=="string" then return path end
    end
    return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end
local function SavedPosition(key)
    local saved=G.char[key]
    if type(saved)=="table" and G.Model.Finite(saved.x) and G.Model.Finite(saved.y) then
        return saved
    end
end
local function Anchor(f,key,y)
    f:ClearAllPoints()
    local saved = SavedPosition(key)
    if saved then
        f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",saved.x,saved.y)
    else
        f:SetPoint("TOP",UIParent,"TOP",0,y)
    end
end
local function Label(f,size,y,width)
    local text=f:CreateFontString(nil,"OVERLAY")
    text:SetFont(G.Font(),size,"OUTLINE")
    text:SetPoint("TOP",f,"TOP",0,y);text:SetWidth(width);text:SetJustifyH("CENTER")
    text:SetShadowColor(0,0,0,1);text:SetShadowOffset(1,-1)
    return text
end
local function MoverStyle(f)
    f:SetBackdropColor(.03,.04,.05,G.moving and .65 or 0)
    local r,g,b=G.Accent()
    f:SetBackdropBorderColor(r,g,b,G.moving and .8 or 0)
end
local function Frame(name,width,height,key,y)
    local f=CreateFrame("Frame",name,UIParent,"BackdropTemplate")
    f:SetSize(width,height);f:SetFrameStrata("MEDIUM");f:SetClampedToScreen(true);f:SetMovable(true)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) if G.moving then self:StartMoving() end end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local x,y=self:GetCenter()
        if x and y then G.char[key]={x=x,y=y};Anchor(self,key,y) end
    end)
    f:EnableMouse(false);Anchor(f,key,y);MoverStyle(f);f:Hide()
    return f
end

local function CreateArrow(parent)
    local arrow = CreateFrame("Frame", nil, parent)
    arrow:SetSize(28, 28)
    arrow:SetPoint("TOP", parent, "TOP", 0, -2)
    -- A single padded texture keeps the tip and outline joined at every angle.
    arrow.art = arrow:CreateTexture(nil, "ARTWORK")
    arrow.art:SetSize(32, 32)
    arrow.art:SetPoint("CENTER", arrow, "CENTER")
    arrow.art:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Chevron.tga")
    return arrow
end

local function PointArrow(arrow, angle)
    if arrow.angle == angle then return end
    arrow.angle = angle
    arrow.art:SetRotation(angle)
end

local function AnchorGuide(force)
    local guide, navigation = views.guide, views.navigation
    if SavedPosition("guide") then
        if force then Anchor(guide, "guide", NAV_TOP) end
        return
    end
    local relative = navigation.anchorLabel or navigation
    local edge = navigation.anchorLabel and "BOTTOM" or "TOP"
    if force or guide.relative ~= relative then
        guide:ClearAllPoints()
        guide:SetPoint("TOP", relative, edge, 0, -GUIDE_GAP)
        guide.relative = relative
    end
end

function G.CreateViews()
    if G.host=="ForeverForge" and ForeverForge.Media.Palette then
        local media=ForeverForge.Media
        G.look=media.look
        local config=ForeverForge.Config
        if config and config.GetStore then
            local ok,key=pcall(function()return config:GetStore("ui"):Get("look","suite")end)
            if ok and key and key~="suite" then G.look=key end
        end
        G.palette=media:Palette(G.look)
    end
    local f=Frame("ForeverGuideNavigation",300,64,"navigation",NAV_TOP)
    f.arrow=CreateArrow(f)
    f.distance=Label(f,13,-31,290)
    f.title=Label(f,13,0,290)
    f.title:ClearAllPoints()
    f.title:SetPoint("TOP", f.distance, "BOTTOM", 0, -3)
    f.title:SetMaxLines(1)
    views.navigation=f
    local p=Frame("ForeverGuideTravelPrompt",350,64,"prompt",-220)
    p.action=Label(p,16,-8,335);p.action:SetHeight(50)
    views.prompt=p
    G.CreateCompact()
    if not G.char.framelessMigration then
        G.char.navigation=nil;G.char.framelessMigration=true;Anchor(f,"navigation",NAV_TOP)
    end
    AnchorGuide(true)
end
local states={loading="Planning route…",arrived="Arrived",paused="Route paused",unavailable="Position unavailable",waiting="Waiting for guidance",cast="",disabled="Guidance disabled"}
function G.CreateCompact()
    local q=Frame("ForeverGuideSteps",580,110,"guide",G.daylight and -122 or NAV_TOP)
    q.lines={};views.guide=q
end
function G.Render(s)
    local f,p=views.navigation,views.prompt
    if not f then return end
    if G.SyncTransportArrow and GetTime then
        local travel=s and s.state~="none" and s.state~="cast" and s.state~="arrived" and not G.moving
        G.SyncTransportArrow(travel and f.arrow or nil)
    end
    MoverStyle(f);MoverStyle(p)
    if G.moving then
        f:Show();p:Show();f.title:SetText("Drag navigation · /fguide move to lock")
        f.distance:SetText("Distance · travel time");f.arrow:Show();PointArrow(f.arrow, 0)
        f.anchorLabel = f.title
        p.action:SetText("Drag the travel prompt")
        return
    end
    if not s or s.state=="none" then
        f.anchorLabel = nil
        f:Hide();p:Hide()
        return
    end
    if s.state=="arrived" and s.owner=="RestedXP" then
        f.anchorLabel = f.distance
        f:Hide();p:Hide()
        return
    end
    f:Show()
    -- Guide instructions live below; manual destinations keep their own title.
    local title = s.owner == "RestedXP" and "" or s.title or ""
    f.title:SetText(title)
    p:SetShown(s.state=="cast")
    p.action:SetText(s.action or "Use the travel action shown by Shortest Path")
    local x,y,_,map=UnitPosition("player")
    local angle,distance=G.Model.Measure(s,x,y,map,GetPlayerFacing())
    f.arrow:SetShown(angle~=nil or (G.TransportVisible and G.TransportVisible(f.arrow)))
    if angle then PointArrow(f.arrow, angle) end
    local text=distance and (math.floor(distance+.5)..(G.db.metres and " m" or " yd")) or (states[s.state] or "Waiting for position")
    if distance and s.state=="direct" then text=text.." direct" end
    local time=G.Model.Time(s.seconds)
    if time~="" then text=text..(text~="" and " · " or "")..time end
    if s.step and s.state~="cast" then
        text = ("Step %d"):format(s.step)..(text~="" and " · "..text or "")
    end
    f.distance:SetText(text)
    f.anchorLabel = title ~= "" and f.title or text ~= "" and f.distance or nil
end
function G.RenderGuide(lines)
    local f = views.guide
    if not f then return end
    MoverStyle(f)
    if not G.daylight then AnchorGuide() end
    local route = G.snapshot
    local manual = route and route.owner and route.owner ~= "RestedXP" and route.state ~= "none"
    local count = G.db.compactGuide and not manual and math.min(#lines, GUIDE_LINE_LIMIT) or 0
    if G.moving then
        lines = {{text = "Drag guide instructions · /fguide move to lock"}}
        count = 1
    end
    f:SetShown(count > 0)
    local y = 0
    for index = 1, count do
        local label = f.lines[index]
        if not label then
            label = Label(f, 13, 0, 560)
            label:SetMaxLines(1)
            f.lines[index] = label
        end
        label:ClearAllPoints()
        label:SetPoint("TOP", f, "TOP", 0, y)
        local text = lines[index].text
        if not G.moving and index == 1 and route and route.state == "arrived" and route.step then
            text = ("Step %d · %s"):format(route.step, text)
        end
        label:SetText(text)
        label:Show()
        y = y - math.max(17, label:GetStringHeight()) - 5
    end
    for index = count + 1, #f.lines do f.lines[index]:Hide() end
    f:SetHeight(math.max(30, -y))
end
function G.Move()
    G.moving=not G.moving
    for _,f in pairs(views) do f:EnableMouse(G.moving) end
    G.Render(G.snapshot);G.RefreshGuideView()
end
function G.ApplyProfilePositions()
    if views.navigation then
        Anchor(views.navigation,"navigation",NAV_TOP)
        Anchor(views.prompt,"prompt",-220)
        AnchorGuide(true)
    elseif views.guide then
        Anchor(views.guide,"guide",-122)
    end
end
function G.ResetPositions()
    G.char.navigation,G.char.prompt,G.char.guide=nil,nil,nil
    Anchor(views.navigation,"navigation",NAV_TOP);Anchor(views.prompt,"prompt",-220);AnchorGuide(true)
end
