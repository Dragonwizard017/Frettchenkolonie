extends Probe
## Probierwelt zu "Dorfzeit: zwölf neue Räume und acht neue Minispiele"

func titel() -> String: return "Dorfzeit von innen"

func neues() -> Array: return [
	"Zwölf neue Innenräume: Bauernhof, Jägerhütte, Taverne, Badehaus, Rathaus, beide Lager, Wasserturm, Gewächshaus, Expeditionslager, großer Bauhof und Bezirkstor.",
	"Weizen worfeln im Bauernhof und Bogenschießen in der Jägerhütte. Damit gibt es Weizen und Fleisch auch im Frettchen-Modus.",
	"Taverne, Badehaus und Rathaus: Tanzen, Badewasser mischen und Festkerzen hüten heben die Laune der ganzen Kolonie.",
	"Lager und Bezirkstor: Kisten packen holt fertige Ware aus vollen Betrieben ins Lager.",
	"Expeditionslager: Ausschau halten deckt den Nebel auf. Ohne Nebel gibt es Wissen.",
	"Garten, Wasserpumpe, Reservoir, Wasserrad und Schleuse haben keinen Innenraum. Dort arbeitet man direkt am Gebäude.",
	"Alle Innenräume brauchen viel weniger Speicherplatz.",
]

func liste() -> Array: return [
	{"text": "Bauernhof: Weizen hochwerfen, wenn der Windsack waagerecht steht, und die Schale unter das Korn halten", "wo": "hof", "frettchen": true},
	{"text": "Jägerhütte: Ruhig halten, dann auf die schwingenden Scheiben schießen. Ist es zu schwer oder zu leicht?", "wo": "jagd", "frettchen": true},
	{"text": "Taverne: Auf die leuchtende Platte springen. Macht das Tanzen Spaß?", "wo": "taverne", "frettchen": true},
	{"text": "Badehaus: Heiß und kalt mischen, bis die Badegäste zufrieden sind", "wo": "bad", "frettchen": true},
	{"text": "Rathaus: Kerzen anzünden und zitternde Flammen beschützen", "wo": "rathaus", "frettchen": true},
	{"text": "Großes Lager: Kisten packen. Danach liegen die Waren aus dem Sägewerk und der Werkstatt im Lager", "wo": "lager", "frettchen": true},
	{"text": "Wasserturm: Im Takt pumpen, der Zeiger soll im grünen Bereich bleiben", "wo": "turm", "frettchen": true},
	{"text": "Expeditionslager: Ausschau halten. Danach ist ein Stück vom Nebel weg", "wo": "expedition", "frettchen": true},
	{"text": "Garten: Direkt davor mit [E] Beeren sortieren, ohne hineinzugehen", "wo": "garten", "frettchen": true},
	{"text": "Wasserpumpe am Teich: Direkt davor mit [E] pumpen", "wo": "pumpe", "frettchen": true},
	{"text": "Lebensmittellager, Gewächshaus und Bezirkstor von innen ansehen: Passt die Einrichtung zum Gebäude?", "wo": "essen", "frettchen": true},
	{"text": "Großer Bauhof: Balken einpassen. Eine Baustelle mit Material steht daneben", "wo": "bau", "frettchen": true},
	{"text": "Läuft es in den neuen Räumen flüssig?"},
]

func welt() -> void:
	technik(3)
	for x in 2: baue("LARGE_STORAGE", -4 + x * 2, -11)
	vorrat({"WOOD": 90, "STONE": 60, "BERRIES": 60, "FOOD": 40, "WATER": 10})
	var hof: BuildingEntity = baue("FARMHOUSE", -9, 7, "hof", 2)
	for x in 3: FarmSys.register_field(mitte.x - 10 + x, mitte.y + 10, hof.district_id)
	baue("HUNTER_HUT", -5, 7, "jagd", 2)
	baue("TAVERN", -1, 7, "taverne", 2)
	baue("BATHHOUSE", 3, 7, "bad", 2)
	baue("TOWN_HALL", 7, 7, "rathaus")
	baue("LARGE_STORAGE", -9, 1, "lager", 1)
	baue("FOOD_STORE", -5, 1, "essen", 1)
	baue("WATER_TOWER", -1, 1, "turm", 1)
	baue("GARDEN_ADV", 3, 1, "glashaus", 2)
	baue("EXPEDITION_CAMP", 7, 1, "expedition")
	baue("CONSTRUCTION_YARD_2", -9, -6, "bau", 0)                        # ohne Arbeiter: Sonst sind die Baustellen fertig, bevor man sie ausprobiert
	baue("DISTRICT_GATE", -5, -6, "tor", 1)
	baue("GARDEN", -1, -6, "garten", 1)
	baustelle("HOUSE", -12, -6); baustelle("HOUSE", -12, -3); baustellen_voll = true
	# Volle Betriebe, damit es beim Kistenpacken etwas zu holen gibt
	baue("SAWMILL", 3, -6, "saege", 2).local_storage = {"PLANKS": 40.0}
	baue("WORKSHOP", 7, -6, "werk", 2).local_storage = {"TOOLS": 20.0}
	# Teich mit Pumpe
	for x in range(-2, 3):
		for y in range(12, 14): wasser(x, y)
	baue("WATER_PUMP", 0, 11, "pumpe", 1)
	baue("RESERVOIR", 4, 11, "reservoir")
	ExploreSys.init_world((gc.get("world") as Array).size(), ((gc.get("world") as Array)[0] as Array).size(), true, mitte, 17.0)      # rundherum Nebel fürs Expeditionslager
