# Slaybook (Killbuch)

*Deutsche Beschreibung weiter unten.*

**How many of Azeroth's enemies have you actually killed?**

Slaybook lists more than 3,700 enemies of WoW Forever, sorted by zone, dungeon and raid. Every enemy you kill gets a check mark, the date of your first kill and a running count. Everything you are still missing stays greyed out until you hunt it down.

![Slaybook open in Durotar](screenshots/en_book_durotar.png)

## Features

- **Collection by zone:** progress for every zone, dungeon and raid, for example Durotar 8/60
- **First kill and count** for every enemy, sortable by name, level, date or count
- **Search and filters:** missing, done, elite, rare, boss, event
- **Enemy faction:** hunt the rare enemies of the other faction, with their own section and title
- **Event enemies** such as the Abominable Greench or Omen have their own section, so every zone can be completed at any time
- **Pet kills count:** hunter pets, warlock demons, mage elementals and other helpers
- **A real book:** leather cover, parchment pages and a page that turns when you switch zones
- **Statistics** for every day, week and month: charts, most killed enemies, zones and your record day
- **Titles:** every completed zone, dungeon or event earns you a funny title, just for fun and kept secret until you get it
- **Character or account:** switch the view with one click
- **"New in your Slaybook" alert** with sound on every first kill
- **Unit tooltip** shows your kill count or "not in your book yet!"
- **TomTom waypoints:** click an enemy to set one, dungeons lead to the entrance, right-click removes it
- **Minimap button** with your current zone progress, can be hidden
- **Built-in help** explains everything in game
- **English and German** interface (the German version is called "Killbuch")

![A page turning to Dustwallow Marsh](screenshots/en_page_turn.png)

## Requirements

- **Questie or QuestieDB** for the enemy list. Without it, Slaybook only lists enemies you meet yourself.
- **TomTom** (optional) for waypoints

## Commands

- `/slaybook` (or `/killbuch`): open the book
- `/slaybook help`: built-in help
- `/slaybook stats`: statistics
- `/slaybook titles`: your titles
- `/slaybook report`: copy a ready-made bug report link
- `/slaybook minimap`: hide or show the minimap button
- `/slaybook status`: version and kill detection info

## Good to know

- Kills count from the moment you install the addon. Earlier kills cannot be read.
- **Dungeons and raids:** WoW Forever hides from addons which enemy died there. Kills count when they give you experience, when you loot the corpse, or when the game reports a boss kill.
- New WoW Forever enemies that are missing from the list are added as soon as you see them. They have their own section and do not count towards zones or titles.
- Enemies tagged by other players do not count. Critters do not count either.
- Keep enemy nameplates on so that kills by helpers without a target of their own are detected reliably.

Enemy data is read from QuestieDB while you play and is not included in this addon. Thanks to the Questie team!

Found a bug or have an idea? Use "Report a bug" in the in-game help or open an issue at https://github.com/PapaDerNerd/Killbuch/issues. Comments on [CurseForge](https://www.curseforge.com/wow/addons/slaybook/comments) are welcome too.

## Installation

Install it from [CurseForge](https://www.curseforge.com/wow/addons/slaybook), or copy the `Killbuch` folder into `World of Warcraft/_forever_/Interface/AddOns` and restart the game.

## License

GPL-3.0

---

# Killbuch

**Wie viele Gegner von Azeroth hast du wirklich schon erlegt?**

Das Killbuch listet über 3.700 Gegner aus WoW Forever, sortiert nach Zonen, Dungeons und Raids. Jeder Kill bekommt einen Haken, das Datum des ersten Kills und einen Zähler. Was dir noch fehlt, bleibt grau, bis du es erlegst.

![Das Killbuch in Durotar](screenshots/de_buch_durotar.png)

## Funktionen

- **Sammeln nach Zonen:** Fortschritt für jede Zone, jeden Dungeon und Raid, z. B. Durotar 8/60
- **Erster Kill und Anzahl** für jeden Gegner, sortierbar nach Name, Stufe, Datum oder Anzahl
- **Suche und Filter:** offen, erledigt, Elite, Selten, Boss, Event
- **Feindliche Fraktion:** Jage die seltenen Gegner der anderen Fraktion, mit eigenem Abschnitt und Titel
- **Event-Gegner** wie der monströse Griesgram oder Omen haben einen eigenen Abschnitt, so lässt sich jede Zone jederzeit komplett machen
- **Begleiter-Kills zählen:** Jägertiere, Dämonen, Elementare und andere Helfer
- **Ein echtes Buch:** Ledereinband, Pergamentseiten und eine Seite, die beim Wechsel der Zone umblättert
- **Statistik** für Tag, Woche und Monat: Diagramme, häufigste Gegner, Zonen und dein Rekordtag
- **Titel:** Jedes komplette Gebiet bringt dir einen witzigen Titel, nur zum Spaß und geheim, bis du ihn hast
- **Charakter oder Account:** Ansicht mit einem Klick wechseln
- **Meldung „Neu im Killbuch“** mit Sound bei jedem ersten Kill
- **Tooltip** am Gegner zeigt deine Kills oder „noch nicht im Buch!“
- **TomTom-Wegpunkte:** Klick auf einen Gegner genügt, bei Dungeons geht es zum Eingang, Rechtsklick entfernt ihn
- **Minimap-Knopf** mit dem Fortschritt der aktuellen Zone, ausblendbar
- **Eingebaute Hilfe** erklärt alles direkt im Spiel
- **Deutsche und englische** Oberfläche

![Eine Seite blättert um](screenshots/en_page_turn.png)

| Meldung beim ersten Kill | Tooltip am Gegner | Minimap-Knopf |
|---|---|---|
| ![Meldung](screenshots/de_meldung.png) | ![Tooltip](screenshots/de_tooltip.png) | ![Minimap](screenshots/de_minimap.png) |

## Voraussetzungen

- **Questie oder QuestieDB** für die Gegnerliste. Ohne zeigt das Killbuch nur Gegner, die du selbst triffst.
- **TomTom** (optional) für Wegpunkte

## Befehle

- `/killbuch`: Buch öffnen
- `/killbuch hilfe`: eingebaute Hilfe
- `/killbuch statistik`: Statistik öffnen
- `/killbuch titel`: deine Titel
- `/killbuch melden`: fertigen Link für eine Fehlermeldung kopieren
- `/killbuch minimap`: Minimap-Knopf aus- oder einblenden
- `/killbuch status`: Version und Infos zur Kill-Erkennung

## Gut zu wissen

- Gezählt wird ab der Installation. Frühere Kills lassen sich nicht auslesen.
- **Dungeons und Raids:** WoW Forever verbirgt dort vor Addons, welcher Gegner gestorben ist. Ein Kill zählt, wenn er dir Erfahrung gibt, wenn du die Leiche plünderst oder wenn das Spiel einen Bosskill meldet.
- Neue Forever-Gegner, die in der Liste fehlen, kommen dazu, sobald du sie siehst. Sie stehen in einem eigenen Abschnitt und zählen nicht für Gebiete und Titel.
- Gegner, die anderen Spielern gehören, zählen nicht. Kleintiere auch nicht.
- Lass gegnerische Namensplaketten an, damit auch Kills von Helfern ohne eigenes Ziel sicher erkannt werden.

Die Gegnerdaten liest das Addon beim Spielen aus QuestieDB, sie sind nicht enthalten. Danke an das Questie-Team!

Fehler gefunden oder eine Idee? Nutze „Fehler melden“ in der Hilfe im Spiel oder melde dich unter https://github.com/PapaDerNerd/Killbuch/issues. Kommentare auf [CurseForge](https://www.curseforge.com/wow/addons/slaybook/comments) sind auch willkommen.
