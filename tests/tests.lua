local ns, Engine = NS, NS.Engine
local count = 0
local function check(ok, ...)
    count = count + 1
    if not ok then error(table.concat({ ... }, " "), 2) end
end
local function eq(a, b, what) check(a == b, what or "", "expected", tostring(b), "got", tostring(a)) end

-- Data: gapless 1-300, recipes learnable at the start of their step, notes exist
for _, key in ipairs(ns.Order) do
    check(ns.Professions[key] and ns.Routes[key], key, "incomplete")
    for source, route in pairs(ns.Routes[key]) do
        local at = 1
        for _, s in ipairs(route) do
            local where = key .. "/" .. source .. " " .. s[1] .. "-" .. s[2]
            eq(s[1], at, where)
            check(s[2] > s[1], where)
            at = s[2]
            if s.note then check(ns.Notes[s.note], where, "note missing", s.note) end
            if s[3] then
                local info = ns.Recipes[s[3]]
                check(info, where, "unknown recipe")
                check(info.skill <= s[1], where, "recipe needs skill", tostring(info.skill))
                check(s[4] > 0 and next(s[5]), where)
                if info.source == "vendor" then check(info.vendors, where, "no vendor") end
            elseif s.items then
                check(s.zones or (s.A and s.H), where, "zones")
            else
                check(s.note, where, "step without content")
            end
        end
        eq(at, 300, key .. "/" .. source)
    end
end

-- Engine: Wowhead crafts 32 powder but the bombs need 58, so the difference is made in the powder step
local eng = ns.Routes.engineering.wowhead
local plan = Engine.Plan(eng, 1)
eq(plan.steps[1].crafts, 32, "powder") eq(plan.steps[1].extra, 26, "extra powder")
eq(plan.buy[2835], 58, "rough stone")
check(not plan.buy[4357], "intermediates must not be bought")
eq(plan.steps[12].prep[4377], 30, "heavy powder has no step of its own")
-- halfway through a step, inventory is deducted
plan = Engine.Plan(eng, 40, function(id) return ({ [2840] = 5, [4359] = 30, [4357] = 58 })[id] or 0 end)
eq(plan.steps[1].crafts, 0) eq(plan.steps[2].crafts, 10, "half of the bolts")
eq(plan.buy[2840], 10 + 6 + 29 - 5, "copper bars") check(not plan.buy[2835], "no stones needed")
-- several items per craft
plan = Engine.Plan({ { 265, 300, 17554, 44, { [13423] = 2 } } }, 265)
eq(plan.buy[13422], 44, "eels") eq(plan.buy[3372], 44, "vials")
eq(Engine.CurrentStep(eng, 300), nil) eq(Engine.CurrentStep(eng, 30), 2)

-- Best route
for _, key in ipairs(ns.Order) do
    local r = ns.Routes[key]
    if r.wowhead then
        local open = 0
        for _, s in ipairs(Engine.Segments(r.goldgoblin, r.wowhead)) do open = open + 1 end
        local price = function(id) return 100 + id % 97 end
        local env = { price = price, faction = "Alliance" }
        local best, at = Engine.BestRoute(r, env), 1
        for _, s in ipairs(best) do eq(s[1], at, key .. " best") at = s[2] end
        eq(at, 300, key .. " best")
        local cost = Engine.Cost(Engine.Plan(best, 1).buy, price)
        print_real(("%-15s %2d segments  best %8d  gg %8d  wh %8d"):format(key, open, cost,
            Engine.Cost(Engine.Plan(r.goldgoblin, 1).buy, price), (Engine.Cost(Engine.Plan(r.wowhead, 1).buy, price))))
    end
end
-- prices decide: expensive Firefin Snapper -> Lesser Mana Potions, cheap -> Fire Oil
local function uses(route, spell) for _, s in ipairs(route) do if s[3] == spell then return true end end return false end
local al = ns.Routes.alchemy
check(not uses(Engine.BestRoute(al, { price = function(id) return id == 6359 and 100000 or 10 end }), 7837), "expensive fire oil")
check(uses(Engine.BestRoute(al, { price = function(id) return (id == 3820 or id == 785) and 100000 or 10 end }), 7837), "cheap fire oil")
-- reputation recipes are avoided
check(not uses(Engine.BestRoute(ns.Routes.tailoring, { price = function() return 10 end }), 1297120), "reputation recipe")

-- Rank hints
local p = ns.Professions.alchemy
eq(Engine.RankHint(p, 0, 0, 1).rank, 1) eq(Engine.RankHint(p, 49, 75, 60), nil)
eq(Engine.RankHint(p, 50, 75, 9).ready, false) eq(Engine.RankHint(p, 50, 75, 10).ready, true)
eq(Engine.RankHint(p, 200, 225, 35).rank, 4) eq(Engine.RankHint(p, 300, 300, 60), nil)

-- UI: every profession, tab, faction and route mode at many skill levels
FireEvent("ADDON_LOADED", "ProfessionGuide")
FireEvent("SKILL_LINES_CHANGED")
WORLD.skills[202] = { 29, 75 }
FireEvent("PLAYER_LOGIN")
eq(ns.db.profession, "engineering", "first learned profession")
SlashCmdList.PROFESSIONGUIDE("")
check(ProfessionGuideFrame:IsShown(), "window opens")
local steps = { 0, 1, 49, 74, 130, 224, 250, 299, 300 }
for _, faction in ipairs({ "Alliance", "Horde", "Neutral" }) do
    WORLD.faction = faction
    for _, mode in ipairs({ "auto", "goldgoblin", "wowhead" }) do
        ns.db.mode = mode
        ns.UI.ResetRoutes()
        for _, key in ipairs(ns.Order) do
            for tab = 1, 3 do
                for _, skill in ipairs(steps) do
                    WORLD.skills[ns.Professions[key].line] = skill > 0 and { skill, math.min(300, (skill // 75 + 1) * 75) } or nil
                    ns.UI.Select(key)
                    ns.UI.SelectTab(tab)
                    count = count + 1
                end
            end
        end
    end
end
for _, f in ipairs(WORLD.frames) do -- hover and click everything that is there
    if f.data then f.scripts.OnEnter(f) f.scripts.OnClick(f) end
end
check(#WORLD.waypoints > 0, "waypoints")
-- chat message at the end of a step, once
ns.db.mode = "wowhead"
ns.db.profession = "engineering"
WORLD.skills[202] = { 29, 75 }
FireEvent("SKILL_LINES_CHANGED")
WORLD.chat = {}
WORLD.skills[202] = { 30, 75 }
FireEvent("SKILL_LINES_CHANGED") FireEvent("SKILL_LINES_CHANGED")
eq(#WORLD.chat, 1, "messages")
-- prices arriving later replace the first route
ns.db.mode = "auto"
ns.UI.ResetRoutes()
WORLD.faction = "Alliance"
ns.UI.Route("alchemy")
TSM_API = { IsCustomPriceValid = function() return true end, GetCustomPriceValue = function(_, s) return s == "i:6359" and 100000 or 10 end }
check(not uses(ns.UI.Route("alchemy"), 7837), "late prices")
SlashCmdList.PROFESSIONGUIDE("minimap")
eq(ns.db.hideMinimap, true)
print_real(count .. " checks passed")
