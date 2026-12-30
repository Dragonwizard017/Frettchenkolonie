extends Probe
## Probierwelt zu "Minispiele bauen aufeinander auf" (Leanders Rückmeldung vom 29.12.2026)

func titel() -> String: return "Minispiele bauen aufeinander auf"

func neues() -> Array: return [
	"Jede Stufe behält jetzt das Spiel der vorigen Stufe und bringt genau eine neue Sache mit. Den Drehteller aus Stufe 2 hat man also auch in Stufe 3, 4 und 5.",
	"Ab der Dampfzeit helfen Maschinen, und die nimmt einem keiner mehr weg: Stufe 5 arbeitet immer mit Dampf weiter statt wieder von Hand.",
	"Drehen hat kein Ende mehr: Drehteller, Holz, Kurbeln und Räder drehen in beide Richtungen beliebig weit.",
	"In der Anleitung vor dem Spiel steht das Neue immer hinter „Neu:“.",
	"Holz: Drehteller (2), Äste (3), Dampfspalter (4), Riesenstamm im Dampfspalter (5). Alle anderen Waren sind genauso umgebaut.",
	"Einige Spiele sind fairer: Riesenrad, Eimerband, Brunnen, Tanzen, Kohle und Dynamit verzeihen kleine Fehler jetzt eher.",
	"Kein Ruckeln mehr mitten im Spiel: Alle Gegenstände der Minispiele werden beim Start geladen.",
	"Der Frettchenbaum bekommt auch dann Bretter, wenn man nebenbei viel ausbaut. Vorher stand er oft tagelang still.",
	"Spiele, die nicht zur Reihe passten, sind weg, zum Beispiel Beerentrampolin, Kugellabyrinth, Eierlauf und Kistenpaare.",
]

func liste() -> Array: return [
	{"text": "Holzfäller Stufe 5: Mit [G] alle Stufen der Reihe nach spielen. Fühlt sich jede wie eine Erweiterung an?", "wo": "WOOD", "frettchen": true},
	{"text": "Beim Holz den Teller immer weiter in eine Richtung drehen, mit Maus und Pfeiltasten: Es gibt keinen Anschlag mehr.", "wo": "WOOD", "frettchen": true},
	{"text": "Steinbruch, Sägewerk und Werkstatt Stufe 5: Bleiben die Maschinen, und machen sie Spaß?", "wo": "STONE", "frettchen": true},
	{"text": "Forschung und Beeren Stufe 5, mit [G] auch die früheren: Versteht man das Neue sofort?", "wo": "SCIENCE", "frettchen": true},
	{"text": "Kochhaus und Bauernhof Stufe 5: Passen Festtagstorte und Windmühle in die Reihe?", "wo": "WHEAT", "frettchen": true},
	{"text": "Eisenmine, Kohlemine, Schmelze, Hochofen und Dynamit Stufe 5: Ist etwas zu schwer oder zu leicht?", "wo": "IRON_BARS", "frettchen": true},
	{"text": "Taverne, Badehaus, Lager und Wohnhaus Stufe 5, mit [G] auch die früheren.", "wo": "DANCE", "frettchen": true},
	{"text": "Garten und Festplatz Stufe 5 im Freien: Hängt oder schwebt etwas an der falschen Stelle?", "wo": "BEETE", "frettchen": true},
	{"text": "Sehen die neuen Maschinen gut aus, sind die Töne angenehm, und läuft alles flüssig, ohne mitten im Spiel zu haken?"},
	{"text": "Später in einer eigenen Kolonie: Den Baum wachsen lassen und nebenbei Häuser ausbauen. Kommen beim Baum trotzdem jeden Tag Bretter an?"},
]

func welt() -> void:
	technik(5, 30)
	var reihen: Array = [
		["LUMBERJACK", "QUARRY", "SAWMILL", "WORKSHOP", "FORESTER", "BERRY_GATHERER", "HUNTER_HUT"],
		["RESEARCH_HUT", "COOKHOUSE", "FARMHOUSE", "CONSTRUCTION_YARD_1", "WATER_TOWER", "GARDEN", "WELL"],
		["IRON_MINE", "COAL_MINE", "SMELTER", "BLAST_FURNACE", "DYNAMITE_WORKSHOP", "DAM", "GATHERING_PLACE"],
		["TAVERN", "BATHHOUSE", "THEATER", "OBSERVATORY", "NURSERY", "HOUSE", "STORAGE"]]
	for r in reihen.size():
		for i in reihen[r].size():
			var b: BuildingEntity = baue(str(reihen[r][i]) + "@5", -11 + i * 4 - (1 if i > 3 else 0), [5, 9, -5, -9][r])
			if b != null: orte[str(InteriorData.AM_HAUS[b.aussehen]) if InteriorData.AM_HAUS.has(b.aussehen) else str(InteriorData.WAREN[b.aussehen][0])] = b
	baue("STORAGE@5", 8, 1); baue("STORAGE@5", -8, 1)
	for i in 8: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 300, "WHEAT": 200, "MEAT": 100, "FOOD": 100, "WOOD": 300, "PLANKS": 300, "STONE": 300, "IRON": 200, "COAL": 200, "IRON_BARS": 100, "STEEL": 60, "WATER": 80, "SCIENCE": 100, "TOOLS": 40})
