extends Probe
## Probierwelt zu "Aufträge, Tutorial und Feinschliff" (Epochen-Plan, Phase 6)

func titel() -> String: return "Neue Aufträge und Träger im Lager"

func neues() -> Array: return [
	"Freddys Aufträge passen jetzt zu den Ausbaustufen: selbst anpacken, Gebäude auf Stufe 3, 4 und 5 bringen, Kartenraum und Sternenkuppel besuchen.",
	"Zu Beginn jeder Epoche erklärt eine Karte, was die neue Stufe bringt, welche Ware sie braucht und was im Baum dazukommt.",
	"Das Tutorial erklärt das Ausbauen, und der Rundgang „Systeme“ die Stufen und den Baum von innen.",
	"Sieben neue Erfolge, zum Beispiel für die goldene Krone, für fünf Andenken und für 25 verschiedene Minispiele.",
	"Liegt bei den Betrieben viel fertige Ware, gehen von selbst Frettchen als Träger ins Lager.",
	"Forschung kostet ab der Dorfzeit mehr. Vorher sammelten sich Tausende Wissenspunkte, die niemand brauchte.",
]

func liste() -> Array: return [
	{"text": "Den Baum fertig wachsen lassen (er braucht nur noch wenig): Kommt danach die Karte „Willkommen in der Eisenbahnzeit“, und versteht man sie?", "wo": "baum"},
	{"text": "Betriebe mit voller Ware ansehen: Gehen nach kurzer Zeit Frettchen von selbst ins Lager und tragen sie ab?", "wo": "voll"},
	{"text": "Lager anklicken: Lassen sich die Träger mit − wieder abziehen, und bleibt es dann dabei?", "wo": "lager"},
	{"text": "Fenster „Erfolge“ öffnen: Sind die neuen Erfolge verständlich?"},
	{"text": "Forschungsbaum öffnen: Wirken die Preise fair, oder dauert es zu lange?"},
	{"text": "Danach ein ganz neues Spiel mit Tutorial beginnen: Ist der Schritt „Ausbauen“ klar?"},
	{"text": "Im neuen Spiel die Aufträge rechts ansehen: Passt die Liste auch auf dem Handy ins Bild?"},
	{"text": "Im neuen Spiel nach etwa einer Stunde: Fühlt sich das Tempo gut an, oder wartet man zu lange auf etwas?"},
]

func welt() -> void:
	technik(3, 30)
	orte["baum"] = BuildingSys.hauptbaum()
	for i in 4: baue("HOUSE@3", -9 + i * 3, -8)
	baue("STORAGE@3", -4, 5, "lager"); baue("STORAGE@3", 8, 4)
	baue("CONSTRUCTION_YARD_1@3", 7, -4, "", 4)
	var betriebe: Array = [baue("SAWMILL@3", -8, 3, "voll", 1), baue("SAWMILL@3", -8, 6, "", 1), baue("QUARRY@3", -5, 8, "", 1), baue("LUMBERJACK@3", -2, 8, "", 2), baue("LUMBERJACK@3", 1, 8, "", 2), baue("SMELTER@3", 4, 7, "", 1)]
	var ware: Array = ["PLANKS", "PLANKS", "STONE", "WOOD", "WOOD", "IRON_BARS"]
	for i in betriebe.size():
		var b: BuildingEntity = betriebe[i]
		if b != null: b.local_storage[ware[i]] = b.local_storage_capacity * 0.95
	for i in 14: frettchen()
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 300, "FOOD": 150, "WOOD": 250, "PLANKS": 250, "STONE": 200, "IRON_BARS": 40, "WATER": 150, "SCIENCE": 400, "TOOLS": 40})
	var baum: BuildingEntity = BuildingSys.hauptbaum()
	if BuildingSys.ausbauen(baum) == "":
		for r in baum.costs: baum.delivered_resources[r] = float(baum.costs[r]) * 0.97
		baum.construction_progress = baum.construction_work_needed * 0.9
