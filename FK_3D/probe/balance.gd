extends Probe
## Probierwelt zu "Balance: Durst, Vorräte, Aufträge und ein fairer Start"

func titel() -> String: return "Durst, Vorräte und Start"

func neues() -> Array: return [
	"Durst hat jetzt Folgen: Durstige Frettchen arbeiten langsamer, bekommen keinen Nachwuchs und werden mit der Zeit schwach. Sterben müssen sie daran nicht, und mit Wasser erholen sie sich wieder.",
	"Dafür fördert ein Brunnen auch weit weg vom Wasser mehr als bisher, und die erste Dürre kommt drei Tage später.",
	"Keine Beerenberge mehr: Reicht das Essen für 6 Tage, machen Beerensammler und Gärten Pause. Über dem Haus steht dann ein Zeichen.",
	"Holzfäller und Steinbrüche liefern mehr, denn Holz und Stein haben am Anfang immer gefehlt.",
	"Freddys Aufträge passen besser zum Tempo: Das zweite Kapitel heißt jetzt \"Ein richtiges Dorf\" und wartet nicht mehr auf den Winter. Der Auftrag \"Einen Winter überstehen\" kommt später. Die Goldene Zeit kostet mehr Forschung (1200 statt 700), damit vorher Zeit für die Bahn bleibt.",
	"Neue Welten starten fair: Wasser, Holz, Stein und Beeren liegen immer in der Nähe, Eisen etwas weiter weg. Fehlt Wasser, gibt es einen kleinen Teich.",
]

func liste() -> Array: return [
	{"text": "Der Wassertank ist leer. Kommt nach kurzer Zeit eine Meldung, dass die Frettchen Durst haben? Versteht man, was zu tun ist?", "wo": "brunnen"},
	{"text": "Ein paar Frettchen am Rathaus sind schon schwach und laufen wackelig. Sieht man ihnen den Durst an?", "wo": "mitte"},
	{"text": "Beide Brunnen am Teich anklicken und mit + jemanden hinschicken. Der Tank füllt sich, und nach einer Weile laufen alle wieder normal.", "wo": "brunnen"},
	{"text": "Beim Beerensammler steht ein Zeichen über dem Haus. Anklicken: Dort steht, dass er Pause macht, weil genug Essen da ist.", "wo": "beeren"},
	{"text": "Holzfäller und Steinbruch arbeiten weiter und füllen das Lager. Fühlt sich das Tempo gut an?", "wo": "holz"},
	{"text": "Der Teich sieht aus, als gehöre er in die Landschaft, und läuft nicht über.", "wo": "teich"},
	{"text": "Danach im Hauptmenü zwei oder drei neue Welten starten: Liegen Wasser, Holz, Stein und Beeren in der Nähe des Rathauses?"},
	{"text": "In einer neuen Welt etwa 30 Minuten spielen: Ist der Anfang angenehm, nicht zu schwer und nicht langweilig? Passen Freddys Aufträge zu dem, was man gerade tut?"},
]

func welt() -> void:
	technik(1, 2)
	DayNight.day_count = 5                                               # die Schonfrist der ersten Tage ist vorbei
	wasser_voll = false
	for x in range(6, 10):
		for y in range(-6, -3): wasser(x, y)
	orte["teich"] = mitte + Vector2i(8, -5); orte["mitte"] = mitte
	for i in 5: vorkommen("WOOD", -11 + i, 5); vorkommen("STONE", 4 + i, 8); vorkommen("BERRIES", -9 + i, -8)
	for i in 9: baue("LARGE_STORAGE", -8 + (i % 3) * 3, 8 + int(i / 3.0) * 2)
	for i in 3: baue("HOUSE", -4 + i * 3, -4)
	baue("BERRY_GATHERER", -7, -5, "beeren", 2)
	baue("LUMBERJACK", -7, 3, "holz", 2)
	baue("QUARRY", 5, 5, "", 2)
	for y in [-6, -4]:
		var b: BuildingEntity = baue("WELL", 5, y, "brunnen")
		if b != null: b.set_worker_cap(0)                                # erst der Spieler schickt jemanden hin
	for i in 3: frettchen()
	for i in PopMgr.ferrets.size():
		var f: FerretEntity = PopMgr.ferrets[i]
		f.needs["water"] = 5.0
		if i < 4: f.health = 31.0
	vorrat({"BERRIES": 1800, "WOOD": 40, "STONE": 30, "WATER": 0})
