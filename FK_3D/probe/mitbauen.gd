extends Probe
## Probierwelt zu "Mit Freunden spielen, Stufe 2: Mitbauen"

func titel() -> String: return "Zusammen bauen"

func neues() -> Array: return [
	"Der Gastgeber kann das Mitbauen erlauben: Pausenmenü, „Mit Freunden spielen“, „Gäste dürfen mitbauen“.",
	"Dann haben Gäste die Bauleiste und die Fenster. Bezahlt wird aus dem gemeinsamen Lager.",
	"Der Gastgeber prüft jeden Wunsch. Meldungen dazu sieht nur, wer gebaut hat.",
	"Der Schalter „Server über Tailscale“ ersetzt das Abtippen der Adresse.",
	"Jeder Spieler hat eine eigene Farbe, die bei allen gleich aussieht. Gäste gehen durch die Türen.",
]

func liste() -> Array: return [
	{"text": "Allein: bauen, Weg ziehen, Gebäude anklicken und verkaufen. Alles fühlt sich an wie vorher.", "wo": "platz"},
	{"text": "„Mit Freunden spielen“: Der Schalter „Server über Tailscale“ ist da, Eröffnen und Beitreten klappen ohne Abtippen der Adresse."},
	{"text": "Ohne Erlaubnis hat der Gast keine Bauleiste. Mit „Gäste dürfen mitbauen“ erscheint sie sofort."},
	{"text": "Der Gast baut ein Haus und zieht einen Weg: Beide sehen es, das Holz geht im gemeinsamen Lager ab.", "wo": "platz"},
	{"text": "Der Gast klickt ein Gebäude an, ändert die Arbeiter, baut es aus und verkauft eins.", "wo": "saege"},
	{"text": "Der Gast erforscht etwas: Beim Gastgeber ist es auch erforscht."},
	{"text": "Der Gastgeber schaltet das Mitbauen aus: Beim Gast verschwindet die Bauleiste."},
	{"text": "Jeder hat seine Farbe (Gastgeber blau, erster Gast gelb), auf beiden Geräten gleich. Im selben Raum seht ihr euch, auch schon durch die offene Tür.", "wo": "saege", "frettchen": true},
	{"text": "iPhone: als Gast mitbauen, über „Menü“ rechts ins Pausenmenü und zurück. Lässt es sich gut treffen und bedienen?"},
]

func welt() -> void:
	technik(3, 3)
	for x in range(6, 13):
		for y in range(-9, 3): kachel(mitte.x + x, mitte.y + y)["biome"] = "FOREST"
	for p in [Vector2i(12, -9), Vector2i(12, -5), Vector2i(12, -1), Vector2i(10, -9), Vector2i(8, -9), Vector2i(11, -7)]: vorkommen("WOOD", p.x, p.y)
	for p in [Vector2i(-11, -7), Vector2i(-10, -9)]: vorkommen("STONE", p.x, p.y)
	for p in [Vector2i(-11, -3), Vector2i(-10, -1)]: vorkommen("BERRIES", p.x, p.y)
	baue("LUMBERJACK", 8, -6, "wald", 2); baue("SAWMILL", 6, 4, "saege", 2)
	baue("QUARRY", -8, -8, "", 2); baue("BERRY_GATHERER", -8, -3, "", 2)
	for i in 3: baue("HOUSE", -4 + i * 3, -7)
	orte["platz"] = mitte + Vector2i(0, 6)
	vorrat({"BERRIES": 200, "WOOD": 200, "STONE": 150, "PLANKS": 80, "TOOLS": 20, "WATER": 200, "SCIENCE": 300})
