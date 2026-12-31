-- Killbuch: Gegnerliste. Liest QuestieDB nur aus, es werden keine Daten mitgeliefert.
local ADDON, ns = ...
local L = ns.L

local Data = {
    ready = false,   -- Liste fertig aufgebaut
    complete = false, -- QuestieDB ganz eingelesen, nur dann gibt es Titel
    core = {},       -- Einträge aus QuestieDB, ohne "Zusätzlich entdeckt"
    entries = {},    -- alle Einträge
    byId = {},       -- NpcID -> Eintrag
    zones = {},      -- ZonenID -> { id, name, dungeon, entries }
}
ns.Data = Data

local CONTRACT = 7

-- Neutrale, angreifbare Fraktionen (Eber, Wölfe, Krebse, Troggs ...).
-- QuestieDB führt sie als "freundlich zu beiden".
local NEUTRAL = { [7] = true, [15] = true, [32] = true, [36] = true, [76] = true,
    [168] = true, [189] = true, [1094] = true, [1574] = true }

-- Hilfs-NPCs, geprüft am englischen Namen, damit es in jeder Sprache gleich ist
local JUNK = { "trigger", "invisible", "^%[", "credit", "dummy", "spawner",
    "archery target" }

-- Event-Gegner gibt es nur zeitweise. Sie stehen in eigenen Abschnitten statt in ihrer
-- Zone, damit man jede Zone das ganze Jahr über komplett machen kann.
local EVENTS = {
    winter = { 13602 },
    lunar = { 15466, 15467 },
    elemental = { 14454, 14455, 14457, 14458, 14460, 14461, 14462, 14464 },
    scourge = { 14682, 14684, 14686, 14690, 14693, 14695, 14697, 16141, 16143, 16298, 16299,
        16379, 16380, 16382, 16383, 16394, 16422, 16423, 16437, 16438 },
}
local EVENT_NAMES = { winter = L.EVENT_WINTER, lunar = L.EVENT_LUNAR,
    elemental = L.EVENT_ELEMENTAL, scourge = L.EVENT_SCOURGE }
local eventOf = {}
for event, ids in pairs(EVENTS) do
    for _, id in ipairs(ids) do eventOf[id] = event end
end

-- Ab dieser NpcID stammen Gegner aus WoW Forever selbst
local FIRST_FOREVER_ID = 249000

-- Weniger Gegner heißt: QuestieDB wurde nur teilweise gelesen (zuletzt rund 3.800)
local MIN_ENTRIES = 3000

-- Selbst gefundene Gegner stehen in einem eigenen Abschnitt und zählen nicht für Titel.
-- Sonst würde schon das Ansehen einer feindlichen Wache ein Gebiet verlängern.
local EXTRA = "extra"

-- Seltene Gegner der anderen Fraktion. Auch sie stehen in einem eigenen Abschnitt, sonst
-- könnten Horde und Allianz dieselbe Zone nicht gleich gut komplett machen.
local FOES = {
    foeA = L.FOE_ALLIANCE, -- jagt die Horde
    foeH = L.FOE_HORDE,    -- jagt die Allianz
}
local ownSide -- "A" oder "H", so steht es auch in QuestieDB

local lib, dungeons, subZones, areaToMap, mapToArea, instanceToArea
local dungeonAlias = {}
local groups = {}   -- "Zone|Name" -> Eintrag

-- string.lower kennt keine Umlaute
local UMLAUT = { ["Ä"] = "ä", ["Ö"] = "ö", ["Ü"] = "ü" }
function ns.Lower(s)
    return (s:lower():gsub("\195[\132\150\156]", UMLAUT))
end

local function isJunk(name)
    local lower = name:lower()
    for _, pattern in ipairs(JUNK) do
        if lower:find(pattern) then return true end
    end
    return false
end

local function loadTable(private, key)
    local result = {}
    for _, field in ipairs({ key, key .. "Override" }) do
        local source = private[field]
        if type(source) == "string" then source = assert(loadstring(source))() end
        if type(source) == "table" then
            for k, v in pairs(source) do result[k] = v end
        end
    end
    return result
end

local function loadZones()
    local zoneDB = lib.Support.Get("ZoneDB")
    dungeons = zoneDB.private.dungeons or {}
    subZones = loadTable(zoneDB.private, "subZoneToParentZone")
    areaToMap = loadTable(zoneDB.private, "areaIdToUiMapId")
    mapToArea = loadTable(zoneDB.private, "uiMapIdToAreaId")
    instanceToArea = zoneDB.instanceIdToAreaId or {}

    -- Manche Dungeons haben mehrere Zonen-IDs: alle auf die kleinste legen.
    local byName = {}
    for id, dungeon in pairs(dungeons) do
        local name = dungeon[1]
        if not byName[name] or id < byName[name] then byName[name] = id end
    end
    for id, dungeon in pairs(dungeons) do
        local main = byName[dungeon[1]]
        if id ~= main then dungeonAlias[id] = main end
        for _, other in ipairs(dungeon[2] or {}) do
            if other ~= main then dungeonAlias[other] = main end
        end
    end
end

local function canonicalZone(zone)
    zone = zone or 0
    for _ = 1, 5 do
        local nextZone = dungeonAlias[zone] or (subZones and subZones[zone])
        if not nextZone or nextZone == zone then break end
        zone = nextZone
    end
    return zone
end

local function zoneName(id)
    if EVENT_NAMES[id] then return EVENT_NAMES[id] end
    if FOES[id] then return FOES[id] end
    if id == EXTRA then return L.EXTRA end
    if id == "unknown" then return L.UNKNOWN_ZONE end
    local name = C_Map.GetAreaInfo(id)
    if name and name ~= "" then return name end
    if dungeons and dungeons[id] then return dungeons[id][1] end
    -- Kontinente haben in QuestieDB künstliche Zonen-IDs: Name kommt von der Karte
    local map = areaToMap and areaToMap[id]
    local info = map and map > 0 and C_Map.GetMapInfo(map)
    if info and info.name and info.name ~= "" then return info.name end
    return L.ZONE_ID:format(id)
end

local function getZone(id)
    local zone = Data.zones[id]
    if not zone then
        zone = { id = id, name = zoneName(id), entries = {},
            dungeon = dungeons ~= nil and dungeons[id] ~= nil, event = EVENT_NAMES[id] ~= nil,
            foe = FOES[id] ~= nil, extra = id == EXTRA }
        Data.zones[id] = zone
    end
    return zone
end

-- Gleichnamige Gegner derselben Zone (mehrere NpcIDs) werden ein Eintrag.
local function add(id, name, lo, hi, rank, zoneID)
    if Data.byId[id] then return Data.byId[id] end
    local place = canonicalZone(zoneID)
    -- Die 0 steht im Buch schon für "Alle Gegner"
    local zone = getZone(place == 0 and "unknown" or place)
    local key = zone.id .. "|" .. (name or ("#" .. id))
    local entry = groups[key]
    if not entry then
        entry = { name = name or L.UNKNOWN_ENEMY:format(id), ids = {},
            lo = lo, hi = hi, rank = rank or 0, zone = zone }
        entry.search = ns.Lower(entry.name)
        groups[key] = entry
        Data.entries[#Data.entries + 1] = entry
        zone.entries[#zone.entries + 1] = entry
        if not zone.extra then Data.core[#Data.core + 1] = entry end
    else
        if lo and (not entry.lo or lo < entry.lo) then entry.lo = lo end
        if hi and (not entry.hi or hi > entry.hi) then entry.hi = hi end
        if entry.rank == 0 then entry.rank = rank or 0 end
    end
    entry.ids[#entry.ids + 1] = id
    Data.byId[id] = entry
    return entry
end

function Data.AddLearned(id, info)
    local entry = add(id, info.name, info.lo, info.hi, info.rank, EXTRA)
    if entry.zone.extra and not entry.home then
        entry.home = canonicalZone(info.zone)
        entry.place = zoneName(entry.home == 0 and "unknown" or entry.home)
    end
    return entry
end

-- Trägt nach, was beim ersten Fund noch nicht lesbar war
function Data.UpdateLearned(id, info)
    local entry = Data.byId[id]
    if not entry or not entry.zone.extra then return end
    if info.name then entry.name, entry.search = info.name, ns.Lower(info.name) end
    entry.lo, entry.hi = entry.lo or info.lo, entry.hi or info.hi
    if entry.rank == 0 then entry.rank = info.rank or 0 end
    entry.home = canonicalZone(info.zone)
    entry.place = zoneName(entry.home == 0 and "unknown" or entry.home)
end

-- Was für Fortschritt und Titel zählt
function Data.Counted() return Data.complete and Data.core or Data.entries end

local function positive(n) return n and n > 0 and n or nil end

-- Für Abschnitte, die keine Zone sind: merkt sich zusätzlich, wo der Gegner steht
local function addSpecial(npc, id, lo, hi, section)
    local entry = add(id, npc.Get(id, "name"), lo, hi, npc.Get(id, "rank"), section)
    local zone = canonicalZone(npc.Get(id, "zoneID"))
    if zone ~= 0 then entry.place = zoneName(zone) end
end

local function readNpc(npc, id)
    local get = npc.Get
    local lo, hi = positive(get(id, "minLevel")), positive(get(id, "maxLevel"))
    if eventOf[id] then
        addSpecial(npc, id, lo, hi, eventOf[id])
        return
    end
    local faction = get(id, "factionID")
    local friendly = get(id, "friendlyToFaction")
    local rank = get(id, "rank")
    if ownSide and (friendly == "A" or friendly == "H") and (rank == 2 or rank == 4) and get(id, "spawns") then
        if friendly ~= ownSide then
            addSpecial(npc, id, lo, hi, "foe" .. friendly)
        elseif KillbuchDB.kills[id] and not KillbuchDB.learned[id] then
            -- Ein Charakter der anderen Fraktion hat ihn erlegt: Namen für die Account-Ansicht merken
            KillbuchDB.learned[id] = { name = get(id, "name"), lo = lo, hi = hi, rank = rank,
                zone = get(id, "zoneID") }
        end
        return
    end
    if not faction or faction == 0 then
        -- Gesinnung unbekannt. Neue seltene Forever-Gegner nehmen wir trotzdem auf,
        -- unter den übrigen sind zu viele Haustiere und Reittiere.
        if id < FIRST_FOREVER_ID or friendly or not (rank == 2 or rank == 4)
            or (get(id, "npcFlags") or 0) ~= 0 then return end
    elseif friendly == "AH" then
        if not NEUTRAL[faction] or (get(id, "npcFlags") or 0) ~= 0 then return end
    elseif friendly then
        return
    end
    local name = get(id, "name")
    if not name or name == "" or isJunk(npc.GetRaw(id, "name") or name) then return end
    if not get(id, "spawns") then return end
    add(id, name, lo, hi, rank, get(id, "zoneID"))
end

local function build()
    local side = UnitFactionGroup("player")
    ownSide = side == "Horde" and "H" or side == "Alliance" and "A" or nil
    if type(GetLibQuestieDB) == "function" then
        local err
        lib, err = GetLibQuestieDB(CONTRACT, ADDON)
        if not lib then Data.problem = err end
    else
        Data.problem = L.NO_QUESTIEDB
    end
    if lib then
        loadZones()
        coroutine.yield()
        local ids = lib.Npc.GetAllIds()
        for i = 1, #ids do
            readNpc(lib.Npc, ids[i])
            if i % 25 == 0 then coroutine.yield() end
        end
        Data.complete = #Data.core >= MIN_ENTRIES
    end
    for id, info in pairs(KillbuchDB.learned) do
        if Data.byId[id] then
            KillbuchDB.learned[id] = nil
        else
            Data.AddLearned(id, info)
        end
    end
end

-- Baut die Liste in kleinen Häppchen auf, damit das Spiel nicht ruckelt.
function Data.Start(onReady)
    if Data.thread then return end
    Data.thread = coroutine.create(build)
    local ticker = CreateFrame("Frame")
    ticker:SetScript("OnUpdate", function(self)
        local stop = debugprofilestop() + 4
        repeat
            local ok, err = coroutine.resume(Data.thread)
            if not ok then
                Data.problem = L.LOAD_ERROR:format(tostring(err))
                Data.complete = false
            end
            if not ok or coroutine.status(Data.thread) == "dead" then
                self:SetScript("OnUpdate", nil)
                Data.ready = true
                onReady()
                return
            end
        until debugprofilestop() > stop
    end)
end

function Data.ZoneOfInstance(instance)
    local area = instanceToArea and instanceToArea[instance]
    if area then return canonicalZone(area) end
end

-- Zone, in der du gerade stehst (nil, wenn unbekannt)
function Data.CurrentZone()
    if not mapToArea then return end
    if IsInInstance() then
        local area = instanceToArea[select(8, GetInstanceInfo())]
        if area then return canonicalZone(area) end
    end
    local map = C_Map.GetBestMapForUnit("player")
    for _ = 1, 5 do
        if not map or map == 0 then return end
        if mapToArea[map] then return canonicalZone(mapToArea[map]) end
        local info = C_Map.GetMapInfo(map)
        map = info and info.parentMapID
    end
end

local function mapFor(area)
    local map = areaToMap[area] or areaToMap[canonicalZone(area)]
    if map and map > 0 then return map end
end

-- Nächster bekannter Fundort: uiMapID, x, y (0-1), true bei Dungeon-Eingang
function Data.FindSpawn(entry)
    if not lib then return end
    local playerMap = C_Map.GetBestMapForUnit("player")
    local best
    for _, id in ipairs(entry.ids) do
        for area, points in pairs(lib.Npc.Get(id, "spawns") or {}) do
            local map = mapFor(area)
            local position = map and map == playerMap and C_Map.GetPlayerMapPosition(map, "player")
            for _, point in ipairs(points) do
                local x, y = point[1], point[2]
                if map and x and y and x > 0 and y > 0 then
                    local score = canonicalZone(area) == entry.zone.id and 1000 or 2000
                    if position then
                        local px, py = position:GetXY()
                        score = math.sqrt(((px * 100 - x) * 1.5) ^ 2 + (py * 100 - y) ^ 2)
                    end
                    if not best or score < best.score then
                        best = { score = score, map = map, x = x / 100, y = y / 100 }
                    end
                end
            end
        end
    end
    if best then return best.map, best.x, best.y end
    -- Im Dungeon gibt es keine Koordinaten: zum Eingang führen
    local dungeon = dungeons[entry.zone.id]
    local entrance = dungeon and dungeon[4] and dungeon[4][1]
    local map = entrance and mapFor(entrance[1])
    if map then return map, entrance[2] / 100, entrance[3] / 100, true end
end
