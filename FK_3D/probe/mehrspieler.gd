extends Probe
## Probierwelt zu "Mit Freunden spielen, Stufe 1"

func titel() -> String: return "Mit Freunden spielen"

func neues() -> Array: return [
	"Im Pausenmenü öffnet „Mit Freunden spielen“ einen Raum. Du bekommst einen Code mit 8 Zeichen.",
	"Bis zu drei Freunde treten im Hauptmenü mit diesem Code bei. Sie sehen deine Welt live.",
	"Als Frettchen laufen alle zusammen herum. Über jedem steht der Name.",
	"Der Schalter „Server über Tailscale“ ersetzt das Abtippen der Adresse. Sie wird nur beim ersten Mal gebraucht.",
	"Alle Spieler haben dieselbe Farbe, den Unterschied macht der Name.",
	"Gäste gehen jetzt auch in Gebäude. Bauen und arbeiten kommt in den nächsten Stufen.",
	"Wer allein spielt, merkt von alldem nichts.",
]

func liste() -> Array: return [
	{"text": "Pausenmenü, „Mit Freunden spielen“: Der Schalter „Server über Tailscale“ ist da. Mit „Raum eröffnen“ klappt es ohne Abtippen."},
	{"text": "Beim Beitreten gibt es denselben Schalter. Danach reicht der Raumcode."},
	{"text": "Schalter aus, das Spiel ein zweites Mal starten, Adresse 127.0.0.1: geht weiterhin auch ohne Server."},
	{"text": "Beide wechseln zu „Als Frettchen“: Name und Halstuch haben bei allen dieselbe Farbe.", "wo": "platz", "frettchen": true},
	{"text": "Der Gast läuft auf ein Haus zu: Die Tür geht auf, er kommt hinein und wieder hinaus.", "wo": "platz", "frettchen": true},
]

func welt() -> void:
	technik(3, 3)
	for x in range(6, 13):
		for y in range(-9, 3): kachel(mitte.x + x, mitte.y + y)["biome"] = "FOREST"
	for p in [Vector2i(12, -9), Vector2i(12, -5), Vector2i(12, -1), Vector2i(10, -9), Vector2i(8, -9), Vector2i(11, -7)]: vorkommen("WOOD", p.x, p.y)
	for p in [Vector2i(-11, -7), Vector2i(-10, -9)]: vorkommen("STONE", p.x, p.y)
	for p in [Vector2i(-11, -3), Vector2i(-10, -1)]: vorkommen("BERRIES", p.x, p.y)
	baue("LUMBERJACK", 8, -6, "wald", 2); baue("SAWMILL", 6, 4, "", 2)
	baue("QUARRY", -8, -8, "", 2); baue("BERRY_GATHERER", -8, -3, "", 2)
	for i in 3: baue("HOUSE", -4 + i * 3, -7)
	orte["platz"] = mitte + Vector2i(0, 6)
	baustellen_voll = true
	vorrat({"BERRIES": 200, "WOOD": 200, "STONE": 150, "PLANKS": 80, "WATER": 200})
