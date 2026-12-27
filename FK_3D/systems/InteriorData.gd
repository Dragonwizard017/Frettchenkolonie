class_name InteriorData
extends RefCounted
## Welches Gebäude hat welchen Innenraum (v16.26)? Räume baut tools/gen_innen.py nach assets/innen/.

const ORDNER: String = "res://assets/innen/"
## Gebäude-ID -> Raum. Gebäude ohne Eintrag haben (noch) keinen Eingang.
const RAUM: Dictionary = {
	"SAWMILL": "sawmill",
	"COOKHOUSE": "cookhouse",
	"IRON_MINE": "iron_mine",
	"LUMBERJACK": "lumberjack", "BERRY_GATHERER": "berry_gatherer", "RESEARCH_HUT": "research_hut",
	"QUARRY": "quarry", "QUARRY_ADV": "quarry_adv", "WORKSHOP": "workshop", "WORKSHOP_ADV": "workshop_adv",
	"CONSTRUCTION_YARD_1": "construction_yard", "CONSTRUCTION_YARD_1_ADV": "construction_yard_adv",
}
## Gebäude-ID -> Waren, die man dort im Minispiel herstellt. BUILD = Fortschritt auf einer Baustelle. Jede Ware hat im Raum die Anker Arbeit_<WARE> und Kamera_<WARE>.
const WAREN: Dictionary = {
	"SAWMILL": ["PLANKS"],
	"COOKHOUSE": ["STEW", "BREAD", "COOKED_MEAT", "FOOD"],
	"IRON_MINE": ["IRON"],
	"LUMBERJACK": ["WOOD"], "BERRY_GATHERER": ["BERRIES"], "RESEARCH_HUT": ["SCIENCE"],
	"QUARRY": ["STONE"], "QUARRY_ADV": ["STONE"], "WORKSHOP": ["TOOLS"], "WORKSHOP_ADV": ["TOOLS"],
	"CONSTRUCTION_YARD_1": ["BUILD"], "CONSTRUCTION_YARD_1_ADV": ["BUILD"],
}

## Hier ergibt ein Innenraum keinen Sinn: Man arbeitet direkt am Gebäude. Das Modell braucht einen beweglichen Teil "Winde".
const AM_HAUS: Dictionary = {"WELL": "WATER"}

static func pfad(id: String) -> String:
	return ORDNER + str(RAUM[id]) + ".glb" if RAUM.has(id) else ""

static func betretbar(b: BuildingEntity) -> bool:
	return b != null and not b.is_under_construction and RAUM.has(b.id)
