extends Probe
## Probierwelt zu "Mit Freunden spielen, Stufe 5: Schenken, Tauschen, Züge zum Freund, Helfen"

func titel() -> String: return "Schenken und Tauschen"

func neues() -> Array: return [
	"Du kannst den Dörfern deiner Freunde Waren schenken und Tauschangebote machen.",
	"Kommt ein Angebot an, erscheint eine kleine Karte mit „Annehmen“, „Ablehnen“ und „Später“. Das Spiel läuft weiter.",
	"Deine Züge dürfen Bahnhöfe deiner Freunde anfahren. Dort laden sie nur ab, mitnehmen dürfen sie nichts.",
	"Du kannst bei Freunden mitarbeiten und mitbauen. Der Ertrag bleibt bei ihnen, und sie lesen, wer geholfen hat.",
	"Im Kolonien-Fenster stehen jetzt auch die Dörfer deiner Freunde.",
	"Fehler behoben: Der Weltenabgleich lud manchmal die Welt neu, obwohl alles stimmte.",
]

func liste() -> Array: return [
	{"text": "Oben erscheint eine Karte: Mias Dorf bietet Eisen gegen Holz. „Annehmen“ drücken, beide Waren wechseln das Lager."},
	{"text": "Mias Rathaus antippen, „Schenken und tauschen“ öffnen und Holz verschenken. Dein Lager wird leerer, der Bestand „dort“ steigt.", "wo": "mia"},
	{"text": "Im selben Fenster ein Angebot machen. Es steht unten in der Liste und lässt sich zurückziehen.", "wo": "mia"},
	{"text": "Kolonien-Fenster öffnen: Unten steht Mias Dorf mit „Ansehen“ und „Handeln“."},
	{"text": "Der Zug bringt Bretter zu Mias Bahnhof und fährt leer zurück.", "wo": "bahn"},
	{"text": "Als Frettchen zu Mias Baustelle laufen und mitbauen: Sie kommt voran.", "wo": "baustelle"},
	{"text": "Zu zweit: Geschenk und Angebot in beide Richtungen schicken. Beide lesen sofort davon."},
	{"text": "iPhone: Passen das Fenster und die Angebotskarte gut auf den Bildschirm?"},
]

func welt() -> void:
	technik(5, 5)
	for p in [Vector2i(-11, -7), Vector2i(-10, -9)]: vorkommen("WOOD", p.x, p.y)
	baue("LUMBERJACK", -8, -6, "", 2); baue("BERRY_GATHERER", -8, -3, "", 2)
	for i in 3: baue("STORAGE", -4 + i * 3, 6)
	for i in 3: baue("HOUSE", -4 + i * 3, -7)
	vorrat({"BERRIES": 100, "WOOD": 80, "STONE": 60, "TOOLS": 20, "WATER": 200, "STEEL": 10, "MACHINES": 5, "IRON": 5})
	var k: Vector2i = gc.call("guter_platz", [])
	if k.x < 0: return
	var mia: int = gc.call("gruenden_fuer", 1, "Dorf von Mia", k.x, k.y)
	if mia < 0: return
	orte["mia"] = k
	var frei: bool = GameState.dev_unlimited_storage
	gc.call("dev_rail_test_line", mia); GameState.dev_unlimited_storage = frei
	for b in RailSys.get_buildings_of("STATION"):
		if (b as BuildingEntity).colony_id == mia: orte["bahn"] = Vector2i((b as BuildingEntity).tile_x, (b as BuildingEntity).tile_y)
	var p: Vector2i = gc.call("_find_free_tile_ring", k.x, k.y, gc.get("world"), 3, 8)
	var bau: BuildingEntity = BuildingSys.build_free("SAWMILL", p.x, p.y, gc.get("world"), mia) if p.x >= 0 else null
	if bau != null: bau.is_under_construction = true; bau.construction_progress = 0.0; (gc.get("renderer") as WorldRenderer3D).add_building(bau); orte["baustelle"] = p
	for id in [0, mia]:                                                  # die Testlinie legt viel mehr hin, als ins Lager passt
		ResourceSys.use_colony(id); ResourceSys.resources["PLANKS"] = 60.0 if id == 0 else 0.0; ResourceSys.resources["WOOD"] = 80.0 if id == 0 else 10.0
	ResourceSys.force_add("IRON", 30.0); ResourceSys.use_colony(0)
	Handel.anbieten(mia, 0, "IRON", 20, "WOOD", 20)
