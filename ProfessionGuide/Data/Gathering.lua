-- Routes for gathering professions and fishing, based on the WoW Forever guides on classic.goldgoblin.net.
-- Step: { from, to, items = { gathered itemIDs }, zones / A / H = { uiMapIDs }, spells = { smelting }, level = {min, max}, note = "..." }
--   zones = both factions, A / H = Alliance / Horde only
local _, ns = ...

ns.Routes.mining = { goldgoblin = {
    { 1, 65, items = { 2770 }, spells = { 2657 }, A = { 1429, 1439, 1426 }, H = { 1411, 1420, 1412 }, note = "MINING_COPPER" },
    { 65, 125, items = { 2771, 2775 }, spells = { 3304, 2659, 2658 }, zones = { 1413, 1441 }, note = "MINING_TIN" },
    { 125, 175, items = { 2772, 2776 }, spells = { 3307, 3308 }, zones = { 1443, 1418 }, note = "MINING_IRON" },
    { 175, 245, items = { 3858, 7911 }, zones = { 1418, 1427, 1447, 1446 }, note = "MINING_MITHRIL" },
    { 245, 275, items = { 10620 }, zones = { 1449, 1448, 1419 }, note = "MINING_THORIUM" },
    { 275, 300, items = { 10620, 12363 }, zones = { 1449, 1452, 1428, 1423 }, note = "MINING_RICH" },
} }

ns.Routes.herbalism = { goldgoblin = {
    { 1, 50, items = { 2447, 765, 2449 }, A = { 1429, 1426, 1438 }, H = { 1420, 1411, 1412 } },
    { 50, 70, items = { 785, 2449 }, A = { 1439, 1436 }, H = { 1421, 1413 } },
    { 70, 100, items = { 2450, 3820 }, A = { 1439, 1432, 1433 }, H = { 1442, 1421 }, note = "HERB_STRANGLEKELP" },
    { 100, 115, items = { 2453, 2450 }, zones = { 1442, 1424, 1440 } },
    { 115, 125, items = { 3355, 3369 }, zones = { 1434, 1417, 1437, 1441 } },
    { 125, 160, items = { 3356, 3357 }, zones = { 1434, 1440, 1442, 1437, 1424 }, note = "HERB_LIFEROOT" },
    { 160, 185, items = { 3818, 3821 }, zones = { 1434, 1435 } },
    { 185, 205, items = { 3358, 3356 }, zones = { 1434, 1425, 1435 } },
    { 205, 230, items = { 4625, 8831 }, zones = { 1427, 1446, 1419 } },
    { 230, 270, items = { 8838, 8831, 8845, 13464 }, zones = { 1425 }, note = "HERB_HINTERLANDS" },
    { 270, 300, items = { 13463, 8846, 13465, 13466 }, zones = { 1448, 1422, 1423, 1452 }, note = "HERB_FELWOOD" },
} }

ns.Routes.skinning = { goldgoblin = {
    { 1, 50, items = { 2934, 2318 }, level = { 5, 10 }, A = { 1429, 1426, 1438 }, H = { 1411, 1412, 1420 } },
    { 50, 100, items = { 2318 }, level = { 13, 20 }, A = { 1432, 1436, 1439 }, H = { 1413 } },
    { 100, 150, items = { 2318, 2319 }, level = { 20, 28 }, A = { 1437, 1433 }, H = { 1413, 1424 }, note = "SKIN_RAPTORS" },
    { 150, 225, items = { 2319, 4234 }, level = { 28, 38 }, zones = { 1424, 1434, 1417 }, note = "SKIN_YETIS" },
    { 225, 250, items = { 4234, 4304 }, level = { 38, 46 }, zones = { 1444, 1434 }, note = "SKIN_FERALAS" },
    { 250, 300, items = { 4304, 8170 }, level = { 50, 56 }, zones = { 1449, 1444, 1452 }, note = "SKIN_UNGORO" },
} }

ns.Routes.fishing = { goldgoblin = {
    { 1, 75, items = { 6291, 6289 }, A = { 1429, 1426, 1438 }, H = { 1412, 1411, 1420 }, note = "FISH_START" },
    { 75, 150, items = { 6289, 6308 }, A = { 1453, 1457 }, H = { 1454, 1456, 1458 }, note = "FISH_CITY" },
    { 150, 225, items = { 8365 }, zones = { 1445, 1434 }, note = "FISH_DUSTWALLOW" },
    { 225, 300, items = { 13758, 13759, 13760 }, zones = { 1444, 1446 }, note = "FISH_FERALAS" },
} }
