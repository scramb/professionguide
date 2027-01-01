-- Professions, rank requirements and trainers (source: WoW Forever guides on classic.goldgoblin.net).
-- Stormwind coordinates are for the current city map, the guides partly still use the one from Classic Era.
-- Trainer / book vendor: { npcID, name, uiMapID, x, y }
local _, ns = ...

-- skill, character level needed to raise the cap to 150 / 225 / 300
local CRAFT = { { 50, 10 }, { 125, 20 }, { 200, 35 } }
local GATHER = { { 50 }, { 125 }, { 200 } }

ns.Order = { "alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking", "tailoring",
    "mining", "herbalism", "skinning", "cooking", "firstaid", "fishing" }

local function all(t) return { t, t, t, t } end

-- line = skill line ID, spell = profession spell (localized name and icon)
-- A / H: trainers for apprentice, journeyman, expert, artisan
ns.Professions = {
    alchemy = { line = 171, spell = 2259, ranks = CRAFT,
        A = { { 5500, "Tel'Athir", 1453, 55.5, 85.6 }, { 5499, "Lilyssia Nightbreeze", 1453, 55.7, 86.1 }, { 4160, "Ainethil", 1457, 55.6, 24.6 }, { 7948, "Kylanna Windwhisper", 1444, 32.6, 43.8 } },
        H = { { 11046, "Whuut", 1454, 55.8, 32.9 }, { 3347, "Yelmak", 1454, 56.8, 33.0 }, { 4611, "Doctor Herbert Halsey", 1458, 48.8, 73.4 }, { 1386, "Rogvar", 1435, 48.2, 55.4 } } },
    blacksmithing = { line = 164, spell = 2018, ranks = CRAFT,
        A = { { 10277, "Groum Stonebeard", 1455, 52.3, 41.9 }, { 10276, "Rotgath Stonebeard", 1455, 52.4, 42.6 }, { 4258, "Bengus Deepforge", 1455, 52.5, 41.5 }, { 2836, "Brikk Keencraft", 1434, 29.0, 75.6 } },
        H = { { 10266, "Ug'thok", 1454, 80.8, 23.7 }, { 1383, "Snarl", 1454, 79.6, 23.3 }, { 3355, "Saru Steelfury", 1454, 82.3, 23.0 }, { 2836, "Brikk Keencraft", 1434, 29.0, 75.6 } } },
    enchanting = { line = 333, spell = 7411, ranks = CRAFT, artisanNote = "ANNORA",
        A = { { 11068, "Betty Quin", 1453, 53.0, 73.7 }, { 1317, "Lucan Cordell", 1453, 52.9, 74.5 }, { 11072, "Kitta Firewind", 1429, 64.9, 70.7 }, { 11073, "Annora", 1418, 65.3, 42.6 } },
        H = { { 11066, "Jhag", 1454, 53.5, 38.6 }, { 3345, "Godan", 1454, 53.9, 38.7 }, { 11074, "Hgarth", 1442, 49.2, 57.2 }, { 11073, "Annora", 1418, 65.3, 42.6 } } },
    engineering = { line = 202, spell = 4036, ranks = CRAFT,
        A = { { 11028, "Jemma Quikswitch", 1455, 67.8, 43.8 }, { 11029, "Trixie Quikswitch", 1455, 67.8, 43.2 }, { 5174, "Springspindle Fizzlegear", 1455, 68.4, 44.0 }, { 8736, "Buzzek Bracketswing", 1446, 52.2, 27.6 } },
        H = { { 2857, "Thund", 1454, 75.8, 24.6 }, { 3412, "Nogg", 1454, 75.8, 25.2 }, { 11017, "Roxxik", 1454, 76.0, 25.0 }, { 8736, "Buzzek Bracketswing", 1446, 52.2, 27.6 } } },
    leatherworking = { line = 165, spell = 2108, ranks = CRAFT,
        A = { { 11083, "Darianna", 1457, 64.4, 21.2 }, { 11081, "Faldron", 1457, 64.4, 21.4 }, { 4212, "Telonis", 1457, 64.4, 21.4 }, { 11097, "Drakk Stonehand", 1425, 13.4, 43.4 } },
        H = { { 3008, "Mak", 1456, 42.2, 43.2 }, { 11084, "Tarn", 1456, 42.4, 43.0 }, { 3007, "Una", 1456, 41.4, 42.6 }, { 11098, "Hahrana Ironhide", 1444, 74.4, 43.0 } } },
    tailoring = { line = 197, spell = 3908, ranks = CRAFT,
        A = { { 1300, "Lawrence Schneider", 1453, 53.5, 81.5 }, { 5567, "Sellandus", 1453, 52.2, 83.1 }, { 1346, "Georgio Bolero", 1453, 53.1, 81.4 }, { 11052, "Timothy Worthington", 1445, 66.2, 51.6 } },
        H = { { 11048, "Victor Ward", 1458, 70.2, 29.6 }, { 11049, "Rhiannon Davis", 1458, 70.6, 29.6 }, { 4576, "Josef Gregorian", 1458, 70.6, 30.6 }, { 2399, "Daryl Stack", 1424, 63.6, 20.8 } } },
    mining = { line = 186, spell = 2575, ranks = GATHER,
        A = all({ 4254, "Geofram Bouldertoe", 1455, 50.4, 26.0 }), H = all({ 3357, "Makaru", 1454, 73.0, 26.4 }) },
    herbalism = { line = 182, spell = 9134, ranks = GATHER,
        A = all({ 5566, "Tannysa", 1453, 54.3, 84.1 }), H = all({ 3404, "Jandi", 1454, 55.6, 39.6 }) },
    skinning = { line = 393, spell = 8613, ranks = GATHER,
        A = all({ 6291, "Balthus Stoneflayer", 1455, 39.6, 32.6 }), H = all({ 7088, "Thuwd", 1454, 63.2, 45.2 }) },
    -- expert: book (item), artisan: quest
    cooking = { line = 185, spell = 2550, ranks = { { 50 }, { 125, item = 16072 }, { 225, 35, quest = "Clamlette Surprise", mats = { [12207] = 12, [7974] = 10, [8932] = 20 } } },
        A = { { 1430, "Tomas", 1429, 44.2, 66.0 }, { 1430, "Tomas", 1429, 44.2, 66.0 }, { 3955, "Shandrina", 1440, 49.6, 67.0 }, { 8125, "Dirge Quikcleave", 1446, 52.6, 28.0 } },
        H = { { 3399, "Zamja", 1454, 57.6, 53.6 }, { 3399, "Zamja", 1454, 57.6, 53.6 }, { 12033, "Wulan", 1443, 26.2, 69.8 }, { 8125, "Dirge Quikcleave", 1446, 52.6, 28.0 } } },
    firstaid = { line = 129, spell = 3273, ranks = { { 50 }, { 125, item = 16084 }, { 225, 35, quest = "Triage" } },
        A = { { 2327, "Shaina Fuller", 1453, 53.0, 44.7 }, { 2327, "Shaina Fuller", 1453, 53.0, 44.7 }, { 2805, "Deneb Walker", 1417, 27.0, 58.8 }, { 12939, "Doctor Gustaf VanHowzen", 1445, 67.6, 48.8 } },
        H = { { 3373, "Arnok", 1454, 34.0, 84.4 }, { 3373, "Arnok", 1454, 34.0, 84.4 }, { 13476, "Balai Lok'Wein", 1445, 36.4, 30.4 }, { 12920, "Doctor Gregory Victor", 1417, 73.4, 36.8 } } },
    fishing = { line = 356, spell = 7620, ranks = { { 50, 10 }, { 125, 20, item = 16083 }, { 225, 35, quest = "Nat Pagle, Angler Extreme" } },
        A = { { 1651, "Lee Brown", 1429, 47.6, 62.2 }, { 1651, "Lee Brown", 1429, 47.6, 62.2 }, { 2626, "Old Man Heming", 1434, 27.4, 77.0 }, { 12919, "Nat Pagle", 1445, 58.6, 60.0 } },
        H = { { 3332, "Lumak", 1454, 69.8, 29.6 }, { 3332, "Lumak", 1454, 69.8, 29.6 }, { 2626, "Old Man Heming", 1434, 27.4, 77.0 }, { 12919, "Nat Pagle", 1445, 58.6, 60.0 } } },
}
