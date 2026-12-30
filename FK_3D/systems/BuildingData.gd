## BuildingData.gd
## Alle Gebäudetypen-Definitionen (entspricht BT und PATH_TYPES im HTML).
extends Node

const BUILDINGS: Dictionary = {
	# ── Epoche 1 ──────────────────────────────────────────────────────────────
	"CONSTRUCTION_YARD_1": {
		"name": "Bauhof", "type": "BUILDER", "epoch": 1,
		"costs": {"WOOD": 20, "STONE": 10}, "max_workers": 3,
		"icon": "🏗️", "construction_work": 30,
		"desc": "Frettchen bauen hier Gebäude"
	},
	"LUMBERJACK": {
		"name": "Holzfäller", "type": "COLLECTOR", "epoch": 1,
		"costs": {"WOOD": 15}, "max_workers": 2,
		"collection_radius": 6, "collects_resource": "WOOD",
		"production_speed": 1.3, "icon": "🪓", "construction_work": 30
	},
	"QUARRY": {
		"name": "Steinbruch", "type": "COLLECTOR", "epoch": 1,
		"costs": {"WOOD": 10, "STONE": 5}, "max_workers": 2,
		"collection_radius": 5, "collects_resource": "STONE",
		"production_speed": 1.1, "icon": "⛏️", "construction_work": 40
	},
	"BERRY_GATHERER": {
		"name": "Beerensammler", "type": "COLLECTOR", "epoch": 1,
		"costs": {"WOOD": 8}, "max_workers": 2,
		"collection_radius": 7, "collects_resource": "BERRIES",
		# Rechnerisch 2,2 Beeren je Sekunde bei zwei Arbeitern. Wege, Tragen und Nächte kosten gut die Hälfte;
		# mit 2.0 verhungerte eine junge Kolonie. Gegen Berge im Lager hilft PopMgr.has_plenty_food().
		"production_speed": 3.2, "icon": "🫐", "construction_work": 20
	},
	"WELL": {
		"name": "Brunnen", "type": "COLLECTOR", "epoch": 1,
		"costs": {"WOOD": 10, "STONE": 15}, "max_workers": 1,
		"collection_radius": 6, "collects_resource": "WATER",
		"production_speed": 2.4, "water_capacity": 100,
		"happiness_bonus": 2, "icon": "🪣", "construction_work": 45
	},
	"DAM": {
		"name": "Damm", "type": "DAM", "epoch": 1,
		"costs": {"WOOD": 15, "STONE": 25}, "max_workers": 0,
		"icon": "🧱", "construction_work": 50,
		"desc": "Staut Wasser auf - hält Flüsse/Seen während einer Dürre länger gefüllt"
	},
	"STORAGE": {
		"name": "Lager", "type": "STORAGE", "epoch": 1,
		"costs": {"WOOD": 20}, "max_workers": 2,
		"storage_capacity": 120, "icon": "📦", "construction_work": 25
	},
	"HOUSE": {
		"name": "Wohnhaus", "type": "HOUSING", "epoch": 1,
		"costs": {"WOOD": 25, "STONE": 10}, "max_workers": 0,
		"max_residents": 3, "happiness_bonus": 5,
		"icon": "🏠", "construction_work": 50
	},
	"GATHERING_PLACE": {
		"name": "Versammlungsplatz", "type": "HAPPINESS", "epoch": 1,
		"costs": {"WOOD": 15, "STONE": 5}, "max_workers": 0,
		"happiness_bonus": 8, "happiness_radius": 8,
		"icon": "🎪", "construction_work": 35
	},
	"FORESTER": {
		"name": "Försterei", "type": "FORESTER", "epoch": 1,
		"costs": {"WOOD": 20, "STONE": 5}, "max_workers": 2,
		"planting_radius": 8, "icon": "🌲", "construction_work": 40
	},
	"GRAVEYARD": {
		"name": "Gedenkstätte", "type": "GRAVEYARD", "epoch": 1,
		"costs": {"STONE": 15}, "max_workers": 0,
		"happiness_bonus": 3, "icon": "🪦", "construction_work": 30
	},
	"DECO_FLOWERS": {
		"name": "Blumenbeet", "type": "DECO", "epoch": 1,
		"costs": {"WOOD": 5}, "max_workers": 0,
		"happiness_bonus": 3, "happiness_radius": 4,
		"icon": "🌸", "construction_work": 10
	},
	"DECO_MUSHROOM": {
		"name": "Pilzgarten", "type": "DECO", "epoch": 1,
		"costs": {"STONE": 5}, "max_workers": 0,
		"happiness_bonus": 2, "happiness_radius": 4,
		"icon": "🍄", "construction_work": 10
	},
	"DECO_STONES": {
		"name": "Steinkreis", "type": "DECO", "epoch": 1,
		"costs": {"STONE": 8}, "max_workers": 0,
		"happiness_bonus": 2, "happiness_radius": 5,
		"icon": "🪨", "construction_work": 10
	},
	"DECO_BUSH": {
		"name": "Zierstrauch", "type": "DECO", "epoch": 1,
		"costs": {"WOOD": 8}, "max_workers": 0,
		"happiness_bonus": 3, "happiness_radius": 4,
		"icon": "🌿", "construction_work": 10
	},
	# ── Epoche 2 ──────────────────────────────────────────────────────────────
	"SAWMILL": {
		"name": "Sägewerk", "type": "PROCESSOR", "epoch": 2,
		# Bug-Fix (v10.19): kostete bisher PLANKS - aber das Sägewerk ist die
		# EINZIGE Quelle für PLANKS überhaupt. Mit PLANKS als eigenen
		# Baukosten wäre seine eigene Errichtung unmöglich gewesen
		# (0 PLANKS am Spielstart, keine andere Quelle). Jetzt reine
		# Rohmaterial-Kosten (WOOD/STONE), die mit Holzfäller/Steinbruch aus
		# Epoche 1 ohne Umwege erreichbar sind.
		"costs": {"WOOD": 35, "STONE": 10}, "max_workers": 2,
		"produces": "PLANKS", "production_speed": 1.5,
		"needs_input": true, "input_resources": ["WOOD"],
		"icon": "🪚", "construction_work": 60
	},
	"WORKSHOP": {
		"name": "Werkstatt", "type": "PROCESSOR", "epoch": 1,
		# Bug-Fix (v10.19): siehe SAWMILL - gleicher Deadlock mit TOOLS/PLANKS,
		# gleicher Fix (reine WOOD/STONE-Kosten).
		"costs": {"WOOD": 25, "STONE": 20}, "max_workers": 2,
		"produces": "TOOLS", "production_speed": 1.0,
		"needs_input": true, "input_resources": ["WOOD", "STONE"],
		"icon": "🔨", "construction_work": 70
	},
	"WATER_TOWER": {
		"name": "Wasserturm", "type": "COLLECTOR", "epoch": 2,
		"costs": {"PLANKS": 25, "STONE": 30}, "max_workers": 2,
		"collection_radius": 10, "collects_resource": "WATER",
		"production_speed": 2.0, "water_capacity": 450,
		"happiness_bonus": 4, "icon": "⛲", "construction_work": 85
	},
	"TAVERN": {
		"name": "Taverne", "type": "HAPPINESS", "epoch": 2,
		"costs": {"PLANKS": 30, "STONE": 20}, "max_workers": 2,
		"happiness_bonus": 12, "happiness_radius": 10,
		"icon": "🍺", "construction_work": 80
	},
	"GARDEN": {
		"name": "Garten", "type": "COLLECTOR", "epoch": 2,
		"costs": {"PLANKS": 15, "STONE": 5}, "max_workers": 2,
		"collection_radius": 5, "collects_resource": "BERRIES",
		# Bug-Fix (v10.13): proportional zum BERRY_GATHERER-Fix angehoben
		# (siehe dort) - der Garten ist die Epoche-2-Aufwertung und sollte
		# spürbar besser sein als der einfache Beerensammler.
		"production_speed": 4.2, "happiness_bonus": 5,
		"icon": "🌻", "construction_work": 45
	},
	# Feature (v11.11, Distrikt-System): verbindet die Lager-Netzwerke zweier
	# (oder mehrerer) Bezirke in seiner collection_radius, SOLANGE es mit
	# mindestens einem Frettchen besetzt ist (siehe DistrictSystem.gd,
	# BuildingEntity.update()). Ohne Verbindung holen Lagerarbeiter/Bau-
	# Frettchen NUR innerhalb ihres eigenen Bezirks Material - genau wie in
	# Timberborn, wo getrennte Landmassen eigene Bezirke bilden und erst eine
	# "District Crossing" sie verbindet.
	# Der Frettchenbaum (bis v16.44 "Rathaus", daher die Kennung) MACHT eine Kolonie aus. Die
	# Startkolonie bekommt ihn gratis; ab Epoche 2 gründet jeder weitere Baum
	# (in mind. 20 Kacheln Abstand zu jedem anderen) eine NEUE Kolonie. Die
	# "Kosten" sind das Gründungspaket: sie werden der Gründerkolonie abgezogen
	# und wandern als Startbestand in den Pool der neuen Kolonie. Dazu gibt es
	# gratis Bauhof + Lager und 3 Siedler-Frettchen (siehe GameController._found_colony()).
	"TOWN_HALL": {
		"name": "Frettchenbaum", "type": "TOWN_HALL", "epoch": 2,
		"costs": {"WOOD": 80, "STONE": 50, "PLANKS": 20, "TOOLS": 5, "BERRIES": 20},
		"max_workers": 0, "territory_radius": 16, "icon": "🌳", "construction_work": 10,
		"desc": "Gründet eine neue Kolonie: Gebiet, eigene Lager und Bevölkerung"
	},
	# Feature (v16.2, Logistik-Update Phase 2): Schiene. Beide Gebäude sind Knoten des
	# Gleisnetzes (siehe RailSystem.gd); sie stehen im Gebiet einer Kolonie, die Gleise
	# dazwischen dürfen auch durch Niemandsland führen.
	"STATION": {
		"name": "Bahnhof", "type": "STATION", "epoch": 4,
		"costs": {"PLANKS": 40, "STONE": 30, "TOOLS": 6},
		"max_workers": 0, "icon": "🚉", "construction_work": 12,
		"desc": "Halt der Güterzüge: tauscht Waren mit dem Lager der Kolonie"
	},
	# Feature (v16.6, Erkundung): die Erkundungsstation deckt auf Entdeckerkarten (Nebel) nach und nach
	# einen Kreis um sich herum auf, solange sie besetzt ist (siehe BuildingEntity._explore()). Radius =
	# collection_radius, +50% mit dem Ausbau in der Goldenen Zeit (14 -> 21). In klassischen Welten ohne Nebel nutzlos
	# (das Baumenü blendet sie dort aus).
	"OBSERVATORY": {
		"name": "Erkundungsstation", "type": "EXPLORER", "epoch": 4,
		"costs": {"PLANKS": 80, "STONE": 60, "TOOLS": 15, "IRON_BARS": 10},
		"max_workers": 2, "collection_radius": 14, "icon": "🔭", "construction_work": 16,
		"desc": "Deckt den Nebel um sich herum nach und nach auf"
	},
	"DEPOT": {
		"name": "Depot", "type": "DEPOT", "epoch": 4,
		"costs": {"PLANKS": 50, "STONE": 30, "STEEL": 8, "TOOLS": 8},
		"max_workers": 0, "icon": "🚂", "construction_work": 14,
		"desc": "Hier stehen und starten deine Züge"
	},
	"DISTRICT_GATE": {
		"name": "Bezirkstor", "type": "DISTRICT_GATE", "epoch": 2,
		"costs": {"PLANKS": 30, "STONE": 25}, "max_workers": 1,
		"collection_radius": 5, "icon": "🚧", "construction_work": 45,
		"desc": "Verbindet Lager-Netzwerke benachbarter Bezirke, solange ein Frettchen hier arbeitet"
	},
	# Feature (v14.5, Timberborn-Feld-System): ersetzt die früheren CROP_FIELD
	# ("Getreidefeld") und WHEAT_FARM ("Getreidefarm") - beide produzierten
	# WHEAT rein anhand der Arbeiterzahl, ohne jedes Feld-Konzept. Der
	# Bauernhof selbst baut nichts an - er weist Arbeiter zu, die vom Spieler
	# frei im Bezirk gesetzte Feld-Kacheln bestellen (säen -> FarmFieldSystem
	# lässt wachsen -> ernten), siehe FarmFieldSystem.gd und
	# BuildingEntity._farmhouse(). "Feld setzen/entfernen" ist ein eigenes,
	# kostenloses Terrain-Werkzeug (siehe BuildMenu.gd "Landwirtschaft").
	"FARMHOUSE": {
		"name": "Bauernhof", "type": "FARMHOUSE", "epoch": 2,
		"costs": {"PLANKS": 25, "STONE": 10}, "max_workers": 4,
		"collects_resource": "WHEAT",
		"icon": "🚜", "production_speed": 1.0, "construction_work": 50,
		"desc": "Arbeiter bestellen vom Spieler gesetzte Feld-Kacheln im selben Bezirk (Saat ➡ Wachstum ➡ Ernte) - Reichweite ist bezirksweit unbegrenzt."
	},
	"WATER_PUMP": {
		"name": "Wasserpumpe", "type": "COLLECTOR", "epoch": 2,
		"costs": {"PLANKS": 30, "STONE": 20}, "max_workers": 2,
		"collection_radius": 8, "collects_resource": "WATER",
		"production_speed": 5.0, "water_capacity": 200,
		"icon": "🚿", "construction_work": 70
	},
	"RESERVOIR": {
		"name": "Wasserreservoir", "type": "STORAGE", "epoch": 2,
		"costs": {"STONE": 40, "PLANKS": 20}, "max_workers": 0,
		"water_capacity": 500, "icon": "🌊", "construction_work": 90
	},
	"FOOD_STORE": {
		"name": "Lebensmittellager", "type": "STORAGE", "epoch": 2,
		"costs": {"PLANKS": 30, "STONE": 15}, "max_workers": 2,
		"storage_capacity": 200, "icon": "🍱", "construction_work": 55
	},
	"WATERWHEEL": {
		"name": "Wasserrad", "type": "WATERWHEEL", "epoch": 2,
		"costs": {"PLANKS": 40, "STONE": 20}, "max_workers": 1,
		"boost_radius": 10, "boost_factor": 0.5,
		"icon": "⚙️", "construction_work": 100
	},
	"BATHHOUSE": {
		"name": "Badehaus", "type": "HAPPINESS", "epoch": 2,
		"costs": {"PLANKS": 35, "STONE": 30}, "max_workers": 2,
		"happiness_bonus": 15, "happiness_radius": 12,
		"icon": "🛁", "construction_work": 90
	},
	"EXPEDITION_CAMP": {
		"name": "Expeditionslager", "type": "EXPEDITION", "epoch": 2,
		"costs": {"PLANKS": 25, "TOOLS": 5}, "max_workers": 0,
		"icon": "🗺️", "construction_work": 70,
		"desc": "Schicke Frettchen auf Erkundungstouren"
	},
	"COOKHOUSE": {
		"name": "Kochhaus", "type": "MULTIPROCESSOR", "epoch": 2,
		"costs": {"WOOD": 30, "STONE": 15}, "max_workers": 2,
		"recipes": ["FOOD", "COOKED_MEAT", "BREAD", "STEW"],
		"production_speed": 1.2, "icon": "🍲", "construction_work": 50
	},
	"HUNTER_HUT": {
		"name": "Jäger-Hütte", "type": "HUNTER", "epoch": 2,
		"costs": {"WOOD": 20, "STONE": 10}, "max_workers": 2,
		"production_speed": 0.8, "collection_radius": 10,
		"icon": "🏹", "construction_work": 55
	},
	"DYNAMITE_WORKSHOP": {
		"name": "Sprengstoffwerk", "type": "PROCESSOR", "epoch": 3,
		"costs": {"PLANKS": 30, "STONE": 20}, "max_workers": 2,
		"produces": "DYNAMITE", "production_speed": 1.0,
		"needs_input": true, "input_resources": ["COAL", "IRON"],
		"icon": "🧨", "construction_work": 60
	},
	"DECO_LANTERN": {
		"name": "Laterne", "type": "DECO", "epoch": 2,
		"costs": {"WOOD": 4, "TOOLS": 1}, "max_workers": 0,
		"happiness_bonus": 4, "happiness_radius": 6,
		"icon": "🪔", "construction_work": 15
	},
	# ── Epoche 3 ──────────────────────────────────────────────────────────────
	"IRON_MINE": {
		"name": "Eisenmine", "type": "COLLECTOR", "epoch": 3,
		"costs": {"PLANKS": 40, "STONE": 30}, "max_workers": 3,
		"collection_radius": 6, "collects_resource": "IRON",
		"production_speed": 1.0, "icon": "⛏️", "construction_work": 110
	},
	"COAL_MINE": {
		"name": "Kohlemine", "type": "COLLECTOR", "epoch": 3,
		"costs": {"PLANKS": 35, "STONE": 25}, "max_workers": 3,
		"collection_radius": 6, "collects_resource": "COAL",
		"production_speed": 1.0, "icon": "⚒️", "construction_work": 100
	},
	"SMELTER": {
		"name": "Schmelze", "type": "PROCESSOR", "epoch": 3,
		"costs": {"STONE": 50, "PLANKS": 30}, "max_workers": 3,
		"produces": "IRON_BARS", "production_speed": 0.8,
		"needs_input": true, "input_resources": ["IRON", "WOOD"],
		"icon": "🔥", "construction_work": 140
	},
	"AQUEDUCT": {
		"name": "Aquädukt", "type": "COLLECTOR", "epoch": 3,
		"costs": {"STONE": 80, "PLANKS": 40}, "max_workers": 3,
		"collection_radius": 14, "collects_resource": "WATER",
		"production_speed": 6.0, "water_capacity": 800,
		"happiness_bonus": 6, "icon": "🌉", "construction_work": 160
	},
	"THEATER": {
		"name": "Theater", "type": "HAPPINESS", "epoch": 3,
		"costs": {"PLANKS": 60, "STONE": 50, "IRON_BARS": 10}, "max_workers": 3,
		"happiness_bonus": 20, "happiness_radius": 15,
		"icon": "🎭", "construction_work": 160
	},
	"IRRIGATION": {
		"name": "Bewässerungskanal", "type": "COLLECTOR", "epoch": 3,
		"costs": {"STONE": 60, "PLANKS": 30}, "max_workers": 2,
		"collection_radius": 12, "collects_resource": "WATER",
		"production_speed": 1.5, "water_capacity": 400,
		"icon": "💧", "construction_work": 130
	},
	# ── Epoche 4 ──────────────────────────────────────────────────────────────
	"MACHINE_FACTORY": {
		"name": "Maschinenfabrik", "type": "PROCESSOR", "epoch": 5,
		"costs": {"STEEL": 30, "STONE": 400, "PLANKS": 500}, "max_workers": 4,
		"produces": "MACHINES", "production_speed": 0.5,
		"needs_input": true, "input_resources": ["IRON_BARS", "TOOLS"],
		"icon": "🤖", "construction_work": 250
	},
	"BLAST_FURNACE": {
		"name": "Hochofen", "type": "PROCESSOR", "epoch": 4,
		"costs": {"STONE": 80, "IRON_BARS": 20, "PLANKS": 30}, "max_workers": 4,
		"produces": "STEEL", "production_speed": 0.6,
		"needs_input": true, "input_resources": ["IRON_BARS", "COAL"],
		"icon": "🌋", "construction_work": 280
	},
	"STATUE": {
		"name": "Statue", "type": "HAPPINESS", "epoch": 5,
		"costs": {"STONE": 100, "IRON_BARS": 30, "MACHINES": 5}, "max_workers": 0,
		"happiness_bonus": 30, "happiness_radius": 20,
		"icon": "🗿", "construction_work": 200
	},
	# ── Feature (Tech Tree): Forschungsstube – produziert Wissenspunkte ──────
	"RESEARCH_HUT": {
		"name": "Forschungsstube", "type": "COLLECTOR", "epoch": 1,
		"costs": {"WOOD": 25, "STONE": 15}, "max_workers": 2,
		# Bug-Fix (v14.2, gemeldet: "Forschung fühlt sich zu schnell an"):
		# production_speed war 2.0 - doppelt so hoch wie der Holzfäller (1.0)
		# und mehr als doppelt so hoch wie der Steinbruch (0.8), obwohl
		# Wissenspunkte KEIN Lager/Kapazitätslimit haben (sie fliessen direkt
		# in einen globalen Pool, siehe _collect() unten) - eine voll besetzte
		# Forschungsstube hat dadurch spürbar schneller durch den ganzen
		# Tech Tree geschaltet, als neue Inhalte/Gebäude nachkommen konnten.
		# Jetzt auf Höhe der anderen Basis-Sammelgebäude.
		"collects_resource": "SCIENCE", "production_speed": 1.0,
		"icon": "🔬", "construction_work": 50,
		"desc": "Produziert Wissenspunkte für den Tech Tree."
	},
	# ── Feature (Tech Tree): Kinderstube – über BREEDING_9 freigeschaltet ───
	"NURSERY": {
		"name": "Kinderstube", "type": "HAPPINESS", "epoch": 4,
		"costs": {"PLANKS": 25, "STONE": 15}, "max_workers": 1,
		"happiness_bonus": 8, "happiness_radius": 8,
		"icon": "🍼", "construction_work": 55,
		"desc": "Kümmert sich um den Nachwuchs und hebt die Stimmung der Kolonie."
	}
}

## ── Ausbaustufen (v16.44) ───────────────────────────────────────────────────
## Die Stufe eines Gebäudes ist sein Zeitalter (1 Siedlerzeit bis 5 Goldene Zeit). Es startet in der Epoche, in der es neu
## dazukommt, und lässt sich höchstens bis zur Epoche der Kolonie ausbauen. Jede Stufe verdoppelt den Ertrag. werte() rechnet
## alles aus, was mitwächst: Gebäude, Tooltip und Forschung nehmen ihre Zahlen nur von dort.
const STUFE_MAX: int = 5
const ZEITALTER: Array = ["Siedlerzeit", "Dorfzeit", "Eisenzeit", "Eisenbahnzeit", "Goldene Zeit"]
## Welche Gebäude wachsen mit, und wie teuer ist das? 1 = mittel, kleine kosten die Hälfte, große das Doppelte.
const GROESSE: Dictionary = {
	"LUMBERJACK": 0.5, "BERRY_GATHERER": 0.5, "WELL": 0.5, "DAM": 0.5, "HOUSE": 0.5, "GATHERING_PLACE": 0.5, "FORESTER": 0.5,
	"GARDEN": 0.5, "HUNTER_HUT": 0.5, "NURSERY": 0.5,
	"QUARRY": 1.0, "STORAGE": 1.0, "CONSTRUCTION_YARD_1": 1.0, "RESEARCH_HUT": 1.0, "WORKSHOP": 1.0, "SAWMILL": 1.0, "TAVERN": 1.0,
	"FARMHOUSE": 1.0, "COOKHOUSE": 1.0, "FOOD_STORE": 1.0, "WATER_PUMP": 1.0, "WATER_TOWER": 1.0, "RESERVOIR": 1.0, "WATERWHEEL": 1.0,
	"BATHHOUSE": 1.0, "IRON_MINE": 1.0, "COAL_MINE": 1.0, "SMELTER": 1.0, "DYNAMITE_WORKSHOP": 1.0, "IRRIGATION": 1.0, "OBSERVATORY": 1.0,
	"AQUEDUCT": 2.0, "THEATER": 2.0, "BLAST_FURNACE": 2.0,
}
## Preis und Bauaufwand für ein mittleres Gebäude, um auf diese Stufe zu kommen. Jede Stufe braucht eine Ware, die es erst in ihrer Epoche gibt.
const AUSBAU: Dictionary = {
	2: {"costs": {"PLANKS": 60, "STONE": 40}, "work": 60.0},
	3: {"costs": {"PLANKS": 150, "STONE": 100, "IRON_BARS": 12}, "work": 150.0},
	4: {"costs": {"PLANKS": 350, "STONE": 250, "STEEL": 12}, "work": 350.0},
	5: {"costs": {"PLANKS": 800, "STONE": 600, "MACHINES": 10}, "work": 800.0},
}
## Der Frettchenbaum (v16.45): Seine Stufe IST die Epoche. Hier steht, was er braucht, um auf diese Stufe zu wachsen; 6 ist das Finale,
## die goldene Krone. Die Frettchen bringen das Material nach und nach, es muss nicht alles auf einmal im Lager liegen.
const BAUM_KRONE: int = 6
## Das Wachsen ist ein Großbau: "tage" Spieltage, wenn ein üblicher Bautrupp daran arbeitet (BAUM_TRUPP: Köpfe mal Bautempo ihres Bauhofs).
## Mehr Bauarbeiter sind schneller, weniger langsamer, siehe baum_tempo().
const TAG: float = 180.0
const BAUM_TRUPP: Dictionary = {2: 5.0, 3: 12.0, 4: 28.0, 5: 45.0, 6: 75.0}      # zwei Bauhöfe der Zeit, dazu die Bauforschung
const BAUM: Dictionary = {
	2: {"costs": {"WOOD": 250, "STONE": 200}, "tage": 1.5},
	3: {"costs": {"PLANKS": 500, "STONE": 500, "TOOLS": 60}, "tage": 2.0},
	4: {"costs": {"PLANKS": 1200, "STONE": 1000, "IRON_BARS": 150}, "tage": 2.0},
	5: {"costs": {"PLANKS": 3000, "STONE": 2500, "STEEL": 150}, "tage": 2.5},
	6: {"costs": {"PLANKS": 6000, "STONE": 5000, "MACHINES": 120}, "tage": 3.0},
}
## Eigene Namen je Stufe (Stufe 1 zuerst). Alle anderen behalten ihren Namen.
const STUFEN_NAMEN: Dictionary = {
	"CONSTRUCTION_YARD_1": ["Bauhof", "Großer Bauhof", "Ingenieursgilde", "Großbauhof", "Konstruktionsamt"],
	"STORAGE": ["Lager", "Großes Lager", "Warenlager", "Großlagerhaus", "Goldspeicher"],
	"HOUSE": ["Wohnhaus", "Fachwerkhaus", "Steinhaus", "Backsteinhaus", "Stadthaus"],
	"QUARRY": ["Steinbruch", "Steinbruch", "Großsteinbruch", "Dampfbruch", "Meisterbruch"],
	"WORKSHOP": ["Werkstatt", "Werkstatt", "Schmiede", "Großwerkstatt", "Meisterwerkstatt"],
	"GARDEN": ["Garten", "Garten", "Garten", "Gewächshaus", "Palmenhaus"],
	"DAM": ["Damm", "Damm", "Damm", "Schleuse", "Prachtschleuse"],
}
## Modell, Innenraum und Tür je Stufe. Ohne Eintrag sieht das Gebäude auf jeder Stufe gleich aus.
const STUFEN_AUSSEHEN: Dictionary = {
	"CONSTRUCTION_YARD_1": ["CONSTRUCTION_YARD_1", "CONSTRUCTION_YARD_2", "ENGINEERS_GUILD", "CONSTRUCTION_YARD_1_ADV", "CONSTRUCTION_OFFICE"],
	"STORAGE": ["STORAGE", "LARGE_STORAGE", "WAREHOUSE", "STORAGE_ADV", "STORAGE_ADV"],
	"HOUSE": ["HOUSE", "HOUSE", "HOUSE_ADV", "HOUSE_ADV", "HOUSE_ADV"],
	"QUARRY": ["QUARRY", "QUARRY", "QUARRY_ADV", "QUARRY_ADV", "QUARRY_ADV"],
	"WORKSHOP": ["WORKSHOP", "WORKSHOP", "WORKSHOP", "WORKSHOP_ADV", "WORKSHOP_ADV"],
	"GARDEN": ["GARDEN", "GARDEN", "GARDEN", "GARDEN_ADV", "GARDEN_ADV"],
	"DAM": ["DAM", "DAM", "DAM", "DAM_ADV", "DAM_ADV"],
}
## Feste Werte je Stufe statt der allgemeinen Verdopplung
const STUFEN_WERTE: Dictionary = {
	"STORAGE": {"storage_capacity": [120, 250, 500, 1000, 2000], "max_workers": [2, 3, 4, 4, 5]},
	"HOUSE": {"max_residents": [3, 4, 6, 8, 10]},
	"CONSTRUCTION_YARD_1": {"max_workers": [3, 4, 5, 6, 8], "bautempo": [1.0, 1.5, 2.0, 3.0, 4.0]},
}
## Kennungen aus der Zeit vor den Stufen -> [Gebäude, Stufe]. Für alte Spielstände, Testwelten und Modelle.
const FRUEHER: Dictionary = {
	"CONSTRUCTION_YARD_2": ["CONSTRUCTION_YARD_1", 2], "ENGINEERS_GUILD": ["CONSTRUCTION_YARD_1", 3], "CONSTRUCTION_YARD_1_ADV": ["CONSTRUCTION_YARD_1", 4], "CONSTRUCTION_OFFICE": ["CONSTRUCTION_YARD_1", 5],
	"LARGE_STORAGE": ["STORAGE", 2], "WAREHOUSE": ["STORAGE", 3], "STORAGE_ADV": ["STORAGE", 4], "HOUSE_ADV": ["HOUSE", 3],
	"QUARRY_ADV": ["QUARRY", 3], "WORKSHOP_ADV": ["WORKSHOP", 4], "GARDEN_ADV": ["GARDEN", 4], "DAM_ADV": ["DAM", 4],
}

static func start_stufe(id: String) -> int: return int((BUILDINGS.get(id, {}) as Dictionary).get("epoch", 1))
static func hat_stufen(id: String) -> bool: return id == "TOWN_HALL" or (GROESSE.has(id) and start_stufe(id) < STUFE_MAX)
static func hoechste_stufe(id: String) -> int: return BAUM_KRONE if id == "TOWN_HALL" else STUFE_MAX
## "Eisenzeit", nach der Goldenen Zeit "Goldene Krone"
static func zeitalter(stufe: int) -> String: return "Goldene Krone" if stufe > STUFE_MAX else str(ZEITALTER[maxi(1, stufe) - 1])

## "HOUSE", "HOUSE@3" (gleich auf Stufe 3) oder eine alte Kennung -> [Gebäude, Stufe], unbekannt: ["", 1]
static func aufloesen(kennung: String) -> Array:
	var id: String = kennung.get_slice("@", 0)
	if FRUEHER.has(id): return FRUEHER[id]
	if not BUILDINGS.has(id): return ["", 1]
	var s: int = start_stufe(id)
	return [id, clampi(kennung.get_slice("@", 1).to_int(), s, STUFE_MAX) if kennung.contains("@") and hat_stufen(id) else s]

## Kennung zum Bauen: hängt die gewünschte Stufe an, soweit das Gebäude Stufen hat ("HOUSE", 3 -> "HOUSE@3")
static func kennung(id: String, stufe: int) -> String:
	return "%s@%d" % [id, stufe] if hat_stufen(id) and id != "TOWN_HALL" and stufe > start_stufe(id) else id      # ein neuer Baum ist immer so weit wie die Epoche

static func aussehen(id: String, stufe: int) -> String:
	return str((STUFEN_AUSSEHEN[id] as Array)[clampi(stufe, 1, STUFE_MAX) - 1]) if STUFEN_AUSSEHEN.has(id) else id

## Preis nur für den Schritt AUF diese Stufe, {} = geht nicht
static func ausbau_kosten(id: String, auf: int) -> Dictionary:
	var aus: Dictionary = {}
	if id == "TOWN_HALL": return ((BAUM.get(auf, {}) as Dictionary).get("costs", {}) as Dictionary).duplicate()
	if not hat_stufen(id) or auf <= start_stufe(id) or auf > STUFE_MAX: return aus
	for r in AUSBAU[auf]["costs"]: aus[r] = ceili(float(AUSBAU[auf]["costs"][r]) * float(GROESSE[id]))
	return aus

## So schnell wächst der Baum, 1 = üblicher Trupp. Doppelt so viele Bauarbeiter schaffen es in zwei Dritteln der Zeit. Nachts geht es langsam weiter.
static func baum_tempo(auf: int, kraft: float) -> float:
	return clampf(pow(kraft / float(BAUM_TRUPP.get(auf, 10.0)), 0.6), 0.25, 2.0)

static func ausbau_arbeit(id: String, auf: int) -> float:
	if id == "TOWN_HALL": return float((BAUM.get(auf, {}) as Dictionary).get("tage", 1.0)) * TAG
	return float(AUSBAU[auf]["work"]) * float(GROESSE.get(id, 1.0))

## Alle Werte eines Gebäudes auf einer Stufe: dieselben Felder wie in BUILDINGS, dazu "ertrag" und "bautempo".
## "costs" und "construction_work" gelten für den Bau samt allen Ausbauten bis hierher.
static func werte(id: String, stufe: int) -> Dictionary:
	var d: Dictionary = (BUILDINGS.get(id, {}) as Dictionary).duplicate(true)
	if d.is_empty(): return d
	stufe = clampi(stufe, 1, STUFE_MAX)
	var n: int = maxi(0, stufe - start_stufe(id)) if hat_stufen(id) and id != "TOWN_HALL" else 0
	var f: float = pow(2.0, n); var art: String = str(d.get("type", ""))
	d["ertrag"] = f; d["bautempo"] = 1.0
	if STUFEN_NAMEN.has(id): d["name"] = STUFEN_NAMEN[id][stufe - 1]
	if n > 0:
		if art == "FARMHOUSE": d["production_speed"] = float(d.get("production_speed", 1.0)) * (1.0 + 0.2 * n)      # der Ertrag steckt in der Ernte je Feld
		elif d.has("production_speed"): d["production_speed"] = float(d["production_speed"]) * f
		for k in ["storage_capacity", "water_capacity"]:
			if d.has(k): d[k] = float(d[k]) * f
		if art == "HAPPINESS" or art == "HOUSING":
			d["happiness_bonus"] = float(d.get("happiness_bonus", 0.0)) * (1.0 + 0.25 * n)
			d["happiness_radius"] = float(d.get("happiness_radius", 8.0)) * (1.0 + 0.25 * n)
		if d.has("boost_factor"): d["boost_factor"] = float(d["boost_factor"]) + 0.15 * n; d["boost_radius"] = int(d["boost_radius"]) + 2 * n
		if d.has("planting_radius"): d["planting_radius"] = int(d["planting_radius"]) + n
		if id == "OBSERVATORY": d["collection_radius"] = roundi(float(d["collection_radius"]) * (1.0 + 0.5 * n))
		if id == "IRRIGATION": d["collection_radius"] = int(d["collection_radius"]) + 3 * n
		for s in range(start_stufe(id) + 1, stufe + 1):
			var k2: Dictionary = ausbau_kosten(id, s)
			for r in k2: d["costs"][r] = int(d["costs"].get(r, 0)) + int(k2[r])
			d["construction_work"] = float(d.get("construction_work", 30.0)) + ausbau_arbeit(id, s)
	for k3 in STUFEN_WERTE.get(id, {}): d[k3] = STUFEN_WERTE[id][k3][stufe - 1]
	var lager: bool = art in ["COLLECTOR", "PROCESSOR", "MULTIPROCESSOR", "HUNTER", "FARM", "FARMHOUSE"] and not str(d.get("collects_resource", "")) in ["WATER", "SCIENCE"]
	d["local_storage_capacity"] = BuildingEntity.LOCAL_STORAGE_CAPACITY * f if lager else 0.0      # Wasser und Wissen trägt niemand
	return d

## Was bringt der Schritt auf diese Stufe? Kurzer Text für Knopf und Tooltip.
static func ausbau_text(id: String, auf: int) -> String:
	if id == "TOWN_HALL": return "neue Epoche, neue Gebäude, alles lässt sich eine Stufe weiter ausbauen" if auf <= STUFE_MAX else "der Baum bekommt seine Krone, und alle feiern das größte Fest aller Zeiten"
	var a: Dictionary = werte(id, auf - 1); var b: Dictionary = werte(id, auf); var t: PackedStringArray = []
	match str(b.get("type", "")):
		"HOUSING": t.append("%d statt %d Betten" % [int(b["max_residents"]), int(a["max_residents"])])
		"BUILDER": t.append("%d statt %d Plätze, baut %s-mal so schnell wie Stufe 1" % [int(b["max_workers"]), int(a["max_workers"]), str(snappedf(float(b["bautempo"]), 0.1)).replace(".", ",")])
		"HAPPINESS": t.append("hebt die Laune stärker und weiter")
		"DAM": t.append("hält mehr Wasser zurück")
		"WATERWHEEL": t.append("%d %% statt %d %% Schub, größerer Umkreis" % [roundi(float(b["boost_factor"]) * 100.0), roundi(float(a["boost_factor"]) * 100.0)])
		"FORESTER": t.append("pflanzt schneller und weiter")
		"EXPLORER": t.append("deckt Radius %d statt %d auf" % [int(b["collection_radius"]), int(a["collection_radius"])])
		"STORAGE": pass
		_: t.append("doppelter Ertrag")
	if float(b.get("storage_capacity", 0.0)) > 0.0: t.append("Platz für %d statt %d Waren" % [int(b["storage_capacity"]), int(a["storage_capacity"])])
	if float(b.get("water_capacity", 0.0)) > 0.0: t.append("%d statt %d Wasser im Speicher" % [int(b["water_capacity"]), int(a["water_capacity"])])
	return ", ".join(t)

const PATH_TYPES: Dictionary = {
	"DIRT": {
		"name": "Weg", "costs": {"WOOD": 1},
		"color": Color(0.56, 0.42, 0.28), "icon": "🟫"
	},
	"STONE": {
		"name": "Steinweg", "costs": {"STONE": 1},
		"color": Color(0.58, 0.58, 0.60), "icon": "⬜"
	},
	"PLANKS": {
		"name": "Holzplankenweg", "costs": {"PLANKS": 1},
		"color": Color(0.72, 0.56, 0.35), "icon": "🟧"
	}
}

const RESOURCE_ICONS: Dictionary = {
	"WOOD": "🪵", "STONE": "🪨", "BERRIES": "🫐", "WATER": "💧",
	# Bug-Fix (v14.0, gemeldet: "Zeichen von verarbeitetem Holz soll anders
	# aussehen als unverarbeitetes"): PLANKS nutzte bisher DASSELBE Icon "🪵"
	# wie rohes WOOD - im Lager/HUD/an Gebäuden war ein Stapel Bretter optisch
	# nicht von einem Stapel Rohholz zu unterscheiden. Jetzt eigenes Icon.
	"PLANKS": "🟫", "TOOLS": "🔨", "FOOD": "🍱", "IRON": "🔩",
	"IRON_BARS": "⚙️", "MACHINES": "🤖", "COAL": "⚫", "STEEL": "🔵",
	"MEAT": "🥩", "WHEAT": "🌾", "COOKED_MEAT": "🍗",
	"BREAD": "🍞", "STEW": "🍲", "DYNAMITE": "🧨", "SCIENCE": "🔬"
}

## Anzeigenamen: EINE Quelle für alle Fenster (früher drei Listen mit "Eisenstäbe"/"Eisenbarren").
const RESOURCE_NAMES: Dictionary = {
	"WOOD": "Holz", "STONE": "Stein", "BERRIES": "Beeren", "PLANKS": "Bretter", "TOOLS": "Werkzeuge",
	"FOOD": "Essen", "IRON": "Eisen", "IRON_BARS": "Eisenbarren", "MACHINES": "Maschinen",
	"COAL": "Kohle", "STEEL": "Stahl", "MEAT": "Fleisch", "WHEAT": "Weizen",
	"COOKED_MEAT": "Braten", "BREAD": "Brot", "STEW": "Eintopf", "DYNAMITE": "Dynamit",
	"SCIENCE": "Wissenspunkte", "WATER": "Wasser"
}

static func res_name(res: String) -> String:
	return str(RESOURCE_NAMES.get(res, res))

const PRODUCTION_CHAINS: Dictionary = {
	"PLANKS":      {"inputs": {"WOOD": 2},             "output": 1, "time": 3.0},
	"TOOLS":       {"inputs": {"WOOD": 1, "STONE": 2}, "output": 1, "time": 5.0},
	"FOOD":        {"inputs": {"BERRIES": 2},           "output": 2, "time": 4.0},
	"COOKED_MEAT": {"inputs": {"MEAT": 2},              "output": 3, "time": 5.0},
	"BREAD":       {"inputs": {"WHEAT": 3},             "output": 2, "time": 6.0},
	"STEW":        {"inputs": {"COOKED_MEAT": 1, "BERRIES": 1}, "output": 3, "time": 8.0},
	"IRON_BARS":   {"inputs": {"IRON": 2, "WOOD": 1},  "output": 1, "time": 6.0},
	"MACHINES":    {"inputs": {"IRON_BARS": 3, "TOOLS": 1}, "output": 1, "time": 10.0},
	"STEEL":       {"inputs": {"IRON_BARS": 2, "COAL": 1}, "output": 1, "time": 8.0},
	"DYNAMITE":    {"inputs": {"COAL": 3, "IRON": 2},  "output": 2, "time": 8.0}
}

## Feature (v11.1, Logistik-Feinschliff): wählbare Filter-Ressourcen für die
## Lagerhaus-Spezialisierung (BuildingEntity.storage_filter). Ein Lagerhaus
## mit gesetztem Filter nimmt nur noch diese eine Ressource von Haulern/
## Lagerarbeitern an - alle anderen Ressourcen werden zu einem anderen,
## unspezialisierten oder passend gefilterten Lagerhaus getragen. "" (leer)
## bedeutet "akzeptiert alles" und ist der Standard.
const STORAGE_FILTER_OPTIONS: Array[String] = [
	"WOOD", "STONE", "BERRIES", "IRON", "COAL",
	"PLANKS", "TOOLS", "MEAT", "WHEAT",
	"COOKED_MEAT", "BREAD", "STEW",
	"IRON_BARS", "MACHINES", "STEEL", "DYNAMITE"
]

static func get_building(id: String) -> Dictionary:
	var a: Array = aufloesen(id)
	return werte(a[0], a[1])

static func get_building_names_by_epoch(epoch: int) -> Array[String]:
	var result: Array[String] = []
	for id in BUILDINGS:
		if BUILDINGS[id].get("epoch", 1) == epoch:
			result.append(id)
	return result
