-- Pure planning logic without any game API: picks the route and works out crafts and materials.
local _, ns = ...
local Engine = {}
ns.Engine = Engine

local ceil, max, min = math.ceil, math.max, math.min
local EPS = 1e-6

local function up(n) return ceil(n - EPS) end

---------------------------------------------------------------------------
-- Planning
---------------------------------------------------------------------------

-- Crafts still planned for a step at this skill
local function remaining(step, skill)
    if not step[4] or skill >= step[2] then return 0 end
    return up(step[4] * (step[2] - max(skill, step[1])) / (step[2] - step[1]))
end

-- Plays through the route from the given skill. count(itemID) returns what the player owns (nil = nothing).
-- Returns:
--   steps = { { step, crafts, extra (more crafts for later steps), prep = { [itemID] = n to craft first },
--               reagents = { [itemID] = amount } } }, index-aligned with the route
--   buy   = { [itemID] = missing raw materials }
function Engine.Plan(route, skill, count)
    local owned, made, buy, steps = {}, {}, {}, {}

    local function stock(item)
        if owned[item] == nil then owned[item] = count and count(item) or 0 end
        return owned[item]
    end

    local function take(item, n, index)
        local use = min(stock(item), n)
        owned[item], n = owned[item] - use, n - use
        use = min(made[item] or 0, n)
        if use > 0 then made[item], n = made[item] - use, n - use end
        if n <= EPS then return end
        local parts = ns.Intermediates[item]
        if not parts then
            buy[item] = (buy[item] or 0) + n
            return
        end
        -- make it in the step that skills with this recipe, if that is still ahead of us, else right before use
        n = up(n)
        local target
        for i = index, 1, -1 do
            local spell = route[i][3]
            if spell and ns.Recipes[spell].creates == item and skill < route[i][2] then target = i break end
        end
        if target then
            local yield = ns.Yield[route[target][3]] or 1
            local crafts = up(n / yield)
            steps[target].extra = steps[target].extra + crafts
            made[item] = (made[item] or 0) + crafts * yield - n
            n = crafts * yield
        else
            steps[index].prep[item] = (steps[index].prep[item] or 0) + n
        end
        for part, amount in pairs(parts) do take(part, amount * n, target or index) end
    end

    for i, step in ipairs(route) do
        local crafts = remaining(step, skill)
        local plan = { step = step, crafts = crafts, extra = 0, prep = {}, reagents = {} }
        steps[i] = plan
        if crafts > 0 then
            for item, amount in pairs(step[5]) do
                plan.reagents[item] = amount * crafts
                take(item, amount * crafts, i)
            end
            if step.once and skill <= step[1] then
                for item, amount in pairs(step.once) do take(item, amount, i) end
            end
            local item = ns.Recipes[step[3]].creates
            if item then made[item] = (made[item] or 0) + crafts * (ns.Yield[step[3]] or 1) end
        end
    end
    for item, n in pairs(buy) do buy[item] = up(n) end
    return { steps = steps, buy = buy }
end

-- Total price of { [itemID] = amount } and the number of items without a known price
function Engine.Cost(items, price)
    local total, unknown = 0, 0
    for item, n in pairs(items) do
        local p = price and price(item)
        if p then
            total = total + p * n
        elseif not ns.VendorSupplies[item] then
            unknown = unknown + 1
        end
    end
    return total, unknown
end

-- Index of the step for this skill, nil when the route is finished
function Engine.CurrentStep(route, skill)
    for i, step in ipairs(route) do
        if skill < step[2] then return i end
    end
end

---------------------------------------------------------------------------
-- Route selection
---------------------------------------------------------------------------

-- Splits two routes at the skill points where both change the recipe
function Engine.Segments(a, b)
    local ends, segments = {}, {}
    for _, step in ipairs(a) do ends[step[2]] = true end
    local ia, ib = 1, 1
    for _, last in ipairs(b) do
        if ends[last[2]] then
            local seg = { a = {}, b = {} }
            while a[ia] and a[ia][2] <= last[2] do seg.a[#seg.a + 1] = a[ia]; ia = ia + 1 end
            while b[ib] and b[ib][2] <= last[2] do seg.b[#seg.b + 1] = b[ib]; ib = ib + 1 end
            segments[#segments + 1] = seg
        end
    end
    return segments
end

local function sameRecipes(a, b)
    local function key(steps)
        local out, last = {}, nil
        for _, step in ipairs(steps) do
            if step[3] ~= last then out[#out + 1] = tostring(step[3]); last = step[3] end
        end
        return table.concat(out, ",")
    end
    return key(a) == key(b)
end

-- Is the recipe out of reach (or the step impossible to price)? For drops: also returns the price of the recipe.
local function obstacle(step, env)
    local spell = step[3]
    if not spell then return 1, 0 end
    if env.known and env.known(spell) then return 0, 0 end
    if step.rep then return 1, 0 end
    local info = ns.Recipes[spell]
    if info.source == "drop" then
        local p = env.price and env.price(info.teach)
        return p and 0 or 1, p or 0
    end
    if info.vendors and env.faction then
        for _, v in ipairs(info.vendors) do
            if not v.side or v.side == env.faction then return 0, 0 end
        end
        return 1, 0
    end
    return 0, 0
end

-- Combines both guides into the best route. env = { price = fn(itemID), known = fn(spellID), faction = "Alliance"/"Horde" }
-- Order of importance: recipes that can be obtained, known prices, cost. Without prices GoldGoblin wins ties because
-- its routes include the guide's savings variants. Sections with identical recipes use Wowhead's average crafts.
function Engine.BestRoute(routes, env)
    local gg, wh = routes.goldgoblin, routes.wowhead
    if not wh then return gg end
    local segments, open = Engine.Segments(gg, wh), {}
    for _, seg in ipairs(segments) do
        if sameRecipes(seg.a, seg.b) then seg.pick = seg.b else open[#open + 1] = seg end
    end

    local best, bestScore
    for mask = 0, 2 ^ #open - 1 do
        local bits = mask
        for _, seg in ipairs(open) do
            seg.pick = bits % 2 == 0 and seg.a or seg.b
            bits = math.floor(bits / 2)
        end
        local route, blocked, recipes, seen = {}, 0, 0, {}
        for _, seg in ipairs(segments) do
            for _, step in ipairs(seg.pick) do
                route[#route + 1] = step
                local b, p = obstacle(step, env)
                blocked = blocked + b
                if step[3] and not seen[step[3]] then seen[step[3]] = true; recipes = recipes + p end
            end
        end
        local cost, unknown = 0, 0
        if env.price then
            cost, unknown = Engine.Cost(Engine.Plan(route, 1).buy, env.price)
            cost = cost + recipes
        end
        local score = { blocked, unknown, cost }
        local better = not bestScore
        if bestScore then
            for i = 1, 3 do
                if score[i] ~= bestScore[i] then better = score[i] < bestScore[i] break end
            end
        end
        if better then best, bestScore = route, score end
    end
    return best
end

---------------------------------------------------------------------------
-- Ranks
---------------------------------------------------------------------------

-- What to train next: { rank = 1-4, ready = bool, level = needed character level or nil }, nil if nothing is due yet
function Engine.RankHint(prof, skill, maxRank, level)
    if maxRank == 0 then return { rank = 1, ready = true } end
    local i = math.floor(maxRank / 75)
    local req = prof.ranks[i]
    if not req or skill < req[1] then return nil end
    return { rank = i + 1, ready = level >= (req[2] or 1), level = req[2] }
end
