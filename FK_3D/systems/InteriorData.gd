class_name InteriorData
extends RefCounted
## Welches Gebäude hat welchen Innenraum (v16.26)? Räume baut tools/gen_innen.py nach assets/innen/.

const ORDNER: String = "res://assets/innen/"
## Aussehen (BuildingEntity.aussehen) -> Raum. Gebäude ohne Eintrag haben keinen Eingang.
const RAUM: Dictionary = {
	"SAWMILL": "sawmill",
	"COOKHOUSE": "cookhouse",
	"IRON_MINE": "iron_mine",
	"LUMBERJACK": "lumberjack", "BERRY_GATHERER": "berry_gatherer", "RESEARCH_HUT": "research_hut",
	"QUARRY": "quarry", "QUARRY_ADV": "quarry_adv", "WORKSHOP": "workshop", "WORKSHOP_ADV": "workshop_adv",
	"CONSTRUCTION_YARD_1": "construction_yard", "CONSTRUCTION_YARD_1_ADV": "construction_yard_adv",
	# Dorfzeit (tools/gen_innen_dorf.py)
	"FARMHOUSE": "farmhouse", "HUNTER_HUT": "hunter_hut", "TAVERN": "tavern", "BATHHOUSE": "bathhouse", "TOWN_HALL": "town_hall",
	"LARGE_STORAGE": "large_storage", "FOOD_STORE": "food_store", "WATER_TOWER": "water_tower", "GARDEN_ADV": "garden_adv",
	"EXPEDITION_CAMP": "expedition_camp", "CONSTRUCTION_YARD_2": "construction_yard_2", "DISTRICT_GATE": "district_gate",
	# Eisen- und Eisenbahnzeit (tools/gen_innen_eisen.py)
	"COAL_MINE": "coal_mine", "SMELTER": "smelter", "BLAST_FURNACE": "blast_furnace", "MACHINE_FACTORY": "machine_factory", "DYNAMITE_WORKSHOP": "dynamite_workshop",
	# Wohnen, Lager, Bahn, Büros und Freude (tools/gen_innen_abschluss.py)
	"HOUSE": "house", "HOUSE_ADV": "house_adv", "STORAGE": "storage", "STORAGE_ADV": "storage_adv", "WAREHOUSE": "warehouse", "FORESTER": "forester",
	"STATION": "station", "DEPOT": "depot", "OBSERVATORY": "observatory", "ENGINEERS_GUILD": "engineers_guild", "CONSTRUCTION_OFFICE": "construction_office",
	"THEATER": "theater", "NURSERY": "nursery",
}
## Aussehen -> Waren, die man dort im Minispiel herstellt. BUILD = Fortschritt auf einer Baustelle, Aufgaben ohne eigene Ware stehen in WorkRewards.AUFGABEN. Jede Ware hat im Raum die Anker Arbeit_<WARE> und Kamera_<WARE>.
const WAREN: Dictionary = {
	"SAWMILL": ["PLANKS"],
	"COOKHOUSE": ["STEW", "BREAD", "COOKED_MEAT", "FOOD"],
	"IRON_MINE": ["IRON"],
	"LUMBERJACK": ["WOOD"], "BERRY_GATHERER": ["BERRIES"], "RESEARCH_HUT": ["SCIENCE"],
	"QUARRY": ["STONE"], "QUARRY_ADV": ["STONE"], "WORKSHOP": ["TOOLS"], "WORKSHOP_ADV": ["TOOLS"],
	"CONSTRUCTION_YARD_1": ["BUILD"], "CONSTRUCTION_YARD_1_ADV": ["BUILD"], "CONSTRUCTION_YARD_2": ["BUILD"],
	"FARMHOUSE": ["WHEAT"], "HUNTER_HUT": ["MEAT"], "GARDEN_ADV": ["BEETE"], "WATER_TOWER": ["PUMP"],
	"TAVERN": ["DANCE"], "BATHHOUSE": ["BATH"], "TOWN_HALL": ["STAMP"], "EXPEDITION_CAMP": ["SCOUT"],
	"LARGE_STORAGE": ["PACK"], "FOOD_STORE": ["PACK"], "DISTRICT_GATE": ["PACK"],
	"COAL_MINE": ["COAL"], "SMELTER": ["IRON_BARS"], "BLAST_FURNACE": ["STEEL"], "MACHINE_FACTORY": ["MACHINES"], "DYNAMITE_WORKSHOP": ["DYNAMITE"],
	"HOUSE": ["HIDE"], "HOUSE_ADV": ["HIDE"], "STORAGE": ["PACK"], "STORAGE_ADV": ["PACK"], "WAREHOUSE": ["PACK"], "FORESTER": ["SEED"],
	"STATION": ["SHUNT"], "DEPOT": ["SHUNT"], "OBSERVATORY": ["STARS"], "ENGINEERS_GUILD": ["PLAN"], "CONSTRUCTION_OFFICE": ["PLAN"],
	"THEATER": ["SPOT"], "NURSERY": ["CRADLE"],
}

## Hier ergibt ein Innenraum keinen Sinn: Man arbeitet direkt am Gebäude. Der Brunnen benutzt seine echte Winde, sonst steht der Arbeitsplatz davor.
const AM_HAUS: Dictionary = {"WELL": "WATER", "GARDEN": "BEETE", "WATER_PUMP": "PUMP", "RESERVOIR": "PUMP", "WATERWHEEL": "PUMP",
	"DAM": "SLUICE", "DAM_ADV": "SLUICE", "AQUEDUCT": "SLUICE", "IRRIGATION": "SLUICE", "GATHERING_PLACE": "RINGS", "GRAVEYARD": "CANDLE", "STATUE": "POLISH"}

static func pfad(id: String) -> String:
	return ORDNER + str(RAUM[id]) + ".glb" if RAUM.has(id) else ""

static func betretbar(b: BuildingEntity) -> bool:
	return b != null and (not b.is_under_construction or (b.is_rebuild and b.btype == "TOWN_HALL")) and RAUM.has(b.aussehen)
