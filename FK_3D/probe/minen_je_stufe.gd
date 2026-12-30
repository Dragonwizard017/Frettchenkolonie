extends Probe
## Probierwelt zu "Minen und Hütten je Stufe" (Epochen-Plan, Phase 4c)

func titel() -> String: return "Minen und Öfen wachsen mit"

func neues() -> Array: return [
	"Eisenmine, Kohlemine, Schmelze, Hochofen, Maschinenfabrik und Dynamitwerkstatt sehen in jeder Stufe anders aus, außen und innen.",
	"Eisenmine: Dampfmaulwurf (4) und die dunkle Kristallhöhle (5).",
	"Kohlemine: Förderkorb (4) und Kipplore mit Diamanten (5).",
	"Schmelze: gießen und abschrecken (4), dann das Glockenspiel (5). Hochofen: Dampfgebläse und Abstich (5).",
	"Dynamit: füllen und Zündschnur schneiden (4) und das große Feuerwerk (5).",
	"Fünf neue Andenken für besonders gute Runden auf Stufe 5.",
]

func liste() -> Array: return [
	{"text": "Die Reihen ansehen: Erkennt man jede Stufe, und passt alles zusammen?", "wo": "E3"},
	{"text": "Eisenmine Stufe 4: Lässt sich der Dampfmaulwurf gut lenken?", "wo": "E4", "frettchen": true},
	{"text": "Eisenmine Stufe 5: Findet man sich in der dunklen Höhle zurecht?", "wo": "E5", "frettchen": true},
	{"text": "Kohlemine Stufe 4: Hält der Förderkorb gut an, auch mit den Pfeiltasten?", "wo": "K4", "frettchen": true},
	{"text": "Kohlemine Stufe 5: Klappt das Kippen der Loren, und sieht man die Diamanten?", "wo": "K5", "frettchen": true},
	{"text": "Schmelze Stufe 4: Schreckt man die Barren im richtigen Moment ab?", "wo": "S4", "frettchen": true},
	{"text": "Schmelze Stufe 5 und Hochofen Stufe 5: Glocken gießen und anschlagen, Stahl abstechen.", "wo": "S5", "frettchen": true},
	{"text": "Dynamit Stufe 4 und 5: Zündschnur schneiden und Feuerwerk zünden.", "wo": "D5", "frettchen": true},
	{"text": "Hören alle Töne auf, und läuft es flüssig, auch auf dem iPhone?"},
]

func welt() -> void:
	technik(5, 30)
	var art: Array = [["IRON_MINE", "E", 5], ["COAL_MINE", "K", 9], ["SMELTER", "S", -5], ["BLAST_FURNACE", "H", -9], ["DYNAMITE_WORKSHOP", "D", 13], ["MACHINE_FACTORY", "M", -13]]
	for a in art:
		for s in 5:
			if s + 1 >= BuildingData.start_stufe(a[0]): baue("%s@%d" % [a[0], s + 1], -10 + s * 5, a[2], "%s%d" % [a[1], s + 1], 1 if s + 1 == BuildingData.start_stufe(a[0]) else 0)
	baue("STORAGE@5", 9, 1); baue("STORAGE@5", -9, 1)
	for i in 6: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 200, "WOOD": 200, "PLANKS": 200, "STONE": 200, "COAL": 200, "IRON": 200, "IRON_BARS": 150, "STEEL": 60, "MACHINES": 20, "DYNAMITE": 30, "TOOLS": 60, "WATER": 60, "SCIENCE": 100})
