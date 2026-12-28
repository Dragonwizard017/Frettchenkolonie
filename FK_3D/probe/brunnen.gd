extends Probe
## Probierwelt zu "Brunnen: Der Tank füllt sich wieder und zeigt, was er fördert"

func titel() -> String: return "Brunnen und Durst"

func neues() -> Array: return [
	"Der Wassertank füllt sich nach großem Durst wieder. Vorher tranken die Frettchen ihn minutenlang leer, und es sah aus, als käme kein Wasser aus dem Brunnen.",
	"Im Fenster eines Brunnens steht, wie viel Wasser er pro Minute fördert, ob gerade alles weggetrunken wird oder ob niemand eingeteilt ist.",
	"Der Teich in dieser Probierwelt hat jetzt eine Quelle und trocknet nicht mehr aus.",
]

func liste() -> Array: return [
	{"text": "Einen Brunnen am Teich anklicken: Im Fenster steht, dass noch niemand eingeteilt ist.", "wo": "brunnen"},
	{"text": "Bei allen drei Brunnen mit + je ein Frettchen hinschicken. Im Fenster steht, wie viel Wasser pro Minute gefördert wird.", "wo": "brunnen"},
	{"text": "Zuerst trinken alle. Nach etwa einer Minute steigt oben die Wasseranzeige.", "wo": "brunnen"},
	{"text": "Vier Frettchen sind anfangs schwach und laufen wackelig. Nach einer Weile mit Wasser laufen sie wieder normal.", "wo": "mitte"},
	{"text": "Der Teich bleibt voll und läuft nicht über.", "wo": "teich"},
	{"text": "Beerensammler anklicken: Er macht Pause, weil genug Essen da ist.", "wo": "beeren"},
	{"text": "In einer neuen Welt etwa 30 Minuten spielen: Gibt es Wasser, Holz, Stein und Beeren in der Nähe, und ist der Anfang angenehm?"},
]

func welt() -> void:
	technik(1, 2)
	DayNight.day_count = 5                                               # die Schonfrist der ersten Tage ist vorbei
	wasser_voll = false
	tageszeit(0.05)                                                      # früh am Morgen, nachts ruhen die Brunnen
	for x in range(6, 10):
		for y in range(-6, -3):
			wasser(x, y)
			var k: Dictionary = kachel(mitte.x + x, mitte.y + y)
			k["height"] = float(k["height"]) - 0.25; k["is_water_source"] = true      # Teich mit Quelle: füllt sich nach, läuft aber nicht über
	orte["teich"] = mitte + Vector2i(8, -5); orte["mitte"] = mitte
	for i in 5: vorkommen("WOOD", -11 + i, 5); vorkommen("STONE", 4 + i, 8); vorkommen("BERRIES", -9 + i, -8)
	for i in 9: baue("LARGE_STORAGE", -8 + (i % 3) * 3, 8 + int(i / 3.0) * 2)
	for i in 3: baue("HOUSE", -4 + i * 3, -4)
	baue("BERRY_GATHERER", -7, -5, "beeren", 2)
	baue("LUMBERJACK", -7, 3, "holz", 2)
	baue("QUARRY", 5, 5, "", 2)
	for y in [-6, -5, -4]:
		var b: BuildingEntity = baue("WELL", 5, y, "brunnen")
		if b != null: b.set_worker_cap(0)                                # erst der Spieler schickt jemanden hin
	for i in 3: frettchen()
	for i in PopMgr.ferrets.size():
		var f: FerretEntity = PopMgr.ferrets[i]
		f.needs["water"] = 15.0
		if i < 4: f.health = 31.0
	vorrat({"BERRIES": 1800, "WOOD": 40, "STONE": 30, "WATER": 0})
