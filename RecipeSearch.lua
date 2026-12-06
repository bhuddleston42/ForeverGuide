local adapter = select(2, ...)
if adapter and (adapter.skip) then return end
local _, ns = ...
local professions = {[171]="Alchemy",[164]="Blacksmithing",[165]="Leatherworking",
    [197]="Tailoring",[202]="Engineering",[333]="Enchanting",[185]="Cooking",[129]="First Aid"}
local function normalized(text)
    return type(text)=="string" and text:lower():gsub(":"," "):gsub("%s+"," "):match("^%s*(.-)%s*$") or ""
end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok then return value end
end

-- Vendor search cannot locate a recipe item that does not exist. Only explain
-- a trainer source when the public recipe provider positively identifies one.
-- Do not infer "trainer" merely from the absence of a physical recipe item.
function ns.RecipeSearchHint(query)
    local term=normalized(query)
    local name=term:match("^recipe (.+)$") or term:match("^formula (.+)$")
        or term:match("^pattern (.+)$") or term:match("^plans (.+)$") or term:match("^schematic (.+)$")
    if not name then return end
    local api=DaylightRecipes and DaylightRecipes.API
    if not api or api.major~=1 then return end
    local recipes=read(api.Recipes)
    if type(recipes)~="table" then return end
    local found,record,title
    for spell,row in pairs(recipes) do
        if type(row)=="table" then
            local label=read(api.RecipeName,spell)
            if normalized(label)==name then
                if found then return end -- Multiple recipes: do not pick an arbitrary source.
                found,record,title=spell,row,label
            end
        end
    end
    if not found then return end
    local profession=professions[record[1]]
    local cost=read(api.TrainerCost,found)
    if not profession or type(cost)~="number" or cost<0 then return end
    local skill=read(api.LearnAt,found)
    local at=type(skill)=="number" and skill>0 and (" at "..profession.." skill "..skill) or ""
    local item=record[5] and "" or " There is no separate recipe item to buy."
    local article=profession:match("^[AEIOU]") and "an " or "a "
    return title.." is learned from "..article..profession.." trainer"..at.."."..item
        .." Search /fd "..profession:lower().." trainer for nearby trainers."
end
