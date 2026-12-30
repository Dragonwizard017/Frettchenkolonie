extends Probe
## Probierwelt zu "Wasser und Essen je Stufe" (Epochen-Plan, Phase 4b)

func titel() -> String: return "Wasser und Essen wachsen mit"

func neues() -> Array: return [
	"Brunnen, Pumpe, Wasserturm, Reservoir, Damm, Aquädukt und Bewässerung sehen in jeder Stufe anders aus. Beeren, Garten, Hof, Küche, Speisekammer und Jagd auch.",
	"Brunnen: zwei Eimer (2), Fundsachen fischen (3), Eimer am Band (4), die tanzende Goldkugel (5).",
	"Beeren: Weiche stellen (2), diebische Elstern (3), der Beerensauger (4), das Beerentrampolin (5).",
	"Küche: würzen nach Wunsch und Gäste bedienen (3), Küchenbahn und Honigbraten (4), Festtagstorte (5).",
	"Hof und Jagd: Windmühle (3), Dreschmaschine und Blechentenbude (4), Strohfrettchen und Meisterschuss (5).",
	"Wasserwerke und Garten: Lecks flicken (4), Wasserriesenrad (5), Boote schleusen und Bienen lotsen (3), Papierbootregatta und Heckenfrettchen (5).",
]

func liste() -> Array: return [
	{"text": "Die Reihen ansehen: Passt alles zusammen, und erkennt man jede Stufe?", "wo": "W3"},
	{"text": "Brunnen Stufe 2 bis 5 einmal spielen. Ist alles gut zu sehen, auch unter dem Brunnendach?", "wo": "W4", "frettchen": true},
	{"text": "Beeren Stufe 2 bis 5: Welche macht am meisten Spaß, welche ist zu leicht oder zu schwer?", "wo": "B5", "frettchen": true},
	{"text": "Kochhaus Stufe 3: Sind die Wünsche der Gäste lang genug zu sehen?", "wo": "K3", "frettchen": true},
	{"text": "Kochhaus Stufe 4 und 5: Küchenbahn, Honigbraten und Festtagstorte probieren.", "wo": "K5", "frettchen": true},
	{"text": "Bauernhof Stufe 3 bis 5: Versteht man die Windmühle sofort? Klappt das Drehen der Strohteile?", "wo": "H5", "frettchen": true},
	{"text": "Jagd Stufe 4 und 5: Lässt sich gut zielen, auch mit dem Finger?", "wo": "J5", "frettchen": true},
	{"text": "Damm Stufe 3 und 5 und Garten Stufe 3 und 5 im Freien: Steht der Arbeitsplatz gut und schwebt nichts?", "wo": "D5", "frettchen": true},
	{"text": "Pumpe Stufe 4 und 5: Lecks flicken und Riesenrad anhalten.", "wo": "P5", "frettchen": true},
	{"text": "Hören alle Töne auf, und läuft es flüssig, auch auf dem iPhone?"},
]

func welt() -> void:
	technik(5, 30)
	var art: Array = [["WELL", "W", 5], ["BERRY_GATHERER", "B", 8], ["COOKHOUSE", "K", 11], ["FARMHOUSE", "H", -5], ["HUNTER_HUT", "J", -8], ["GARDEN", "G", -11], ["WATER_TOWER", "P", -14], ["DAM", "D", 14]]
	for a in art:
		for s in 5:
			if s + 1 >= BuildingData.start_stufe(a[0]): baue("%s@%d" % [a[0], s + 1], -8 + s * 4, a[2], "%s%d" % [a[1], s + 1], 1 if s == 0 else 0)
	baue("STORAGE@5", 9, 1); baue("STORAGE@5", -9, 1)
	for i in 6: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 200, "WHEAT": 200, "MEAT": 100, "WOOD": 200, "PLANKS": 200, "STONE": 200, "IRON_BARS": 100, "STEEL": 40, "MACHINES": 20, "WATER": 60, "SCIENCE": 100})
