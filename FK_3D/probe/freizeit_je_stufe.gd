extends Probe
## Probierwelt zu "Wohnen, Freizeit und Wissen je Stufe" (Epochen-Plan, Phase 4d)

func titel() -> String: return "Wohnen und Wissen wachsen mit"

func neues() -> Array: return [
	"Lager, Taverne, Badehaus, Theater, Kinderstube, Forschung, Observatorium, Bahnhof, Depot, Versammlungsplatz, Gedenkstätte und Statue haben je Stufe ein eigenes Aussehen.",
	"Lager: volle Reihen fahren ab (3), dann packt der Dampfkran (5). Taverne: hüpfen und klatschen (4), Discoboden (5).",
	"Badehaus: Schaum (4) und dazu eine Wasserrutsche (5). Wohnhaus: rote oder blaue Socke (3) und dunkler Dachboden (5).",
	"Forschung: Farben mischen (2), Kristalle kochen (3), das Dampflabor (4) und das große Experiment (5).",
	"Theater: Schattenspiel (5). Kinderstube: Zwillinge (5). Observatorium: Sternbilder und Kometen (5).",
	"Versammlungsplatz: wandernde Pflöcke (3) und das Ringkarussell (5).",
]

func liste() -> Array: return [
	{"text": "Die Reihen ansehen: Erkennt man jede Stufe, und passt alles zusammen?", "wo": "T3"},
	{"text": "Lager Stufe 3 und 5: volle Reihen abfahren lassen, dann mit dem Dampfkran packen.", "wo": "L3", "frettchen": true},
	{"text": "Taverne Stufe 4: Klappt das Klatschen bei den goldenen Noten, und hört die Musik nach dem Spiel auf?", "wo": "T4", "frettchen": true},
	{"text": "Taverne Stufe 5: Erkennt man auf dem Discoboden an der Farbe, wohin man hüpfen muss?", "wo": "T5", "frettchen": true},
	{"text": "Badehaus Stufe 4 und 5: Temperatur und Schaum halten, dann mit Rutsche.", "wo": "B5", "frettchen": true},
	{"text": "Forschung Stufe 2 bis 5: Welches Spiel macht am meisten Spaß, welches nervt?", "wo": "F4", "frettchen": true},
	{"text": "Wohnhaus Stufe 3 und 5: beiden Socken folgen, dann mit der Lampe im Dunkeln.", "wo": "H5", "frettchen": true},
	{"text": "Theater, Kinderstube und Observatorium auf Stufe 5 spielen.", "wo": "O5", "frettchen": true},
	{"text": "Versammlungsplatz Stufe 3 und 5: Trifft man die wandernden Pflöcke und das Karussell?", "wo": "V3", "frettchen": true},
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
