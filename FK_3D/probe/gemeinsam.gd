extends Probe
## Probierwelt zu "Mit Freunden spielen, Stufe 3: Gemeinsame Kolonie"

func titel() -> String: return "Gemeinsame Kolonie"

func neues() -> Array: return [
	"Beim Beitreten wählt man „Zusammen spielen“ oder „Nur zuschauen“.",
	"Wer mitspielen will, fragt den Gastgeber. Der antwortet auf einer Karte oder im Pausenmenü.",
	"Das Recht gilt für jeden Gast einzeln und lässt sich jederzeit umschalten.",
	"Die Welt merkt sich ihre Mitspieler: Recht, Farbe und Platz sind beim nächsten Mal wieder da.",
]

func liste() -> Array: return [
	{"text": "Als Frettchen dicht hinter und neben Häusern vorbeilaufen: Man bleibt draußen und fällt nirgends durch.", "wo": "platz"},
	{"text": "Allein: bauen, verkaufen, speichern und laden geht wie immer.", "wo": "platz"},
	{"text": "Raum eröffnen, mit dem zweiten Gerät „Zusammen spielen“ wählen: Beim Gastgeber erscheint oben eine Karte mit der Frage."},
	{"text": "„Mitspielen lassen“: Der Gast bekommt sofort die Bauleiste und baut ein Haus.", "wo": "platz"},
	{"text": "„Nur zuschauen“ beim Beitreten: keine Karte, keine Bauleiste. Im Menü kann der Gast später noch fragen."},
	{"text": "Gastgeber: Im Pausenmenü unter „Mit Freunden spielen“ lässt sich „spielt mit“ für jeden Gast umschalten."},
	{"text": "Der Gast geht raus und kommt mit demselben Code wieder: gleiche Farbe, gleicher Platz, darf sofort bauen, keine neue Frage."},
	{"text": "In einer eigenen Welt: speichern, Spiel beenden, laden, neuen Raum eröffnen. Der Gast wird wiedererkannt."},
	{"text": "iPhone: kurz zu einer anderen App wechseln und wieder beitreten. Sind Farbe und Platz noch da?"},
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
