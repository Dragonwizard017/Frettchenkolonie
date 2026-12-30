extends Probe
## Probierwelt zum Tempo großer Kolonien (Epochen-Plan, Tests nach Phase 6): 150 Frettchen und rund 90 Gebäude

func titel() -> String: return "Riesenkolonie: läuft es flüssig?"

func neues() -> Array: return [
	"Eine große Kolonie braucht nur noch ein Viertel der Rechenzeit. Durch die längeren Epochen kommt jetzt jeder in diese Größe.",
	"Steigt der Wasserstand, ruckelt es nicht mehr kurz.",
]

func liste() -> Array: return [
	{"text": "Kamera über die ganze Kolonie bewegen und zoomen: Läuft es flüssig, oder ruckelt es?", "wo": "mitte"},
	{"text": "Nah heranzoomen: Laufen die Frettchen gleichmäßig, ohne zu zittern oder zu springen?", "wo": "holz"},
	{"text": "Tempo auf 3× stellen: Bleibt es flüssig?"},
	{"text": "Schnell quer über die Karte schwenken: Stehen die Frettchen sofort richtig, sobald sie ins Bild kommen?"},
	{"text": "Als Frettchen durch die Kolonie laufen: Ist es auch hier flüssig?", "wo": "mitte", "frettchen": true},
	{"text": "Einen Betrieb betreten und bei offener Tür hinausschauen: Laufen die Frettchen draußen normal?", "wo": "holz", "frettchen": true},
	{"text": "Dasselbe auf dem iPhone, falls du es dort spielst"},
]

func welt() -> void:
	technik(4, 60)
	var art: Array = []
	for q in [["STORAGE@4", 10], ["SAWMILL@3", 10], ["LUMBERJACK@3", 12], ["QUARRY@3", 6], ["SMELTER@3", 5], ["IRON_MINE@3", 4], ["COAL_MINE@3", 3], ["BLAST_FURNACE", 3], ["HOUSE@4", 14], ["GARDEN@3", 8], ["WELL@3", 6], ["RESEARCH_HUT@3", 3], ["WORKSHOP@3", 2]]:
		for i in q[1]: art.append(q[0])
	art.shuffle(); orte["mitte"] = BuildingSys.hauptbaum()
	# Straßenzüge: in jeder dritten Reihe bleibt ein Weg frei, die Mitte gehört dem Baum
	for dy in range(-14, 15):
		for dx in range(-14, 15):
			if art.is_empty() or posmod(dy, 3) == 0 or posmod(dx, 5) == 0 or maxi(absi(dx), absi(dy)) < 4: continue
			if (dx * 7 + dy * 13) % 5 < 2: continue
			var id: String = art.back(); var b: BuildingEntity = baue(id, dx, dy, "holz" if id.begins_with("LUMBERJACK") and not orte.has("holz") else "")
			if b != null: art.pop_back()
	while PopMgr.ferrets.size() < 150: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings); ResourceSys.update_water_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 1500, "FOOD": 1500, "WOOD": 800, "STONE": 800, "PLANKS": 800, "IRON": 400, "COAL": 400, "IRON_BARS": 300, "TOOLS": 200, "WATER": 600})
