extends Probe
## Probierwelt zu "Eisen- und Eisenbahnzeit: fünf neue Räume und fünf neue Minispiele"

func titel() -> String: return "Eisenzeit von innen"

func neues() -> Array: return [
	"Fünf neue Innenräume: Kohlemine, Schmelze, Hochofen, Maschinenfabrik und Sprengstoffwerk. Jedes hat außen einen passenden Eingang.",
	"Kohlemine: Loren beladen. Die Kohle fällt einen Moment, also etwas früher loslassen.",
	"Schmelze: Eisen gießen. Den Tiegel kippen und jede Form genau bis zum Strich füllen.",
	"Hochofen: Blasebalg treten. Drei Flammen zwischen ihren Marken halten.",
	"Maschinenfabrik: Räderwerk bauen. Das richtige Zahnrad an jeden Zapfen stecken, bis das Blechfrettchen tanzt.",
	"Sprengstoffwerk: Pulver abfüllen. Ruhig tragen und nirgends anstoßen, sonst gibt es eine Rußwolke.",
	"Damit kann man jetzt jede Ware im Frettchen-Modus selbst herstellen.",
	"Behoben: Sägeblätter, Pendel und Räder in den Räumen bleiben nicht mehr zwischendurch stehen.",
]

func liste() -> Array: return [
	{"text": "Kohlemine: In jedes Fach zwei Ladungen. In manchen liegt schon eine. Trifft man nach etwas Übung?", "wo": "kohle", "frettchen": true},
	{"text": "Schmelze: Nach rechts kippen, kurz vor dem Strich zurück. Lässt sich der Tiegel gut steuern?", "wo": "schmelze", "frettchen": true},
	{"text": "Hochofen: Sieht man sofort, welche Flamme zu niedrig, genau richtig oder zu hoch ist?", "wo": "hochofen", "frettchen": true},
	{"text": "Maschinenfabrik: Passende Zahnräder aufstecken. Drehen sich alle mit, und tanzt am Ende das Blechfrettchen?", "wo": "maschinen", "frettchen": true},
	{"text": "Sprengstoffwerk: Pulver ruhig zur Hülse mit dem Ring tragen. Einmal absichtlich an eine Flasche stoßen: Kommt die Rußwolke?", "wo": "dynamit", "frettchen": true},
	{"text": "Alle fünf einmal nur mit den Pfeiltasten spielen: Reagiert jeder Druck?", "wo": "dynamit", "frettchen": true},
	{"text": "Passen die fünf Eingänge außen zum Gebäude?", "wo": "schmelze"},
	{"text": "Geräusche: Hören sie nach jedem Spiel auf, und ist keines zu aufdringlich?", "wo": "schmelze", "frettchen": true},
	{"text": "Sägewerk: Dreht sich das Sägeblatt drinnen jetzt ohne Pause?", "wo": "saege", "frettchen": true},
	{"text": "Läuft es in den neuen Räumen flüssig?"},
]

func welt() -> void:
	technik(4)
	for x in 4: baue("LARGE_STORAGE", -6 + x * 3, -9)                        # Platz für alles, was man herstellt
	vorrat({"WOOD": 300, "STONE": 100, "IRON": 300, "COAL": 200, "IRON_BARS": 200, "TOOLS": 80, "STEEL": 5, "MACHINES": 2, "DYNAMITE": 5, "FOOD": 120, "BERRIES": 120, "WATER": 60})
	baue("COAL_MINE", -8, 6, "kohle", 3)
	baue("SMELTER", -4, 6, "schmelze", 3)
	baue("BLAST_FURNACE", 0, 6, "hochofen", 4)
	baue("MACHINE_FACTORY", 4, 6, "maschinen", 4)
	baue("DYNAMITE_WORKSHOP", 8, 6, "dynamit", 2)
	baue("SAWMILL", -4, -1, "saege", 2)
	baue("COOKHOUSE", 0, -1, "", 2)
	baue("WELL", 3, -1, "", 1)
	for i in 3: baue("HOUSE", 6 + i * 2, -2)
