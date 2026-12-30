extends Probe
## Probierwelt zu "Häuser, Räume und Spiele wachsen mit" (Epochen-Plan, Phase 3)

func titel() -> String: return "Häuser, die mit den Epochen wachsen"

func neues() -> Array: return [
	"Holzfäller, Wohnhaus und Bauhof sehen in jeder Ausbaustufe anders aus: Rundholz und Stroh, Fachwerk, Naturstein, Backstein mit Dampf, Marmor und Gold.",
	"Der Raum des Holzfällers wechselt mit: Wände, Boden, Schmuck unter der Decke und ein neues Schaustück je Stufe. Neben der Tür hängt eine Erinnerung an früher.",
	"Das Holzspiel wächst mit. Stufe 2: Drehteller zu zweit. Stufe 3: knorriges Holz mit Ästen. Stufe 4: Dampfspalter. Stufe 5: der Riesenstamm.",
	"Mit [G] (am Handy 🔄) wechselt man im Spiel zu einer älteren Fassung. Der Ertrag bleibt derselbe.",
	"Wer den Riesenstamm sehr gut öffnet, bekommt eine Holzfigur auf den Sockel im Raum. Sie ist nur zum Freuen da.",
	"Auch die Bilder in der Bauleiste zeigen die gewählte Stufe.",
]

func liste() -> Array: return [
	{"text": "Die drei Reihen von links nach rechts ansehen: Erkennt man jede Stufe, und gefällt dir der Stil?", "wo": "H3"},
	{"text": "Beim Holzfäller auf Stufe 1 hineingehen und danach auf Stufe 5: Der Raum ist ein ganz anderer.", "wo": "L1", "frettchen": true},
	{"text": "Stufe 2, Drehteller: Macht das Drehen Spaß, und trifft man den Riss gut?", "wo": "L2", "frettchen": true},
	{"text": "Stufe 3, knorriges Holz: Versteht man, dass zuerst die Äste ab müssen?", "wo": "L3", "frettchen": true},
	{"text": "Stufe 4, Dampfspalter: Lässt sich der Druck gut einstellen, und ist das Tempo angenehm?", "wo": "L4", "frettchen": true},
	{"text": "Stufe 5, Riesenstamm: Passt der Takt? Bei über 85 % steht danach eine Holzfigur auf dem Sockel.", "wo": "L5", "frettchen": true},
	{"text": "Im Spiel [G] oder 🔄 drücken: Es startet die ältere Fassung, unten steht derselbe Ertrag.", "wo": "L4", "frettchen": true},
	{"text": "Den Holzfäller auf Stufe 1 ausbauen: Nach dem Umbau steht das Fachwerkhaus da, und innen ist alles neu.", "wo": "L1"},
	{"text": "Hören alle Töne auf, wenn das Spiel vorbei ist, und ist keiner zu laut?"},
	{"text": "Läuft es rund um die Häuser und in den Räumen flüssig, auch auf dem iPhone?"},
]

func welt() -> void:
	technik(5, 30)
	for s in 5:
		baue("LUMBERJACK@%d" % (s + 1), -8 + s * 4, 5, "L%d" % (s + 1), 1)
		baue("HOUSE@%d" % (s + 1), -8 + s * 4, -5, "H%d" % (s + 1))
		baue("CONSTRUCTION_YARD_1@%d" % (s + 1), -8 + s * 4, -8, "B%d" % (s + 1), 1 if s == 0 else 0)
	baue("STORAGE@5", 9, 1); baue("STORAGE@5", -9, 1)
	for i in 6: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 200, "WOOD": 100, "PLANKS": 400, "STONE": 400, "IRON_BARS": 60, "STEEL": 60, "MACHINES": 30, "WATER": 200, "SCIENCE": 100})
