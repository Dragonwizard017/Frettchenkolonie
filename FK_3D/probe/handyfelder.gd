extends Probe
## Probierwelt zu "Felder auf dem Handy heller"

func titel() -> String: return "Hellere Felder auf dem Handy"

func neues() -> Array: return [
	"Im Browser und auf dem Handy waren die Felder fast schwarz. Jetzt haben sie dort dieselben Farben wie am PC.",
	"Am PC sehen die Felder aus wie vorher.",
]

func liste() -> Array: return [
	{"text": "iPhone: Die leeren Furchen sind braun, nicht mehr schwarz.", "wo": "leer"},
	{"text": "iPhone: Das wachsende Feld ist grün, das reife goldgelb.", "wo": "gruen"},
	{"text": "iPhone: Als Frettchen am reifen Feld stehen. Die Farben stimmen auch aus der Nähe.", "wo": "reif", "frettchen": true},
	{"text": "PC: Die Felder sehen aus wie vorher.", "wo": "reif"},
	{"text": "iPhone: Im Hauptmenü auf Neue Welt starten: Dort lässt sich ein Name eintippen."},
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
