extends Probe
## Probierwelt zu "Auf den Feldern wächst sichtbar Getreide"

func titel() -> String: return "Getreide auf den Feldern"

func neues() -> Array: return [
	"Auf den Feldern wächst jetzt sichtbar Getreide: erst Ackerfurchen, dann grüne Halme, am Ende goldene Ähren.",
	"Das Getreide wiegt sich im Wind, und im Winter liegt Schnee darauf.",
	"Nach der Ernte sieht man wieder die leeren Furchen.",
]

func liste() -> Array: return [
	{"text": "Die drei Äcker vergleichen: leere Furchen, halbhohes Grün, reifes Gold. Erkennt man sofort, was erntereif ist?", "wo": "acker"},
	{"text": "Einem reifen Feld zusehen: Die Frettchen vom Bauernhof ernten es, danach sieht man die leeren Furchen.", "wo": "reif"},
	{"text": "Das Tempo auf 3x stellen: Die grünen Halme werden langsam höher und zum Schluss golden.", "wo": "gruen"},
	{"text": "Im Baumenü mit dem Feld-Werkzeug ein eigenes Feld malen und wieder entfernen. Furchen und Pflanzen erscheinen und verschwinden sofort."},
	{"text": "Als Frettchen durch das Getreide laufen: Sieht es auch aus der Nähe gut aus?", "wo": "halme", "frettchen": true},
	{"text": "Mit der Kamera über den ganzen Acker fahren: Läuft das Spiel dabei flüssig?", "wo": "acker"},
]

func welt() -> void:
	technik(2, 3)
	baue("FARMHOUSE", 0, 11, "hof", 3)
	baue("STORAGE", 4, 11)
	for i in 3: baue("HOUSE", -4 + i * 4, -7)
	var stufen: Array = ["EMPTY", "GROWING", "READY"]
	for a in 3:
		for x in 5:
			for y in 5:
				var p := mitte + Vector2i(-10 + a * 7 + x, 4 + y)
				if kachel(p.x, p.y).get("building") != null: continue
				FarmSys.register_field(p.x, p.y, DistrictSys.get_district_for_tile(p.x, p.y))
				var f: Dictionary = FarmSys.get_field(p.x, p.y)
				f["state"] = stufen[a]
				if a == 1: f["growth"] = 0.12 + 0.18 * float(y)
				if a == 2: f["growth"] = 1.0
	orte["acker"] = mitte + Vector2i(-1, 6); orte["gruen"] = mitte + Vector2i(-1, 6); orte["reif"] = mitte + Vector2i(6, 6); orte["halme"] = mitte + Vector2i(6, 4)
	vorrat({"BERRIES": 200, "WOOD": 60, "STONE": 40, "WATER": 200})
