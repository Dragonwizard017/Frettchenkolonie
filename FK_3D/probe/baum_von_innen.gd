extends Probe
## Probierwelt zu "Der Baum von innen" (Epochen-Plan, Phase 5)

func titel() -> String: return "Der Frettchenbaum von innen"

func neues() -> Array: return [
	"Der Frettchenbaum ist innen begehbar und wächst mit: In jeder Epoche kommt eine Etage dazu, bis es fünf sind.",
	"Rampen führen an der Wand entlang nach oben. Ab der vierten Epoche gibt es auch einen Aufzug.",
	"Kartentisch: ein Modell des ganzen Gebiets mit Häusern, Gleisen, Zügen und Frettchen. Von dort springt man direkt an jeden Ort.",
	"Modellbahn: Sie fährt die echten Bahnlinien der Kolonie nach. Gibt es noch keine, dreht sie ihre Runden.",
	"Ganz oben: eine Kuppel mit Himmel und Sternen, ein Fernrohr über die Kolonie und die Chronik.",
	"Die Chronik schreibt von selbst mit, was in der Kolonie Wichtiges passiert.",
	"Drei neue Spiele in der Ratsstube: zwei Stempel (3), Rohrpost mit Eilbriefen (4) und Familienfoto (5).",
]

func liste() -> Array: return [
	{"text": "Durch die Tür in den Baum laufen: Ist der Übergang ohne Sprung, und wirkt der Raum groß genug?", "wo": "baum", "frettchen": true},
	{"text": "Über alle Rampen bis ganz nach oben laufen: Bleibt man irgendwo hängen, oder ist es zu steil?", "wo": "baum", "frettchen": true},
	{"text": "Mit dem Aufzug fahren und eine Etage wählen, auch mit den Tasten 1 bis 5."},
	{"text": "Am Kartentisch die eigene Kolonie erkennen, dann [E] drücken und irgendwohin springen."},
	{"text": "Modellbahn anschauen: Fährt sie die Linie der Kolonie nach? Mit [E] pfeifen, ist der Pfiff angenehm?"},
	{"text": "Oben in der Kuppel den Himmel bei Tag und Nacht ansehen und durch das Fernrohr schauen."},
	{"text": "Die Chronik lesen: Stimmt, was da steht?"},
	{"text": "In der Ratsstube das Familienfoto spielen, mit [G] zu den älteren wechseln. Welches macht Spaß, welches nervt?", "wo": "baum", "frettchen": true},
	{"text": "Läuft es im Baum flüssig, auch auf dem iPhone?"},
	{"text": "Auf dem Handy: Passen Aufzugfenster, Fernrohr und Kartentisch zur Bedienung mit dem Finger?"},
]

func welt() -> void:
	technik(5, 30); GameState.dev_all_buildings = true
	orte["baum"] = BuildingSys.hauptbaum()
	for i in 4: baue("HOUSE@5", -9 + i * 3, -8)
	baue("STORAGE@5", -9, 5); baue("STORAGE@5", 9, 5); baue("KITCHEN@5", -9, 1, "", 2); baue("SAWMILL@5", 9, 1, "", 2)
	var a: BuildingEntity = baue("STATION@5", -7, 9); var b: BuildingEntity = baue("STATION@5", 8, 9); var d: BuildingEntity = baue("DEPOT@5", -7, 10)
	for i in 12: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 300, "FOOD": 200, "WOOD": 300, "PLANKS": 300, "STONE": 200, "WATER": 100, "IRON": 200, "IRON_BARS": 100, "STEEL": 60, "COAL": 80, "MACHINES": 20, "SCIENCE": 100, "TOOLS": 40})
	if a == null or b == null or d == null: return
	for x in range(a.tile_x + 1, b.tile_x): RailSys.place_rail(x, a.tile_y)
	var linie: int = RailSys.create_line()
	RailSys.add_stop(linie, RailSys.key(a.tile_x, a.tile_y)); RailSys.add_stop(linie, RailSys.key(b.tile_x, b.tile_y)); RailSys.buy_train(d, linie)
	GameState.dev_all_buildings = false
