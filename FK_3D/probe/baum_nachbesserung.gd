extends Probe
## Probierwelt zu den Nachbesserungen aus Leanders erster Kontrolle: Absturz bei der Spielwahl, Bahn am Baum, Wachszeit

func titel() -> String: return "Baum wächst länger, die Bahn fährt"

func neues() -> Array: return [
	"Behoben: Das Spiel stürzte ab, wenn man am Arbeitsplatz mit [G] ein früheres Minispiel gewählt und das Spiel beendet hatte.",
	"Die kleine Bahn um den Baum fährt jetzt wirklich, dazu bewegen sich Aufzug und Dampf.",
	"Der Baum wächst wie ein Großbau: rund 1,5 Spieltage am Anfang, später 2 bis 2,5, bei der goldenen Krone etwa 3.",
	"Mehr Bauarbeiter sind schneller, weniger langsamer. Unten rechts und im Baufenster steht, wie lange es noch dauert.",
	"Mitbauen als Frettchen hilft am Baum nur noch ein Stück, früher war er nach zwei Runden fertig.",
]

func liste() -> Array: return [
	{"text": "Die Bahn fährt um den Baum, der Aufzug bewegt sich, und es dampft.", "wo": "baum"},
	{"text": "Als Frettchen ins Sägewerk gehen, Bretter sägen und mit [G] ein früheres Minispiel wählen. Danach abbrechen und neu anfangen: kein Absturz.", "wo": "saege", "frettchen": true},
	{"text": "Dasselbe in der Holzfällerhütte beim Holzspalten.", "wo": "holz", "frettchen": true},
	{"text": "„Baum wachsen lassen“ drücken. Das Material liegt bereit. Danach steht die Restzeit in Tagen da.", "wo": "baum"},
	{"text": "Bauarbeiter vom Bauhof abziehen und wieder hinschicken: Die Restzeit wird länger und kürzer.", "wo": "hof"},
	{"text": "Fühlt sich die Wartezeit jetzt nach einem großen Bauprojekt an, oder ist sie zu lang?"},
]

func welt() -> void:
	technik(4, 12)
	orte["baum"] = BuildingSys.hauptbaum()
	for i in 3: baue("HOUSE@4", -7 + i * 3, -8)
	baue("STORAGE@4", -8, 5); baue("STORAGE@4", 8, 5); baue("STORAGE@4", 9, 2); baue("STORAGE@4", 9, -1); baue("STORAGE@4", -5, 7); baue("STORAGE@4", 5, 7)
	orte["hof"] = baue("CONSTRUCTION_YARD_1@4", 7, -4, "", 6)
	orte["saege"] = baue("SAWMILL@4", -8, -2); orte["holz"] = baue("LUMBERJACK@4", -8, 1)
	for i in 16: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 400, "WOOD": 300, "PLANKS": 3300, "STONE": 2800, "STEEL": 200, "WATER": 300, "SCIENCE": 100})
