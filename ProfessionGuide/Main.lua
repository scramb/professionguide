local ADDON, ns = ...
local L, Engine, Game, UI = ns.L, ns.Engine, ns.Game, ns.UI

local DEFAULTS = { mode = "auto", tab = 1, minimapAngle = 200, hideMinimap = false }

local events = CreateFrame("Frame")
local pending = false
local lastProfession, lastStep

local function refreshSoon()
    if pending then return end
    pending = true
    C_Timer.After(0.2, function()
        pending = false
        UI.Refresh()
    end)
end

-- Tells the player in chat when the selected profession reaches the next step
local function announce()
    local key = ns.db.profession
    local skill, maxRank = Game.Skill(key)
    if maxRank == 0 then return end
    local route = UI.Route(key)
    local step = Engine.CurrentStep(route, skill) or #route + 1
    if key == lastProfession and step > lastStep then
        local text = route[step] and ("%d-%d %s"):format(route[step][1], route[step][2], UI.StepTitle(route[step], route[step][4])) or L.COMPLETE
        Game.Print(L.NEXT_STEP:format(Game.ProfessionName(key), skill, text))
    end
    lastProfession, lastStep = key, step
end

local handlers = {}

function handlers.ADDON_LOADED(name)
    if name ~= ADDON then return end
    ProfessionGuideDB = ProfessionGuideDB or {}
    ns.db = ProfessionGuideDB
    for k, v in pairs(DEFAULTS) do
        if ns.db[k] == nil then ns.db[k] = v end
    end
end

function handlers.PLAYER_LOGIN()
    if not ns.Routes[ns.db.profession] then
        ns.db.profession = ns.Order[1]
        for _, key in ipairs(ns.Order) do -- start with a profession the character has
            if select(2, Game.Skill(key)) > 0 then ns.db.profession = key break end
        end
    end
    UI.UpdateMinimapButton()
end

function handlers.SKILL_LINES_CHANGED()
    if not ns.db.profession then return end -- fires before PLAYER_LOGIN
    announce()
    refreshSoon()
end

handlers.BAG_UPDATE_DELAYED = refreshSoon
handlers.ITEM_DATA_LOAD_RESULT = refreshSoon
handlers.PLAYER_LEVEL_UP = refreshSoon

for event in pairs(handlers) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)

SLASH_PROFESSIONGUIDE1 = "/pg"
SLASH_PROFESSIONGUIDE2 = "/professionguide"
SlashCmdList.PROFESSIONGUIDE = function(msg)
    msg = strtrim(msg):lower()
    if msg == "" then
        UI.Toggle()
    elseif msg == "minimap" then
        ns.db.hideMinimap = not ns.db.hideMinimap
        UI.UpdateMinimapButton()
    else
        Game.Print(L.HELP)
    end
end
