extends Probe
## Probierwelt zu "Siedlerzeit: zehn Räume und sieben Minispiele" (v16.26)

func titel() -> String: return "Räume der Siedlerzeit"

func neues() -> Array: return [
	"Jedes begehbare Gebäude hat jetzt einen eigenen Vorbau mit Tür: gleiche Wand, gleiches Dach, passendes Zeichen. Steinbruch und Mine haben ein Tor im Fels.",
	"Pfeiltasten in den Minispielen: Jeder Druck springt genau ein Feld weiter, gehalten läuft es weiter. Kurzes Antippen geht nicht mehr verloren.",
	"Der Brunnen hat keinen Innenraum mehr. Man kurbelt direkt am Brunnen und bekommt den vollen Ertrag.",
	"Im Bauhof gibt es immer etwas zu tun: Fehlt Material, arbeitet man schon vor. Gibt es keine Baustelle, baut man Fertigteile, die an die nächste Baustelle gehen.",
	"Neun neue Innenräume: Holzfäller, Steinbruch, Beerensammler, Werkstatt, Forschungsstube und Bauhof. Steinbruch, Werkstatt und Bauhof haben in der verbesserten Stufe einen größeren Raum.",
	"Sieben neue Minispiele: Holz spalten, Keile setzen, reife Beeren fangen, Eimer hochkurbeln, heiß schmieden, Versuchsreihe mischen, Balken einpassen.",
	"Holz, Stein, Beeren, Eisen und Wasser gibt es auch draußen an Baum, Fels, Busch und Ufer mit denselben Spielen. Dort bringt eine Runde halb so viel wie im Gebäude.",
	"Mitbauen: Eine Runde schafft höchstens die halbe Baustelle. Das geht an der Baustelle oder im Bauhof.",
	"Stehen zwei Türen dicht beieinander, öffnet sich die, vor der man steht.",
]

func liste() -> Array: return [
	{"text": "Passen die Türen jetzt zu den Gebäuden? Einmal um den Holzfäller und die anderen herumlaufen", "wo": "holz", "frettchen": true},
	{"text": "Pfeiltasten antippen und halten, am besten beim Schmieden: Reagiert jeder Druck?", "wo": "werk", "frettchen": true},
	{"text": "Beim Holzfäller mit [E] Holz spalten: Klotz drehen, bis der Riss zu den Kerben passt. Zu leicht, zu schwer?", "wo": "holz", "frettchen": true},
	{"text": "Im Steinbruch Keile setzen: schlagen, wenn der Ring klein ist", "wo": "stein", "frettchen": true},
	{"text": "Beim Beerensammler nur reife Beeren fangen", "wo": "beeren", "frettchen": true},
	{"text": "Direkt am Brunnen mit [E] den Eimer hochkurbeln, bei jedem roten Knoten langsamer", "wo": "wasser", "frettchen": true},
	{"text": "In der verbesserten Werkstatt schmieden: Ist gut zu sehen, welche Stelle glüht?", "wo": "werk2", "frettchen": true},
	{"text": "In der Forschungsstube Farben merken und mischen. Sind die Zeichen auch ohne Farben zu unterscheiden?", "wo": "wissen", "frettchen": true},
	{"text": "Im Bauhof Balken einpassen. Danach ist eine Baustelle daneben weiter. Es ist immer eine mit Material da", "wo": "bau", "frettchen": true},
	{"text": "Draußen spielen: am Baum, am Fels, am Busch und am Teich [E] drücken. Steht der Arbeitsplatz an einer guten Stelle?", "wo": "wald", "frettchen": true},
	{"text": "Gefallen Größe, Licht und Einrichtung der Räume? Auch die großen Fassungen: Hier der verbesserte Bauhof", "wo": "bau2", "frettchen": true},
	{"text": "Sind die neuen Töne angenehm und läuft alles flüssig?"},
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
