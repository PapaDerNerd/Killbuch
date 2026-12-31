# Killbuch

## 0.11.0
- Neuer Abschnitt "Feindliche Fraktion": 17 seltene Gegner der Allianz für die Horde, 3 seltene Gegner der Horde für die Allianz
- Dafür gibt es einen eigenen Titel. Für die normalen Zonen zählen diese Gegner nicht
- Wer davon schon unter "Zusätzlich entdeckt" stand, zieht automatisch um, Kills bleiben erhalten
- Neues Hilfekapitel dazu

## 0.10.2
Mehr Verlässlichkeit, viele Hinweise stammen aus einer zweiten Prüfung des Codes:
- Titel gibt es nur noch, wenn die Gegnerliste vollständig geladen ist. Ohne QuestieDB reichte bisher ein einziger Kill für "Hat wirklich alle erwischt"
- Selbst gefundene Gegner stehen jetzt unter "Zusätzlich entdeckt" und zählen nicht für Gebiete und Titel. Bisher machte schon das Ansehen einer feindlichen Wache ein Gebiet größer
- Dungeons: Unbekannte Namen landen nicht mehr bei einem Gegner irgendwo auf der Welt, sondern stehen in `/killbuch status` als "noch nicht zugeordnet"
- Bosse werden zusätzlich an ihrer Nummer erkannt, auch bei Kämpfen mit mehreren Bossen
- Dungeon-Kills direkt nach dem Einloggen oder `/reload` gehen nicht mehr verloren
- Namenlose Gegner bekommen ihren Namen, sobald du sie wiedersiehst
- Deutsch: Weibliche Gegner werden strenger zugeordnet
- Der Hilfetext verspricht nicht mehr zu viel

## 0.10.1
- Eigene Titel für die Flusslande und die Insel Zephras
- Lange Gebietsnamen im Titelkapitel werden nicht mehr abgeschnitten

## 0.10.0
- Titel, nur zum Spaß: Jedes komplette Gebiet bringt einen witzigen Titel, 87 gibt es insgesamt
- Neues Kapitel "Titel" (lila Lesezeichen oder `/killbuch titel`): verdiente zuerst, dann die Gebiete, bei denen am wenigsten fehlt
- Ein verdienter Titel lässt sich anklicken und steht dann unter deinem Namen im Buch
- Schon komplette Gebiete werden beim ersten Start nachgetragen
- Behoben: Die Seite "Alle Gegner" zeigte Überschrift und Fortschritt von "Unbekannte Zone"

## 0.9.1
- Deutsch: Weibliche Gegner in Dungeons zählen zum passenden Eintrag, zum Beispiel "Hexenmeisterin der Sengenden Klinge" zu "Searingblade-Hexenmeister"

## 0.9.0
- Kills in Dungeons und Raids zählen jetzt: über die Erfahrungsmeldung, über geplünderte Leichen und bei Bossen über die Meldung zum Bosskampf
- Schnelles Plündern wird zuverlässiger erkannt
- `/killbuch status` zeigt die Dungeon-Kills getrennt an

## 0.8.2
- "Fehler melden" zeigt jetzt auch den Link zu den Kommentaren auf CurseForge, für alle ohne GitHub-Konto

## 0.8.1
- Hilfe: schlanker Scrollbalken passend zum Buch
- Kommazahlen stehen auf Deutsch mit Komma (12,9 %)

## 0.8.0
- Neues Kapitel "Statistik" (grünes Lesezeichen oder `/killbuch statistik`): Tag, Woche und Monat
- Kills, neue Gegner und verschiedene Gegner im Vergleich zum vorherigen Zeitraum
- Balkendiagramm nach Stunden oder Tagen, häufigste Gegner und Zonen
- Rekordtag, Schnitt pro Jagdtag und Jagdtage in Folge
- Für Charakter oder Account, wie das restliche Buch

## 0.7.0
- Neues Aussehen: Das Killbuch ist jetzt ein aufgeschlagenes Buch mit Ledereinband und Pergamentseiten
- Links das Inhaltsverzeichnis mit den Zonen, rechts das Kapitel mit den Gegnern
- Beim Wechsel der Zone blättert die Seite um, mit Geräusch
- Lange Kapitel haben mehrere Seiten: blättern mit den Pfeilen oder dem Mausrad
- Lesezeichen oben für Hilfe und Charakter/Account
- `/killbuch animation` schaltet das Umblättern aus und wieder ein

## 0.6.1
- Neuer englischer Name: "Slaybook" statt "Killbook", weil es auf CurseForge schon ein PvP-Addon namens Killbook gibt. Auf Deutsch bleibt es "Killbuch"
- Befehl `/slaybook` ersetzt `/killbook`, `/killbuch` geht weiter

## 0.6.0
- Neuer Knopf "Fehler melden" in der Hilfe (oder `/killbuch melden`): fertiger Link zum Kopieren, der die Meldung auf GitHub schon ausfüllt

## 0.5.0
- Eingebaute Hilfe auf Deutsch und Englisch: Knopf "Hilfe" im Buch oder `/killbuch hilfe`
- Rechtsklick auf einen Gegner entfernt den Wegpunkt wieder
- Behoben: Mit aktivem Event-Filter öffnete sich das Buch mit leerer Liste

## 0.4.0
- 38 neue seltene Forever-Gegner stehen von Anfang an in der Liste
- Neuer Abschnitt "Events": Winterhauch, Mondfest, Elementarinvasion und Geißelinvasion
- Omen, seine Diener und die Gegner der Geißelinvasion ergänzt
- Event-Gegner zählen nicht mehr zu ihrer Zone, so lässt sich jede Zone jederzeit komplett machen
- Neuer Filter "Typ: Event"

## 0.3.1
- Englischer Titel: Das Addon heißt außerhalb des deutschen Clients jetzt "Killbook"
- Behoben: "Zone 10073" und "Zone 10074" zeigen jetzt den Namen des Kontinents

## 0.3.0
- Neu: englische Oberfläche. Deutscher Client = Deutsch, alle anderen Sprachen = Englisch
- Zusätzlicher Befehl `/killbook`
- Hilfs-NPCs werden jetzt in jeder Sprache aussortiert
- Behoben: "Unsichtbarer" im Dämmerwald fehlte in der Liste
- Kleinigkeit: "1 Kill" statt "1 Kills"

## 0.2.0
- Knopf an der Minimap: Linksklick öffnet das Buch, Rechtsklick wechselt Charakter/Account, Ziehen verschiebt ihn
- Tooltip am Knopf zeigt den Fortschritt der aktuellen Zone und insgesamt
- `/killbuch minimap` blendet den Knopf aus und ein

## 0.1.1
- Behoben: Kills durch Begleiter zählen jetzt (Jägertier, Dämon, Elementar und andere Helfer)
- Gegner, die einem anderen Spieler gehören, zählen weiterhin nicht
- `/killbuch status` zeigt Begleiter-Kills getrennt an

## 0.1.0
- Erste Version: Gegnerliste nach Zonen und Dungeons, erledigt mit Haken, Datum des ersten Kills und Anzahl, offene Gegner ausgegraut
- Umschalten zwischen Charakter und Account
- Suche, Filter (offen/erledigt, Elite/Selten/Boss), Sortierung per Klick auf die Spalten
- Meldung mit Sound beim ersten Kill, Kill-Anzahl im Tooltip
- Klick auf einen Gegner setzt einen TomTom-Wegpunkt
- Gegner, die in QuestieDB fehlen, werden beim ersten Sehen nachgetragen
