extends Probe
## Probierwelt zu "Mit Freunden spielen, Stufe 6: Räume, Minispiele und Züge zusammen"

func titel() -> String: return "Zusammen arbeiten und Zug fahren"

func neues() -> Array: return [
	"Auch Gäste spielen jetzt alle Minispiele: draußen, in Gebäuden und auf Baustellen. Der Ertrag kommt in ihr Lager oder hilft dem Freund.",
	"Arbeiten zwei am selben Ort, bekommen beide ein Viertel mehr.",
	"Man sieht, was die anderen gerade tun: mit Bewegung, Werkzeug und einem Satz unter dem Namen.",
	"Gäste können im Zug mitfahren, und man sieht einander darin. Selbst fahren darf nur der Gastgeber.",
	"Gäste können Frettchen streicheln.",
]

func liste() -> Array: return [
	{"text": "Allein: Im Sägewerk ein Minispiel spielen. Ergebnis und Ertrag erscheinen wie bisher.", "wo": "saege"},
	{"text": "Allein: Am Bahnhof in den Zug steigen, mitfahren und wieder aussteigen.", "wo": "bahn"},
	{"text": "Zu zweit: Der Gast hackt Holz am Baum. Kurz steht „Wird eingelagert …“, dann der Ertrag, und sein Lager wächst.", "wo": "baum"},
	{"text": "Zu zweit: Beide spielen gleichzeitig im Sägewerk. Bei beiden steht am Ende „Zusammen: +25 %“.", "wo": "saege"},
	{"text": "Zu zweit: Siehst du beim anderen Bewegung und Werkzeug, und passt der Satz unter dem Namen?"},
	{"text": "Zu zweit: Zusammen Zug fahren. Der andere steht gut sichtbar im Führerhaus oder auf dem Wagen und steckt nirgends drin.", "wo": "bahn"},
	{"text": "Zu zweit: Der Gast streichelt ein Frettchen, beide sehen die Reaktion."},
	{"text": "iPhone als Gast: Lassen sich Minispiele und Einsteigen gut mit dem Finger bedienen?"},
]

func welt() -> void:
	technik(5, 5)
	for p in [Vector2i(-6, 3), Vector2i(-7, 4)]: vorkommen("WOOD", p.x, p.y)
	orte["baum"] = mitte + Vector2i(-6, 3)
	baue("SAWMILL", -4, 0, "saege", 1); baue("COOKHOUSE", 3, 0, "", 1); baue("BERRY_GATHERER", -8, -3, "", 2)
	for i in 3: baue("STORAGE", -4 + i * 3, 6)
	for i in 3: baue("HOUSE", -4 + i * 3, -7)
	baustelle("HOUSE", 6, 4)
	var frei: bool = GameState.dev_unlimited_storage
	gc.call("dev_rail_test_line"); GameState.dev_unlimited_storage = frei
	ColonySys.set_active(0)                                              # die Testlinie gründet eine zweite Kolonie und füllt das Lager übervoll
	for w in ResourceSys.resources: ResourceSys.resources[w] = 0.0
	vorrat({"BERRIES": 100, "WOOD": 150, "STONE": 60, "TOOLS": 20, "WATER": 200, "STEEL": 10, "MACHINES": 5})
	for b in RailSys.get_buildings_of("STATION"):
		if not orte.has("bahn"): orte["bahn"] = Vector2i((b as BuildingEntity).tile_x, (b as BuildingEntity).tile_y)
