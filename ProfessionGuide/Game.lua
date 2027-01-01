-- Access to the game: skills, items, prices, waypoints
local _, ns = ...
local Game = {}
ns.Game = Game

function Game.Print(msg) print("|cffe6b800ProfessionGuide|r: " .. msg) end

-- skill, maximum (0, 0 = not learned)
function Game.Skill(key)
    local info = C_SkillInfo.GetSkillLineInfoByID(ns.Professions[key].line)
    if not info then return 0, 0 end
    return info.rank or 0, info.maxRank or 0
end

function Game.Faction()
    local f = UnitFactionGroup("player")
    return (f == "Alliance" or f == "Horde") and f or nil -- new races start neutral
end

function Game.ProfessionName(key) return C_Spell.GetSpellName(ns.Professions[key].spell) or key end
function Game.SpellIcon(spell) return C_Spell.GetSpellTexture(spell) end
function Game.SpellName(spell) return C_Spell.GetSpellName(spell) or ("spell:" .. spell) end
function Game.MapName(map)
    local info = C_Map.GetMapInfo(map)
    return info and info.name or ("#" .. map)
end

local requested = {}

function Game.ItemName(item)
    local name = C_Item.GetItemNameByID(item)
    if not name then
        if not requested[item] then
            requested[item] = true
            C_Item.RequestLoadItemDataByID(item) -- ITEM_DATA_LOAD_RESULT refreshes the window
        end
        name = "item:" .. item
    end
    return name
end
function Game.ItemIcon(item) return C_Item.GetItemIconByID(item) end
function Game.ItemCount(item) return C_Item.GetItemCount(item, true, false, true) or 0 end -- bags and bank

function Game.RecipeKnown(spell)
    if IsPlayerSpell and IsPlayerSpell(spell) then return true end
    local info = C_TradeSkillUI.GetRecipeInfo(spell)
    return info and info.learned or false
end

---------------------------------------------------------------------------
-- Prices
---------------------------------------------------------------------------

local TSM_PRICE = "first(VendorBuy, DBRecent, DBMarket, DBRegionMarketAvg)"

local function tsmPrice(item)
    local ok, value = pcall(TSM_API.GetCustomPriceValue, TSM_API.IsCustomPriceValid(TSM_PRICE) and TSM_PRICE or "DBMarket", "i:" .. item)
    return ok and value or nil
end

local function auctionatorPrice(item)
    local ok, value = pcall(Auctionator.API.v1.GetAuctionPriceByItemID, "ProfessionGuide", item)
    return ok and value or nil
end

-- Returns a cached price function in copper, or nil without a price addon or any price data
function Game.PriceSource()
    local source
    if TSM_API and TSM_API.GetCustomPriceValue then
        source = tsmPrice
    elseif Auctionator and Auctionator.API and Auctionator.API.v1 then
        source = auctionatorPrice
    end
    if not source or not (source(2589) or source(2840) or source(14047)) then return nil end
    local cache = {}
    return function(item)
        if cache[item] == nil then cache[item] = source(item) or false end
        return cache[item] or nil
    end
end

function Game.Money(copper)
    return GetMoneyString and GetMoneyString(copper, true) or string.format("%.2fg", copper / 10000)
end

---------------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------------

function Game.SetWaypoint(map, x, y, title)
    if TomTom and TomTom.AddWaypoint then
        TomTom:AddWaypoint(map, x / 100, y / 100, { title = title, from = "ProfessionGuide" })
    elseif C_Map.CanSetUserWaypointOnMap(map) then
        C_Map.SetUserWaypoint({ uiMapID = map, position = CreateVector2D(x / 100, y / 100) })
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    else
        return Game.Print(ns.L.WAYPOINT_FAILED)
    end
    Game.Print(ns.L.WAYPOINT_SET:format(("%s - %s %.1f, %.1f"):format(title, Game.MapName(map), x, y)))
end

function Game.OpenProfession(key, spell)
    if InCombatLockdown() then return end
    C_TradeSkillUI.OpenTradeSkill(ns.Professions[key].line)
    if spell and Game.RecipeKnown(spell) then C_TradeSkillUI.OpenRecipe(spell) end
end
