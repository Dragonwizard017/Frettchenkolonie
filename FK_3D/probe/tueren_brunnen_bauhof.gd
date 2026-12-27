extends Probe
## Probierwelt zu "Passende Türen, Brunnen im Freien, Pfeiltasten und Bauhof"

func titel() -> String: return "Türen, Brunnen und Bauhof"

func neues() -> Array: return [
	"Jedes begehbare Gebäude hat jetzt einen eigenen Vorbau mit Tür: gleiche Wand, gleiches Dach, passendes Zeichen. Steinbruch und Mine haben ein Tor im Fels.",
	"Pfeiltasten in den Minispielen: Jeder Druck springt genau ein Feld weiter, gehalten läuft es weiter. Kurzes Antippen geht nicht mehr verloren.",
	"Der Brunnen hat keinen Innenraum mehr. Man kurbelt direkt am Brunnen und bekommt den vollen Ertrag.",
	"Im Bauhof gibt es immer etwas zu tun: Fehlt Material, arbeitet man schon vor. Gibt es keine Baustelle, baut man Fertigteile, die an die nächste Baustelle gehen.",
	"Beim Kochhaus steht der Kochkessel jetzt neben der Tür.",
]

func liste() -> Array: return [
	{"text": "Passen die Türen jetzt zu den Gebäuden? Einmal um den Holzfäller herumlaufen und hineingehen", "wo": "holz", "frettchen": true},
	{"text": "Tor im Fels bei der Eisenmine: Sieht es wie ein Teil des Berges aus?", "wo": "mine", "frettchen": true},
	{"text": "Kochhaus: Passen Vorbau, Kessel und Dach zusammen?", "wo": "koch", "frettchen": true},
	{"text": "In der Werkstatt schmieden und die Pfeiltasten antippen und halten: Reagiert jeder Druck?", "wo": "werk", "frettchen": true},
	{"text": "Beim Holzfäller mit den Pfeiltasten drehen: Reagiert der Klotz sofort und lässt er sich genau treffen?", "wo": "holz", "frettchen": true},
	{"text": "Direkt am Brunnen mit [E] den Eimer hochkurbeln, bei jedem roten Knoten langsamer", "wo": "wasser", "frettchen": true},
	{"text": "Im Bauhof Balken einpassen. Danach ist eine Baustelle daneben weiter. Es ist immer eine mit Material da", "wo": "bau", "frettchen": true},
	{"text": "Läuft alles flüssig, auch wenn viele Türen im Bild sind?"},
]

func welt() -> void:
	technik(3)
	for x in 3: baue("LARGE_STORAGE", -4 + x * 2, -11)
	vorrat({"WOOD": 120, "STONE": 80, "BERRIES": 60, "FOOD": 40, "WATER": 30})
	baue("LUMBERJACK", -9, 7, "holz", 2)
	baue("QUARRY", -5, 7, "stein", 3)
	baue("BERRY_GATHERER", -1, 7, "beeren", 2)
	baue("WELL", 3, 7, "wasser", 1)
	baue("WORKSHOP", 7, 7, "werk", 2)
	baue("RESEARCH_HUT", -9, 1, "wissen", 2)
	baue("SAWMILL", -5, 1, "saege", 2); baue("COOKHOUSE", -1, 1, "koch", 2); baue("IRON_MINE", 0, -6, "mine", 3)
	baue("CONSTRUCTION_YARD_1", 6, 1, "bau", 0)                          # ohne Arbeiter: Sonst sind die Baustellen fertig, bevor man sie ausprobiert
	baue("QUARRY_ADV", -9, -6, "stein2", 3)
	baue("WORKSHOP_ADV", -5, -6, "werk2", 3)
	baue("CONSTRUCTION_YARD_1_ADV", 5, -6, "bau2", 0)
	baustelle("HOUSE", 9, 1); baustelle("HOUSE", 9, -3); baustelle("COOKHOUSE", 11, -1); baustellen_voll = true
	# Draußen: Bäume, Felsen, Büsche und ein Teich
	for p in [Vector2i(-6, 11), Vector2i(-7, 12), Vector2i(-8, 11)]: vorkommen("WOOD", p.x, p.y)
	for p in [Vector2i(-2, 11), Vector2i(-3, 12)]: vorkommen("STONE", p.x, p.y)
	for p in [Vector2i(2, 11), Vector2i(3, 12)]: vorkommen("BERRIES", p.x, p.y)
	orte["wald"] = mitte + Vector2i(-2, 11)
	for x in range(7, 10):
		for y in range(11, 13): wasser(x, y)
