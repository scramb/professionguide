-- Minimal stand-in for the WoW API. Unknown frame methods are no-ops, unknown globals stay errors.
unpack = unpack or table.unpack
math.atan2 = math.atan2 or math.atan
tinsert = table.insert
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function GetLocale() return TEST_LOCALE end

WORLD = { skills = {}, bags = {}, faction = "Alliance", level = 60, chat = {}, waypoints = {}, timers = {}, frames = {} }
print_real = print
function print(msg) WORLD.chat[#WORLD.chat + 1] = msg end

local widget = {}
widget.__index = function(_, k)
    local m = widget[k]
    if m then return m end
    if type(k) == "string" and k:match("^%u") then return function() end end
end
local function new(parent) return setmetatable({ scripts = {}, shown = true, parent = parent, text = "" }, widget) end
function widget:CreateTexture() return new(self) end
function widget:CreateFontString() return new(self) end
function widget:SetText(t) assert(t ~= nil, "SetText(nil)") self.text = t end
function widget:GetStringWidth() return #self.text * 6 end
function widget:GetStringHeight() return 14 end
function widget:SetSize(w, h) self.w, self.h = w, h end
function widget:SetHeight(h) self.h = h end
function widget:GetWidth() return self.w or 140 end
function widget:GetCenter() return 0, 0 end
function widget:GetEffectiveScale() return 1 end
function widget:SetScript(n, fn) self.scripts[n] = fn end
function widget:RegisterEvent(e) self.events = self.events or {} self.events[e] = true end
function widget:IsShown() return self.shown end
function widget:Show() self:SetShown(true) end
function widget:Hide() self:SetShown(false) end
function widget:SetShown(v)
    assert(type(v) == "boolean", "SetShown needs a boolean")
    local was = self.shown
    self.shown = v
    if v and not was and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function CreateFrame(_, name, parent)
    local f = new(parent)
    WORLD.frames[#WORLD.frames + 1] = f
    if name then _G[name] = f end
    return f
end
UIParent, Minimap, GameTooltip = new(), new(), new()
UISpecialFrames, SlashCmdList = {}, {}

C_Timer = { After = function(_, fn) WORLD.timers[#WORLD.timers + 1] = fn end }
C_SkillInfo = { GetSkillLineInfoByID = function(id)
    local s = WORLD.skills[id]
    return s and { rank = s[1], maxRank = s[2] }
end }
C_Spell = { GetSpellName = function(id) return "Spell " .. id end, GetSpellTexture = function(id) return id end }
C_Item = {
    GetItemNameByID = function(id) return "Item " .. id end, GetItemIconByID = function(id) return id end,
    GetItemCount = function(id) return WORLD.bags[id] or 0 end, RequestLoadItemDataByID = function() end,
    GetItemInfo = function(id) return "Item " .. id, "link" .. id end,
}
C_Map = { GetMapInfo = function(id) return { name = "Map " .. id } end, CanSetUserWaypointOnMap = function() return true end,
    SetUserWaypoint = function(p) WORLD.waypoints[#WORLD.waypoints + 1] = p end }
C_SuperTrack = { SetSuperTrackedUserWaypoint = function() end }
C_TradeSkillUI = { GetRecipeInfo = function() end, OpenTradeSkill = function(id) WORLD.opened = id end, OpenRecipe = function() end }
function CreateVector2D(x, y) return { x = x, y = y } end
function UnitFactionGroup() return WORLD.faction end
function UnitLevel() return WORLD.level end
function InCombatLockdown() return false end
function IsModifiedClick() return false end
function GetMoneyString(c) return c .. "c" end

function FireEvent(event, ...)
    for _, f in ipairs(WORLD.frames) do
        if f.events and f.events[event] then f.scripts.OnEvent(f, event, ...) end
    end
    local timers = WORLD.timers
    WORLD.timers = {}
    for _, fn in ipairs(timers) do fn() end
end
