local _, G = ...
if G.skip then return end
local defaults={theme=true, themeStyle="guide", metres=false, compactGuide=not (G.daylight or G.nativeDaylight), searchRadius=3}
local rules={themeStyle={"guide","native"},searchRadius={1,50,true}}
local anchors={"navigation","prompt","guide"}
for _, key in ipairs(anchors) do
    defaults[key]=false
    for _, axis in ipairs({"X","Y"}) do
        defaults[key..axis]=0
        rules[key..axis]={-20000,20000}
    end
end
G.RegisterProfiles({
    title="Guide Steward", note="Appearance, positions and search distance transfer. Guide progress, active routes and the travel engine stay here.",
    defaults=defaults, rules=rules, panel={{"compactGuide","Compact instructions"}},
    ready=function() return G.db and G.char end,
    read=function()
        local v={theme=G.db.theme,themeStyle=G.db.themeStyle,metres=G.db.metres,
            compactGuide=G.db.compactGuide,searchRadius=G.SearchRadius()}
        for _, key in ipairs(anchors) do
            local p=G.char[key]
            if type(p)=="table" and p.x and p.y then v[key],v[key.."X"],v[key.."Y"]=true,p.x,p.y end
        end
        return v
    end,
    write=function(v,old)
        local db=G.db
        db.theme,db.themeStyle,db.metres,db.compactGuide=v.theme,v.themeStyle,v.metres,v.compactGuide
        G.SetSearchRadius(v.searchRadius)
        for _, key in ipairs(anchors) do
            G.char[key]=v[key] and {x=v[key.."X"],y=v[key.."Y"]} or nil
        end
        if G.daylight and v.compactGuide and not G.views.guide then G.CreateCompact() end
        G.ApplyProfilePositions()
        if G.daylight then G.RefreshDaylight()
        elseif db.enabled and G.views.navigation then
            if not G.nativeDaylight and (old.theme~=v.theme or old.themeStyle~=v.themeStyle) then
                if v.theme then G.ApplyTheme() else G.RestoreTheme() end
            end
            G.Read()
        end
        if G.RefreshProfileOptions then G.RefreshProfileOptions() end
    end,
})
