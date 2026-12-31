-- Killbuch: Titel. Für jedes komplette Gebiet gibt es einen, nur zum Spaß und nur im Buch.
local ADDON, ns = ...
local Data, L, Book = ns.Data, ns.L, ns.Book
local Titles = {}
ns.Titles = Titles

-- ZonenID = { deutsch, englisch }. Gebiete ohne Eintrag bekommen "Schrecken von ...".
local NAMES = {
    [1] = { "Schneeschieber der Vernichtung", "Snow Shoveler of Doom" },
    [3] = { "Staubwedel des Todes", "Feather Duster of Death" },
    [4] = { "Türsteher am Portal", "Portal Bouncer" },
    [8] = { "Berufspessimist", "Professional Pessimist" },
    [10] = { "Angst im Dunkeln? Welche Angst?", "Afraid of No Dark" },
    [11] = { "General in Gummistiefeln", "General in Rubber Boots" },
    [12] = { "Kerzendieb im Dienst", "Taker of Candles" },
    [14] = { "Kaktus-Knutscher", "Cactus Hugger" },
    [15] = { "Mückenstich-Millionär", "Mosquito Bite Millionaire" },
    [16] = { "Naga-Bademeister", "Naga Lifeguard" },
    [17] = { "Überlebender des Brachland-Chats", "Barrens Chat Survivor" },
    [28] = { "Erntehelfer der Verdammten", "Harvest Hand of the Damned" },
    [33] = { "Dschungelführer ohne Rückfahrt", "Jungle Guide, One Way Only" },
    [36] = { "Oger-Ernährungsberater", "Ogre Dietitian" },
    [38] = { "Angler ohne Geduld", "Angler without Patience" },
    [40] = { "Vogelscheuchen-Scheuche", "Scarer of Scarecrows" },
    [41] = { "Klingelstreich-König von Karazhan", "Ding Dong Ditcher of Karazhan" },
    [44] = { "Gnoll-Dompteur", "Gnoll Tamer" },
    [45] = { "Raptoren-Reisebüro", "Raptor Travel Agent" },
    [46] = { "Barfuß über glühende Kohlen", "Barefoot on Hot Coals" },
    [47] = { "Troll-Nachbarschaftswache", "Troll Neighborhood Watch" },
    [51] = { "Schornsteinfeger im Akkord", "Chimney Sweep on Overtime" },
    [85] = { "Friedhofsgärtner", "Graveyard Gardener" },
    [130] = { "Worgen-Friseur", "Worgen Barber" },
    [139] = { "Seuchenschutzbeauftragter", "Plague Safety Officer" },
    [141] = { "Baumumarmer mit Axt", "Tree Hugger with an Axe" },
    [148] = { "Strandspaziergänger des Grauens", "Beachcomber of Dread" },
    [209] = { "Hundefänger mit Schlossblick", "Dogcatcher with a Castle View" },
    [215] = { "Zähler aller Grashalme", "Counter of Every Blade of Grass" },
    [267] = { "Albtraum der Bauernhöfe", "Farmyard Nightmare" },
    [331] = { "Förster im Blutrausch", "Berserk Forester" },
    [357] = { "Yeti-Kuschler", "Yeti Cuddler" },
    [361] = { "Schleim-Sommelier", "Slime Sommelier" },
    [400] = { "Akupunkteur im Großformat", "Large-Scale Acupuncturist" },
    [405] = { "Paartherapeut der Zentauren", "Centaur Couples Therapist" },
    [406] = { "Harpyien-Rupfer", "Harpy Plucker" },
    [440] = { "Sonnenbrand-Veteran", "Sunburn Veteran" },
    [490] = { "Dino-Dosenöffner", "Dino Can Opener" },
    [491] = { "Stachelschwein-Streichler", "Quilboar Petter" },
    [616] = { "Gipfelstürmer ohne Einladung", "Uninvited Summiteer" },
    [618] = { "Frostbeulen-Feinschmecker", "Frostbite Connoisseur" },
    [717] = { "Gefängnisdirektor auf Probe", "Prison Warden on Probation" },
    [718] = { "Träger der Ohrstöpsel", "Wearer of Earplugs" },
    [719] = { "Tiefsee-Klempner", "Deep Sea Plumber" },
    [721] = { "Strahlender Sieger", "Radiant Winner" },
    [722] = { "Knochenbrecher mit Diplom", "Certified Bonebreaker" },
    [796] = { "Klosterschüler mit Hausverbot", "Banned from the Monastery" },
    [1176] = { "Sandkasten-Schreck", "Sandbox Menace" },
    [1337] = { "Archäologe mit Axt", "Archaeologist with an Axe" },
    [1377] = { "Kammerjäger mit Überstunden", "Exterminator on Overtime" },
    [1477] = { "Tempeltaucher ohne Badehose", "Temple Diver without Trunks" },
    [1497] = { "Kanalratte ehrenhalber", "Honorary Sewer Rat" },
    [1519] = { "Ordnungsamt Sturmwind", "Stormwind Parking Warden" },
    [1581] = { "Landratte mit Kaperbrief", "Landlubber with a Pirate License" },
    [1583] = { "Treppensteiger der Spitzenklasse", "Stair Climber Supreme" },
    [1584] = { "Verlaufen, aber siegreich", "Lost but Victorious" },
    [1637] = { "Held der Hinterhöfe", "Back Alley Hero" },
    [1977] = { "Beschwerdestelle für Schlangen", "Snake Complaints Desk" },
    [2017] = { "Brandschutzbeauftragter", "Fire Safety Inspector" },
    [2057] = { "Schulschwänzer mit Schwert", "Dropout with a Sword" },
    [2100] = { "Prinzessinnen-Schreck", "Princess Pest" },
    [2159] = { "Welpen-Babysitter", "Whelp Babysitter" },
    [2257] = { "Schwarzfahrer", "Fare Dodger" },
    [2437] = { "Heizungsmonteur im Keller von Orgrimmar", "Basement Heating Engineer of Orgrimmar" },
    [2557] = { "Aufsicht der düsteren Bibliothek", "Collector of Overdue Books" },
    [2597] = { "Veteran der Schneeballschlacht", "Snowball Fight Veteran" },
    [2677] = { "Allergisch gegen Schuppen", "Allergic to Scales" },
    [2717] = { "Grillmeister des Feuerfürsten", "Barbecue Master of the Firelord" },
    [3358] = { "Besetzer des Sägewerks", "Lumber Mill Landlord" },
    [3428] = { "Großabnehmer für Insektenspray", "Bulk Buyer of Bug Spray" },
    [3429] = { "Käfersammler", "Beetle Collector" },
    [3456] = { "Spinnenphobiker a. D.", "Former Arachnophobe" },
    [10073] = { "Einmal quer durch Kalimdor", "Once Across Kalimdor" },
    [10074] = { "Landvermesser der Königreiche", "Surveyor of Kingdoms" },
    [16550] = { "Seepferdchen mit Auszeichnung", "Swimming Badge with Honors" },
    [16554] = { "Schlundstopfer", "Maw Stuffer" },
    [16591] = { "Testschläfer im Flussbett", "Riverbed Mattress Tester" },
    [16593] = { "Überflieger ohne Flugschein", "High Flyer without a License" },
    [16611] = { "Raumpfleger der Ruinen", "Ruins Janitor" },
    [16667] = { "Terrassen-Rowdy", "Terrace Troublemaker" },
    [16842] = { "Hausbesetzer von Krol'dok", "Squatter of Krol'dok" },
    winter = { "Retter der Geschenke", "Saver of Presents" },
    lunar = { "Beauftragter für Böller", "Firecracker Officer" },
    elemental = { "Wetterfrosch", "Weather Forecaster" },
    scourge = { "Geister-Putzkraft", "Ghost Cleaner" },
    foeA = { "Löwenzahn-Pflücker", "Dandelion Picker" },
    foeH = { "Benimmlehrer für Orcs", "Etiquette Coach for Orcs" },
    unknown = { "Ahnungslos, aber gründlich", "Clueless but Thorough" },
    all = { "Hat wirklich alle erwischt", "Actually Got Them All" },
}
local LANGUAGE = GetLocale() == "deDE" and 1 or 2
local ALL = "all"

local account, char, page, list, count

------------------------------------------------------------------ Logik
local function zoneName(id)
    if id == ALL then return L.ALL_ENEMIES end
    return Data.zones[id] and Data.zones[id].name
end

function Titles.Name(id)
    return NAMES[id] and NAMES[id][LANGUAGE] or L.TITLE_FALLBACK:format(zoneName(id) or "?")
end

local function progress(entries, kills)
    local done = 0
    for _, entry in ipairs(entries) do
        if ns.EntryKills(entry, kills) > 0 then done = done + 1 end
    end
    return done, #entries
end

local function entriesOf(id)
    return id == ALL and Data.Counted() or Data.zones[id].entries
end

-- Verdient bleibt verdient, auch wenn später neue Gegner dazukommen.
local function earn(store, id)
    if store.titles[id] or not Data.complete then return false end
    local done, total = progress(entriesOf(id), store.kills)
    if total == 0 or done < total then return false end
    store.titles[id] = time()
    return true
end

local function celebrate(id)
    if not char.title then char.title = id end
    ns.UI.TitleToast(Titles.Name(id), zoneName(id))
    ns.Chat(L.CHAT_TITLE:format(zoneName(id), Titles.Name(id)))
end

function Titles.Prepare(accountDB, charDB)
    account, char = accountDB, charDB
    account.titles = account.titles or {}
    char.titles = char.titles or {}
end

-- Nach einem ersten Kill: Ist das Gebiet jetzt komplett? true = es gab einen Titel
function Titles.Check(zoneID)
    if not Data.ready or Data.zones[zoneID].extra then return false end
    local result = false
    for _, id in ipairs({ zoneID, ALL }) do
        local forChar, forAccount = earn(char, id), earn(account, id)
        if forChar or forAccount then
            celebrate(id)
            result = true
        end
    end
    return result
end

-- Nach dem Laden: Gebiete, die schon vor den Titeln komplett waren
function Titles.CatchUp()
    local fresh = {}
    local ids = { ALL }
    for id, zone in pairs(Data.zones) do
        if not zone.extra then ids[#ids + 1] = id end
    end
    for _, id in ipairs(ids) do
        local forChar, forAccount = earn(char, id), earn(account, id)
        if forChar or forAccount then fresh[#fresh + 1] = id end
    end
    if #fresh == 1 then
        celebrate(fresh[1])
    elseif #fresh > 1 then
        ns.Chat(L.CHAT_TITLES:format(#fresh))
    end
end

function Titles.Worn()
    local id = char.title
    if id and (char.titles[id] or account.titles[id]) then return Titles.Name(id) end
end

function Titles.Wear(id)
    if char.title == id then char.title = nil else char.title = id end
    ns.Changed()
end

function Titles.IsEarned(id) return ns.Store().titles[id] ~= nil end

-- Verdiente zuerst, dann die Gebiete, bei denen am wenigsten fehlt
local function build()
    local items, earned = {}, 0
    local store = ns.Store()
    local ids = { ALL }
    for id, zone in pairs(Data.zones) do
        if not zone.extra then ids[#ids + 1] = id end
    end
    for _, id in ipairs(ids) do
        local got, total = progress(entriesOf(id), store.kills)
        local when = store.titles[id]
        if when then earned = earned + 1 end
        items[#items + 1] = { id = id, place = zoneName(id), when = when, got = got, total = total,
            share = total > 0 and got / total or 0 }
    end
    table.sort(items, function(a, b)
        if (a.when ~= nil) ~= (b.when ~= nil) then return a.when ~= nil end
        if a.when and a.when ~= b.when then return a.when > b.when end
        if a.share ~= b.share then return a.share > b.share end
        if a.total ~= b.total then return a.total < b.total end
        return tostring(a.id) < tostring(b.id)
    end)
    return items, earned
end

------------------------------------------------------------------ Seite im Buch
function Titles.CreatePage(window, tools, openZone)
    local ink, text, INK, RED = tools.ink, tools.text, tools.INK, tools.RED
    page = CreateFrame("Frame", nil, window)
    page:SetPoint("TOPLEFT", Book.SPINE, -Book.PAGE_TOP)
    page:SetSize(Book.PAGE_WIDTH, Book.PAGE_HEIGHT)

    local title = ink(text(page, "QuestTitleFont", "CENTER"), RED)
    title:SetPoint("TOP", 6, -20)
    title:SetText(L.TITLES)
    count = ink(text(page, "GameFontHighlightSmall", "CENTER"), INK, 0.75)
    count:SetPoint("TOP", 6, -46)
    local hint = ink(text(page, "GameFontHighlightSmall", "CENTER"), INK, 0.6)
    hint:SetPoint("BOTTOM", 6, 24)
    hint:SetText(L.TITLES_HINT)

    local function setup(row)
        row.tick = row:CreateTexture(nil, "ARTWORK")
        row.tick:SetSize(16, 16)
        row.tick:SetPoint("LEFT", 2, 0)
        row.tick:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        row.label = text(row, "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", 22, 0)
        row.label:SetWidth(238)
        row.place = text(row, "GameFontHighlightSmall", "RIGHT")
        row.place:SetPoint("RIGHT", -4, 0)
        row.place:SetWidth(144)
        row:SetScript("OnClick", function(self)
            local item = self.item
            if not item then return end
            if item.when then Titles.Wear(item.id) else openZone(item.id == ALL and 0 or item.id) end
        end)
        row:SetScript("OnEnter", function(self)
            local item = self.item
            if not item then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(item.when and Titles.Name(item.id) or L.TITLE_SECRET, 1, 1, 1)
            GameTooltip:AddLine(item.place .. "  " .. item.got .. "/" .. item.total, 0.8, 0.8, 0.8)
            if item.when then GameTooltip:AddLine(L.TITLE_EARNED:format(date(L.DATE, item.when)), 0.4, 0.9, 0.4) end
            GameTooltip:AddLine(item.when and (item.id == char.title and L.TITLE_REMOVE or L.TITLE_WEAR)
                or L.TITLE_OPEN, 0.88, 0.67, 0.25)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    local function update(row, item)
        local alpha = item.when and 1 or 0.6
        row.mark:SetShown(item.when ~= nil and item.id == char.title)
        row.tick:SetShown(item.when ~= nil)
        -- Fehlende Titel brauchen kaum Platz, dafür passt der ganze Gebietsname
        row.label:SetWidth(item.when and 238 or 60)
        row.place:SetWidth(item.when and 144 or 320)
        row.label:SetText(item.when and Titles.Name(item.id) or "? ? ?")
        row.place:SetText(item.when and item.place or (item.place .. "  " .. item.got .. "/" .. item.total))
        ink(row.label, INK, alpha)
        ink(row.place, INK, item.when and 0.75 or alpha)
    end
    list = tools.list(page, 436, 462, setup, update)
    list:SetPoint("TOPLEFT", 30, -72)
    return page
end

function Titles.Refresh(toTop)
    if not page or not page:IsShown() then return end
    local items, earned = build()
    list:SetItems(items, toTop)
    count:SetText(L.TITLES_COUNT:format(earned, #items))
end
