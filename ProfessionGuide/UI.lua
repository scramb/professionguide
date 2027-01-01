local _, ns = ...
local L, Notes, Engine, Game = ns.L, ns.Notes, ns.Engine, ns.Game
local UI = {}
ns.UI = UI

local WIDTH, HEIGHT, SIDEBAR = 760, 560, 190
local GOLD, GREY, GREEN, RED, WHITE = { 1, 0.82, 0 }, { 0.5, 0.5, 0.5 }, { 0.3, 0.9, 0.3 }, { 1, 0.4, 0.3 }, { 1, 1, 1 }
local MODES = { "auto", "goldgoblin", "wowhead" }

---------------------------------------------------------------------------
-- Routes (kept for the session so the plan doesn't change while crafting)
---------------------------------------------------------------------------

local routeCache = {}

function UI.ResetRoutes() routeCache = {} end

function UI.Route(key)
    local routes, mode = ns.Routes[key], ns.db.mode
    if mode ~= "auto" then return routes[mode] or routes.goldgoblin end
    local cached = routeCache[key]
    if cached and cached.priced then return cached.route end
    local price = Game.PriceSource() -- price addons can be ready later than we are
    if not cached or price then
        cached = { priced = price ~= nil, route = Engine.BestRoute(routes, { price = price, known = Game.RecipeKnown, faction = Game.Faction() }) }
        routeCache[key] = cached
    end
    return cached.route
end

---------------------------------------------------------------------------
-- Content: every tab is a list of rows
--   { header = text } or { icon, title, sub, right, color, rightColor, item / spell (tooltip), point = {map, x, y, name}, note }
---------------------------------------------------------------------------

local function sorted(items)
    local list = {}
    for item, n in pairs(items) do list[#list + 1] = { item = item, n = n, name = Game.ItemName(item) } end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

local function materials(items)
    local out = {}
    for _, e in ipairs(sorted(items)) do out[#out + 1] = ("%dx %s"):format(math.ceil(e.n), e.name) end
    return table.concat(out, ", ")
end

local function names(list, fn)
    local out = {}
    for _, id in ipairs(list) do out[#out + 1] = fn(id) end
    return table.concat(out, ", ")
end

local function npcRow(npc, title, extra)
    return { icon = "Interface\\Icons\\INV_Misc_Map_01", title = title, point = { npc[3], npc[4], npc[5], npc[2] },
        sub = ("%s - %s %.1f, %.1f%s"):format(npc[2], Game.MapName(npc[3]), npc[4], npc[5], extra or "") }
end

local function zonesFor(step)
    local faction = Game.Faction()
    if step.zones then return names(step.zones, Game.MapName) end
    if faction then return names(faction == "Alliance" and step.A or step.H, Game.MapName) end
    return names(step.A, Game.MapName) .. " / " .. names(step.H, Game.MapName)
end

local function stepTitle(step, crafts)
    if step.items then return names(step.items, Game.ItemName) end
    if not step[3] then return L.STEP_NO_RECIPE end
    local name = Game.SpellName(step[3])
    return crafts and crafts > 0 and ("%dx %s"):format(crafts, name) or name
end
UI.StepTitle = stepTitle

-- Rank to learn next, as rows at the top of the route
local function rankRows(rows, key, skill, maxRank)
    local prof = ns.Professions[key]
    local hint = Engine.RankHint(prof, skill, maxRank, UnitLevel("player"))
    if not hint then return end
    local title
    if hint.rank == 1 then
        title = L.LEARN_FIRST:format(Game.ProfessionName(key))
    elseif hint.ready then
        title = L.LEARN_RANK:format(maxRank)
    else
        title = L.RANK_LEVEL:format(hint.level, maxRank)
    end
    for _, side in ipairs({ "A", "H" }) do
        local faction = Game.Faction()
        if not faction or faction:sub(1, 1) == side then
            local row = npcRow(prof[side][hint.rank], title)
            row.color = hint.ready and RED or GOLD
            rows[#rows + 1] = row
        end
    end
end

local function recipeRows(rows, step)
    local info = ns.Recipes[step[3]]
    if info.source == "vendor" then
        local faction = Game.Faction()
        for _, v in ipairs(info.vendors or {}) do
            if not (v.side and faction) or v.side == faction then
                rows[#rows + 1] = npcRow(v, L.RECIPE_AT .. " " .. v[2])
                rows[#rows].item = info.teach
            end
        end
    elseif info.source ~= "trainer" then
        rows[#rows + 1] = { icon = Game.ItemIcon(info.teach), title = Game.ItemName(info.teach), item = info.teach,
            sub = info.source == "quest" and L.QUEST or L.AH }
    end
end

local function currentRows(rows, plan)
    local step = plan.step
    if step.items then
        if step.level then rows[#rows + 1] = { title = L.BEASTS:format(step.level[1], step.level[2]) } end
        rows[#rows + 1] = { title = L.ZONES, sub = zonesFor(step) }
        for _, spell in ipairs(step.spells or {}) do
            rows[#rows + 1] = { icon = Game.SpellIcon(spell), title = Game.SpellName(spell), sub = L.SMELT, spell = spell }
        end
    end
    for _, e in ipairs(sorted(plan.prep)) do
        rows[#rows + 1] = { icon = Game.ItemIcon(e.item), title = L.PREP:format(e.n, e.name), item = e.item, color = GOLD,
            sub = materials((function()
                local t = {}
                for item, n in pairs(ns.Intermediates[e.item]) do t[item] = n * e.n end
                return t
            end)()) }
    end
    for _, e in ipairs(sorted(plan.reagents)) do
        local have = Game.ItemCount(e.item)
        rows[#rows + 1] = { icon = Game.ItemIcon(e.item), title = e.name, item = e.item,
            right = L.HAVE:format(have, e.n), rightColor = have >= e.n and GREEN or RED }
    end
    if step[3] then recipeRows(rows, step) end
    if step.note then rows[#rows + 1] = { icon = "Interface\\Icons\\INV_Misc_Note_01", title = Notes[step.note], wrap = true } end
end

local function routeRows(key)
    local rows, route = {}, UI.Route(key)
    local skill, maxRank = Game.Skill(key)
    rankRows(rows, key, skill, maxRank)
    local plan = Engine.Plan(route, math.max(skill, 1), Game.ItemCount)
    local current = Engine.CurrentStep(route, math.max(skill, 1))
    if not current then rows[#rows + 1] = { title = L.COMPLETE, color = GREEN } end

    if current then
        local p = plan.steps[current]
        local step = p.step
        rows[#rows + 1] = { header = L.NOW:format(step[1], step[2]) }
        local total = p.crafts + p.extra
        rows[#rows + 1] = { icon = step[3] and Game.SpellIcon(step[3]) or step.items and Game.ItemIcon(step.items[1]),
            title = stepTitle(step), spell = step[3], color = GOLD,
            sub = step[3] and (p.extra > 0 and L.CRAFT_EXTRA:format(total, p.extra) or L.CRAFT:format(total)) or nil }
        currentRows(rows, p)
    end

    rows[#rows + 1] = { header = L.ROUTE }
    for i, p in ipairs(plan.steps) do
        local step = p.step
        local done = not current or i < current
        local sub
        if step.items then
            sub = zonesFor(step)
        elseif step[3] and not done then
            local all = {}
            for item, n in pairs(step[5]) do all[item] = n * p.crafts end
            sub = materials(all)
        end
        rows[#rows + 1] = {
            icon = step[3] and Game.SpellIcon(step[3]) or step.items and Game.ItemIcon(step.items[1]),
            title = ("%d-%d  %s"):format(step[1], step[2], stepTitle(step, p.crafts + p.extra)),
            sub = sub, spell = step[3], item = not step[3] and step.items and step.items[1] or nil,
            note = step.note and Notes[step.note], color = done and GREY or i == current and GOLD or WHITE,
            right = done and L.DONE or nil, rightColor = GREY,
        }
    end
    return rows
end

local function shoppingRows(key)
    local route = UI.Route(key)
    if route[1].items then return { { title = L.NO_LIST } } end
    local rows = {}
    local skill = math.max(Game.Skill(key), 1)
    local need = Engine.Plan(route, skill).buy
    local missing = Engine.Plan(route, skill, Game.ItemCount).buy
    local price = Game.PriceSource()
    if next(missing) then
        if price then
            local cost, unknown = Engine.Cost(missing, price)
            rows[1] = { title = unknown > 0 and L.COST_PARTIAL:format(Game.Money(cost), unknown) or L.COST:format(Game.Money(cost)), color = GOLD }
        else
            rows[1] = { title = L.NO_PRICES, color = GOLD }
        end
        rows[#rows + 1] = { header = L.BUY }
        for _, e in ipairs(sorted(missing)) do
            local p = price and price(e.item)
            rows[#rows + 1] = { icon = Game.ItemIcon(e.item), title = e.name, item = e.item, sub = p and Game.Money(p * e.n) or nil,
                right = L.MISSING_OF:format(e.n, math.max(need[e.item] or 0, e.n)) }
        end
    else
        rows[1] = { title = L.NOTHING_NEEDED, color = GREEN }
    end
    return rows
end

local function trainerRows(key)
    local prof, rows, faction = ns.Professions[key], {}, Game.Faction()
    local _, maxRank = Game.Skill(key)
    for rank = 1, 4 do
        local req = rank > 1 and prof.ranks[rank - 1]
        local text = L["RANK" .. rank]
        if req then
            text = text .. " - " .. L.FROM_SKILL:format(req[1]) .. (req[2] and ", " .. L.FROM_LEVEL:format(req[2]) or "")
        end
        rows[#rows + 1] = { header = text }
        for _, side in ipairs({ "A", "H" }) do
            if not faction or faction:sub(1, 1) == side then
                local title = L.TRAINER
                if req and req.item then title = L.BOOK:format(Game.ItemName(req.item)) end
                if req and req.quest then title = L.RANK_QUEST:format(req.quest) end
                local row = npcRow(prof[side][rank], title)
                row.item = req and req.item or nil
                if maxRank >= rank * 75 then row.color, row.right, row.rightColor = GREY, L.DONE, GREY end
                rows[#rows + 1] = row
            end
        end
        if req and req.mats and maxRank < rank * 75 then rows[#rows + 1] = { title = materials(req.mats) } end
    end
    return rows
end

UI.Tabs = { { "ROUTE", routeRows }, { "SHOPPING", shoppingRows }, { "TRAINERS", trainerRows } }

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------

local frame

local function tooltip(owner, fill)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    fill()
    GameTooltip:Show()
end

local function hideTooltip() GameTooltip:Hide() end

local function rowEnter(self)
    local data = self.data
    if not data or data.header or not (data.item or data.spell or data.point or data.note) then return end
    tooltip(self, function()
        if data.item then
            GameTooltip:SetItemByID(data.item)
        elseif data.spell then
            GameTooltip:SetSpellByID(data.spell)
        else
            GameTooltip:SetText(data.title, 1, 0.82, 0)
        end
        if data.sub then GameTooltip:AddLine(data.sub, 1, 1, 1, true) end
        if data.note then GameTooltip:AddLine(data.note, 0.6, 0.8, 1, true) end
        if data.point then GameTooltip:AddLine(L.WAYPOINT_HINT, 0.3, 0.9, 0.3) end
        if data.item then GameTooltip:AddLine(L.LINK_HINT, 0.3, 0.9, 0.3) end
    end)
end

local function rowClick(self)
    local data = self.data
    if not data then return end
    if data.item and IsModifiedClick() then
        local _, link = C_Item.GetItemInfo(data.item)
        if link then HandleModifiedItemClick(link) end
    elseif data.point then
        Game.SetWaypoint(data.point[1], data.point[2], data.point[3], data.point[4])
    end
end

local function createRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(28, 28)
    row.icon:SetPoint("LEFT", 4, 0)
    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.title:SetJustifyH("LEFT")
    row.sub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.sub:SetJustifyH("LEFT")
    row.sub:SetWordWrap(false)
    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.right:SetPoint("RIGHT", -6, 0)
    row.line = row:CreateTexture(nil, "BACKGROUND")
    row.line:SetColorTexture(1, 0.82, 0, 0.35)
    row.line:SetHeight(1)
    row.line:SetPoint("BOTTOMLEFT", 2, 1)
    row.line:SetPoint("BOTTOMRIGHT", -2, 1)
    row:SetScript("OnEnter", rowEnter)
    row:SetScript("OnLeave", hideTooltip)
    row:SetScript("OnClick", rowClick)
    return row
end

-- Fills a row and returns its height
local function fillRow(row, data, width)
    row.data = data
    row.line:SetShown(data.header ~= nil)
    row.icon:SetShown(data.icon ~= nil)
    if data.icon then row.icon:SetTexture(data.icon) end
    row.right:SetText(data.right or "")
    local rc = data.rightColor or WHITE
    row.right:SetTextColor(rc[1], rc[2], rc[3])
    row.sub:SetText(data.sub or "")
    local color = data.header and GOLD or data.color or WHITE
    row.title:SetText(data.header or data.title)
    row.title:SetTextColor(color[1], color[2], color[3])
    row.title:SetWordWrap(data.wrap == true)

    local left = data.header and 4 or 40
    local textWidth = width - left - (data.right and row.right:GetStringWidth() + 14 or 6)
    row.title:SetWidth(textWidth)
    row.sub:SetWidth(textWidth)
    row.title:ClearAllPoints()
    row.sub:ClearAllPoints()
    if data.sub then
        row.title:SetPoint("TOPLEFT", left, -4)
        row.sub:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -2)
    else
        row.title:SetPoint("LEFT", left, 0)
    end
    if data.header then return 26 end
    return data.wrap and math.max(34, row.title:GetStringHeight() + 10) or 34
end

local function button(parent, text, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 24)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function withTip(b, text)
    b:SetScript("OnEnter", function(self) tooltip(self, function() GameTooltip:SetText(text, 1, 1, 1, 1, true) end) end)
    b:SetScript("OnLeave", hideTooltip)
end

local function create()
    local f = CreateFrame("Frame", "ProfessionGuideFrame", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(WIDTH, HEIGHT)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetScript("OnShow", UI.Refresh)
    f:Hide()
    tinsert(UISpecialFrames, "ProfessionGuideFrame") -- close with Escape

    f.caption = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.caption:SetPoint("TOP", 0, -5)
    f.caption:SetText("ProfessionGuide")

    f.profs = {}
    for i, key in ipairs(ns.Order) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(SIDEBAR - 10, 34)
        b:SetPoint("TOPLEFT", 12, -32 - (i - 1) * 36)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        b.selected = b:CreateTexture(nil, "BACKGROUND")
        b.selected:SetAllPoints()
        b.selected:SetColorTexture(1, 0.82, 0, 0.15)
        local icon = b:CreateTexture(nil, "ARTWORK")
        icon:SetSize(28, 28)
        icon:SetPoint("LEFT", 3, 0)
        icon:SetTexture(Game.SpellIcon(ns.Professions[key].spell))
        b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 6, -1)
        b.name:SetText(Game.ProfessionName(key))
        b.skill = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.skill:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 6, 1)
        b:SetScript("OnClick", function() UI.Select(key) end)
        f.profs[key] = b
    end

    f.tabs = {}
    for i, tab in ipairs(UI.Tabs) do
        local b = button(f, L[tab[1]], 125, function() UI.SelectTab(i) end)
        b:SetPoint("TOPLEFT", SIDEBAR + 12 + (i - 1) * 130, -32)
        f.tabs[i] = b
    end
    f.open = button(f, L.OPEN, 140, function()
        local key = ns.db.profession
        local route = UI.Route(key)
        local current = Engine.CurrentStep(route, math.max(Game.Skill(key), 1))
        Game.OpenProfession(key, current and route[current][3])
    end)
    f.open:SetPoint("TOPRIGHT", -14, -32)

    f.scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    f.scroll:SetPoint("TOPLEFT", SIDEBAR + 12, -62)
    f.scroll:SetPoint("BOTTOMRIGHT", -36, 62)
    f.content = CreateFrame("Frame", nil, f.scroll)
    f.content:SetSize(WIDTH - SIDEBAR - 52, 1)
    f.scroll:SetScrollChild(f.content)
    f.rows = {}

    f.mode = button(f, "", 190, function()
        for i, mode in ipairs(MODES) do
            if mode == ns.db.mode then ns.db.mode = MODES[i % #MODES + 1] break end
        end
        UI.Refresh()
    end)
    f.mode:SetPoint("BOTTOMLEFT", SIDEBAR + 12, 32)
    withTip(f.mode, L.MODE_TIP)
    f.recalc = button(f, L.RECALC, 140, function() UI.ResetRoutes() UI.Refresh() end)
    f.recalc:SetPoint("LEFT", f.mode, "RIGHT", 6, 0)
    withTip(f.recalc, L.RECALC_TIP)
    f.sources = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.sources:SetPoint("BOTTOMLEFT", SIDEBAR + 12, 14)
    f.sources:SetWidth(WIDTH - SIDEBAR - 30)
    f.sources:SetJustifyH("LEFT")
    f.sources:SetText(L.SOURCE_NOTE)
    return f
end

function UI.Refresh()
    if not frame or not frame:IsShown() then return end
    local key = ns.db.profession
    for k, b in pairs(frame.profs) do
        local skill, maxRank = Game.Skill(k)
        b.skill:SetText(maxRank > 0 and L.SKILL:format(skill, maxRank) or "|cff808080" .. L.NOT_LEARNED .. "|r")
        b.selected:SetShown(k == key)
    end
    for i, b in ipairs(frame.tabs) do b:SetEnabled(i ~= ns.db.tab) end
    local crafting = ns.Routes[key].wowhead ~= nil
    frame.open:SetShown(crafting and select(2, Game.Skill(key)) > 0)
    frame.mode:SetShown(crafting)
    frame.recalc:SetShown(crafting and ns.db.mode == "auto")
    frame.mode:SetText(L.MODE:format(L["MODE_" .. ns.db.mode]))

    local rows, width, y = UI.Tabs[ns.db.tab][2](key), frame.content:GetWidth(), 0
    for i, data in ipairs(rows) do
        local row = frame.rows[i] or createRow(frame.content)
        frame.rows[i] = row
        local height = fillRow(row, data, width)
        row:SetSize(width, height)
        row:SetPoint("TOPLEFT", 0, -y)
        row:Show()
        y = y + height + 2
    end
    for i = #rows + 1, #frame.rows do frame.rows[i]:Hide() end
    frame.content:SetHeight(math.max(y, 1))
end

function UI.Select(key)
    ns.db.profession = key
    frame.scroll:SetVerticalScroll(0)
    UI.Refresh()
end

function UI.SelectTab(i)
    ns.db.tab = i
    frame.scroll:SetVerticalScroll(0)
    UI.Refresh()
end

function UI.Toggle()
    frame = frame or create()
    frame:SetShown(not frame:IsShown())
end

---------------------------------------------------------------------------
-- Minimap button
---------------------------------------------------------------------------

local mapButton

local function placeMapButton()
    local angle, radius = math.rad(ns.db.minimapAngle), Minimap:GetWidth() / 2 + 8
    mapButton:ClearAllPoints()
    mapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function UI.UpdateMinimapButton()
    if not mapButton then
        local b = CreateFrame("Button", "ProfessionGuideMinimapButton", Minimap)
        mapButton = b
        b:SetSize(31, 31)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel(8)
        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        local icon = b:CreateTexture(nil, "BACKGROUND")
        icon:SetSize(20, 20)
        icon:SetPoint("CENTER")
        icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        local border = b:CreateTexture(nil, "OVERLAY")
        border:SetSize(53, 53)
        border:SetPoint("TOPLEFT")
        border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnClick", UI.Toggle)
        b:SetScript("OnDragStart", function(self)
            self:SetScript("OnUpdate", function()
                local mx, my = Minimap:GetCenter()
                local x, y = GetCursorPosition()
                local scale = Minimap:GetEffectiveScale()
                ns.db.minimapAngle = math.deg(math.atan2(y / scale - my, x / scale - mx))
                placeMapButton()
            end)
        end)
        b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
        b:SetScript("OnEnter", function(self)
            tooltip(self, function()
                GameTooltip:SetText("ProfessionGuide")
                GameTooltip:AddLine(L.MINIMAP_TIP, 1, 1, 1)
            end)
        end)
        b:SetScript("OnLeave", hideTooltip)
    end
    placeMapButton()
    mapButton:SetShown(not ns.db.hideMinimap)
end
