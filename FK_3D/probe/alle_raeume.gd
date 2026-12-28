extends Probe
## Probierwelt zu "Alle Gebäude von innen: 13 neue Räume und elf neue Minispiele"

func titel() -> String: return "Alle Räume von innen"

func neues() -> Array: return [
	"13 neue Innenräume: beide Wohnhäuser, alle drei Lager, Försterei, Bahnhof, Depot, Erkundungsstation, Ingenieursgilde, Baubüro, Theater und Kinderstube. Jedes hat außen einen passenden Eingang.",
	"Elf neue Minispiele: Sockenversteck im Wohnhaus, Ahornsamen in der Försterei, Wiege in der Kinderstube, Scheinwerfer im Theater, Sternbilder in der Erkundungsstation, Rohrplan in Gilde und Baubüro, Rangieren in Bahnhof und Depot.",
	"Draußen dazu: Ringe werfen am Versammlungsplatz, Lichter hüten an der Gedenkstätte, Tafel putzen an der Statue, Schleusentor am Damm.",
	"Die Försterei pflanzt nach dem Minispiel echte Bäume in ihrer Umgebung.",
	"Vier neue Erfolge fürs Hineingehen und Mitarbeiten. Das Tutorial zeigt jetzt, dass man in die Häuser gehen kann.",
	"Das alte flache Minispiel-Fenster ist weg.",
	"Fehler behoben: Beim Zugfahren wurde alles schwarz, wenn der Zug am Eingang des Bahnhofs vorbeikam.",
	"Viel weniger Ruckeln: Wachsende Felder, das Anlegen von Wegen und Feldern und das Wasser rechnen nur noch das Nötige. Auf der Entdeckerkarte merkt man es am meisten.",
	"Bei Durst gibt es jetzt eine Warnung, und wartende Baustellen sagen genauer, was fehlt.",
]

func liste() -> Array: return [
	{"text": "Wohnhaus: Eine Socke liegt unter einem Becher. Kann man ihr am Anfang gut folgen, und wird es am Ende spannend?", "wo": "haus", "frettchen": true},
	{"text": "Försterei: Den Samen mit Wind in den hellen Topf lenken. Stehen danach draußen neue Bäume?", "wo": "forst", "frettchen": true},
	{"text": "Kinderstube: Schubsen, wenn die Pfote gelb leuchtet. Bleibt der Zeiger im grünen Bereich?", "wo": "kinder", "frettchen": true},
	{"text": "Theater: Licht auf dem Star halten, beim Stern Konfetti werfen. Macht das Spaß?", "wo": "theater", "frettchen": true},
	{"text": "Erkundungsstation: Sterne in der Reihenfolge der Karte verbinden. Ist klar, wo man anfängt?", "wo": "sterne", "frettchen": true},
	{"text": "Ingenieursgilde: Rohre drehen, bis der Brunnen sprudelt. Danach ist die Baustelle weiter.", "wo": "gilde", "frettchen": true},
	{"text": "Bahnhof: Jeden Wagen in den Schuppen seiner Farbe leiten. Ist das Tempo gut?", "wo": "bahnhof", "frettchen": true},
	{"text": "Draußen: Ringe am Versammlungsplatz, dann Gedenkstätte, Statue und Damm daneben. Sind alle vier verständlich?", "wo": "platz", "frettchen": true},
	{"text": "Zug: Am Bahnsteig warten, mit [E] einsteigen und eine Runde mitfahren. Man sieht die ganze Zeit die Landschaft, nie nur Schwarz.", "wo": "zug", "frettchen": true},
	{"text": "Unten Gestalten öffnen und mit gedrückter Maus Wege ziehen, danach neue Felder beim Bauernhof. Ruckelt nichts? Passen die Eingänge außen zu den Häusern?", "wo": "feld"},
]

func welt() -> void:
	technik(4)
	for x in range(-13, -5):                                             # freier Waldboden für die Försterei
		for y in range(3, 13): kachel(mitte.x + x, mitte.y + y)["biome"] = "FOREST"
	for x in 3: baue("LARGE_STORAGE", -6 + x * 3, -11)
	vorrat({"WOOD": 300, "STONE": 200, "PLANKS": 150, "TOOLS": 60, "FOOD": 120, "BERRIES": 120, "WATER": 60})
	baue("FORESTER", -8, 6, "forst", 2)
	baue("HOUSE", -4, 6, "haus")
	baue("HOUSE_ADV", -1, 6)
	baue("NURSERY", 2, 6, "kinder", 2)
	baue("THEATER", 5, 6, "theater", 2)
	baue("OBSERVATORY", 8, 6, "sterne", 2)
	baue("ENGINEERS_GUILD", 11, 6, "gilde", 2)
	baue("CONSTRUCTION_OFFICE", 11, 2, "", 2)
	baue("STATION", -4, 10, "bahnhof", 1)
	baue("DEPOT", 0, 10, "", 1)
	baue("STORAGE", 4, 10)
	baue("STORAGE_ADV", 7, 10)
	baue("WAREHOUSE", 10, 10, "lagerhaus")
	baue("GATHERING_PLACE", -8, -3, "platz")
	baue("GRAVEYARD", -5, -3)
	baue("STATUE", -11, -3)
	baue("DAM", -8, -7)
	var saege: BuildingEntity = baue("SAWMILL", 4, -4, "", 2)
	if saege != null: saege.local_storage = {"PLANKS": 30.0}             # für Bahnhof und Lager gibt es etwas abzuholen
	baue("COOKHOUSE", 7, -4, "", 2)
	baue("WELL", 10, -4, "", 1)
	baustelle("HOUSE", 11, -1, "baustelle"); baustellen_voll = true
	_bahn()
	baue("FARMHOUSE", 12, -8, "feld", 2)
	for x in 5:
		for y in 3:
			var p: Vector2i = mitte + Vector2i(6 + x, -9 + y)
			if not FarmSys.register_field(p.x, p.y, DistrictSys.get_district_for_tile(p.x, p.y)): continue
			var f: Dictionary = FarmSys.get_field(p.x, p.y); f["state"] = "GROWING"; f["growth"] = 0.06 * float(x * 3 + y)

## Kurze Strecke im Süden mit einem Zug zum Mitfahren
func _bahn() -> void:
	var a: BuildingEntity = baue("STATION", -7, 12, "zug"); var b: BuildingEntity = baue("STATION", 6, 12)
	var depot: BuildingEntity = baue("DEPOT", -6, 13)
	if a == null or b == null or depot == null: return
	for x in range(a.tile_x + 1, b.tile_x): RailSys.place_rail(x, a.tile_y)
	var linie: int = RailSys.create_line()
	for h in [a, b]: RailSys.add_stop(linie, RailSys.key(h.tile_x, h.tile_y))
	vorrat({"WOOD": 60, "STONE": 40, "PLANKS": 80, "TOOLS": 40, "STEEL": 30, "IRON_BARS": 40, "MACHINES": 10})
	var fehler: String = RailSys.buy_train(depot, linie)
	if fehler != "": push_error("Probierwelt %s: %s" % [id, fehler])
