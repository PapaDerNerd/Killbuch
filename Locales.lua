-- Killbuch: Texte. Deutscher Client = Deutsch, alle anderen = Englisch.
local ADDON, ns = ...

local L = {
    TITLE = "Killbook",
    REPORT_BUTTON = "Report a bug", REPORT_TITLE = "Report a bug or suggest something",
    REPORT_STEPS = "1. Press Ctrl+C to copy the link.\n2. Paste it into your browser with Ctrl+V.\n3. Describe what happened and submit it on GitHub (account required).",
    REPORT_PRIVACY = "The link contains addon and game version, language, class, zone and kill detection numbers. No character or realm name.",
    REPORT_CURSEFORGE = "No GitHub account? Leave a comment on CurseForge:",
    REPORT_SUBJECT = "Bug: ", REPORT_QUESTION = "What happened? What did you expect?",
    HELP_BUTTON = "Help", HELP_BACK = "Back",
    RIGHTCLICK_WAYPOINT = "Right-click: remove waypoint", WAYPOINT_REMOVED = "Waypoint removed.",
    HELP = {
        { "The book", "Pick a zone, dungeon or event on the left to see its enemies on the right. A green check mark means you have killed that enemy, together with the date of your first kill and your kill count. Greyed out enemies are still missing.\n\nThe bar at the bottom shows your progress. The book opens in the zone you are in." },
        { "Setting waypoints", "1. Install and enable the TomTom addon.\n2. Click an enemy in the list on the right.\n3. TomTom now shows you the way.\n\nIf you are in the same zone, the waypoint goes to the closest known spot, otherwise to one of the known spots. For dungeon enemies it leads to the entrance. Rare enemies may not be there right now.\n\nThe next click replaces the old waypoint. Right-click any enemy to remove it. If no location is known, Killbook tells you in chat." },
        { "Searching, filtering, sorting", "Search: type part of a name. Select \"All enemies\" on the left to search every zone.\n\nAll / Missing / Done: shows only what you want to see.\n\nType: every click switches between All, Elite, Rare, Boss and Event.\n\nSorting: click Enemy, Level, First kill or Count. Click again to reverse the order." },
        { "Character or account", "The button at the top right switches between the kills of this character and the kills of all your characters. Both are always recorded." },
        { "What counts as a kill?", "Your own killing blows, kills by your pets and helpers (hunter pets, demons, elementals, totems) and kills by your group.\n\nEnemies tagged by other players and critters do not count. Kills from before you installed the addon cannot be read.\n\nTip: keep enemy nameplates on, so kills by helpers are detected reliably. In dungeons and raids, WoW Forever can hide which enemy died, so kills there may not be counted." },
        { "New enemies and events", "Enemies missing from the list are added as soon as you see them. That is why totals can grow.\n\nEvent enemies have their own section at the bottom of the zone list and do not count towards their zone." },
        { "Minimap button", "Left-click opens the book, right-click switches between character and account. Drag it to move it around the minimap." },
        { "Commands", "/killbook - open or close the book\n/killbook help - this help\n/killbook report - report a bug\n/killbook minimap - hide or show the minimap button\n/killbook status - version and kill detection info" },
        { "Something is wrong?", "The list is almost empty: install and enable Questie or QuestieDB, that is where the enemies come from.\n\nA kill was not counted: use the \"Report a bug\" button below." },
    },
    RANK_ELITE = "Elite", RANK_RARE_ELITE = "Rare Elite", RANK_BOSS = "Boss", RANK_RARE = "Rare",
    TYPE = "Type: %s", TYPE_ALL = "All", TYPE_EVENT = "Event",
    EVENTS = "Events", EVENT_WINTER = "Winter Veil", EVENT_LUNAR = "Lunar Festival",
    EVENT_ELEMENTAL = "Elemental Invasion", EVENT_SCOURGE = "Scourge Invasion",
    DATE = "%Y-%m-%d", DATETIME = "%Y-%m-%d, %H:%M",

    -- Fenster
    TOTAL_ONE = "1 kill in total", TOTAL = "%d kills in total",
    LOADING = "Loading enemy list ...",
    SCOPE_CHAR = "Showing: Character", SCOPE_ACCOUNT = "Showing: Account",
    STATE_ALL = "All", STATE_OPEN = "Missing", STATE_DONE = "Done",
    HEAD_NAME = "Enemy", HEAD_LEVEL = "Level", HEAD_FIRST = "First kill", HEAD_COUNT = "Count",
    ALL_ENEMIES = "All enemies", ZONES = "Zones", DUNGEONS = "Dungeons and Raids",
    UNKNOWN_ZONE = "Unknown zone", ZONE_ID = "Zone %d", UNKNOWN_ENEMY = "Unknown enemy (no. %d)",

    -- Tooltips
    LEVEL = "Level %s", FIRST_KILL = "First kill", LAST_KILL = "Last kill", KILLED = "Killed",
    CLICK_WAYPOINT = "Click: set TomTom waypoint",
    UNIT_KILLED = "Killbook: killed %d×", UNIT_MISSING = "Killbook: not in your book yet!",
    MM_PROGRESS_CHAR = "All enemies (Character)", MM_PROGRESS_ACCOUNT = "All enemies (Account)",
    MM_LEFT = "Left-click: open", MM_RIGHT = "Right-click: switch Character/Account",
    MM_DRAG = "Drag: move",

    -- Meldungen
    TOAST_NEW = "New in your Killbook: %s", TOAST_COMPLETE = "Zone complete: %s",
    CHAT_NEW = "New in your book: |cffffffff%s|r (%s %d/%d)",
    CHAT_READY = "%d enemies loaded. Open with /killbook",
    NEED_TOMTOM = "You need TomTom for waypoints.",
    NO_SPAWN = "No known location for %s.",
    WAYPOINT = "Waypoint: %s, %s %.1f / %.1f", ENTRANCE = "%s (entrance)",
    MM_HIDDEN = "Minimap button hidden. Bring it back with /killbook minimap",
    MM_SHOWN = "Minimap button shown.",
    NO_QUESTIEDB = "QuestieDB is not active. Without it, Killbook only lists enemies you meet yourself.",
    LOAD_ERROR = "Could not load the enemy list: %s",

    -- /killbook status
    STATUS = "Version %s, %d enemies listed, %s", STATUS_READY = "fully loaded", STATUS_LOADING = "still loading",
    STATUS_KILLS = "Kills detected: %d by kill event, %d by death (pets), %d by loot, %d messages unreadable",
    STATUS_MISSING = "Not available: %s",
}

if GetLocale() == "deDE" then
    L = {
        TITLE = "Killbuch",
        REPORT_BUTTON = "Fehler melden", REPORT_TITLE = "Fehler melden oder etwas vorschlagen",
        REPORT_STEPS = "1. Kopiere den Link mit Strg+C.\n2. Füge ihn mit Strg+V in deinen Browser ein.\n3. Beschreibe, was passiert ist, und schick es auf GitHub ab (Konto nötig).",
        REPORT_PRIVACY = "Im Link stehen Addon- und Spielversion, Sprache, Klasse, Zone und die Zahlen der Kill-Erkennung. Kein Charakter- oder Servername.",
        REPORT_CURSEFORGE = "Kein GitHub-Konto? Schreib einen Kommentar auf CurseForge:",
        REPORT_SUBJECT = "Fehler: ", REPORT_QUESTION = "Was ist passiert? Was hättest du erwartet?",
        HELP_BUTTON = "Hilfe", HELP_BACK = "Zurück",
        RIGHTCLICK_WAYPOINT = "Rechtsklick: Wegpunkt entfernen", WAYPOINT_REMOVED = "Wegpunkt entfernt.",
        HELP = {
            { "Das Buch", "Wähle links eine Zone, einen Dungeon oder ein Event, rechts stehen die Gegner. Ein grüner Haken heißt: schon getötet, mit Datum des ersten Kills und Anzahl. Ausgegraute Gegner fehlen dir noch.\n\nDer Balken unten zeigt deinen Fortschritt. Das Buch öffnet sich in der Zone, in der du gerade bist." },
            { "Wegpunkte setzen", "1. Installiere und aktiviere das Addon TomTom.\n2. Klicke rechts in der Liste auf einen Gegner.\n3. TomTom zeigt dir jetzt den Weg.\n\nBist du in derselben Zone, führt der Wegpunkt zum nächsten bekannten Fundort, sonst zu einem der bekannten Fundorte. Bei Dungeon-Gegnern geht es zum Eingang. Seltene Gegner sind vielleicht gerade nicht da.\n\nDer nächste Klick ersetzt den alten Wegpunkt. Ein Rechtsklick auf einen beliebigen Gegner entfernt ihn. Ist kein Fundort bekannt, steht das im Chat." },
            { "Suchen, filtern, sortieren", "Suche: Tippe einen Teil des Namens ein. Mit \"Alle Gegner\" links durchsuchst du alle Zonen.\n\nAlle / Offen / Erledigt: zeigt nur, was du sehen willst.\n\nTyp: Jeder Klick wechselt zwischen Alle, Elite, Selten, Boss und Event.\n\nSortieren: Klicke auf Gegner, Stufe, Erster Kill oder Anzahl. Ein zweiter Klick dreht die Reihenfolge um." },
            { "Charakter oder Account", "Der Knopf oben rechts wechselt zwischen den Kills dieses Charakters und den Kills aller deiner Charaktere. Gespeichert wird immer beides." },
            { "Was zählt als Kill?", "Deine eigenen Todesstöße, Kills deiner Begleiter und Helfer (Jägertiere, Dämonen, Elementare, Totems) und Kills deiner Gruppe.\n\nGegner, die anderen Spielern gehören, und Kleintiere zählen nicht. Kills vor der Installation lassen sich nicht auslesen.\n\nTipp: Lass gegnerische Namensplaketten an, damit Kills von Helfern sicher erkannt werden. In Dungeons und Raids kann WoW Forever verbergen, welcher Gegner gestorben ist. Kills dort zählen deshalb eventuell nicht." },
            { "Neue Gegner und Events", "Fehlt ein Gegner in der Liste, kommt er dazu, sobald du ihn siehst. Deshalb kann die Gesamtzahl wachsen.\n\nEvent-Gegner haben einen eigenen Abschnitt ganz unten in der Zonenliste und zählen nicht zu ihrer Zone." },
            { "Minimap-Knopf", "Linksklick öffnet das Buch, Rechtsklick wechselt zwischen Charakter und Account. Mit Ziehen verschiebst du ihn um die Minimap." },
            { "Befehle", "/killbuch - Buch öffnen oder schließen\n/killbuch hilfe - diese Hilfe\n/killbuch melden - Fehler melden\n/killbuch minimap - Minimap-Knopf aus- oder einblenden\n/killbuch status - Version und Infos zur Kill-Erkennung" },
            { "Etwas klappt nicht?", "Die Liste ist fast leer: Installiere und aktiviere Questie oder QuestieDB, von dort kommen die Gegner.\n\nEin Kill wurde nicht gezählt: Nutze unten den Knopf \"Fehler melden\"." },
        },
        RANK_ELITE = "Elite", RANK_RARE_ELITE = "Selten-Elite", RANK_BOSS = "Boss", RANK_RARE = "Selten",
        TYPE = "Typ: %s", TYPE_ALL = "Alle", TYPE_EVENT = "Event",
        EVENTS = "Events", EVENT_WINTER = "Winterhauch", EVENT_LUNAR = "Mondfest",
        EVENT_ELEMENTAL = "Elementarinvasion", EVENT_SCOURGE = "Geißelinvasion",
        DATE = "%d.%m.%Y", DATETIME = "%d.%m.%Y, %H:%M",

        TOTAL_ONE = "1 Kill insgesamt", TOTAL = "%d Kills insgesamt",
        LOADING = "Gegnerliste wird geladen ...",
        SCOPE_CHAR = "Zeigt: Charakter", SCOPE_ACCOUNT = "Zeigt: Account",
        STATE_ALL = "Alle", STATE_OPEN = "Offen", STATE_DONE = "Erledigt",
        HEAD_NAME = "Gegner", HEAD_LEVEL = "Stufe", HEAD_FIRST = "Erster Kill", HEAD_COUNT = "Anzahl",
        ALL_ENEMIES = "Alle Gegner", ZONES = "Zonen", DUNGEONS = "Dungeons und Raids",
        UNKNOWN_ZONE = "Unbekannte Zone", ZONE_ID = "Zone %d", UNKNOWN_ENEMY = "Unbekannter Gegner (Nr. %d)",

        LEVEL = "Stufe %s", FIRST_KILL = "Erster Kill", LAST_KILL = "Letzter Kill", KILLED = "Getötet",
        CLICK_WAYPOINT = "Klick: TomTom-Wegpunkt setzen",
        UNIT_KILLED = "Killbuch: %d× getötet", UNIT_MISSING = "Killbuch: noch nicht im Buch!",
        MM_PROGRESS_CHAR = "Alle Gegner (Charakter)", MM_PROGRESS_ACCOUNT = "Alle Gegner (Account)",
        MM_LEFT = "Linksklick: öffnen", MM_RIGHT = "Rechtsklick: Charakter/Account wechseln",
        MM_DRAG = "Ziehen: verschieben",

        TOAST_NEW = "Neu im Killbuch: %s", TOAST_COMPLETE = "Zone komplett: %s",
        CHAT_NEW = "Neu im Buch: |cffffffff%s|r (%s %d/%d)",
        CHAT_READY = "%d Gegner geladen. Öffnen mit /killbuch",
        NEED_TOMTOM = "Für Wegpunkte brauchst du TomTom.",
        NO_SPAWN = "Für %s ist kein Fundort bekannt.",
        WAYPOINT = "Wegpunkt: %s, %s %.1f / %.1f", ENTRANCE = "%s (Eingang)",
        MM_HIDDEN = "Minimap-Knopf ausgeblendet. Zurückholen: /killbuch minimap",
        MM_SHOWN = "Minimap-Knopf eingeblendet.",
        NO_QUESTIEDB = "QuestieDB ist nicht aktiv. Ohne QuestieDB zeigt das Killbuch nur Gegner, die du selbst triffst.",
        LOAD_ERROR = "Gegnerliste konnte nicht geladen werden: %s",

        STATUS = "Version %s, %d Gegner in der Liste, %s", STATUS_READY = "fertig geladen", STATUS_LOADING = "lädt noch",
        STATUS_KILLS = "Kills erkannt: %d über Kill-Event, %d über Tod (Begleiter), %d über Beute, %d Meldungen nicht lesbar",
        STATUS_MISSING = "Nicht verfügbar: %s",
    }
end

-- Tippfehler bei Schlüsseln sofort melden statt still "nil" anzeigen
ns.L = setmetatable(L, { __index = function(_, key) error("Killbuch: Text fehlt: " .. tostring(key), 2) end })
