extends Probe
## Probierwelt zu "Handwerk je Stufe" (Epochen-Plan, Phase 4a)

func titel() -> String: return "Handwerk, das mit den Epochen wächst"

func neues() -> Array: return [
	"Steinbruch, Sägewerk, Werkstatt und Försterei haben in jeder Stufe ein eigenes Aussehen. Ihre Räume und die der Bauhöfe wechseln mit.",
	"Stein: klingende Steine (2), Kristalle freilegen (3), Dampfbohrer (4), eine Statue meißeln (5).",
	"Bretter: um Nägel herum sägen (3), zwei Blätter (4), ein Frettchen aussägen (5).",
	"Werkzeug: im Wechsel schmieden (2), nach Vorlage (3), Dampfhammer (4), der goldene Hammer mit Namen (5).",
	"Bauen: gemeinsam heben (2), eine Brücke mauern (3), Dampfkran im Wind (4), Turm mit Wetterfrettchen (5).",
	"Försterei: Wühlmäuse verscheuchen (3), den Sonnenbaum ziehen (5).",
	"Jedes Meisterstück der Stufe 5 steht danach als Andenken im Raum.",
]

func liste() -> Array: return [
	{"text": "Die vier Reihen ansehen: Erkennt man jede Stufe, und passen die Häuser zueinander?", "wo": "Q3"},
	{"text": "Steinbruch Stufe 2: Kann man die Melodie im Takt nachschlagen, und klingt sie angenehm?", "wo": "Q2", "frettchen": true},
	{"text": "Steinbruch Stufe 3 bis 5: Sind Kristalle, Dampfbohrer und Statue verständlich und nicht zu schwer?", "wo": "Q4", "frettchen": true},
	{"text": "Sägewerk Stufe 3 bis 5: Lassen sich Brett und Säge gut führen, auch mit den Pfeiltasten?", "wo": "S4", "frettchen": true},
	{"text": "Werkstatt Stufe 2: Trifft man gut zwischen die Schläge des Helfers?", "wo": "W2", "frettchen": true},
	{"text": "Werkstatt Stufe 3 bis 5: Machen Vorlage, Dampfhammer und goldener Hammer Spaß?", "wo": "W5", "frettchen": true},
	{"text": "Bauhof Stufe 2 bis 5: Heben, Brücke, Kran im Wind und Turm einmal spielen.", "wo": "B3", "frettchen": true},
	{"text": "Försterei Stufe 3 und 5: Erkennt man Wühlmaus und Frettchenkind sofort? Lässt sich der Sonnenbaum gut lenken?", "wo": "F5", "frettchen": true},
	{"text": "Hören alle Töne auf, wenn das Spiel vorbei ist, und ist keiner zu laut?"},
	{"text": "Läuft es in den Räumen flüssig, auch auf dem iPhone, und passt die Schrift dort?"},
]

func welt() -> void:
	technik(5, 30)
	var art: Array = [["QUARRY", "Q", 5], ["SAWMILL", "S", 8], ["WORKSHOP", "W", -5], ["CONSTRUCTION_YARD_1", "B", -8], ["FORESTER", "F", -11]]
	for a in art:
		for s in 5:
			if s + 1 >= BuildingData.start_stufe(a[0]): baue("%s@%d" % [a[0], s + 1], -8 + s * 4, a[2], "%s%d" % [a[1], s + 1], 1 if s == 0 else 0)
	baue("STORAGE@5", 9, 1); baue("STORAGE@5", -9, 1)
	for i in 6: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 200, "WOOD": 400, "PLANKS": 300, "STONE": 300, "IRON_BARS": 100, "STEEL": 40, "MACHINES": 20, "WATER": 200, "SCIENCE": 100})
