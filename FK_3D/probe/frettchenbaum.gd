extends Probe
## Probierwelt zu "Der Frettchenbaum" (Epochen-Plan, Phase 2)

func titel() -> String: return "Der Frettchenbaum und das große Fest"

func neues() -> Array: return [
	"Statt des Rathauses steht jetzt ein großer Frettchenbaum in der Mitte der Kolonie, mit einem eigenen Platz drumherum.",
	"Eine neue Epoche ist kein Knopfdruck mehr: Der Baum wächst. Dafür tragen alle Frettchen nach und nach Material zu ihm.",
	"Der Aufstieg kostet keine Wissenspunkte mehr. Man muss genug erforscht haben, dann kann der Baum wachsen.",
	"Der Baum sieht in jeder Epoche anders aus, vom Zelt am Stamm bis zu Marmor und Gold.",
	"Ist er gewachsen, laufen alle zum Platz und tanzen. Danach arbeiten sie eine Weile schneller.",
	"Ganz am Ende wartet die goldene Krone, das neue letzte Ziel des Spiels.",
	"Andere Baustellen gehen vor, und im Lager bleibt immer ein Rest für den Alltag.",
	"Der Platz rund um den Baum bleibt frei von Häusern, Wegen und Feldern. In alten Spielständen bleibt alles stehen.",
]

func liste() -> Array: return [
	{"text": "Den Frettchenbaum anklicken: Er steht in der Eisenzeit. „Wachsen lassen“ zeigt Preis und nächste Epoche.", "wo": "baum"},
	{"text": "„Wachsen lassen“ drücken: Ein Gerüst erscheint, die Frettchen bringen Bretter, Steine und Barren, und die Zahlen im Fenster steigen.", "wo": "baum"},
	{"text": "Während des Wachsens ein Haus bauen: Es wird zuerst fertig, der Baum wartet.", "wo": "platz"},
	{"text": "Ist der Baum fertig, tanzen alle auf dem Platz, es regnet bunte Schnipsel und die Musik spielt. Ist die Musik zu laut?", "wo": "baum"},
	{"text": "Danach fährt eine kleine Bahn um den Baum, sie dampft, und der Aufzug bewegt sich.", "wo": "baum"},
	{"text": "Als Frettchen durch die Tür in den Baum und wieder hinaus: Passt die Tür zum Stamm? Der große Innenraum kommt erst später.", "wo": "baum", "frettchen": true},
	{"text": "Versuchen, auf dem Platz ein Haus oder einen Weg zu bauen: Das geht nicht, und eine Meldung sagt warum.", "wo": "platz"},
	{"text": "Einen eigenen alten Spielstand laden: Statt des Rathauses steht der Baum in der richtigen Epoche, und nichts anderes hat sich verschoben."},
	{"text": "Läuft das Spiel rund um den Baum noch flüssig, auch auf dem iPhone?", "wo": "baum"},
	{"text": "Fühlt sich die Wartezeit richtig an? Das Wachsen dauert jetzt rund zwei Spieltage, mit mehr Bauarbeitern geht es schneller."},
]

func welt() -> void:
	technik(3, 10)
	orte["baum"] = BuildingSys.hauptbaum(); orte["platz"] = Vector2i((orte["baum"] as BuildingEntity).tile_x + 3, (orte["baum"] as BuildingEntity).tile_y)
	for i in 3: baue("HOUSE@3", -7 + i * 3, -8)
	baue("STORAGE@3", -8, 5); baue("STORAGE@3", 8, 5); baue("STORAGE@3", 9, 2)
	baue("CONSTRUCTION_YARD_1@3", 7, -4, "", 6)
	for i in 12: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 150, "WOOD": 100, "PLANKS": 1350, "STONE": 1150, "IRON_BARS": 245, "WATER": 150, "SCIENCE": 100})
