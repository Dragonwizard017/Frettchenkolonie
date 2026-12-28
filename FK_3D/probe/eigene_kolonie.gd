extends Probe
## Probierwelt zu "Mit Freunden spielen, Stufe 4: Eigene Kolonie"

func titel() -> String: return "Eigene Kolonie"

func neues() -> Array: return [
	"Beim Beitreten gibt es drei Möglichkeiten: „Zusammen spielen“, „Eigene Kolonie“ oder „Nur zuschauen“.",
	"Wer eine eigene Kolonie bekommt, sucht sich auf derselben Karte einen Platz fürs Rathaus und startet mit fünf Frettchen.",
	"Jede Kolonie hat ihr eigenes Lager, ihre eigene Forschung und eigene Aufträge.",
	"Bauen, verkaufen und benennen kann jeder nur bei sich.",
	"Ist ein Freund nicht da, ruht seine Kolonie. Niemand hungert, und beim nächsten Mal geht es genau dort weiter.",
	"Wer zusammen spielt, sieht jetzt auch die Aufträge der Kolonie.",
	"Alte Spielstände laufen weiter wie bisher.",
]

func liste() -> Array: return [
	{"text": "Allein: Mias Dorf ansehen. Dort lässt sich nichts bauen, und im Gebäudefenster fehlen Verkaufen und Ausbauen.", "wo": "mia"},
	{"text": "Mias Frettchen stehen still, weil Mia nicht da ist. In deinem Dorf läuft alles weiter.", "wo": "mia"},
	{"text": "Raum eröffnen, mit dem zweiten Gerät „Eigene Kolonie“ wählen: Beim Gastgeber fragt eine Karte danach."},
	{"text": "Nach „Erlauben“ sieht der Gast oben eine Karte. „Guten Platz zeigen“ springt zu einem freien Platz, „Hier gründen“ stellt das Dorf hin."},
	{"text": "Der Gast baut ein Haus und forscht. Lager und Forschung des Gastgebers bleiben, wie sie sind.", "wo": "platz"},
	{"text": "Der Gast geht und kommt mit einem neuen Code wieder: Er landet ohne neue Frage in seinem Dorf."},
	{"text": "In einer eigenen Welt speichern, laden und neuen Raum eröffnen: Beide Dörfer sind noch da."},
	{"text": "Einen alten Spielstand laden: Alles gehört dir und läuft wie vorher."},
	{"text": "iPhone: Passen das Beitreten-Fenster und die Karte zum Platzwählen gut auf den Bildschirm?"},
]

func welt() -> void:
	technik(3, 3)
	for p in [Vector2i(12, -9), Vector2i(12, -5), Vector2i(10, -9), Vector2i(8, -9)]: vorkommen("WOOD", p.x, p.y)
	for p in [Vector2i(-11, -7), Vector2i(-10, -9)]: vorkommen("STONE", p.x, p.y)
	for p in [Vector2i(-11, -3), Vector2i(-10, -1)]: vorkommen("BERRIES", p.x, p.y)
	baue("LUMBERJACK", 8, -6, "", 2); baue("SAWMILL", 6, 4, "", 2); baue("BERRY_GATHERER", -8, -3, "", 2)
	for i in 3: baue("HOUSE", -4 + i * 3, -7)
	orte["platz"] = mitte + Vector2i(0, 6)
	var k: Vector2i = gc.call("guter_platz", [])
	if k.x >= 0 and int(gc.call("gruenden_fuer", 1, "Dorf von Mia", k.x, k.y)) >= 0: orte["mia"] = k
	vorrat({"BERRIES": 200, "WOOD": 200, "STONE": 150, "PLANKS": 80, "TOOLS": 20, "WATER": 200, "SCIENCE": 300})
