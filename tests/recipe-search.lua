local source=assert(arg[1])
local ns,checks={},0
local function check(ok,why)assert(ok,why);checks=checks+1 end
local row={171,{15,55,75,95},{2449,1,765,1,3371,1},{2454,1},false}
local recipes={[2329]=row}
DaylightRecipes={API={major=1,Recipes=function()return recipes end,
    RecipeName=function()return "Elixir of Minor Strength"end,
    TrainerCost=function()return 50 end,LearnAt=function()return 15 end}}
assert(loadfile(source.."/RecipeSearch.lua"))("BaruisaSPFArrival",ns)
for _,query in ipairs({"recipe elixir of minor strength","Recipe: Elixir of Minor Strength","  RECIPE   ELIXIR OF MINOR STRENGTH  "})do
    local hint=ns.RecipeSearchHint(query)
    check(hint and hint:find("Alchemy skill 15",1,true),"recipe intent explains the learned skill")
    check(hint:find("no separate recipe item",1,true),"no nonexistent vendor recipe is implied")
end
check(not ns.RecipeSearchHint("elixir of minor strength"),"buying a consumable is different from learning its recipe")
check(not ns.RecipeSearchHint("recipe elixir"),"partial names cannot select an arbitrary recipe")
DaylightRecipes.API.TrainerCost=function()return nil end
check(not ns.RecipeSearchHint("recipe elixir of minor strength"),"no recipe item does not prove a trainer source")
DaylightRecipes.API.TrainerCost=function()return 0 end
check(ns.RecipeSearchHint("recipe elixir of minor strength"),"free trainer recipes count")
row[5]=2553
check(not ns.RecipeSearchHint("recipe elixir of minor strength"):find("no separate recipe item",1,true),"a physical recipe is not declared nonexistent")
row[5]=false
DaylightRecipes.API.LearnAt=function()return nil end
check(not ns.RecipeSearchHint("recipe elixir of minor strength"):find("skill 0",1,true),"unknown requirement stays unknown")
recipes[999]=row
check(not ns.RecipeSearchHint("recipe elixir of minor strength"),"ambiguous recipe names stay unresolved")
recipes[999]=nil
DaylightRecipes.API.RecipeName=function()error("provider still loading")end
check(not ns.RecipeSearchHint("recipe elixir of minor strength"),"provider failure is contained")
DaylightRecipes=nil
check(not ns.RecipeSearchHint("recipe elixir of minor strength"),"optional provider absence is supported")

-- The real vendor lookup returns the explanation before RouteToNearest is called.
DaylightRecipes={API={major=1,Recipes=function()return recipes end,RecipeName=function()return "Elixir of Minor Strength"end,
    TrainerCost=function()return 50 end,LearnAt=function()return 15 end}}
function UnitFactionGroup()return "Alliance"end
ShortestPathForeverDB={nearbyRead={key="faction=A",flags={},items={},npcs={}}}
assert(loadfile(source.."/VendorSearch.lua"))("BaruisaSPFArrival",ns)
local locations,message=ns.FindVendorLocations("recipe elixir of minor strength")
check(#locations==0 and message:find("Alchemy skill 15",1,true),"actual failed vendor lookup gets the trainer explanation")
ShortestPathForeverDB.nearbyRead.items[2553]={name="Recipe: Elixir of Minor Agility",vendors={1}}
ShortestPathForeverDB.nearbyRead.npcs[1]={name="Recipe Vendor",spawns={{1429,.4,.6}}}
locations,message=ns.FindVendorLocations("recipe elixir of minor agility")
check(#locations==1 and message==nil,"real vendor recipes retain routing")
io.write("Passed "..checks.." recipe source lookup checks.\n")
