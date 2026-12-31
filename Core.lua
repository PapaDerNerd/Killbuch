-- Killbuch: Kills erkennen und speichern
local ADDON, ns = ...
local Data, L = ns.Data, ns.L

ns.VERSION = "0.10.2"
ns.RANKS = { L.RANK_ELITE, L.RANK_RARE_ELITE, L.RANK_BOSS, L.RANK_RARE }

local CLASSIFICATION = { elite = 1, rareelite = 2, worldboss = 3, rare = 4 }
local TYPE_CRITTER, TYPE_TOTEM = 8, 11

local account, char          -- gespeicherte Daten
local counted = {}           -- GUID -> Zeit, schon gezählt
local engaged = {}           -- GUID -> Zeit, Gegner gehört dir, deinem Begleiter oder der Gruppe
local plates = {}            -- sichtbare Namensplaketten
local seen = {}              -- NpcID -> Name/Level, diese Sitzung gesehen
local ignored = {}           -- NpcID -> true, Kleintiere und Totems
local targetGUID
local pending = {}           -- Dungeon-Meldungen aus der Ladezeit
local loginTime = 0

------------------------------------------------------------------ Helfer
function ns.Chat(msg) print("|cffe0a030" .. L.TITLE .. ":|r " .. msg) end

-- Forever gibt manche Werte nur als "geheim" heraus. Die darf man nicht anfassen.
local function isSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) or false
end

local function read(fn, ...)
    if not fn then return end
    local ok, a, b = pcall(fn, ...)
    if not ok then return end
    if isSecret(a) then a = nil end
    if isSecret(b) then b = nil end
    return a, b
end

local function npcID(guid)
    if isSecret(guid) or type(guid) ~= "string" then return end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

local function stat(key) account.stats[key] = (account.stats[key] or 0) + 1 end

------------------------------------------------------------------ Abfragen
function ns.Kills()
    return account.scope == "account" and account.kills or char.kills
end

function ns.Store() return account.scope == "account" and account or char end

function ns.IsAccountScope() return account.scope == "account" end

function ns.ToggleScope()
    account.scope = account.scope == "account" and "char" or "account"
    ns.Changed()
end

-- Anzahl, erster Kill, letzter Kill
function ns.EntryKills(entry, kills)
    kills = kills or ns.Kills()
    local n, first, last = 0
    for _, id in ipairs(entry.ids) do
        local k = kills[id]
        if k then
            n = n + k.n
            if not first or k.first < first then first = k.first end
            if not last or k.last > last then last = k.last end
        end
    end
    return n, first, last
end

function ns.Progress(entries)
    local kills, done = ns.Kills(), 0
    for _, entry in ipairs(entries) do
        for _, id in ipairs(entry.ids) do
            if kills[id] then done = done + 1 break end
        end
    end
    return done, #entries
end

function ns.Changed()
    if ns.UI then ns.UI.Refresh() end
end

------------------------------------------------------------------ Nachtragen
-- place: Zone des Fundes, ohne Angabe die aktuelle
local function learn(id, place)
    local info, known = account.learned[id], seen[id]
    if info then
        -- Was beim ersten Mal geheim war, ist jetzt vielleicht bekannt
        if known and known.name and not (info.name and info.lo and info.zone ~= 0) then
            info.name = info.name or known.name
            info.lo, info.hi = info.lo or known.level, info.hi or known.level
            info.rank = (info.rank or 0) ~= 0 and info.rank or known.rank
            if info.zone == 0 then info.zone = Data.CurrentZone() or 0 end
            if Data.ready then
                Data.UpdateLearned(id, info)
                ns.Changed()
            end
        end
        return
    end
    if Data.byId[id] then return end
    known = known or {}
    info = { name = known.name, lo = known.level, hi = known.level, rank = known.rank,
        zone = place or Data.CurrentZone() or 0 }
    account.learned[id] = info
    if Data.ready then
        Data.AddLearned(id, info)
        ns.Changed()
    end
end

local function inspect(unit)
    local guid = read(UnitGUID, unit)
    local id = npcID(guid)
    if not id then return end
    if unit == "target" then targetGUID = guid end
    if seen[id] and seen[id].name then return end

    local attackable = read(UnitCanAttack, "player", unit)
    if not attackable or read(UnitPlayerControlled, unit) then return end
    if not Data.byId[id] then
        local typeName, typeID = read(UnitCreatureType, unit)
        if typeID == TYPE_CRITTER or typeID == TYPE_TOTEM
            or typeName == "Kleintier" or typeName == "Critter" or typeName == "Totem" then
            ignored[id] = true
            return
        end
    end
    local level = read(UnitLevel, unit)
    seen[id] = {
        name = read(UnitName, unit),
        level = level and level > 0 and level or nil,
        rank = CLASSIFICATION[read(UnitClassification, unit) or ""] or 0,
    }
    -- Erst eintragen, wenn die Liste steht: sonst ist unklar, ob der Gegner fehlt
    if Data.ready and seen[id].name then learn(id) end
end

------------------------------------------------------------------ Zählen
local function bump(kills, id, now)
    local k = kills[id]
    if k then
        k.n, k.last = k.n + 1, now
    else
        kills[id] = { n = 1, first = now, last = now }
    end
end

-- In Dungeons melden bis zu vier Quellen denselben Kill, aber ohne gemeinsame Kennung.
-- Darum führt jede Quelle ihre eigene Strichliste, und die längste gilt.
local RUN_SECONDS = 1800

local function isNewInRun(entry, source)
    local now, key = time(), entry.ids[1]
    local run = char.run[key]
    if not run or now - run.t > RUN_SECONDS then
        run = { t = now, n = 0 }
        char.run[key] = run
    end
    run.t = now
    run[source] = (run[source] or 0) + 1
    if run[source] <= run.n then return false end
    run.n = run[source]
    return true
end

local function inDungeon()
    local inside, kind = IsInInstance()
    return inside and kind ~= "pvp" and kind ~= "arena"
end

local function record(id, source, runSource)
    learn(id)
    local entry = Data.byId[id]
    if runSource and entry and not isNewInRun(entry, runSource) then return end
    stat(source)
    local before = entry and ns.EntryKills(entry)
    local now = time()
    local anyNew
    for _, store in ipairs({ char, account }) do
        local isNew
        if entry then isNew = ns.EntryKills(entry, store.kills) == 0 else isNew = store.kills[id] == nil end
        ns.Stats.Record(store, id, now, isNew)
        bump(store.kills, id, now)
        anyNew = anyNew or isNew
    end

    if entry and before == 0 then
        local done, total = ns.Progress(entry.zone.entries)
        ns.UI.Toast(entry, done, total)
        ns.Chat(L.CHAT_NEW:format(entry.name, entry.zone.name, done, total))
    end
    if entry and anyNew then ns.Titles.Check(entry.zone.id) end
    ns.Changed()
end

local function countKill(guid, source)
    local id = npcID(guid)
    if not id or counted[guid] then return end
    counted[guid] = time()
    if ignored[id] and not Data.byId[id] then return end
    record(id, source, inDungeon() and "guid" or nil)
end

------------------------------------------------------------------ Begleiter-Kills
-- PARTY_KILL kommt nur bei deinem eigenen Todesstoß. Stirbt ein Gegner durch Tier,
-- Dämon, Elementar oder Totem, meldet das nur UNIT_DIED, und zwar auch für fremde
-- Gegner. Darum merken wir uns im Kampf, welche Gegner dir gehören.
local CLAIM_SECONDS = 60

local function claim(unit)
    local guid = read(UnitGUID, unit)
    if not npcID(guid) or counted[guid] then return end
    local denied = read(UnitIsTapDenied, unit)
    if denied then
        engaged[guid] = nil -- gehört einem anderen Spieler
        return
    end
    if read(UnitIsDead, unit) then
        if engaged[guid] and time() - engaged[guid] <= CLAIM_SECONDS then countKill(guid, "Tod") end
        return
    end
    if denied ~= false then return end -- nicht lesbar: lieber nicht zählen
    if read(UnitCanAttack, "player", unit) == false or read(UnitAffectingCombat, unit) == false then return end
    -- Dein Ziel und das des Begleiters gelten direkt, andere nur, wenn sie auf euch wütend sind
    if unit == "target" or unit == "pettarget"
        or read(UnitThreatSituation, "player", unit) or read(UnitThreatSituation, "pet", unit) then
        engaged[guid] = time()
    end
end

local function fighting()
    return InCombatLockdown() or read(UnitAffectingCombat, "pet")
end

local function scan()
    if not fighting() then return end
    claim("target")
    claim("pettarget")
    for unit in pairs(plates) do claim(unit) end
end

local function onDied(guid)
    if isSecret(guid) then stat("Geheim") return end
    if not npcID(guid) or counted[guid] then return end
    local when = engaged[guid]
    if when and time() - when <= CLAIM_SECONDS then
        countKill(guid, "Tod")
        return
    end
    -- Sofort tot, bevor wir ihn merken konnten: gilt nur für eure Ziele
    if not fighting() then return end
    for _, unit in ipairs({ "target", "pettarget" }) do
        if read(UnitGUID, unit) == guid and read(UnitIsTapDenied, unit) == false then
            countKill(guid, "Tod")
            return
        end
    end
end

-- Reserve, falls ein Kill-Event ausbleibt. Nur Gegner, mit denen du im Kampf warst:
-- fremde Leichen kürschnern zählt nicht.
local function onDungeonLoot()
    if read(IsStealthed) then return end -- Taschendiebstahl, der Gegner lebt noch
    for slot = 1, GetNumLootItems() do
        -- Beim Flächenplündern kommen mehrere Leichen: guid1, Anzahl1, guid2, Anzahl2 ...
        local sources = { pcall(GetLootSourceInfo, slot) }
        for i = 2, sources[1] and #sources or 0, 2 do
            if isSecret(sources[i]) then stat("BeuteGeheim") else countKill(sources[i], "DungeonBeute") end
        end
    end
end

local function onLoot()
    if inDungeon() then return onDungeonLoot() end
    for slot = 1, GetNumLootItems() do
        local guid = read(GetLootSourceInfo, slot)
        if guid and engaged[guid] and not (guid == targetGUID and read(UnitIsDead, "target") == false) then
            countKill(guid, "Beute")
        end
    end
end

------------------------------------------------------------------ Dungeons und Raids
-- Dort verbirgt Forever, wer gestorben ist. Lesbar bleiben die Erfahrungsmeldung,
-- geplünderte Leichen und die Meldung zum Bosskampf.
local XP_FORMATS = { "COMBATLOG_XPGAIN_FIRSTPERSON", "COMBATLOG_XPGAIN_FIRSTPERSON_GROUP",
    "COMBATLOG_XPGAIN_FIRSTPERSON_RAID", "COMBATLOG_XPGAIN_EXHAUSTION1",
    "COMBATLOG_XPGAIN_EXHAUSTION1_GROUP", "COMBATLOG_XPGAIN_EXHAUSTION1_RAID",
    "COMBATLOG_XPGAIN_EXHAUSTION2", "COMBATLOG_XPGAIN_EXHAUSTION4", "COMBATLOG_XPGAIN_EXHAUSTION5" }
local xpPatterns

local function escape(literal) return (literal:gsub("%p", "%%%0")) end

-- Baut aus "%s stirbt, Ihr bekommt %d Erfahrung." ein Suchmuster für den Namen.
-- Alles nach Name und Zahl bleibt weg, dort stehen nur noch Boni.
local function namePattern(format)
    local pattern, from, order, hasName, hasNumber = "^", 1, 0, false, false
    while not (hasName and hasNumber) do
        local start, stop, position, kind = format:find("%%(%d*)%$?[%d%.]*([sd])", from)
        if not start then return end
        order = order + 1
        if position == "" or format:sub(start + 1 + #position, start + 1 + #position) ~= "$" then
            position = order
        end
        pattern = pattern .. escape(format:sub(from, start - 1))
        from = stop + 1
        if kind == "d" then
            hasNumber = true
            pattern = pattern .. "[%d%.,]+"
        elseif tonumber(position) == 1 then
            hasName = true
            pattern = pattern .. "(.-)"
            if hasNumber then -- Name steht zuletzt: bis zum nächsten festen Text lesen
                local following = format:find("%%", from)
                local rest = format:sub(from, following and following - 1)
                pattern = pattern .. (rest ~= "" and escape(rest) or "$")
            end
        else
            pattern = pattern .. ".-"
        end
    end
    return pattern
end

local function nameFromXP(message)
    if not xpPatterns then
        xpPatterns = {}
        for _, key in ipairs(XP_FORMATS) do
            local pattern = type(_G[key]) == "string" and namePattern(_G[key])
            if pattern then xpPatterns[#xpPatterns + 1] = pattern end
        end
    end
    for _, pattern in ipairs(xpPatterns) do
        local name = message:match(pattern)
        if name and name ~= "" then return name end
    end
end

-- Nur in diesem Dungeon suchen. Ein gleicher Name irgendwo auf der Welt ist kein Beweis.
local function findExact(wanted, zoneID)
    local zone, extra = Data.zones[zoneID], Data.zones.extra
    for _, entry in ipairs(zone and zone.entries or {}) do
        if entry.search == wanted then return entry end
    end
    for _, entry in ipairs(extra and extra.entries or {}) do
        if entry.home == zoneID and entry.search == wanted then return entry end
    end
end

-- Auf Deutsch heißen weibliche Gegner anders, die Liste kennt nur die männliche Form.
-- Diese hier sind im Spiel bestätigt und lassen sich nicht aus dem Namen ableiten.
local FEMALE = {
    ["hexenmeisterin der sengenden klinge"] = 11324, -- Searingblade-Hexenmeister
    ["kultistin der sengenden klinge"] = 11322,      -- Searingblade-Kultist
    ["vollstreckerin der sengenden klinge"] = 11323, -- Searingblade-Vollstrecker
}

-- "Ragefire-Schamanin" -> "Ragefire-Schamane": Der ganze Name muss passen
local function findFemale(wanted, zoneID)
    local known = FEMALE[wanted] and Data.byId[FEMALE[wanted]]
    if known then return known end
    for from, word, to in wanted:gmatch("()([^%s%-]+)()") do
        local stem = #word > 5 and word:match("^(.+)in$")
        for _, ending in ipairs(stem and { "", "e", "er" } or {}) do
            local entry = findExact(wanted:sub(1, from - 1) .. stem .. ending .. wanted:sub(to), zoneID)
            if entry then return entry end
        end
    end
end

local function findByName(name, zoneID)
    if not zoneID then return end
    local wanted = ns.Lower(name)
    return findExact(wanted, zoneID) or GetLocale() == "deDE" and findFemale(wanted, zoneID) or nil
end

local function countXP(name, zoneID)
    local entry = findByName(name, zoneID)
    if entry then
        account.unmatched[name] = nil
        record(entry.ids[1], "EP", "xp")
    else
        local zone = Data.zones[zoneID or -1]
        local open = account.unmatched[name] or { n = 0 }
        open.n, open.zone = open.n + 1, zone and zone.name or open.zone
        account.unmatched[name] = open
    end
end

local function countBossName(name, zoneID, source)
    local entry = findByName(name, zoneID)
    if entry then record(entry.ids[1], "Boss", source) end
end

-- ids: Gegnernummern der besiegten Bosse, unabhängig von der Sprache
local function countEncounter(boss, zoneID)
    local found = false
    for _, id in ipairs(boss.ids) do
        if Data.byId[id] then
            record(id, "Boss", "encounter")
            found = true
        end
    end
    if not found and boss.name then countBossName(boss.name, zoneID, "encounter") end
end

-- Kurz nach dem Einloggen fehlt die Liste noch: Meldungen merken, später zählen
local function whenReady(count, what, source)
    if Data.ready then
        count(what, Data.CurrentZone(), source)
    elseif #pending < 200 then
        pending[#pending + 1] = { count, what, select(8, GetInstanceInfo()), source }
    end
end

local function countPending()
    local waiting = pending
    pending = {}
    for _, p in ipairs(waiting) do p[1](p[2], Data.ZoneOfInstance(p[3]), p[4]) end
end

local function onXP(message)
    if not inDungeon() then return end
    if isSecret(message) then stat("EPGeheim") return end
    local name = nameFromXP(message)
    if name then whenReady(countXP, name) end -- sonst zum Beispiel Erfahrung für eine Quest
end

local function plain(v, kind)
    if not isSecret(v) and type(v) == kind then return v end
end

local function onBossKill(_, name)
    name = plain(name, "string")
    if name and inDungeon() then whenReady(countBossName, name, "boss") end
end

local function onEncounterEnd(_, name, _, _, success, units)
    if plain(success, "number") ~= 1 or not inDungeon() then return end
    local boss = { name = plain(name, "string"), ids = {} }
    for _, unit in ipairs(plain(units, "table") or {}) do
        unit = plain(unit, "table") or {}
        local id, health = plain(unit.creatureID, "number"), plain(unit.remainingHealthPercent, "number")
        if id and (health or 0) <= 0 then boss.ids[#boss.ids + 1] = id end
    end
    whenReady(countEncounter, boss)
end

local function unmatchedNames()
    local names = {}
    for name, open in pairs(account.unmatched) do
        names[#names + 1] = ("%s (%d×%s)"):format(name, open.n, open.zone and ", " .. open.zone or "")
    end
    table.sort(names)
    return #names > 0 and table.concat(names, ", ", 1, math.min(#names, 10)) or nil
end

------------------------------------------------------------------ TomTom
local waypoint
function ns.SetWaypoint(entry)
    if not (TomTom and TomTom.AddWaypoint) then
        ns.Chat(L.NEED_TOMTOM)
        return
    end
    local map, x, y, isEntrance = Data.FindSpawn(entry)
    if not map then
        ns.Chat(L.NO_SPAWN:format(entry.name))
        return
    end
    if waypoint and TomTom.RemoveWaypoint then pcall(TomTom.RemoveWaypoint, TomTom, waypoint) end
    local title = isEntrance and L.ENTRANCE:format(entry.name) or entry.name
    waypoint = TomTom:AddWaypoint(map, x, y, { title = title, from = "Killbuch", persistent = false })
    ns.Chat(L.WAYPOINT:format(title, entry.zone.name, x * 100, y * 100))
end

function ns.ClearWaypoint()
    if not waypoint then return end
    if TomTom and TomTom.RemoveWaypoint then pcall(TomTom.RemoveWaypoint, TomTom, waypoint) end
    waypoint = nil
    ns.Chat(L.WAYPOINT_REMOVED)
end

------------------------------------------------------------------ Tooltip
local function onTooltip(tooltip, data)
    if tooltip ~= GameTooltip or not Data.ready or not data then return end
    local id = npcID(data.guid)
    local entry = id and Data.byId[id]
    if not entry then return end
    local n = ns.EntryKills(entry)
    if n > 0 then
        tooltip:AddLine(L.UNIT_KILLED:format(n), 0.4, 0.9, 0.4)
    else
        tooltip:AddLine(L.UNIT_MISSING, 1, 0.65, 0.1)
    end
end

------------------------------------------------------------------ Befehle
local missing

-- Addons kommen nicht ins Internet. Darum gibt es einen fertigen Link zum Kopieren,
-- der die Meldung auf GitHub schon ausfüllt.
local ISSUE_URL = "https://github.com/PapaDerNerd/Killbuch/issues/new"
ns.CURSEFORGE_URL = "https://www.curseforge.com/wow/addons/slaybook/comments"

local function encode(text)
    return (text:gsub("[^%w%-_%.~]", function(c) return ("%%%02X"):format(c:byte()) end))
end

function ns.ReportURL()
    local s = account.stats
    local version, build = GetBuildInfo()
    local _, class = read(UnitClass, "player")
    local zone = Data.zones[Data.CurrentZone() or -1]
    local lines = {
        L.REPORT_QUESTION, "", "", "",
        "---",
        "Killbuch: " .. ns.VERSION,
        ("WoW: %s (%s), %s"):format(tostring(version), tostring(build), GetLocale()),
        "Class: " .. (class or "?"),
        ("Zone: %s%s"):format(zone and zone.name or "?", IsInInstance() and " (instance)" or ""),
        ("Enemies: %d, %s, %s"):format(#Data.entries, Data.ready and "ready" or "loading",
            Data.complete and "complete" or "incomplete"),
        ("Kills: event %d, death %d, loot %d, unreadable %d")
            :format(s.Event or 0, s.Tod or 0, s.Beute or 0, s.Geheim or 0),
    }
    lines[#lines + 1] = ("Dungeon: xp %d, loot %d, boss %d, unreadable xp %d, loot %d")
        :format(s.EP or 0, s.DungeonBeute or 0, s.Boss or 0, s.EPGeheim or 0, s.BeuteGeheim or 0)
    local unmatched = unmatchedNames()
    if unmatched then lines[#lines + 1] = "Unknown names: " .. unmatched end
    if missing then lines[#lines + 1] = "Missing events: " .. missing end
    if Data.problem then lines[#lines + 1] = "Problem: " .. Data.problem:sub(1, 500) end
    return ISSUE_URL .. "?title=" .. encode(L.REPORT_SUBJECT) .. "&body=" .. encode(table.concat(lines, "\n"))
end
function Killbuch_Toggle() ns.UI.Toggle() end

SLASH_KILLBUCH1 = "/killbuch"
SLASH_KILLBUCH2 = "/kbuch"
SLASH_KILLBUCH3 = "/slaybook"
SlashCmdList.KILLBUCH = function(msg)
    if (msg or ""):lower():match("^%s*status") then
        local s = account.stats
        ns.Chat(L.STATUS:format(ns.VERSION, #Data.entries,
            Data.ready and L.STATUS_READY or L.STATUS_LOADING))
        ns.Chat(L.STATUS_KILLS
            :format(s.Event or 0, s.Tod or 0, s.Beute or 0, s.Geheim or 0))
        ns.Chat(L.STATUS_DUNGEON:format(s.EP or 0, s.DungeonBeute or 0, s.Boss or 0,
            s.EPGeheim or 0, s.BeuteGeheim or 0))
        local unmatched = unmatchedNames()
        if unmatched then ns.Chat(L.STATUS_UNMATCHED:format(unmatched)) end
        if missing then ns.Chat(L.STATUS_MISSING:format(missing)) end
        if Data.problem then ns.Chat(Data.problem) end
    elseif (msg or ""):lower():match("^%s*minimap") then
        ns.ToggleMinimapButton()
    elseif (msg or ""):lower():match("^%s*stat") then
        ns.UI.ShowStats()
    elseif (msg or ""):lower():match("^%s*tit[el]") then
        ns.UI.ShowTitles()
    elseif (msg or ""):lower():match("^%s*animation") then
        account.noAnimation = not account.noAnimation or nil
        ns.Chat(account.noAnimation and L.ANIMATION_OFF or L.ANIMATION_ON)
    elseif (msg or ""):lower():match("^%s*hilfe") or (msg or ""):lower():match("^%s*help") then
        ns.UI.ShowHelp()
    elseif (msg or ""):lower():match("^%s*melden") or (msg or ""):lower():match("^%s*report") then
        ns.UI.ShowReport()
    else
        ns.UI.Toggle()
    end
end

------------------------------------------------------------------ Events
local frame = CreateFrame("Frame")
local handlers = {
    PLAYER_TARGET_CHANGED = function()
        targetGUID = nil
        inspect("target")
        scan()
    end,
    UPDATE_MOUSEOVER_UNIT = function() inspect("mouseover") end,
    NAME_PLATE_UNIT_ADDED = function(unit)
        plates[unit] = true
        inspect(unit)
    end,
    NAME_PLATE_UNIT_REMOVED = function(unit) plates[unit] = nil end,
    PLAYER_REGEN_DISABLED = scan,
    UNIT_THREAT_LIST_UPDATE = function(unit)
        if unit and (unit == "target" or plates[unit]) then claim(unit) end
    end,
    UNIT_DIED = onDied,
    PARTY_KILL = function(_, target)
        if isSecret(target) then stat("Geheim") else countKill(target, "Event") end
    end,
    LOOT_OPENED = onLoot,
    LOOT_READY = onLoot, -- beim schnellen Plündern ist das Fenster sonst schon leer
    CHAT_MSG_COMBAT_XP_GAIN = onXP,
    ENCOUNTER_END = onEncounterEnd,
    BOSS_KILL = onBossKill,
    PLAYER_LOGOUT = function()
        -- Kurz gemerkte Leichen, damit Plündern nach /reload nicht doppelt zählt
        char.recent = {}
        for guid, when in pairs(counted) do
            if time() - when < 600 then char.recent[guid] = when end
        end
    end,
}

local function prepare(db)
    db.kills = db.kills or {}
    ns.Stats.Prepare(db)
    return db
end

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        frame:UnregisterEvent("ADDON_LOADED")
        KillbuchDB = prepare(KillbuchDB or {})
        KillbuchCharDB = prepare(KillbuchCharDB or {})
        account, char = KillbuchDB, KillbuchCharDB
        account.learned = account.learned or {}
        account.stats = account.stats or {}
        account.unmatched = account.unmatched or {}
        for name, open in pairs(account.unmatched) do -- bis 0.10.1 stand hier nur die Anzahl
            if type(open) == "number" then account.unmatched[name] = { n = open } end
        end
        loginTime = time()
        ns.Titles.Prepare(account, char)
        char.run = char.run or {}
        for key, run in pairs(char.run) do
            if time() - run.t > RUN_SECONDS then char.run[key] = nil end
        end
        account.scope = account.scope or "char"
        counted = char.recent or {}
        char.recent = nil
        for name in pairs(handlers) do
            if not pcall(frame.RegisterEvent, frame, name) then
                missing = (missing and missing .. ", " or "") .. name
            end
        end
        C_Timer.NewTicker(0.25, scan)
        ns.CreateMinimapButton()
        if TooltipDataProcessor and Enum.TooltipDataType then
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, onTooltip)
        end
    elseif event == "PLAYER_LOGIN" then
        C_Timer.After(3, function()
            Data.Start(function()
                -- Kills aus der Ladezeit, die nicht in der Liste stehen
                -- Bei älteren Kills wissen wir nicht mehr, wo es war
                for id, kill in pairs(account.kills) do learn(id, kill.last < loginTime and 0 or nil) end
                countPending()
                if Data.problem then ns.Chat(Data.problem) end
                if not Data.complete then ns.Chat(L.TITLES_PAUSED) end
                ns.Chat(L.CHAT_READY:format(#Data.entries))
                ns.Titles.CatchUp()
                ns.Changed()
            end)
        end)
    else
        handlers[event](...)
    end
end)
