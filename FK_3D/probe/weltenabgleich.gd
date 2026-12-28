extends Probe
## Probierwelt zu "Mit Freunden spielen: Versionscheck und Weltenabgleich"

func titel() -> String: return "Weltenabgleich"

func neues() -> Array: return [
	"Beim Beitreten wird geprüft, ob beide dieselbe Spielversion haben. Wenn nicht, steht da, wer aktualisieren muss.",
	"Einmal pro Minute vergleicht das Spiel im Hintergrund die Welt des Gastes mit der des Gastgebers.",
	"Weicht etwas ab, wird nur dieser Teil ausgebessert. Erst wenn das nicht hilft, lädt der Gast die ganze Welt neu.",
	"Im Fenster „Mit Freunden spielen“ sieht der Gast, ob die Welten gleich sind.",
	"Fehler behoben: Kam ein weiterer Freund dazu, konnte den anderen eine Änderung entgehen.",
]

func liste() -> Array: return [
	{"text": "Raum eröffnen, mit dem zweiten Gerät beitreten: Mit derselben Version klappt es wie bisher."},
	{"text": "Mit einer älteren Version beitreten (zum Beispiel der letzten fertigen ZIP): Der Gast kommt nicht herein, und beim Gastgeber steht, wer aktualisieren muss."},
	{"text": "Zwei Minuten zusammen bauen und herumlaufen, dann beim Gast das Fenster „Mit Freunden spielen“ öffnen: Dort steht „Eure Welten sind gleich“.", "wo": "platz"},
	{"text": "Beide Bildschirme vergleichen: Häuser, Felder, Bäume, Vorräte und Frettchennamen stimmen überein.", "wo": "feld"},
	{"text": "Beim Gast ruckelt nichts, auch nicht auf dem iPhone."},
	{"text": "Beim Gastgeber ruckelt nichts, auch auf einer großen Karte."},
]

func welt() -> void:
	technik(3, 3)
	for p in [Vector2i(12, -9), Vector2i(12, -5), Vector2i(10, -9), Vector2i(8, -9)]: vorkommen("WOOD", p.x, p.y)
	for p in [Vector2i(-11, -7), Vector2i(-10, -9)]: vorkommen("STONE", p.x, p.y)
	for p in [Vector2i(-11, -3), Vector2i(-10, -1)]: vorkommen("BERRIES", p.x, p.y)
	baue("LUMBERJACK", 8, -6, "", 2); baue("SAWMILL", 6, 4, "", 2); baue("BERRY_GATHERER", -8, -3, "", 2); baue("FARMHOUSE", -7, 5, "", 2)
	for i in 3: baue("HOUSE", -4 + i * 3, -7)
	orte["platz"] = mitte + Vector2i(0, 6); orte["feld"] = mitte + Vector2i(-7, 5)
	vorrat({"BERRIES": 200, "WOOD": 200, "STONE": 150, "PLANKS": 80, "TOOLS": 20, "WATER": 200, "SCIENCE": 300})
