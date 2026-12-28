extends Probe
## Probierwelt zu "Intro und Menübild mit den neuen Modellen"

func titel() -> String: return "Intro und Menübild neu gedreht"

func neues() -> Array: return [
	"Beide Intro-Filme und das drehende Bild im Hauptmenü sind neu aufgenommen: mit den aktuellen Frettchen, Häusern und Türen.",
	"Neben dem Bauernhof gibt es jetzt einen Acker. Im Geschichten-Intro wächst dort das Getreide, während das Dorf entsteht.",
	"Musik, Länge und Ablauf sind gleich geblieben.",
]

func liste() -> Array: return [
	{"text": "Das Spiel neu starten und das Menü-Intro ansehen: Passen Bild und Musik zusammen, und läuft es ruckelfrei?"},
	{"text": "Am Ende geht das Intro ohne sichtbaren Sprung in das Hauptmenü über."},
	{"text": "Im Hauptmenü eine ganze Drehung abwarten: Gibt es nirgends eine Naht oder einen Fehler im Bild?"},
	{"text": "Eine neue Welt starten und das Geschichten-Intro ansehen: Das Dorf und der Acker wachsen nach und nach."},
	{"text": "Die Häuser hier mit denen im Intro vergleichen: Es sind dieselben Modelle.", "wo": "platz"},
]

func welt() -> void:
	technik(2, 3)
	for g in [["HOUSE", -4, 3], ["TAVERN", -2, 5], ["BATHHOUSE", 1, 5], ["COOKHOUSE", 4, 4], ["WELL", 0, 3], ["WORKSHOP", 6, 2], ["RESEARCH_HUT", -6, 1]]: baue(g[0], g[1], g[2])
	orte["platz"] = mitte + Vector2i(0, 3)
	vorrat({"WOOD": 60, "STONE": 40, "BERRIES": 200, "WATER": 200})
