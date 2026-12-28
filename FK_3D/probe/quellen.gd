extends Probe
## Probierwelt zu "Frettchen arbeiten direkt an der Quelle"

func titel() -> String: return "Arbeiten direkt an der Quelle"

func neues() -> Array: return [
	"Bauern laufen jetzt zum Feld und arbeiten dort: mit der Sense ernten, Körner säen, wachsende Felder hacken.",
	"Beim Ernten fallen die Halme nach und nach. Danach trägt das Frettchen den vollen Korb zum Hof.",
	"Förster pflanzen jeden Baum selbst an seinem Platz.",
	"Jäger gehen mit dem Bogen in den Wald und bringen Fleisch zurück.",
	"Der Bewässerungskanal schickt seine Arbeiter mit der Gießkanne auf die Felder.",
	"Touch: Die Testliste liegt im Frettchen-Modus nicht mehr unter Pause und ✖.",
]

func liste() -> Array: return [
	{"text": "Dem reifen Feld zusehen: Ein Frettchen läuft hin, mäht mit der Sense, und die Halme fallen dabei nach und nach.", "wo": "reif"},
	{"text": "Nach zwei Feldern trägt es einen vollen Korb zum Bauernhof.", "wo": "hof"},
	{"text": "Den leeren Furchen zusehen: Ein Frettchen streut dort Körner, danach kommt das erste Grün.", "wo": "leer"},
	{"text": "Dem grünen Feld zusehen: Zwei Frettchen vom Kanal gießen es. Ist alles geerntet und gesät, hacken die Bauern dort.", "wo": "gruen"},
	{"text": "Im Wald pflanzen die Förster. Der Baum erscheint genau dort, wo gebuddelt wurde.", "wo": "wald"},
	{"text": "Die Jäger gehen in den Wald, schießen mit dem Bogen und kommen mit Fleisch zurück.", "wo": "jagd"},
	{"text": "Holzfäller, Steinbruch und Beerensammler arbeiten an Baum, Fels und Busch.", "wo": "sammler"},
	{"text": "Als Frettchen neben den Bauern stellen: Sehen Sense, Saatkorb und Bogen aus der Nähe gut aus?", "wo": "reif", "frettchen": true},
	{"text": "Auf 3x stellen: Laufen und Arbeiten passen immer noch zusammen."},
]

func welt() -> void:
	technik(3, 3)
	for x in range(7, 13):
		for y in range(-9, 3): kachel(mitte.x + x, mitte.y + y)["biome"] = "FOREST"
	for p in [Vector2i(12, -9), Vector2i(12, -5), Vector2i(12, -1), Vector2i(10, -9), Vector2i(8, -9), Vector2i(12, 2)]: vorkommen("WOOD", p.x, p.y)
	for p in [Vector2i(-11, -7), Vector2i(-10, -9)]: vorkommen("STONE", p.x, p.y)
	for p in [Vector2i(-11, -3), Vector2i(-10, -1)]: vorkommen("BERRIES", p.x, p.y)
	baue("FARMHOUSE", -1, 11, "hof", 4)
	baue("IRRIGATION", 7, 11, "", 2)
	baue("STORAGE", 3, 11)
	baue("FORESTER", 6, -7, "forst", 2)
	baue("HUNTER_HUT", 6, 0, "jagd", 2)
	baue("LUMBERJACK", 9, -11, "", 1)
	baue("QUARRY", -8, -8, "sammler", 1); baue("BERRY_GATHERER", -8, -3, "", 1)
	for i in 3: baue("HOUSE", -4 + i * 3, -7)
	var stufen: Array = ["EMPTY", "GROWING", "READY"]
	for a in 3:
		for x in 4:
			for y in 3:
				var p := mitte + Vector2i(-8 + a * 6 + x, 5 + y)
				if kachel(p.x, p.y).get("building") != null: continue
				FarmSys.register_field(p.x, p.y, DistrictSys.get_district_for_tile(p.x, p.y))
				var f: Dictionary = FarmSys.get_field(p.x, p.y)
				f["state"] = stufen[a]; f["growth"] = 0.35 + 0.1 * float(y) if a == 1 else float(a) * 0.5
	orte["leer"] = mitte + Vector2i(-6, 7); orte["gruen"] = mitte + Vector2i(0, 7); orte["reif"] = mitte + Vector2i(6, 7); orte["wald"] = mitte + Vector2i(9, -5)
	vorrat({"BERRIES": 200, "WOOD": 60, "STONE": 40, "WATER": 200})
