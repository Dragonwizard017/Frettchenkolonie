extends Probe
## Probierwelt zu "Wohnen, Freizeit und Wissen je Stufe" (Epochen-Plan, Phase 4d)

func titel() -> String: return "Wohnen und Wissen wachsen mit"

func neues() -> Array: return [
	"Lager, Taverne, Badehaus, Theater, Kinderstube, Forschung, Observatorium, Bahnhof, Depot, Versammlungsplatz, Gedenkstätte und Statue haben je Stufe ein eigenes Aussehen.",
	"Lager: der Lastkahn (3) und Kistenpaare (5). Taverne: Stopptanz (4) und Discoboden (5).",
	"Badehaus: Riesenseifenblasen (4) und Wasserrutsche (5). Wohnhaus: Sockensalat (3) und dunkler Dachboden (5).",
	"Forschung: Farben mischen (2), Schneekristall (3), Mikroskop (4) und das große Experiment (5).",
	"Theater: Schattenspiel (5). Kinderstube: Schäfchen zählen (5). Observatorium: Kometenjagd (5).",
	"Versammlungsplatz: Eierlauf (3) und Hau den Lukas (5).",
]

func liste() -> Array: return [
	{"text": "Die Reihen ansehen: Erkennt man jede Stufe, und passt alles zusammen?", "wo": "T3"},
	{"text": "Lager Stufe 3 und 5: Kahn beladen und Kistenpaare finden.", "wo": "L3", "frettchen": true},
	{"text": "Taverne Stufe 4: Hört die Musik beim Stopptanz wirklich auf, auch nach dem Spiel?", "wo": "T4", "frettchen": true},
	{"text": "Taverne Stufe 5: Schafft man die Sprünge auf dem Discoboden, auch mit Pfeiltasten?", "wo": "T5", "frettchen": true},
	{"text": "Badehaus Stufe 4 und 5: Seifenblasen pusten und Rutsche freigeben.", "wo": "B5", "frettchen": true},
	{"text": "Forschung Stufe 2 bis 5: Welches Spiel macht am meisten Spaß, welches nervt?", "wo": "F4", "frettchen": true},
	{"text": "Wohnhaus Stufe 3 und 5: Socken vergleichen und mit der Taschenlampe suchen.", "wo": "H5", "frettchen": true},
	{"text": "Theater, Kinderstube und Observatorium auf Stufe 5 spielen.", "wo": "O5", "frettchen": true},
	{"text": "Versammlungsplatz Stufe 3 und 5: Ist der Eierlauf zu schwer?", "wo": "V3", "frettchen": true},
	{"text": "Ist der Ton angenehm, und läuft es flüssig, auch auf dem iPhone?"},
]

func welt() -> void:
	technik(5, 30)
	var art: Array = [["TAVERN", "T"], ["RESEARCH_HUT", "F"], ["STORAGE", "L"], ["BATHHOUSE", "B"], ["HOUSE", "H"], ["GATHERING_PLACE", "V"], ["THEATER", "A"], ["NURSERY", "N"], ["OBSERVATORY", "O"], ["STATION", "Z"], ["DEPOT", "D"], ["STATUE", "S"], ["GRAVEYARD", "G"]]
	for i in art.size():
		var id: String = art[i][0]; var y: int = [4, -4, 8, -8, 12, -12, 16][i / 2]; var x: int = -17 if i % 2 == 0 else 4
		for s in range(BuildingData.start_stufe(id), 6): baue("%s@%d" % [id, s], x + (s - 1) * 3, y, "%s%d" % [art[i][1], s], 1 if s == BuildingData.start_stufe(id) and not id in ["GATHERING_PLACE", "STATUE", "GRAVEYARD"] else 0)
	for i in 6: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 300, "FOOD": 200, "WOOD": 300, "PLANKS": 200, "STONE": 200, "WATER": 80, "SCIENCE": 100, "TOOLS": 40})
