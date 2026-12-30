## WorldRenderer3D.gd
## Rendert die Spielwelt vollständig in 3D.
## Terrain = ein zusammengesetztes ArrayMesh, pro Biom eine Oberseiten-
## Textur (copyright-freies isometrisches Tileset) + Vertex-Farbe als
## multiplikativer Tönungs-Layer (Dürre/Weg/austrocknendes Flussbett).
## Gebäude = individuelle StaticBody3D + BoxMesh + Label3D.
## Frettchen = SphereMesh die sich auf ihren Tile-Koordinaten bewegen.
class_name WorldRenderer3D
extends Node3D

# ── Konstanten ────────────────────────────────────────────────────────────────
const TILE_SIZE:    float = 2.0   # Welteinheiten pro Tile
const HEIGHT_SCALE: float = 1.2   # Tile-Höhe in Welteinheiten
const FERRET_Y:     float = 0.02  # Füße knapp über dem Boden (die Füße liegen im Modell genau bei 0)
const ACKER_Y:      float = 0.07  # auf Feldern stehen sie auf den Furchen (FieldPlants), nicht darin

# Baum-Modell: ersetzt die reine Forest-Einfärbung des Terrains durch echte
# 3D-Bäume auf jedem Tile mit einem Holz-Resource-Node.
const PINE_TREE_SCENE: PackedScene = preload("res://assets/pine_tree.glb")
const TREE_BASE_SCALE: float = 0.6  # Modell ist ~4.7 Welteinheiten hoch (roh)
# Beerenbusch-Modell: auf jedem Tile mit einem Beeren-Resource-Node.
const BUSH_SCENE: PackedScene = preload("res://assets/bush.glb")
const ROCK_SCENE: PackedScene = preload("res://assets/rocks.glb")
const ORE_SCENE: PackedScene = preload("res://assets/ore_rocks.glb")
const BUSH_BASE_SCALE: float = 0.46  # Modell ist ~1.27 Welteinheiten hoch (roh)
var _bushes_node: Node3D = null
# Bug-Fix (v14.3, gemeldet: "was ist Stein, wo ist Eisen"): STONE- und
# IRON-Resource-Nodes existierten in den Tile-Daten von Anfang an genauso
# wie WOOD/BERRIES, hatten aber - anders als Bäume (pine_tree.glb) und
# Büsche (bush.glb) - NIE ein eigenes 3D-Modell bekommen. Auf der Karte war
# dadurch komplett unsichtbar, wo überhaupt Stein/Eisen zu finden ist - nur
# Gras. Es gibt kein eigenes Fels-/Erz-Modell im Projekt, daher werden hier
# einfache, aber klar erkennbare prozedurale Felsbrocken-Cluster gebaut
# (STONE = grau, IRON = dunkler mit rostroten Erzadern) plus - für maximale
# Klarheit - ein schwebendes Icon darüber, genau wie bei Gebäuden/Fabriken.
var _rocks_node: Node3D = null
var _ore_node: Node3D = null
const ROCK_BASE_SCALE: float = 1.0

## Feature (v13.3, Performance): LOD-System - Frettchen die nicht sichtbar sind
## oder >20 Tiles entfernt nicht jeden Frame updaten (reduziert Rechenleistung)
var _ferret_lod_distance: float = 20.0
var _last_lod_update: float = 0.0
# Gebäude-Modell (v10.19): nutzt das "Building"-Asset (assets/building.glb)
# für ALLE fertig gebauten Gebäudetypen statt des in v10.16-v10.18
# verwendeten house.glb. Grund (Nutzer-Feedback): house.glb sollte nicht mehr
# als Gebäude-Darstellung dienen.
# v10.20: das Modell wurde durch eine Version mit 7 getrennten Material-
# Flächen ersetzt ("Dach", "Pfeiler_Holzbalken", "Wand", "Gras_Busch",
# "Fenster_Dunkel", "Schornstein", "Sockel_Stein" - gleiche Geometrie/
# Bounding-Box wie zuvor, nur die Zuordnung der Dreiecke zu Materialien ist
# neu). Dadurch färbt _tint_building_wall() jetzt gezielt NUR die
# "Wand"-Fläche in der jeweiligen BUILDING_VISUALS-Gebäudefarbe ein - Dach,
# Fensterrahmen, Schornstein, Sockel etc. behalten ihr Original-Material/
# -Aussehen bei, statt wie bisher (material_override auf der ganzen
# MeshInstance3D) komplett übermalt zu werden.
# Skalierung weiterhin pro Gebäude aus der individuellen Ziel-Höhe "bh"
# berechnet statt eines festen Werts (siehe BUILDING_MODEL_RAW_HEIGHT unten).
const BUILDING_SCENE: PackedScene = preload("res://assets/building.glb")
## Rohmodell-Bounding-Box (per Skript aus den Vertex-Positionen ermittelt):
## Y reicht von ca. -1.00 bis +0.995, d.h. roh ca. 1.995 hoch, mit dem
## Mesh-Ursprung in der MITTE des Modells (nicht am Boden!). Wird benutzt, um
## die Modell-Skalierung passend zur jeweiligen Gebäude-Zielhöhe "bh" zu
## berechnen (scale = bh / RAW_HEIGHT).
const BUILDING_MODEL_RAW_HEIGHT: float = 1.995
## Bug-Fix (v10.19, "Häuser stehen im Boden"): der Modell-Ursprung liegt in
## der Mitte statt am Boden des Mesh - ohne Korrektur ragt die untere Hälfte
## des Modells unter die Tile-Oberfläche. Dieser Wert ist der Abstand
## (in rohen, unskalierten Modell-Einheiten) vom Ursprung zur Unterkante des
## Mesh und wird nach dem Skalieren als Y-Offset auf das Modell angewendet,
## damit sein Boden exakt auf der Tile-Oberfläche (y=0 relativ zum
## Gebäude-Root) aufsteht statt zur Hälfte im Boden zu versinken.
const BUILDING_MODEL_BOTTOM_OFFSET: float = 1.0
## Globaler Korrekturfaktor zusätzlich zur Höhen-Skalierung, falls das
## Modell auf allen Gebäuden insgesamt zu klein/gross wirkt: hier anpassen.
const BUILDING_MODEL_SCALE_FACTOR: float = 1.15
## Falls das Modell nach dem Import seitlich verdreht steht: hier in
## 90°-Schritten (PI/2) anpassen (gleiches Muster wie FERRET_ROT_OFFSET).
const BUILDING_ROT_OFFSET: float = 0.0

# Eigenes 3D-Modell je Gebäudetyp, seit v16.25 aus tools/gen_modelle.py und
# tools/gen_gebaeude.py. 1 Modelleinheit = 1 Meter: raw_h ist "h" aus
# BUILDING_VISUALS x 1.15, dadurch ist der Maßstab auf Stufe 1 genau 1 und alle
# Türen, Fässer und Kisten sind gleich groß. Basis auf y=0 (bottom_off = 0). _tint_building_wall() färbt weiterhin nur eine
# "Wand"-Fläche ein, falls ein Modell eine besitzt (nur building.glb).
# v16.3: fast alle Modelle enthalten zusätzlich einen "<ID>_Work"-Clip
# (Sägeblatt, Wasserrad, Rauch ...), der loopt, solange das Gebäude arbeitet
# (siehe _start_building_work_anim()/refresh_building_anims()). TOWN_HALL hat
# seit v16.3 ein eigenes Modell statt des generischen building.glb.
## Ordnet einem Gebäudetyp (BuildingEntity.id) ein eigenes Modell zu, falls
## vorhanden. Gebäudetypen, die hier NICHT gelistet sind, nutzen weiterhin
## das generische BUILDING_SCENE (building.glb).
const BUILDING_MODEL_OVERRIDES: Dictionary = {
	"AQUEDUCT":	{"scene": "res://assets/aqueduct.glb", "raw_h": 1.725, "bottom_off": 0.000},
	"BATHHOUSE":	{"scene": "res://assets/bathhouse.glb", "raw_h": 2.990, "bottom_off": 0.000},
	"BERRY_GATHERER":	{"scene": "res://assets/berry_gatherer.glb", "raw_h": 1.725, "bottom_off": 0.000},
	"BLAST_FURNACE":	{"scene": "res://assets/blast_furnace.glb", "raw_h": 4.025, "bottom_off": 0.000},
	"COAL_MINE":	{"scene": "res://assets/coal_mine.glb", "raw_h": 2.070, "bottom_off": 0.000},
	"CONSTRUCTION_OFFICE":	{"scene": "res://assets/construction_office.glb", "raw_h": 3.680, "bottom_off": 0.000},
	"CONSTRUCTION_YARD_1":	{"scene": "res://assets/construction_yard_1.glb", "raw_h": 2.530, "bottom_off": 0.000},
	"CONSTRUCTION_YARD_1_ADV":	{"scene": "res://assets/construction_yard_1_adv.glb", "raw_h": 2.990, "bottom_off": 0.000},
	"CONSTRUCTION_YARD_2":	{"scene": "res://assets/construction_yard_2.glb", "raw_h": 2.990, "bottom_off": 0.000},
	"COOKHOUSE":	{"scene": "res://assets/cookhouse.glb", "raw_h": 2.300, "bottom_off": 0.000},
	"DAM":	{"scene": "res://assets/dam.glb", "raw_h": 1.840, "bottom_off": 0.000},
	"DAM_ADV":	{"scene": "res://assets/dam_adv.glb", "raw_h": 2.300, "bottom_off": 0.000},
	"DECO_BUSH":	{"scene": "res://assets/deco_bush.glb", "raw_h": 0.805, "bottom_off": 0.000},
	"DECO_FLOWERS":	{"scene": "res://assets/deco_flowers.glb", "raw_h": 0.460, "bottom_off": 0.000},
	"DECO_LANTERN":	{"scene": "res://assets/deco_lantern.glb", "raw_h": 0.920, "bottom_off": 0.000},
	"DECO_MUSHROOM":	{"scene": "res://assets/deco_mushroom.glb", "raw_h": 0.690, "bottom_off": 0.000},
	"DECO_STONES":	{"scene": "res://assets/deco_stones.glb", "raw_h": 0.575, "bottom_off": 0.000},
	# Bahnhof/Depot: raw_w/fit_x begrenzen die Breite, damit sie auch auf hoher Stufe keine Gleise auf der
	# Nachbarkachel überdecken (siehe _spawn_building()).
	"DEPOT":	{"scene": "res://assets/depot.glb", "raw_h": 2.070, "bottom_off": 0.000, "raw_w": 1.900, "fit_x": 1.900},
	"DISTRICT_GATE":	{"scene": "res://assets/district_gate.glb", "raw_h": 3.335, "bottom_off": 0.000},
	"DYNAMITE_WORKSHOP":	{"scene": "res://assets/dynamite_workshop.glb", "raw_h": 2.300, "bottom_off": 0.000},
	"ENGINEERS_GUILD":	{"scene": "res://assets/engineers_guild.glb", "raw_h": 3.450, "bottom_off": 0.000},
	"EXPEDITION_CAMP":	{"scene": "res://assets/expedition_camp.glb", "raw_h": 1.725, "bottom_off": 0.000},
	"FARMHOUSE":	{"scene": "res://assets/farmhouse.glb", "raw_h": 2.530, "bottom_off": 0.000},
	"FOOD_STORE":	{"scene": "res://assets/food_store.glb", "raw_h": 2.760, "bottom_off": 0.000},
	"FORESTER":	{"scene": "res://assets/forester.glb", "raw_h": 2.070, "bottom_off": 0.000},
	"GARDEN":	{"scene": "res://assets/garden.glb", "raw_h": 0.690, "bottom_off": 0.000},
	"GARDEN_ADV":	{"scene": "res://assets/garden_adv.glb", "raw_h": 2.415, "bottom_off": 0.000},
	"GATHERING_PLACE":	{"scene": "res://assets/gathering_place.glb", "raw_h": 1.725, "bottom_off": 0.000},
	"GRAVEYARD":	{"scene": "res://assets/graveyard.glb", "raw_h": 0.920, "bottom_off": 0.000},
	"HOUSE":	{"scene": "res://assets/house.glb", "raw_h": 2.855, "bottom_off": 0.000},
	"HOUSE_ADV":	{"scene": "res://assets/house_adv.glb", "raw_h": 3.450, "bottom_off": 0.000},
	"HUNTER_HUT":	{"scene": "res://assets/hunter_hut.glb", "raw_h": 2.070, "bottom_off": 0.000},
	"IRON_MINE":	{"scene": "res://assets/iron_mine.glb", "raw_h": 2.300, "bottom_off": 0.000},
	"IRRIGATION":	{"scene": "res://assets/irrigation.glb", "raw_h": 0.575, "bottom_off": 0.000},
	"LARGE_STORAGE":	{"scene": "res://assets/large_storage.glb", "raw_h": 3.220, "bottom_off": 0.000},
	"LUMBERJACK":	{"scene": "res://assets/lumberjack.glb", "raw_h": 2.070, "bottom_off": 0.000},
	"MACHINE_FACTORY":	{"scene": "res://assets/machine_factory.glb", "raw_h": 4.370, "bottom_off": 0.000},
	"NURSERY":	{"scene": "res://assets/nursery.glb", "raw_h": 2.300, "bottom_off": 0.000},
	"OBSERVATORY":	{"scene": "res://assets/observatory.glb", "raw_h": 3.450, "bottom_off": 0.000},
	"QUARRY":	{"scene": "res://assets/quarry.glb", "raw_h": 1.380, "bottom_off": 0.000},
	"QUARRY_ADV":	{"scene": "res://assets/quarry_adv.glb", "raw_h": 1.840, "bottom_off": 0.000},
	"RESEARCH_HUT":	{"scene": "res://assets/research_hut.glb", "raw_h": 4.025, "bottom_off": 0.000},
	"RESERVOIR":	{"scene": "res://assets/reservoir.glb", "raw_h": 1.380, "bottom_off": 0.000},
	"SAWMILL":	{"scene": "res://assets/sawmill.glb", "raw_h": 2.025, "bottom_off": 0.000},
	"SMELTER":	{"scene": "res://assets/smelter.glb", "raw_h": 3.450, "bottom_off": 0.000},
	"STATION":	{"scene": "res://assets/station.glb", "raw_h": 1.725, "bottom_off": 0.000, "raw_w": 1.900, "fit_x": 1.900},
	"STATUE":	{"scene": "res://assets/statue.glb", "raw_h": 4.600, "bottom_off": 0.000},
	"STORAGE":	{"scene": "res://assets/storage_building.glb", "raw_h": 2.530, "bottom_off": 0.000},
	"STORAGE_ADV":	{"scene": "res://assets/storage_adv.glb", "raw_h": 2.875, "bottom_off": 0.000},
	"TAVERN":	{"scene": "res://assets/tavern.glb", "raw_h": 3.220, "bottom_off": 0.000},
	"THEATER":	{"scene": "res://assets/theater.glb", "raw_h": 4.025, "bottom_off": 0.000},
	"WAREHOUSE":	{"scene": "res://assets/warehouse.glb", "raw_h": 3.450, "bottom_off": 0.000},
	"WATERWHEEL":	{"scene": "res://assets/waterwheel.glb", "raw_h": 2.875, "bottom_off": 0.000},
	"WATER_PUMP":	{"scene": "res://assets/water_pump.glb", "raw_h": 2.530, "bottom_off": 0.000},
	"WATER_TOWER":	{"scene": "res://assets/water_tower.glb", "raw_h": 4.370, "bottom_off": 0.000},
	"WELL":	{"scene": "res://assets/well_building.glb", "raw_h": 1.840, "bottom_off": 0.000},
	"WORKSHOP":	{"scene": "res://assets/workshop.glb", "raw_h": 2.530, "bottom_off": 0.000},
	"WORKSHOP_ADV":	{"scene": "res://assets/workshop_adv.glb", "raw_h": 2.760, "bottom_off": 0.000},
}
# Frettchen-Modell: ersetzt die bisherige reine Platzhalter-Kugel.
const SITE_SCENE: PackedScene = preload("res://assets/baustelle.glb")
const FERRET_SCENE: PackedScene = preload("res://assets/ferret.glb")
const FERRET_MODEL_SCALE: float = 2.2
## Feature (v11.9, Frettchen-Klick-Interaktion): Frettchen haben keine
## Collision-Shapes (anders als Gebäude, siehe GameController._screen_to_tile()
## mit PhysicsRayQueryParameters3D) - Klick-Erkennung läuft stattdessen über
## Bildschirm-Projektion, siehe find_ferret_at_screen_pos() weiter unten.
const FERRET_CLICK_RADIUS_PX: float = 28.0
## Falls das Modell nach dem Import in die falsche Richtung schaut: hier in
## 90°-Schritten (PI/2) anpassen, z.B. PI für "schaut nach hinten".
const FERRET_ROT_OFFSET: float = 0.0
var _trees_node: Node3D = null
# Feature (v10.10): merkt sich Baum-/Busch-Node + ursprüngliche Skalierung
# pro Tile, damit refresh_vegetation() sie je nach Rest-Ressourcenmenge
# (resource_node.amount / max_amount) dynamisch verkleinern/vergrössern kann
# - sichtbares Abholzen/Abpflücken + Nachwachsen, ohne das Mesh neu bauen
# zu müssen.
var _tree_nodes: Dictionary = {}   # "tx,ty" -> {"node": Node3D, "base_scale": float}
var _bush_nodes: Dictionary = {}   # "tx,ty" -> {"node": Node3D, "base_scale": float}
var _rock_nodes: Dictionary = {}   # "tx,ty" -> {"node": Node3D, "base_scale": float} (STONE)
var _ore_nodes: Dictionary = {}    # "tx,ty" -> {"node": Node3D, "base_scale": float} (IRON)

# ── Terrain-Texturen (Tileset-Grafiktausch) ──────────────────────────────────
# Copyright-freies isometrisches Tileset (32x32 Pixelart, ein Tile pro Biom).
# Jede Biom-Oberseite bekommt ihre eigene Textur + eigenes Material/Surface;
# die Vertex-Farbe ist standardmässig WEISS (Textur unverändert sichtbar)
# und wird nur in Sonderfällen (Dürre/Weg/austrocknendes Flussbett) als
# multiplikativer Tönungs-Layer Richtung einer Zielfarbe gelerpt
# (siehe _build_terrain_mesh).
const TILE_TEXTURES: Dictionary = {
	"PLAINS":   preload("res://assets/tiles/plains.png"),
	"FOREST":   preload("res://assets/tiles/forest.png"),
	"BEACH":    preload("res://assets/tiles/beach.png"),
	"HILLS":    preload("res://assets/tiles/hills.png"),
	"MOUNTAIN": preload("res://assets/tiles/mountain.png"),
	"WATER":    preload("res://assets/tiles/water.png"),
}
# Feature (v11.2-Hotfix, Seiten-Texturen): eigene prozedurale Seiten-Texturen
# pro Biom (erzeugt via Python/Pillow in assets/tiles/*_side.png). Timberborn-
# Style: PLAINS/FOREST zeigen Grasboden-Erde-Schichten, BEACH hellen Sand,
# HILLS trockenen Lehm, MOUNTAIN Steinmauerwerk, WATER nasse dunkle Erde.
const TILE_SIDE_TEXTURES: Dictionary = {
	"PLAINS":   preload("res://assets/tiles/plains_side.png"),
	"FOREST":   preload("res://assets/tiles/forest_side.png"),
	"BEACH":    preload("res://assets/tiles/beach_side.png"),
	"HILLS":    preload("res://assets/tiles/hills_side.png"),
	"MOUNTAIN": preload("res://assets/tiles/mountain_side.png"),
	"WATER":    preload("res://assets/tiles/water_side.png"),
}
var _top_materials:  Dictionary = {} # Biom-Name -> StandardMaterial3D (Cache)
var _side_materials: Dictionary = {} # Biom-Name -> StandardMaterial3D (Cache)

# ── Biom-Farben ───────────────────────────────────────────────────────────────
# Seit dem Tileset-Grafiktausch liefert die Textur die Grundfarbe der
# Oberseite; BIOME_TOP wird daher nicht mehr aktiv genutzt (nur als
# Referenz/Fallback erhalten). BIOME_SIDE färbt weiterhin die meist
# verdeckten Seitenflächen der Klippen (keine Textur dort).
const BIOME_TOP: Dictionary = {
	"WATER":    Color(0.20, 0.48, 0.82),
	"BEACH":    Color(0.91, 0.86, 0.64),
	"PLAINS":   Color(0.42, 0.72, 0.32),
	"FOREST":   Color(0.24, 0.54, 0.22),
	"HILLS":    Color(0.58, 0.54, 0.40),
	"MOUNTAIN": Color(0.68, 0.65, 0.62),
}
const BIOME_SIDE: Dictionary = {
	"WATER":    Color(0.14, 0.35, 0.65),
	"BEACH":    Color(0.76, 0.72, 0.50),
	"PLAINS":   Color(0.30, 0.56, 0.22),
	"FOREST":   Color(0.16, 0.40, 0.14),
	"HILLS":    Color(0.44, 0.42, 0.30),
	"MOUNTAIN": Color(0.50, 0.48, 0.46),
}

# ── Gebäude-Visuals (Farbe + Höhe in Welteinheiten) ──────────────────────────
const BUILDING_VISUALS: Dictionary = {
	"CONSTRUCTION_YARD_1": {"color": Color(0.85,0.72,0.20), "h": 2.2},
	"CONSTRUCTION_YARD_2": {"color": Color(0.85,0.72,0.20), "h": 2.6},
	"ENGINEERS_GUILD":     {"color": Color(0.80,0.65,0.15), "h": 3.0},
	"CONSTRUCTION_OFFICE": {"color": Color(0.80,0.65,0.15), "h": 3.2},
	"LUMBERJACK":          {"color": Color(0.50,0.30,0.12), "h": 1.8},
	"QUARRY":              {"color": Color(0.62,0.60,0.55), "h": 1.2},
	"BERRY_GATHERER":      {"color": Color(0.65,0.25,0.45), "h": 1.5},
	"WELL":                {"color": Color(0.40,0.62,0.88), "h": 1.6},
	"WATER_TOWER":         {"color": Color(0.50,0.65,0.78), "h": 3.8},
	"WATER_PUMP":          {"color": Color(0.45,0.60,0.75), "h": 2.2},
	"AQUEDUCT":            {"color": Color(0.70,0.82,0.90), "h": 1.5},
	"RESERVOIR":           {"color": Color(0.30,0.55,0.80), "h": 1.2},
	"IRRIGATION":          {"color": Color(0.40,0.62,0.88), "h": 0.5},
	"STORAGE":             {"color": Color(0.88,0.68,0.32), "h": 2.2},
	"LARGE_STORAGE":       {"color": Color(0.82,0.60,0.28), "h": 2.8},
	"FOOD_STORE":          {"color": Color(0.75,0.88,0.50), "h": 2.4},
	"WAREHOUSE":           {"color": Color(0.80,0.65,0.30), "h": 3.0},
	"HOUSE":               {"color": Color(0.88,0.48,0.28), "h": 2.5},
	"GATHERING_PLACE":     {"color": Color(0.92,0.78,0.40), "h": 1.5},
	"TAVERN":              {"color": Color(0.80,0.35,0.18), "h": 2.8},
	"BATHHOUSE":           {"color": Color(0.62,0.72,0.88), "h": 2.6},
	"THEATER":             {"color": Color(0.72,0.30,0.62), "h": 3.5},
	"GARDEN":              {"color": Color(0.35,0.78,0.35), "h": 0.6},
	"FARMHOUSE":           {"color": Color(0.75,0.45,0.20), "h": 2.2},
	"FORESTER":            {"color": Color(0.20,0.55,0.20), "h": 1.8},
	"SAWMILL":             {"color": Color(0.55,0.35,0.15), "h": 2.0},
	"WORKSHOP":            {"color": Color(0.70,0.55,0.35), "h": 2.2},
	"COOKHOUSE":           {"color": Color(0.75,0.40,0.20), "h": 2.0},
	"HUNTER_HUT":          {"color": Color(0.45,0.30,0.18), "h": 1.8},
	"EXPEDITION_CAMP":     {"color": Color(0.60,0.55,0.38), "h": 1.5},
	"GRAVEYARD":           {"color": Color(0.40,0.42,0.42), "h": 0.8},
	"IRON_MINE":           {"color": Color(0.50,0.48,0.45), "h": 2.0},
	"COAL_MINE":           {"color": Color(0.25,0.25,0.28), "h": 1.8},
	"SMELTER":             {"color": Color(0.80,0.35,0.10), "h": 3.0},
	"BLAST_FURNACE":       {"color": Color(0.85,0.30,0.08), "h": 3.5},
	"MACHINE_FACTORY":     {"color": Color(0.40,0.40,0.50), "h": 3.8},
	"WATERWHEEL":          {"color": Color(0.55,0.42,0.22), "h": 2.5},
	"DAM":                 {"color": Color(0.52,0.48,0.42), "h": 1.6},
	"STATUE":              {"color": Color(0.85,0.82,0.72), "h": 4.0},
	"TOWN_HALL":           {"color": Color(0.92,0.80,0.45), "h": 4.6},      # Frettchenbaum, siehe BAUM_HOEHE
	"STATION":             {"color": Color(0.88,0.70,0.50), "h": 1.5},
	"OBSERVATORY":         {"color": Color(0.70,0.78,0.92), "h": 3.0},
	"DEPOT":               {"color": Color(0.60,0.55,0.62), "h": 1.8},
	"DYNAMITE_WORKSHOP":   {"color": Color(0.75,0.15,0.15), "h": 2.0},
	"DECO_FLOWERS":        {"color": Color(0.95,0.55,0.70), "h": 0.4},
	"DECO_MUSHROOM":       {"color": Color(0.85,0.30,0.20), "h": 0.6},
	"DECO_LANTERN":        {"color": Color(0.95,0.90,0.40), "h": 0.8},
	"DECO_STONES":         {"color": Color(0.60,0.58,0.55), "h": 0.5},
	"DECO_BUSH":           {"color": Color(0.30,0.65,0.25), "h": 0.7},
	"DISTRICT_GATE":       {"color": Color(0.60,0.45,0.30), "h": 2.9},
	"RESEARCH_HUT":        {"color": Color(0.62,0.40,0.75), "h": 3.5},
	"NURSERY":             {"color": Color(0.70,0.80,0.90), "h": 2.0},
	"WORKSHOP_ADV":        {"color": Color(0.70,0.55,0.35), "h": 2.4},
	"QUARRY_ADV":          {"color": Color(0.62,0.60,0.55), "h": 1.6},
	"DAM_ADV":             {"color": Color(0.52,0.48,0.42), "h": 2.0},
	"GARDEN_ADV":          {"color": Color(0.35,0.78,0.35), "h": 2.1},
	"HOUSE_ADV":           {"color": Color(0.88,0.48,0.28), "h": 3.0},
	"CONSTRUCTION_YARD_1_ADV": {"color": Color(0.85,0.72,0.20), "h": 2.6},
	"STORAGE_ADV":         {"color": Color(0.80,0.65,0.30), "h": 2.5},
}


# ── State ─────────────────────────────────────────────────────────────────────
var world:    Array = []
var world_w:  int   = 60
var world_h:  int   = 60
var is_drought: bool = false

# Selektion / Ghost
var selected_tile:     Vector2i = Vector2i(-1, -1)
var selected_building: BuildingEntity = null

# ── Interne Nodes ─────────────────────────────────────────────────────────────
var _terrain_node:    MeshInstance3D = null
var _water_node:      MeshInstance3D = null
var _col_body:        StaticBody3D   = null
var _building_root:   Node3D         = null
var _building_nodes:  Dictionary     = {}   # "tx,ty" → StaticBody3D
# Feature (v11.0, Lagersystem): "tx,ty" → Label3D mit dem Füllstand des
# lokalen Lagers eines Produktionsgebäudes - separat von _building_nodes,
# damit refresh_storage_labels() den Text aktualisieren kann, ohne jedesmal
# das komplette Gebäude neu aufzubauen.
var _storage_labels:  Dictionary     = {}
# Feature (v11.1, Logistik-Feinschliff): ein einzelner ImmediateMesh-Node für
# alle aktuell aktiven Hauler-Linien (Pfeile/Linien zwischen Start und Ziel
# eines Transports) - wird periodisch komplett neu gezeichnet statt pro
# Linie einen eigenen Node zu verwalten, da sich die Anzahl aktiver Hauls
# ständig ändert.
var _haul_line_node:  MeshInstance3D  = null
var _haul_line_mesh:  ImmediateMesh   = null
# Feature (v11.1, Logistik-Feinschliff): zweites Overlay, gezeichnet nur beim
# Anklicken eines Gebäudes - zeigt die POTENZIELLE Lieferkette (Produktions-
# gebäude → Lagerhaus → Baustelle), nicht nur aktiv laufende Transporte.
var _chain_line_node: MeshInstance3D  = null
var _chain_line_mesh: ImmediateMesh   = null
var _ferret_root:     Node3D         = null
var _ferret_nodes:    Array          = []
var platz_da: Vector3 = Vector3.INF             # Spiel am Brunnen: Arbeiter dicht daran sind solange unsichtbar, sonst stehen sie vor der Kamera
var _highlight_node:  MeshInstance3D = null
var _ghost_node:      MeshInstance3D = null

# ── Materialien ───────────────────────────────────────────────────────────────
var _sel_mat:   StandardMaterial3D = null
var _ghost_mat: StandardMaterial3D = null

# ══════════════════════════════════════════════════════════════════════════════
func _ready() -> void:
	_building_root = Node3D.new(); _building_root.name = "Buildings"
	add_child(_building_root)
	_ferret_root = Node3D.new(); _ferret_root.name = "Ferrets"
	add_child(_ferret_root)
	_create_highlight()
	_create_ghost()
	_create_ghost_radius()
	_create_haul_lines()
	_create_chain_lines()
	_create_tutorial_marker()
	_pflanzen = FieldPlants.new(); _pflanzen.name = "FieldPlants"; add_child(_pflanzen)

# ── Koordinaten ───────────────────────────────────────────────────────────────
func tile_to_world3d(tx: int, ty: int) -> Vector3:
	if world.is_empty():
		return Vector3(float(tx) * TILE_SIZE + TILE_SIZE * 0.5, 0.0,
					   float(ty) * TILE_SIZE + TILE_SIZE * 0.5)
	if tx < 0 or ty < 0 or tx >= world_w or ty >= world_h:
		return Vector3(float(tx) * TILE_SIZE + TILE_SIZE * 0.5, 0.0,
					   float(ty) * TILE_SIZE + TILE_SIZE * 0.5)
	var tile: Dictionary = (world[tx] as Array)[ty] as Dictionary
	var h: float = float(tile.get("height", 0.0)) * HEIGHT_SCALE
	return Vector3(
		float(tx) * TILE_SIZE + TILE_SIZE * 0.5,
		h,
		float(ty) * TILE_SIZE + TILE_SIZE * 0.5
	)

func world3d_to_tile(pos: Vector3) -> Vector2i:
	return Vector2i(
		int(pos.x / TILE_SIZE),
		int(pos.z / TILE_SIZE)
	)

func map_center_3d() -> Vector3:
	@warning_ignore("integer_division")
	return tile_to_world3d(world_w / 2, world_h / 2)

# ══════════════════════════════════════════════════════════════════════════════
# WELT BAUEN
# ══════════════════════════════════════════════════════════════════════════════
## v15.8: Weltaufbau in Teilschritten, damit der Ladebildschirm zwischen den Schritten ein Bild
## zeichnen und Fortschritt anzeigen kann. Jeder Schritt: {"label", "weight", "fn"}.
## weight = grobe Gewichtung nach gemessener Dauer (siehe tools/LoadTiming).
func build_world_steps() -> Array:
	return [
		{"label": "Gelände wird aufgeschüttet …", "weight": W_TERRAIN, "fn": func():
			_clear_all()
			_build_terrain_mesh()},
		{"label": "Kollisionen werden berechnet …", "weight": W_COLLISION, "fn": func(): _build_collision()},
		{"label": "Gewässer werden gefüllt …", "weight": W_WATER, "fn": func(): _build_water_mesh(world)},
		{"label": "Gebäude werden errichtet …", "weight": W_BUILDINGS, "fn": func(): _rebuild_all_buildings()},
		{"label": "Bäume werden gepflanzt …", "weight": W_TREES, "fn": func(): _place_trees()},
		{"label": "Büsche und Beeren wachsen …", "weight": W_BUSHES, "fn": func(): _place_bushes()},
		{"label": "Felsen werden verteilt …", "weight": W_ROCKS, "fn": func(): _place_rocks()},
		{"label": "Erzadern werden versteckt …", "weight": W_ORES, "fn": func(): _place_ore_deposits()},
		{"label": "Nebel zieht auf …", "weight": 1.0, "fn": func():
			_water_sig = -1
			_fog_applied = false
			ExploreSys.flush()
			refresh_fields()
			apply_fog()},
	]

# Gewichte der Ladeschritte (Anteil an der Gesamtladezeit; Summe egal, wird normiert)
# (gemessen mit tools/LoadTiming, MEDIUM-Karte; auf echter GPU eher mehr Gewicht bei Gelände/Bäumen)
const W_TERRAIN: float = 26.0
const W_COLLISION: float = 30.0
const W_WATER: float = 8.0
const W_BUILDINGS: float = 3.0
const W_TREES: float = 8.0
const W_BUSHES: float = 4.0
const W_ROCKS: float = 3.0
const W_ORES: float = 3.0

func build_world() -> void:
	for st in build_world_steps(): (st["fn"] as Callable).call()

func _clear_all() -> void:
	if _terrain_node: _terrain_node.queue_free(); _terrain_node = null
	if _water_node:   _water_node.queue_free();   _water_node   = null
	if _col_body:     _col_body.queue_free();     _col_body = null
	if _trees_node:   _trees_node.queue_free();   _trees_node = null
	if _rocks_node:   _rocks_node.queue_free();   _rocks_node = null
	if _ore_node:     _ore_node.queue_free();     _ore_node   = null
	for key in _building_nodes:
		(_building_nodes[key] as Node).queue_free()
	_building_nodes.clear()
	_storage_labels.clear()
	_pflanzen.leeren()
	_clear_ferrets()

## Stellt echte 3D-Bäume (Kiefer, GLB-Modell) auf jedes Tile, das einen
## Holz-Resource-Node trägt (gesetzt vom WorldGenerator auf ~35% der
## FOREST-Tiles). Ersetzt die bisherige rein farbliche "Wald"-Darstellung.
func _place_trees() -> void:
	if _trees_node:
		_trees_node.queue_free()
		_trees_node = null
	_tree_nodes.clear()
	_trees_node = Node3D.new()
	_trees_node.name = "Trees"
	add_child(_trees_node)
	for x in world_w:
		var col: Array = world[x] as Array
		for y in world_h:
			var tile: Dictionary = col[y] as Dictionary
			if tile.get("building") != null: continue
			var node_data = tile.get("resource_node")
			if node_data == null or not (node_data is Dictionary): continue
			if str((node_data as Dictionary).get("type","")) != "WOOD": continue
			var tree := PINE_TREE_SCENE.instantiate() as Node3D
			var base_pos: Vector3 = tile_to_world3d(x, y)
			# leichter Zufalls-Versatz innerhalb des Tiles, sonst wirkt es zu gitterartig
			base_pos.x += randf_range(-TILE_SIZE*0.28, TILE_SIZE*0.28)
			base_pos.z += randf_range(-TILE_SIZE*0.28, TILE_SIZE*0.28)
			tree.position = base_pos
			tree.rotation.y = randf_range(0.0, TAU)
			# Deutlich sichtbare Grössen-/Höhenvarianz (vorher nur ±15%,
			# wirkte zu gleichförmig) - von kleinen Jungbäumen bis zu
			# grossen, alten Bäumen in derselben Waldfläche.
			var s: float = TREE_BASE_SCALE * randf_range(0.65, 1.45)
			tree.scale = Vector3(s, s, s)
			_trees_node.add_child(tree)
			_tree_nodes["%d,%d" % [x, y]] = {"node": tree, "base_scale": s}

func _place_bushes() -> void:
	if _bushes_node:
		_bushes_node.queue_free()
		_bushes_node = null
	_bush_nodes.clear()
	_bushes_node = Node3D.new()
	_bushes_node.name = "Bushes"
	add_child(_bushes_node)
	for x in world_w:
		var col: Array = world[x] as Array
		for y in world_h:
			var tile: Dictionary = col[y] as Dictionary
			if tile.get("building") != null: continue
			var node_data = tile.get("resource_node")
			if node_data == null or not (node_data is Dictionary): continue
			if str((node_data as Dictionary).get("type","")) != "BERRIES": continue
			var bush := BUSH_SCENE.instantiate() as Node3D
			var base_pos: Vector3 = tile_to_world3d(x, y)
			base_pos.x += randf_range(-TILE_SIZE*0.22, TILE_SIZE*0.22)
			base_pos.z += randf_range(-TILE_SIZE*0.22, TILE_SIZE*0.22)
			bush.position = base_pos
			bush.rotation.y = randf_range(0.0, TAU)
			var s: float = BUSH_BASE_SCALE * randf_range(0.75, 1.3)
			bush.scale = Vector3(s, s, s)
			_bushes_node.add_child(bush)
			_bush_nodes["%d,%d" % [x, y]] = {"node": bush, "base_scale": s}

## Felsbrocken (STONE) bzw. dunkle Brocken mit Erzadern (IRON), zufällig gedreht und verschieden groß.
func _make_rock_cluster(is_ore: bool) -> Node3D:
	var root := Node3D.new()
	var model := (ORE_SCENE if is_ore else ROCK_SCENE).instantiate() as Node3D
	model.rotation.y = randf_range(0.0, TAU)
	model.scale = Vector3.ONE * randf_range(0.85, 1.2)
	root.add_child(model)
	return root

## Feature (v14.3): STONE-Resource-Nodes bekommen jetzt einen sichtbaren
## Felsbrocken-Cluster PLUS ein schwebendes "🪨"-Icon (dieselbe Technik wie
## bei den Gebäude-/Fabrik-Icons) - vorher komplett unsichtbares Gras.
func _place_rocks() -> void:
	if _rocks_node:
		_rocks_node.queue_free(); _rocks_node = null
	_rock_nodes.clear()
	_rocks_node = Node3D.new(); _rocks_node.name = "Rocks"
	add_child(_rocks_node)
	for x in world_w:
		var col: Array = world[x] as Array
		for y in world_h:
			var tile: Dictionary = col[y] as Dictionary
			if tile.get("building") != null: continue
			var node_data = tile.get("resource_node")
			if node_data == null or not (node_data is Dictionary): continue
			if str((node_data as Dictionary).get("type", "")) != "STONE": continue
			var rock := _make_rock_cluster(false)
			var base_pos: Vector3 = tile_to_world3d(x, y)
			rock.position = base_pos
			_rocks_node.add_child(rock)
			_rock_nodes["%d,%d" % [x, y]] = {"node": rock, "base_scale": ROCK_BASE_SCALE}
			var lbl := Label3D.new()
			lbl.text = "🪨"
			lbl.pixel_size = 0.006
			lbl.font_size = 46
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.no_depth_test = true
			lbl.modulate = Color(1.0, 1.0, 1.0, 0.85)
			lbl.position = base_pos + Vector3(0.0, 0.9, 0.0)
			lbl.font = UITheme.font_icon()
			lbl.visible = false
			_resource_labels.append(lbl)
			_rocks_node.add_child(lbl)

## Feature (v14.3): dasselbe für IRON, mit dunklerem Gestein + rostroten
## Erzadern und einem "⛏️"-Icon statt "🪨" - auf einen Blick von Stein
## unterscheidbar.
func _place_ore_deposits() -> void:
	_resource_labels = _resource_labels.filter(func(l): return is_instance_valid(l) and not l.is_queued_for_deletion())
	if _ore_node:
		_ore_node.queue_free(); _ore_node = null
	_ore_nodes.clear()
	_ore_node = Node3D.new(); _ore_node.name = "OreDeposits"
	add_child(_ore_node)
	for x in world_w:
		var col: Array = world[x] as Array
		for y in world_h:
			var tile: Dictionary = col[y] as Dictionary
			if tile.get("building") != null: continue
			var node_data = tile.get("resource_node")
			if node_data == null or not (node_data is Dictionary): continue
			if str((node_data as Dictionary).get("type", "")) != "IRON": continue
			var ore := _make_rock_cluster(true)
			var base_pos: Vector3 = tile_to_world3d(x, y)
			ore.position = base_pos
			_ore_node.add_child(ore)
			_ore_nodes["%d,%d" % [x, y]] = {"node": ore, "base_scale": ROCK_BASE_SCALE}
			var lbl := Label3D.new()
			lbl.text = "⛏️"
			lbl.pixel_size = 0.006
			lbl.font_size = 46
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.no_depth_test = true
			lbl.modulate = Color(1.0, 0.9, 0.75, 0.9)
			lbl.position = base_pos + Vector3(0.0, 0.9, 0.0)
			lbl.font = UITheme.font_icon()
			lbl.visible = false
			_resource_labels.append(lbl)
			_ore_node.add_child(lbl)

## Feature (v10.10): wird periodisch (gedrosselt, siehe GameController) auf-
## gerufen, solange das Spiel läuft, und skaliert Bäume/Büsche je nach
## Rest-Ressourcenmenge der zugehörigen Tile (resource_node.amount /
## max_amount) - so sieht man Bäume beim Abholzen schrumpfen und Büsche
## "kahl" werden, und beide wachsen sichtbar wieder, sobald die Quelle
## regeneriert. Eine völlig erschöpfte Quelle bleibt als kleiner, fast
## verschwindender Rest (Stumpf/kahler Strauch) sichtbar statt komplett zu
## verschwinden.
const _MIN_VEGETATION_SCALE: float = 0.22

## alles = false: sparsam für den laufenden Betrieb, neue Pflanzen werden reihum in einem Viertel der Karte gesucht.
var _veg_teil: int = 0
func refresh_vegetation(alles: bool = true) -> void:
	_refresh_vegetation_dict(_tree_nodes)
	_refresh_vegetation_dict(_bush_nodes)
	_refresh_vegetation_dict(_rock_nodes)
	_refresh_vegetation_dict(_ore_nodes)
	var vorher: int = _tree_nodes.size() + _bush_nodes.size() + _rock_nodes.size() + _ore_nodes.size()
	_veg_teil = (_veg_teil + 1) % 4
	var teil: int = ceili(world_w / 4.0)
	if alles: _spawn_missing_vegetation(0, world_w)
	else: _spawn_missing_vegetation(_veg_teil * teil, mini(world_w, (_veg_teil + 1) * teil))
	if alles or _tree_nodes.size() + _bush_nodes.size() + _rock_nodes.size() + _ore_nodes.size() != vorher: apply_fog()

## Feature (v16.6, Erkundung): Bäume/Büsche/Felsen/Erz im Nebel verstecken (das Terrain verwirft der Shader).
## Billig genug für gelegentliche Aufrufe (bei jeder Aufdeck-Änderung); ohne Nebel passiert nichts.
func apply_fog() -> void:
	if not ExploreSys.enabled and not _fog_applied: return
	_fog_applied = ExploreSys.enabled
	for dict in [_tree_nodes, _bush_nodes, _rock_nodes, _ore_nodes]:
		for key in (dict as Dictionary):
			var e: Dictionary = (dict as Dictionary)[key] as Dictionary
			var nd: Node3D = e.get("node") as Node3D
			if nd == null or not is_instance_valid(nd): continue
			var comma: int = (key as String).find(",")
			var tx: int = int((key as String).substr(0, comma)); var ty: int = int((key as String).substr(comma + 1))
			nd.visible = ExploreSys.is_revealed(tx, ty)
	# v16.7: Nachbar-Dörfer im Nebel dürfen nicht schweben - Gebäude-Knoten ebenfalls filtern
	for bkey in _building_nodes:
		var bn: Node3D = _building_nodes[bkey] as Node3D
		if bn == null or not is_instance_valid(bn): continue
		var bc: int = (bkey as String).find(",")
		bn.visible = ExploreSys.is_revealed(int((bkey as String).substr(0, bc)), int((bkey as String).substr(bc + 1)))
	_update_fog_plane()

var _fog_applied: bool = false
var _fog_plane: MeshInstance3D = null

## Eine große, flache "Nebelfläche" unter der Karte: so steht aufgedecktes Gelände als Insel im Dunst
## (statt im leeren Himmel) - die Klippen am Rand zeigen nach unten auf diese Fläche.
func _update_fog_plane() -> void:
	if not ExploreSys.enabled:
		if _fog_plane != null: _fog_plane.visible = false
		return
	if _fog_plane == null:
		_fog_plane = MeshInstance3D.new()
		_fog_plane.name = "FogPlane"
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.0, 1.0)
		_fog_plane.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.74, 0.80, 0.88)
		m.roughness = 1.0
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fog_plane.material_override = m
		_fog_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_fog_plane)
	var ext: Vector2 = Vector2(float(world_w) * TILE_SIZE, float(world_h) * TILE_SIZE)
	var margin: float = 120.0
	(_fog_plane.mesh as PlaneMesh).size = ext + Vector2(margin * 2.0, margin * 2.0)
	_fog_plane.position = Vector3(ext.x * 0.5, 0.25, ext.y * 0.5)
	_fog_plane.visible = true

## Bug-Fix (v10.14): Baum-/Busch-Modelle entstehen normalerweise nur EINMAL
## beim initialen Terrain-Aufbau (_place_trees()/_place_bushes()). Neue
## Resource-Nodes, die erst während des Spiels entstehen (z.B. von der
## Försterei gepflanzt, siehe BuildingEntity._plant_trees()), hätten ohne
## diese Funktion KEIN sichtbares Modell - Holzfäller würden "unsichtbare"
## Bäume abholzen. Erkennt solche Fälle und spawnt nachträglich das
## passende Modell (klein startend, wächst dann über die normale
## amount/max_amount-Skalierung in _refresh_vegetation_dict() nach).
func _spawn_missing_vegetation(von: int, bis: int) -> void:
	for x in range(von, bis):
		var col: Array = world[x] as Array
		for y in world_h:
			var tile: Dictionary = col[y] as Dictionary
			if tile.get("building") != null: continue
			var node_data = tile.get("resource_node")
			if node_data == null or not (node_data is Dictionary): continue
			var nd: Dictionary = node_data
			var key: String = "%d,%d" % [x, y]
			var rtype: String = str(nd.get("type", ""))
			if rtype == "WOOD" and not _tree_nodes.has(key):
				var tree := PINE_TREE_SCENE.instantiate() as Node3D
				var base_pos: Vector3 = tile_to_world3d(x, y)
				base_pos.x += randf_range(-TILE_SIZE * 0.28, TILE_SIZE * 0.28)
				base_pos.z += randf_range(-TILE_SIZE * 0.28, TILE_SIZE * 0.28)
				tree.position = base_pos
				tree.rotation.y = randf_range(0.0, TAU)
				var s: float = TREE_BASE_SCALE * randf_range(0.65, 1.45)
				tree.scale = Vector3.ONE * s * _MIN_VEGETATION_SCALE
				_trees_node.add_child(tree)
				_tree_nodes[key] = {"node": tree, "base_scale": s}
			elif rtype == "BERRIES" and not _bush_nodes.has(key):
				var bush := BUSH_SCENE.instantiate() as Node3D
				var base_pos2: Vector3 = tile_to_world3d(x, y)
				base_pos2.x += randf_range(-TILE_SIZE * 0.22, TILE_SIZE * 0.22)
				base_pos2.z += randf_range(-TILE_SIZE * 0.22, TILE_SIZE * 0.22)
				bush.position = base_pos2
				bush.rotation.y = randf_range(0.0, TAU)
				var s2: float = BUSH_BASE_SCALE * randf_range(0.75, 1.3)
				bush.scale = Vector3.ONE * s2 * _MIN_VEGETATION_SCALE
				_bushes_node.add_child(bush)
				_bush_nodes[key] = {"node": bush, "base_scale": s2}
			elif rtype == "STONE" and not _rock_nodes.has(key):
				var rock := _make_rock_cluster(false)
				rock.position = tile_to_world3d(x, y)
				rock.scale = Vector3.ONE * _MIN_VEGETATION_SCALE
				_rocks_node.add_child(rock)
				_rock_nodes[key] = {"node": rock, "base_scale": ROCK_BASE_SCALE}
			elif rtype == "IRON" and not _ore_nodes.has(key):
				var ore := _make_rock_cluster(true)
				ore.position = tile_to_world3d(x, y)
				ore.scale = Vector3.ONE * _MIN_VEGETATION_SCALE
				_ore_node.add_child(ore)
				_ore_nodes[key] = {"node": ore, "base_scale": ROCK_BASE_SCALE}

func _refresh_vegetation_dict(nodes: Dictionary) -> void:
	for key in nodes.keys():
		var entry: Dictionary = nodes[key] as Dictionary
		var node: Node3D = entry.get("node") as Node3D
		if node == null or not is_instance_valid(node): continue
		if not entry.has("tile"):
			var coords: PackedStringArray = (key as String).split(",")
			var tx: int = int(coords[0]); var ty: int = int(coords[1])
			if tx < 0 or tx >= world_w or ty < 0 or ty >= world_h: continue
			entry["tile"] = (world[tx] as Array)[ty]
		var node_data = (entry["tile"] as Dictionary).get("resource_node")
		if node_data == null or not (node_data is Dictionary): continue
		var nd: Dictionary = node_data
		var max_amount: float = maxf(1.0, float(nd.get("max_amount", 100.0)))
		var frac: float = clampf(float(nd.get("amount", max_amount)) / max_amount, 0.0, 1.0)
		if absf(frac - float(entry.get("frac", -1.0))) < 0.004: continue
		entry["frac"] = frac
		var base_scale: float = float(entry.get("base_scale", 1.0))
		var scale_mult: float = lerpf(_MIN_VEGETATION_SCALE, 1.0, frac)
		var s: float = base_scale * scale_mult
		node.scale = Vector3(s, s, s)

# ── Terrain-Mesh ──────────────────────────────────────────────────────────────
## Liefert (gecacht) das Textur-Material für ein Biom. Nearest-Filter hält
## den Pixelart-Look des Tilesets scharf statt ihn weichzuzeichnen.
const TERRAIN_SHADER: Shader = preload("res://assets/shaders/season_terrain.gdshader")
## Wie stark die Saison-Tönung (Gras-Farbe) je Biom wirkt; Schnee wirkt überall.
const BIOME_VEG: Dictionary = {"PLAINS": 1.0, "FOREST": 1.0, "HILLS": 0.55, "BEACH": 0.12, "MOUNTAIN": 0.0, "WATER": 0.3}

## v16.25: ruhige Grundfarben je Biom. Sie landen in einer kleinen Karte (1 Pixel je Kachel, Alpha = BIOME_VEG),
## die der Shader weich abtastet: dadurch gehen Wiese, Wald und Strand ohne harte Kante ineinander über.
const BIOME_COLOR: Dictionary = {
	"WATER":    Color(0.22, 0.56, 0.74),
	"BEACH":    Color(0.88, 0.78, 0.55),
	"PLAINS":   Color(0.50, 0.66, 0.31),
	"FOREST":   Color(0.39, 0.56, 0.28),
	"HILLS":    Color(0.64, 0.62, 0.38),
	"MOUNTAIN": Color(0.66, 0.62, 0.57),
}
const BIOME_EARTH: Dictionary = {
	"WATER":    Color(0.50, 0.42, 0.30),
	"BEACH":    Color(0.80, 0.67, 0.46),
	"PLAINS":   Color(0.63, 0.46, 0.30),
	"FOREST":   Color(0.55, 0.40, 0.27),
	"HILLS":    Color(0.64, 0.52, 0.36),
	"MOUNTAIN": Color(0.58, 0.54, 0.50),
}
var _biome_map: ImageTexture = null

func _update_biome_map() -> void:
	var img := Image.create(maxi(1, world_w), maxi(1, world_h), false, Image.FORMAT_RGBA8)
	for x in world_w:
		var col: Array = world[x] as Array
		for z in world_h:
			var biome: String = str((col[z] as Dictionary).get("biome", "PLAINS"))
			var c: Color = BIOME_COLOR.get(biome, BIOME_COLOR["PLAINS"])
			c.a = float(BIOME_VEG.get(biome, 1.0))
			img.set_pixel(x, z, c)
	_biome_map = ImageTexture.create_from_image(img)
	for cache in [_top_materials, _side_materials]:
		for biome2 in cache:
			var mat: ShaderMaterial = cache[biome2]
			mat.set_shader_parameter("biome_map", _biome_map)
			mat.set_shader_parameter("map_size", Vector2(world_w, world_h) * TILE_SIZE)

## v15.4: Terrain nutzt den Saison-Shader (season_terrain.gdshader): gleiche Textur
## + Nearest-Filter wie zuvor, dazu Vegetations-Tönung, Schnee und (optional)
## Realismus-Effekte. Vertex-Farben (Dürre/Weg-Tönung) bleiben multiplikativ erhalten.
func _make_terrain_material(tex: Texture2D, veg: float, side: bool, rough: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TERRAIN_SHADER
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("veg", veg * (0.7 if side else 1.0))
	mat.set_shader_parameter("is_side", 1.0 if side else 0.0)
	mat.set_shader_parameter("base_roughness", rough)
	mat.set_shader_parameter("paint_tex", _get_paint_texture())
	mat.set_shader_parameter("paint_mask", PAINT_SIDE if side else PAINT_TOP)
	return mat

## Welcher Kanal von boden_detail.png gilt: Oberseiten überschreiben das je Biom in _get_top_material().
const PAINT_TOP := Vector4(1, 0, 0, 0)
const PAINT_SIDE := Vector4(0, 0, 0, 1)
const BIOME_PAINT: Dictionary = {
	"BEACH": Vector4(0, 1, 0, 0), "WATER": Vector4(0, 1, 0, 0),
	"HILLS": Vector4(0.45, 0.55, 0, 0), "MOUNTAIN": Vector4(0, 0, 1, 0),
}
const PAINT_TEXTURE: Texture2D = preload("res://assets/tiles/boden_detail.png")
var _paint_texture: Texture2D = null

## Mipmaps zur Laufzeit: die .import-Einstellungen liegen nicht im Repo, ohne Mipmaps flimmert der Boden von weitem.
func _get_paint_texture() -> Texture2D:
	if _paint_texture != null: return _paint_texture
	_paint_texture = PAINT_TEXTURE
	var img: Image = PAINT_TEXTURE.get_image()
	if img != null and not img.is_empty() and not img.is_compressed():
		img.generate_mipmaps()
		_paint_texture = ImageTexture.create_from_image(img)
	return _paint_texture

## Liefert (gecacht) das Material für die Oberseite eines Bioms.
func _get_top_material(biome: String) -> Material:
	if _top_materials.has(biome):
		return _top_materials[biome]
	var mat := _make_terrain_material(TILE_TEXTURES.get(biome, TILE_TEXTURES["PLAINS"]) as Texture2D,
		float(BIOME_VEG.get(biome, 1.0)), false, 0.88)
	mat.set_shader_parameter("paint_mask", BIOME_PAINT.get(biome, PAINT_TOP))
	_top_materials[biome] = mat
	return mat

func _get_side_material(biome: String) -> Material:
	if _side_materials.has(biome):
		return _side_materials[biome]
	# (cull_disabled steckt im Shader - Bug-Fix v11.3 bleibt damit erhalten)
	var mat := _make_terrain_material(TILE_SIDE_TEXTURES.get(biome, TILE_SIDE_TEXTURES["PLAINS"]) as Texture2D,
		float(BIOME_VEG.get(biome, 1.0)), true, 0.92)
	mat.set_shader_parameter("side_color", BIOME_EARTH.get(biome, BIOME_EARTH["PLAINS"]))
	if biome == "MOUNTAIN": mat.set_shader_parameter("paint_mask", BIOME_PAINT["MOUNTAIN"])
	_side_materials[biome] = mat
	return mat

## Farbe einer Kachel-Oberseite. Ändert nur sie sich (Feld, Weg), genügt recolor_tile() statt eines Neubaus.
func _top_color(tile: Dictionary, x: int, z: int, biome: String) -> Color:
	var top_c: Color = Color.WHITE
	if biome == "WATER":
		var wlvl: float = float(tile.get("water_level", 1.0))
		if wlvl < 0.4: top_c = top_c.lerp(Color(0.42, 0.36, 0.24), 1.0 - clampf(wlvl / 0.4, 0.0, 1.0))
	if is_drought and biome in ["PLAINS", "FOREST", "BEACH"]: top_c = top_c.lerp(Color(0.72, 0.60, 0.28), 0.35)
	if tile.get("path") != null: top_c = top_c.lerp(Color(0.55, 0.50, 0.40), 0.45)
	# v14.5: Felder nach Zustand einfärben - Erde (EMPTY), Erde zu Grün (GROWING), reifes Gold (READY)
	var field = FarmSys.get_field(x, z)
	if field != null:
		var soil: Color = Color(0.42, 0.32, 0.19)
		match str(field.get("state", "EMPTY")):
			"READY": top_c = top_c.lerp(Color(0.62, 0.46, 0.20), 0.70)
			"GROWING": top_c = top_c.lerp(soil.lerp(Color(0.42, 0.46, 0.20), float(field.get("growth", 0.0))), 0.65)
			_: top_c = top_c.lerp(soil, 0.65)
	return top_c

## Kachel (tz * world_w + tx) -> [Biom, erster Eckpunkt, Anzahl, Farbe]; Biom -> Oberfläche im Mesh
var _top_spans: Dictionary = {}
var _top_surfaces: Dictionary = {}

## Färbt eine Kachel um. Früher wurde dafür das ganze Gelände neu gebaut (bis zu 1,7 s auf der Entdeckerkarte).
func recolor_tile(tx: int, tz: int) -> void:
	if _terrain_node == null or not _top_spans.has(tz * world_w + tx): return
	var span: Array = _top_spans[tz * world_w + tx]
	var c: Color = _top_color((world[tx] as Array)[tz] as Dictionary, tx, tz, span[0])
	if c.to_rgba32() == (span[3] as Color).to_rgba32(): return
	span[3] = c
	var mesh: ArrayMesh = _terrain_node.mesh
	var surf: int = _top_surfaces[span[0]]
	var fmt: int = mesh.surface_get_format(surf); var anzahl: int = mesh.surface_get_array_len(surf)
	var schritt: int = RenderingServer.mesh_surface_get_format_attribute_stride(fmt, anzahl)
	var ab: int = RenderingServer.mesh_surface_get_format_offset(fmt, anzahl, Mesh.ARRAY_COLOR)
	var bytes := PackedByteArray([c.r8, c.g8, c.b8, c.a8])
	for i in int(span[2]): mesh.surface_update_attribute_region(surf, (int(span[1]) + i) * schritt + ab, bytes)

var _pflanzen: FieldPlants = null

## Wachsende Felder nachfärben, Pflanzen wachsen lassen
func refresh_fields() -> void:
	_pflanzen.auffrischen(self)
	for k in FarmSys.fields:
		var f: Dictionary = FarmSys.fields[k]
		recolor_tile(int(f["tile_x"]), int(f["tile_y"]))

## Nord, Süd, West, Ost (Reihenfolge von exposed/floors in _build_terrain_mesh).
const TERRAIN_SIDES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]

## Oberkante einer Kachel in Welteinheiten, außerhalb der Karte 0.
func _top_height(tx: int, tz: int) -> float:
	if tx < 0 or tz < 0 or tx >= world_w or tz >= world_h: return 0.0
	return float(((world[tx] as Array)[tz] as Dictionary).get("height", 0.0)) * HEIGHT_SCALE

func _build_terrain_mesh() -> void:
	if _terrain_node:
		_terrain_node.queue_free()
		_terrain_node = null

	# Pro Biom je ein SurfaceTool für Oberseiten UND Seitenflächen -
	# dadurch bekommt jede Seitenfläche das richtige Seiten-Material (z.B.
	# MOUNTAIN bekommt Steinmauerwerk-Seiten, PLAINS bekommt Erde-Seiten)
	# anstatt einer einzigen globalen Flat-Color-Seite wie bisher.
	var top_tools:  Dictionary = {}
	var side_tools: Dictionary = {}
	var top_counts:  Dictionary = {}
	var side_counts: Dictionary = {}
	for biome in TILE_TEXTURES.keys():
		var st_t := SurfaceTool.new()
		st_t.begin(Mesh.PRIMITIVE_TRIANGLES)
		st_t.set_material(_get_top_material(biome))
		top_tools[biome] = st_t
		var st_s := SurfaceTool.new()
		st_s.begin(Mesh.PRIMITIVE_TRIANGLES)
		st_s.set_material(_get_side_material(biome))
		side_tools[biome] = st_s
		top_counts[biome]  = 0
		side_counts[biome] = 0
	_top_spans.clear(); _top_surfaces.clear()

	for x in world_w:
		for z in world_h:
			var tile: Dictionary = (world[x] as Array)[z] as Dictionary
			var biome: String    = str(tile.get("biome", "PLAINS"))
			if not top_tools.has(biome): biome = "PLAINS"
			var h: float         = float(tile.get("height", 0.0)) * HEIGHT_SCALE

			var top_c:  Color = _top_color(tile, x, z, biome)
			var side_c: Color = Color.WHITE

			if biome == "WATER":
				var wlvl: float = float(tile.get("water_level", 1.0))
				if wlvl < 0.4:
					var mud: Color = Color(0.42, 0.36, 0.24)
					var dry_t: float = 1.0 - clampf(wlvl / 0.4, 0.0, 1.0)
					side_c = side_c.lerp(mud.darkened(0.18), dry_t)

			if is_drought and biome in ["PLAINS", "FOREST", "BEACH"]:
				side_c = side_c.lerp(Color(0.60, 0.48, 0.20), 0.30)

			var exposed: Array = [false, false, false, false]
			var floors: Array = [h, h, h, h]
			for i in 4:
				var nh: float = _top_height(x + TERRAIN_SIDES[i].x, z + TERRAIN_SIDES[i].y)
				exposed[i] = h - nh > LIP_DROP
				# Mit Nebel fehlen unbekannte Nachbarn, dann muss die Wand bis ganz nach unten reichen.
				floors[i] = 0.0 if ExploreSys.enabled else minf(h, nh)
			var ecken: int = _add_top_quad(top_tools[biome] as SurfaceTool, x, z, h, top_c, exposed)
			_top_spans[z * world_w + x] = [biome, int(top_counts[biome]), ecken, top_c]
			top_counts[biome] = int(top_counts[biome]) + ecken
			if _add_side_quads(side_tools[biome] as SurfaceTool, x, z, h, side_c, exposed, floors):
				side_counts[biome] = int(side_counts[biome]) + 1

	_update_biome_map()
	var mesh := ArrayMesh.new()
	for biome in top_tools.keys():
		if int(top_counts[biome]) == 0: continue
		var st_t: SurfaceTool = top_tools[biome]
		_top_surfaces[biome] = mesh.get_surface_count()
		mesh = st_t.commit(mesh)
	# Bug-Fix (v11.3): Side-SurfaceTools bekommen KEIN generate_normals() mehr.
	# generate_normals() würde die manuell gesetzten Normals (set_normal())
	# durch gemittelte Smooth-Normals ersetzen - bei geteilten Eckpunkten
	# zwischen verschiedenen Seiten-Quads könnte das eine komplett falsche
	# Normale ergeben. Da wir CULL_DISABLED nutzen, spielen Normals für das
	# Culling ohnehin keine Rolle mehr (nur noch für Beleuchtung).
	# Ausserdem: Surfaces mit 0 Vertices überspringen - ein leerer
	# SurfaceTool-Commit könnte den ArrayMesh beschädigen und damit
	# auch create_trimesh_shape() für die Kollision kaputt machen.
	for biome in side_tools.keys():
		if int(side_counts[biome]) == 0: continue
		var st_s: SurfaceTool = side_tools[biome]
		mesh = st_s.commit(mesh)

	_terrain_node = MeshInstance3D.new()
	_terrain_node.name = "Terrain"
	_terrain_node.mesh = mesh
	_terrain_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_terrain_node)

## v16.25: Kachel mit abgerundeter Kante. exposed = [Nord, Süd, West, Ost]: dort liegt der Nachbar tiefer, die
## Oberseite wird eingerückt und fällt als weiche Lippe ab. Die Normalen laufen über die Lippe, daher wirkt sie rund.
const LIP_INSET: float = 0.16
const LIP_DROP: float = 0.14

## Gibt die Zahl der Eckpunkte zurück (für recolor_tile).
func _add_top_quad(st: SurfaceTool, tx: int, tz: int, h: float, color: Color, exposed: Array) -> int:
	var ecken: int = 6
	var x0: float = float(tx) * TILE_SIZE
	var x1: float = x0 + TILE_SIZE
	var z0: float = float(tz) * TILE_SIZE
	var z1: float = z0 + TILE_SIZE
	var xa: float = x0 + (LIP_INSET if exposed[2] else 0.0)
	var xb: float = x1 - (LIP_INSET if exposed[3] else 0.0)
	var za: float = z0 + (LIP_INSET if exposed[0] else 0.0)
	var zb: float = z1 - (LIP_INSET if exposed[1] else 0.0)
	var low: float = h - LIP_DROP
	st.set_color(color)
	_top_face(st, [Vector3(xa, h, za), Vector3(xb, h, za), Vector3(xb, h, zb), Vector3(xa, h, zb)], Vector3.UP, Vector3.UP)
	if exposed[0]:
		_top_face(st, [Vector3(x0, low, z0), Vector3(x1, low, z0), Vector3(xb, h, za), Vector3(xa, h, za)], Vector3(0, 0.35, -1).normalized(), Vector3.UP)
	if exposed[1]:
		_top_face(st, [Vector3(x1, low, z1), Vector3(x0, low, z1), Vector3(xa, h, zb), Vector3(xb, h, zb)], Vector3(0, 0.35, 1).normalized(), Vector3.UP)
	if exposed[2]:
		_top_face(st, [Vector3(x0, low, z1), Vector3(x0, low, z0), Vector3(xa, h, za), Vector3(xa, h, zb)], Vector3(-1, 0.35, 0).normalized(), Vector3.UP)
	if exposed[3]:
		_top_face(st, [Vector3(x1, low, z0), Vector3(x1, low, z1), Vector3(xb, h, zb), Vector3(xb, h, za)], Vector3(1, 0.35, 0).normalized(), Vector3.UP)
	# Kleine Dreiecke an den Enden der Lippe, sonst bliebe an Innenecken ein Spalt offen.
	for side in 2:
		var zo: float = z0 if side == 0 else z1
		var zi: float = za if side == 0 else zb
		var xo: float = x0 if side == 0 else x1
		var xi: float = xa if side == 0 else xb
		if exposed[side]:
			ecken += 6
			if not exposed[2]: _lip_cap(st, Vector3(x0, h, zi), Vector3(x0, h, zo), Vector3(x0, low, zo)); ecken += 3
			if not exposed[3]: _lip_cap(st, Vector3(x1, h, zi), Vector3(x1, h, zo), Vector3(x1, low, zo)); ecken += 3
		if exposed[side + 2]:
			ecken += 6
			if not exposed[0]: _lip_cap(st, Vector3(xi, h, z0), Vector3(xo, h, z0), Vector3(xo, low, z0)); ecken += 3
			if not exposed[1]: _lip_cap(st, Vector3(xi, h, z1), Vector3(xo, h, z1), Vector3(xo, low, z1)); ecken += 3
	return ecken

## Viereck aus 4 Punkten; die ersten beiden bekommen n_low, die letzten beiden n_high. UV = Weltposition je Kachel.
func _top_face(st: SurfaceTool, p: Array, n_low: Vector3, n_high: Vector3) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		var v: Vector3 = p[i]
		st.set_normal(n_low if i < 2 else n_high)
		st.set_uv(Vector2(v.x, v.z) / TILE_SIZE)
		st.add_vertex(v)

func _lip_cap(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(v.x, v.z) / TILE_SIZE)
		st.add_vertex(v)

## Wände nur, wo man sie sieht: von der Oberkante bis zur Höhe des Nachbarn (floors, gleiche Reihenfolge wie exposed).
func _add_side_quads(st: SurfaceTool, tx: int, tz: int, h: float, color: Color, exposed: Array, floors: Array) -> bool:
	var x0: float = float(tx) * TILE_SIZE
	var x1: float = x0 + TILE_SIZE
	var z0: float = float(tz) * TILE_SIZE
	var z1: float = z0 + TILE_SIZE
	var edges: Array = [
		[Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(0, 0, -1)],
		[Vector3(x1, 0, z1), Vector3(x0, 0, z1), Vector3(0, 0, 1)],
		[Vector3(x0, 0, z1), Vector3(x0, 0, z0), Vector3(-1, 0, 0)],
		[Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(1, 0, 0)]]
	var any: bool = false
	st.set_color(color)
	for i in 4:
		var top: float = h - (LIP_DROP if exposed[i] else 0.0)
		var bottom: float = float(floors[i])
		if top - bottom < 0.01: continue
		any = true
		var a: Vector3 = edges[i][0]
		var b: Vector3 = edges[i][1]
		var v0: float = (h - top) / HEIGHT_SCALE
		var v1: float = (h - bottom) / HEIGHT_SCALE
		st.set_normal(edges[i][2])
		for q in [[a, top, 0.0, v0], [b, top, 1.0, v0], [b, bottom, 1.0, v1], [a, top, 0.0, v0], [b, bottom, 1.0, v1], [a, bottom, 0.0, v1]]:
			st.set_uv(Vector2(q[2], q[3]))
			st.add_vertex(Vector3(q[0].x, q[1], q[0].z))
	return any

# ── Terrain-Kollision (für Raycast) ──────────────────────────────────────────
## Bug-Fix (Klick-Versatz): Die Kollision wurde bisher als FLACHE Box bei y=0
## gebaut, unabhängig von der tatsächlichen (variierenden) Tile-Höhe. Der
## Raycast traf also bei jedem nicht-flachen Tile (Hügel/Berge - praktisch
## überall, da WorldGenerator fast immer eine Höhe > 0 erzeugt) eine falsche
## Ebene, wodurch der getroffene Weltpunkt und damit das ausgewählte Tile
## gegenüber der echten Mausposition versetzt war. Fix: Kollisionsform wird
## jetzt direkt aus dem sichtbaren Terrain-Mesh erzeugt (Trimesh), sodass der
## Raycast exakt die gerenderte Oberfläche trifft.
func _build_collision() -> void:
	if _col_body:
		_col_body.queue_free()
		_col_body = null
	if _terrain_node == null or _terrain_node.mesh == null:
		return
	_col_body = StaticBody3D.new()
	_col_body.name = "TerrainCollider"
	_col_body.collision_layer = 1
	_col_body.collision_mask  = 0

	# Kollisionsstrategie (v11.3):
	# TOP-Fläche: Trimesh des sichtbaren Meshes - erlaubt präzises Klick-
	#   Raycasting und glattes Laufen über Hügel/Steigungen.
	# SEITEN: Pro erhöhetem Tile (h > 0.05) eine eigene BoxShape3D - macht die
	#   Seiten begehbar UND undurchdringbar. Dünne Trimesh-Wand-Quads haben den
	#   Nachteil, dass CharacterBody3D sie bei schrägemAufprall durchdringen
	#   kann (bekanntes Godot-Problem mit Trimesh vs. CharacterBody3D). Mit
	#   soliden Boxen ist das nicht möglich.
	var cs_top := CollisionShape3D.new()
	cs_top.shape = _terrain_node.mesh.create_trimesh_shape()
	cs_top.position = Vector3.ZERO
	_col_body.add_child(cs_top)

	# Box-Kollisionen für Seitenflächen
	var box_pool: BoxShape3D = BoxShape3D.new()
	box_pool.size = Vector3(TILE_SIZE, 1.0, TILE_SIZE)  # Vorlage, wird je Tile angepasst
	for x in world_w:
		for z in world_h:
			var tile: Dictionary = (world[x] as Array)[z] as Dictionary
			var h: float = float(tile.get("height", 0.0)) * HEIGHT_SCALE
			if h <= 0.05: continue
			var box := BoxShape3D.new()
			box.size = Vector3(TILE_SIZE, h, TILE_SIZE)
			var cs_box := CollisionShape3D.new()
			cs_box.shape = box
			# Mittelpunkt der Box: x-Mitte, halbe Höhe, z-Mitte des Tiles
			cs_box.position = Vector3(
				float(x) * TILE_SIZE + TILE_SIZE * 0.5,
				h * 0.5,
				float(z) * TILE_SIZE + TILE_SIZE * 0.5
			)
			_col_body.add_child(cs_box)

	_col_body.position = Vector3.ZERO
	add_child(_col_body)

# ── Wasseroberfläche (Wasserphysik) ──────────────────────────────────────────
## Baut eine eigene, halbtransparente Wasser-Oberflächen-Mesh - eine Quad pro
## Tile mit water_level > 0, auf Höhe (Terrain-Bett + simulierter Pegel) statt
## der statischen Terrain-Höhe. Dadurch sieht man Flüsse/Seen tatsächlich
## steigen und fallen (Quellen-Zufluss, Verdunstung, Dürre), statt einer
## starren Wasserfläche. Wird nicht bei jedem Terrain-Refresh neu gebaut
## (zu teuer für häufige Aufrufe wie beim Terrain-Drag), sondern separat
## und gedrosselt über refresh_water() von GameController aus.
##
## Bug-Fix/Feature (v10.16): "Übergänge zwischen Wassertiles zu hart" -
## bisher bekam JEDES Wasser-Tile eine eigene, in sich FLACHE Quad-Fläche
## auf seiner eigenen surf-Höhe. Lagen zwei benachbarte Tiles auf
## unterschiedlichem water_level (z.B. ein flacher Fluss-Arm neben einem
## tiefen Becken, oder die Flanke eines austrocknenden Sees), entstand an
## der gemeinsamen Tile-Kante eine sichtbare, treppenartige Stufe statt
## einer fliessenden Oberfläche. Die Oberfläche wird jetzt wie ein echtes
## Höhenfeld behandelt: jede Gitter-ECKE (nicht mehr jede Tile-FLAECHE)
## bekommt eine gemeinsame Höhe, gemittelt aus den bis zu 4 angrenzenden
## Wasser-Tiles (_water_corner_data). Da benachbarte Quads dieselbe
## vorberechnete Eckhöhe referenzieren, treffen sie exakt aneinander -
## kontinuierliche, weiche Oberfläche statt Treppen. Die Tiefenfarbe
## (depth_pct -> Alpha) wird nach demselben Prinzip pro Ecke gemittelt und
## dann über die Quad-Fläche interpoliert, statt hart pro Tile zu wechseln.
## v15.4: Eis im Winter. f = 0 (flüssig) .. 1 (zugefroren). Wird von SeasonVisuals gesetzt.
var _water_mat: StandardMaterial3D = null
var _water_frozen: float = 0.0

func set_water_frozen(f: float) -> void:
	_water_frozen = clampf(f, 0.0, 1.0)
	_apply_water_frozen()

func _apply_water_frozen() -> void:
	if _water_mat == null: return
	var f: float = _water_frozen
	# heller, milchig und deckender; matter Glanz statt Spiegelung
	_water_mat.albedo_color = Color(1.0 + 0.5 * f, 1.0 + 0.45 * f, 1.0 + 0.3 * f, 1.0 + 1.2 * f)
	_water_mat.roughness = lerpf(0.05, 0.35, f)
	_water_mat.metallic = lerpf(0.25, 0.0, f)
	_water_mat.emission_enabled = f > 0.01
	_water_mat.emission = Color(0.55, 0.68, 0.76)
	_water_mat.emission_energy_multiplier = 0.55 * f

## v16.6 (Performance): Signatur des sichtbaren Wassers (quantisierte Pegel + Position). Ändert sie sich nicht,
## wird das teure Mesh (auf 120x120 ~100 ms) nicht neu gebaut. -1 = beim nächsten Mal erzwingen.
var _water_sig: int = -1

func _water_signature(src_world: Array) -> int:
	var sig: int = 17
	for x in src_world.size():
		var col: Array = src_world[x]
		for z in col.size():
			var lvl: float = float((col[z] as Dictionary).get("water_level", 0.0))
			if lvl <= 0.02: continue
			if not ExploreSys.is_revealed(x, z): continue
			sig = (sig * 31 + int(lvl * 20.0) + x * 7 + z) & 0x3fffffff
	return sig

func _build_water_mesh(src_world: Array) -> void:
	var sig: int = _water_signature(src_world)
	if sig == _water_sig:
		return   # nichts Sichtbares hat sich geändert (auch: weiterhin kein Wasser sichtbar)
	_water_sig = sig
	if _water_node:
		_water_node.queue_free()
		_water_node = null
	if src_world.is_empty():
		return

	var ecken: Array = _water_corner_data(src_world); var corner_h: Dictionary = ecken[0]; var corner_d: Dictionary = ecken[1]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode    = BaseMaterial3D.CULL_DISABLED
	mat.roughness    = 0.05
	mat.metallic     = 0.25
	st.set_material(mat)
	_water_mat = mat
	_apply_water_frozen()

	var any_water: bool = false
	for x in world_w:
		var col: Array = src_world[x] as Array
		for z in world_h:
			var tile: Dictionary = col[z] as Dictionary
			var lvl: float = float(tile.get("water_level", 0.0))
			if lvl <= 0.02: continue
			if not ExploreSys.is_revealed(x, z): continue   # v16.6: Wasser im Nebel nicht zeichnen
			any_water = true
			_add_smooth_water_quad(st, x, z, corner_h, corner_d)

	if not any_water:
		return
	st.generate_normals()
	_water_node = MeshInstance3D.new()
	_water_node.name = "WaterSurface"
	_water_node.mesh = st.commit()
	_water_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water_node)

## Mittelwert je Gitter-Ecke über die angrenzenden Wasser-Tiles: [Höhe der Oberfläche, Tiefe 0..1 für die Farbe]. Tiles ohne Wasser
## (water_level <= 0.02) zählen nicht mit. v16.52: läuft nur noch über die nassen Tiles statt zweimal über alle Ecken der Karte.
func _water_corner_data(src_world: Array) -> Array:
	var hoch: Dictionary = {}; var tief: Dictionary = {}; var zahl: Dictionary = {}
	for tx in world_w:
		var col: Array = src_world[tx]
		for tz in world_h:
			var lvl: float = float((col[tz] as Dictionary).get("water_level", 0.0))
			if lvl <= 0.02: continue
			var h: float = (float((col[tz] as Dictionary).get("height", 0.0)) + lvl) * HEIGHT_SCALE; var d: float = clampf(lvl / 2.0, 0.0, 1.0)
			for e: Vector2i in [Vector2i(tx, tz), Vector2i(tx + 1, tz), Vector2i(tx, tz + 1), Vector2i(tx + 1, tz + 1)]:
				hoch[e] = float(hoch.get(e, 0.0)) + h; tief[e] = float(tief.get(e, 0.0)) + d; zahl[e] = int(zahl.get(e, 0)) + 1
	for e in zahl: hoch[e] /= float(zahl[e]); tief[e] /= float(zahl[e])
	return [hoch, tief]

func _add_smooth_water_quad(st: SurfaceTool, tx: int, tz: int, corner_h: Dictionary, corner_d: Dictionary) -> void:
	var x0: float = float(tx) * TILE_SIZE
	var x1: float = x0 + TILE_SIZE
	var z0: float = float(tz) * TILE_SIZE
	var z1: float = z0 + TILE_SIZE

	var h00: float = float(corner_h.get(Vector2i(tx,   tz), 0.0))
	var h10: float = float(corner_h.get(Vector2i(tx+1, tz), 0.0))
	var h11: float = float(corner_h.get(Vector2i(tx+1, tz+1), 0.0))
	var h01: float = float(corner_h.get(Vector2i(tx,   tz+1), 0.0))
	var d00: float = float(corner_d.get(Vector2i(tx,   tz), 0.0))
	var d10: float = float(corner_d.get(Vector2i(tx+1, tz), 0.0))
	var d11: float = float(corner_d.get(Vector2i(tx+1, tz+1), 0.0))
	var d01: float = float(corner_d.get(Vector2i(tx,   tz+1), 0.0))

	var c00: Color = Color(0.16, 0.42, 0.78, 0.42 + d00 * 0.40)
	var c10: Color = Color(0.16, 0.42, 0.78, 0.42 + d10 * 0.40)
	var c11: Color = Color(0.16, 0.42, 0.78, 0.42 + d11 * 0.40)
	var c01: Color = Color(0.16, 0.42, 0.78, 0.42 + d01 * 0.40)

	st.set_normal(Vector3.UP)
	st.set_color(c00); st.add_vertex(Vector3(x0, h00, z0))
	st.set_color(c10); st.add_vertex(Vector3(x1, h10, z0))
	st.set_color(c11); st.add_vertex(Vector3(x1, h11, z1))

	st.set_color(c00); st.add_vertex(Vector3(x0, h00, z0))
	st.set_color(c11); st.add_vertex(Vector3(x1, h11, z1))
	st.set_color(c01); st.add_vertex(Vector3(x0, h01, z1))

## Öffentliche API, von GameController in einem gedrosselten Intervall
## aufgerufen (siehe _process()), damit die Wasseroberfläche der laufenden
## WaterSystem-Simulation folgt, ohne sie bei jedem einzelnen Frame neu zu
## erzeugen (Performance).
func refresh_water(src_world: Array) -> void:
	_build_water_mesh(src_world)

# ── Drought-Update ────────────────────────────────────────────────────────────
## Öffentliche API für Terrain-Neubau (Wege, Höhenänderungen).
## Baut auch die Kollision neu, da sich bei Höhenänderungen (z.B. Erde
## aufschütten) sonst die Klickerkennung von der sichtbaren Oberfläche
## entkoppeln würde (Klick-Versatz-Bug).
func refresh_terrain() -> void:
	_water_sig = -1   # Gelände geändert -> Wasseroberfläche muss neu
	_build_terrain_mesh()
	_build_collision()
	_pflanzen.auffrischen(self, true)
	RailSys.terrain_changed()   # v16.2: Gleise müssen sich der neuen Geländehöhe anpassen

func apply_drought(drought: bool) -> void:
	if drought == is_drought: return
	is_drought = drought
	_build_terrain_mesh()   # Farben neu backen

# ══════════════════════════════════════════════════════════════════════════════
# GEBÄUDE
# ══════════════════════════════════════════════════════════════════════════════
## Färbt NUR die Wand-Fläche eines instanzierten Gebäude-Modells ein
## (v10.20). Bis v10.19 hatte building.glb nur EIN Material für das gesamte
## Modell - material_override auf der MeshInstance3D selbst hat deshalb
## zwangsweise alles (inkl. Dach, Fenster, Sockel etc.) einheitlich
## eingefärbt. Das überarbeitete Modell liefert jetzt 7 getrennte
## Material-Flächen ("Dach", "Pfeiler_Holzbalken", "Wand", "Gras_Busch",
## "Fenster_Dunkel", "Schornstein", "Sockel_Stein") als eigene Surfaces einer
## einzigen Mesh-Resource. Statt material_override (färbt ALLE Surfaces)
## wird hier gezielt nur die Surface mit dem Material-Namen "Wand" per
## set_surface_override_material() ersetzt - alle anderen Teile behalten ihr
## importiertes Original-Material (und damit Look/Textur) bei. So bleibt der
## Gesamt-Look des Gebäudes erhalten, aber die Wandfarbe gibt weiterhin
## Auskunft über den Gebäudetyp.
const BUILDING_WALL_MATERIAL_NAME: String = "Wand"

func _tint_building_wall(node: Node, col: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mesh := mi.mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				var base_mat: Material = mesh.surface_get_material(i)
				var mat_name: String = base_mat.resource_name if base_mat != null else ""
				if mat_name == BUILDING_WALL_MATERIAL_NAME:
					var tinted := StandardMaterial3D.new()
					tinted.albedo_color = col
					tinted.roughness = 0.78
					mi.set_surface_override_material(i, tinted)
	for child in node.get_children():
		_tint_building_wall(child, col)

func _rebuild_all_buildings() -> void:
	for key in _building_nodes:
		(_building_nodes[key] as Node).queue_free()
	_building_nodes.clear()
	_storage_labels.clear()
	for x in world_w:
		for y in world_h:
			var tile: Dictionary = (world[x] as Array)[y] as Dictionary
			var bld = tile.get("building")
			if bld != null:
				_spawn_building(bld as BuildingEntity)

func refresh_buildings() -> void:
	_rebuild_all_buildings()

func add_building(b: BuildingEntity) -> void:
	var key: String = "%d,%d" % [b.tile_x, b.tile_y]
	if _building_nodes.has(key):
		(_building_nodes[key] as Node).queue_free()
		_building_nodes.erase(key)
	_storage_labels.erase(key)
	_spawn_building(b)

func remove_building(tx: int, ty: int) -> void:
	var key: String = "%d,%d" % [tx, ty]
	if _building_nodes.has(key):
		(_building_nodes[key] as Node).queue_free()
		_building_nodes.erase(key)
	_storage_labels.erase(key)

## Mittelpunkt (X/Z) eines Modells in SEINEM lokalen Raum (ohne Root-Transform),
## gecacht pro PackedScene. Siehe _spawn_building().
var _model_center_cache: Dictionary = {}

func _model_center_xz(scene: PackedScene, model: Node3D) -> Vector2:
	var ck: String = scene.resource_path
	if ck != "" and _model_center_cache.has(ck): return _model_center_cache[ck] as Vector2
	var boxes: Array = []
	_collect_local_aabbs(model, Transform3D.IDENTITY, boxes, true)
	var res := Vector2.ZERO
	if not boxes.is_empty():
		var u: AABB = boxes[0] as AABB
		for i in range(1, boxes.size()): u = u.merge(boxes[i] as AABB)
		var c: Vector3 = u.get_center()
		res = Vector2(c.x, c.z)
	if ck != "": _model_center_cache[ck] = res
	return res

func _collect_local_aabbs(n: Node, xf: Transform3D, out: Array, is_root: bool) -> void:
	var t: Transform3D = xf
	if n is Node3D and not is_root: t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(t * (n as MeshInstance3D).mesh.get_aabb())
	for c in n.get_children(): _collect_local_aabbs(c, t, out, false)

# ── Frettchenbaum (v16.45) ──────────────────────────────────────────────────
## Fünf Modelle aus tools/gen_baum.py in echten Maßen, eines je Epoche. Geladen wird nur, was in der Welt steht.
const BAUM_HOEHE: Array = [4.6, 5.7, 6.8, 7.9, 9.0]
const BAUM_ORDNER: String = "res://assets/baum/"

func _baum_bauen(root: Node3D, b: BuildingEntity) -> void:
	var m: Node3D = (load(BAUM_ORDNER + "baum_%d.glb" % clampi(b.level, 1, 5)) as PackedScene).instantiate() as Node3D
	root.add_child(m); root.set_meta("baum", m)
	var krone: Node3D = m.find_child("Gekroent", true, false) as Node3D
	if krone != null: krone.visible = b.level > BuildingData.STUFE_MAX
	if b.is_rebuild:
		var gr: Node3D = (load(BAUM_ORDNER + "baum_geruest.glb") as PackedScene).instantiate() as Node3D
		root.add_child(gr); root.set_meta("geruest", gr)
	_start_building_work_anim(root, m, b)
	_baum_stand(root, b)

## Welche Platzfelder sind zu sehen, und wie hoch steht das Gerüst? Läuft mit refresh_status_labels() mit.
func _baum_stand(root: Node, b: BuildingEntity) -> void:
	var m: Node3D = root.get_meta("baum") as Node3D; var alle: bool = true; var h0: float = tile_to_world3d(b.tile_x, b.tile_y).y
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx == 0 and dy == 0: continue
			var f: Node3D = m.find_child("Platz_%d_%d" % [dx, dy], true, false) as Node3D
			var x: int = b.tile_x + dx; var y: int = b.tile_y + dy
			var frei: bool = x >= 0 and y >= 0 and x < world_w and y < world_h
			if frei:
				var k: Dictionary = (world[x] as Array)[y]; var nd: Variant = k.get("resource_node")
				frei = k.get("building") == null and k.get("path") == null and str(k.get("biome", "")) != "WATER" and not FarmSys.has_field(x, y) and not RailSys.has_rail(x, y) \
					and absf(tile_to_world3d(x, y).y - h0) < 0.1 and not (nd is Dictionary and float((nd as Dictionary).get("amount", 0.0)) > 0.0)
			if f != null: f.visible = frei
			alle = alle and frei
	for n in ["Ring", "PIV_BAUM_4_Zug"]:                      # die kleine Bahn fährt nur, wenn der ganze Platz frei ist
		var r: Node3D = m.find_child(n, true, false) as Node3D
		if r != null: r.visible = alle
	if root.has_meta("geruest"):
		var fertig: float = 0.5 * b.material_anteil() + 0.5 * b.construction_progress / maxf(1.0, b.construction_work_needed)
		for i in 3:
			var st: Node3D = (root.get_meta("geruest") as Node3D).find_child("Stufe%d" % (i + 1), true, false) as Node3D
			if st != null: st.visible = fertig >= [0.0, 0.34, 0.67][i]

## Fest: Der neue Baum federt hoch, dazu bunte Schnipsel und Musik auf dem Platz.
func baum_fest(b: BuildingEntity, dauer: float) -> void:
	var root: Node3D = _building_nodes.get("%d,%d" % [b.tile_x, b.tile_y]) as Node3D
	if root == null or not root.has_meta("baum"): return
	var m: Node3D = root.get_meta("baum")
	m.scale = Vector3(0.82, 0.70, 0.82)
	create_tween().tween_property(m, "scale", Vector3.ONE, 1.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var fest := Node3D.new(); fest.name = "Fest"; fest.position = root.position; add_child(fest)
	for i in 4:
		var p := CPUParticles3D.new(); fest.add_child(p)
		p.position = Vector3(0, float(BAUM_HOEHE[clampi(b.level, 1, 5) - 1]) + 0.6, 0); p.amount = 45; p.lifetime = 5.0; p.preprocess = 0.6
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 2.6
		p.direction = Vector3.UP; p.spread = 70.0; p.initial_velocity_min = 0.5; p.initial_velocity_max = 2.2; p.gravity = Vector3(0, -1.5, 0)
		p.angular_velocity_min = -260.0; p.angular_velocity_max = 260.0
		var q := QuadMesh.new(); q.size = Vector2(0.13, 0.08); p.mesh = q
		var mat := StandardMaterial3D.new(); mat.albedo_color = [Color("e2574c"), Color("f2c14b"), Color("5aa7d6"), Color("7dbb5b")][i]
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = mat
	var ton := AudioStreamPlayer3D.new(); ton.stream = load("res://assets/sfx/tanz_polka.wav") as AudioStream; ton.unit_size = 14.0; ton.volume_db = -9.0; ton.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	fest.add_child(ton); ton.play(); ton.finished.connect(ton.play)
	var t := fest.create_tween(); t.tween_interval(maxf(1.0, dauer - 6.0))
	t.tween_callback(_fest_aus.bind(fest))
	t.tween_property(ton, "volume_db", -60.0, 4.0); t.tween_callback(fest.queue_free)

## Modell ohne eigene Stufen (Deko, Straßenteile): auf die Zielhöhe gebracht und auf die Kachel gerückt
func _grundmodell(b: BuildingEntity, bh: float, col: Color) -> Node3D:
	var override: Dictionary = BUILDING_MODEL_OVERRIDES.get(b.aussehen, {}) as Dictionary
	var scene_to_use: PackedScene = (load(str(override["scene"])) if override.has("scene") else BUILDING_SCENE) as PackedScene
	var raw_h: float = float(override.get("raw_h", BUILDING_MODEL_RAW_HEIGHT))
	var bottom_off: float = float(override.get("bottom_off", BUILDING_MODEL_BOTTOM_OFFSET))
	# v16.9: optionale Footprint-Begrenzung siehe BUILDING_MODEL_OVERRIDES
	# (raw_w = rohe Maximal-Ausdehnung in X/Z, fit_x = Ziel-Footprint in Weltmetern).
	var raw_w: float = float(override.get("raw_w", 0.0))
	var fit_x: float = float(override.get("fit_x", 0.0))

	var model: Node3D = scene_to_use.instantiate() as Node3D
	var scale_factor: float = (bh / raw_h) * BUILDING_MODEL_SCALE_FACTOR
	# v16.9: flache Logistik-Gebäude (Bahnhof/Depot) würden bei reiner
	# Höhen-Skalierung einen Footprint von ~3 m bekommen und angrenzende
	# Gleise überdecken - hier zusätzlich auf fit_x/raw_w begrenzen.
	if raw_w > 0.0 and fit_x > 0.0:
		scale_factor = minf(scale_factor, fit_x / raw_w)
	model.scale      = Vector3.ONE * scale_factor
	# Bug-Fix (v10.19, "Häuser stehen im Boden"): Modell-Ursprung liegt in
	# der Mitte des Mesh, nicht am Boden - ohne diesen Offset würde die
	# untere Hälfte des Modells unter der Tile-Oberfläche versinken.
	model.position.y = bottom_off * scale_factor
	model.rotation.y = BUILDING_ROT_OFFSET
	# Bug-Fix (v15.4): Modelle wie STORAGE/WATER_TOWER/STATUE (v15.2) haben ihren
	# Mittelpunkt NICHT bei X/Z=0, sondern bei X=5/10/15 (Ausstellungs-Aufstellung
	# beim Export). Ohne Ausgleich standen sie 3-10 Kacheln neben ihrer Position.
	# Generisch: Modellmitte (X/Z) aus den Mesh-AABBs bestimmen und auf die Kachel schieben.
	var ctr_xz: Vector2 = _model_center_xz(scene_to_use, model)
	model.position.x = -ctr_xz.x * scale_factor
	model.position.z = -ctr_xz.y * scale_factor
	# v10.20: färbt nur noch die "Wand"-Fläche statt des gesamten
	# Modells (siehe _tint_building_wall()) - Dach, Fensterrahmen,
	# Schornstein, Sockel etc. behalten ihr Original-Aussehen.
	_tint_building_wall(model, col)
	return model

func _fest_aus(fest: Node) -> void:
	for p in fest.get_children():
		if p is CPUParticles3D: (p as CPUParticles3D).emitting = false

func _spawn_building(b: BuildingEntity) -> void:
	var key: String = "%d,%d" % [b.tile_x, b.tile_y]
	var wp:  Vector3 = tile_to_world3d(b.tile_x, b.tile_y)
	var vis: Dictionary = BUILDING_VISUALS.get(
		b.aussehen, {"color": Color(0.65, 0.65, 0.65), "h": 2.0}
	) as Dictionary
	var bh:  float = float(vis.get("h",  2.0)) * (1.0 + float(b.level - BuildingData.start_stufe(b.id)) * 0.04)      # höhere Stufen sind etwas größer, passen aber auf ihre Kachel
	if b.btype == "TOWN_HALL": bh = float(BAUM_HOEHE[clampi(b.level, 1, 5) - 1])
	var stil: bool = StufenModelle.gibt_es(b.id, b.level)      # v16.46: eigenes Modell je Ausbaustufe, in echten Maßen
	if stil: bh = StufenModelle.hoehe(b.id, b.level)
	var col: Color = vis.get("color", Color(0.65, 0.65, 0.65)) as Color

	# ── Root ──
	var root := StaticBody3D.new()
	root.name = "Bld_%s" % key
	root.collision_layer = 2
	root.collision_mask  = 0
	root.set_meta("tile_x", b.tile_x)
	root.set_meta("tile_y", b.tile_y)

	# Kollision
	var cs    := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size   = Vector3(TILE_SIZE * 0.86, bh, TILE_SIZE * 0.86)
	cs.shape     = shape
	cs.position  = Vector3(0.0, bh * 0.5, 0.0)
	root.add_child(cs)

	# ── Hauptkörper ──
	# Feature (v10.16/v10.18, Asset-Wechsel v10.19, materialbasiertes
	# Wand-Tinting v10.20): fertig gebaute Gebäude nutzen das
	# "Building"-Asset statt der generischen Box+Dach-Darstellung - für ALLE
	# Gebäudetypen. Während der Bauphase steht dort für alle Gebäudetypen
	# dieselbe Baustelle (SITE_SCENE). Die Skalierung
	# richtet sich nach der individuellen Ziel-Höhe "bh" des jeweiligen
	# Gebäudes, damit z.B. ein Brunnen kleiner wirkt als ein Wohnhaus, auch
	# wenn beide dasselbe Modell nutzen.
	var use_building_model: bool = not b.is_under_construction

	if b.btype == "TOWN_HALL":
		_baum_bauen(root, b)
	elif use_building_model:
		# v12.8: eigenes Modell verwenden, falls für diesen Gebäudetyp
		# eins hinterlegt ist (aktuell WELL/STORAGE), sonst generisches
		# building.glb wie bisher.
		var model: Node3D
		if stil:
			model = StufenModelle.bauen(b.id, b.level); model.rotation.y = BUILDING_ROT_OFFSET
		else:
			model = _grundmodell(b, bh, col)
		var glas: Node = model.find_child("PIV_*_Glas", true, false)   # Glas soll drinnen keinen Schatten werfen
		if glas != null:
			for g in glas.find_children("*", "GeometryInstance3D", true, false):
				(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(model)
		# v16.3: Arbeits-Animation starten (falls das Modell einen
		# "<ID>_Work"-Clip hat) – läuft nur bei arbeitendem Gebäude.
		_start_building_work_anim(root, model, b)
	else:
		# v16.25: Baustelle aus tools/gen_bahn.py, wächst mit dem Fortschritt (siehe _update_site)
		var site: Node3D = SITE_SCENE.instantiate() as Node3D
		var br: float = clampf(bh / 1.6, 0.55, 1.0)            # kleine Bauten bekommen eine kleinere Baustelle
		site.scale = Vector3(br, clampf(bh / 2.0, 0.40, 1.35), br)
		root.add_child(site)
		root.set_meta("site", site)
		_update_site(root, b)

	# ── Symbol über dem Gebäude (v16.21) ── nur bei Auswahl, Problem oder "Symbole immer zeigen",
	# siehe refresh_status_labels(). Vorher schwebte über jedem Haus dauerhaft ein Emoji samt Balken.
	var lbl := _world_label(b.icon, 60, 0.008, Vector3(0.0, bh + 0.9, 0.0))
	lbl.visible = GraphicsSettings.show_icons
	root.add_child(lbl)
	root.set_meta("icon_lbl", lbl)
	root.set_meta("base_icon", lbl.text)
	# ── Produktions-Anzeige (v14.0, Nutzerwunsch "zeige bei Fabriken an, was
	# sie produzieren"): kleines Icon der Ausgabe-Ressource seitlich neben
	# dem Gebäude-Icon, permanent sichtbar statt erst nach Anklicken im
	# Infopanel. Bei PROCESSOR (feste Ausgabe, z.B. Sägewerk -> Bretter) ein
	# einzelnes Icon mit kleinem "→"-Pfeil; bei MULTIPROCESSOR (z.B.
	# Kochhaus, mehrere mögliche Rezepte) alle möglichen Ausgabe-Icons klein
	# nebeneinander.
	if not b.is_under_construction:
		var out_icons: Array = []
		if b.btype == "PROCESSOR" and str(b.produces) != "":
			out_icons.append(str(BuildingData.RESOURCE_ICONS.get(b.produces, "")))
		elif b.btype == "MULTIPROCESSOR" and not b.recipes.is_empty():
			for r in b.recipes:
				out_icons.append(str(BuildingData.RESOURCE_ICONS.get(str(r), "")))
		out_icons = out_icons.filter(func(s): return s != "")
		if not out_icons.is_empty():
			var joined: String = ""
			for i in out_icons.size():
				joined += str(out_icons[i])
				if i < out_icons.size() - 1: joined += " "
			var out_lbl := Label3D.new()
			out_lbl.text = "➡ " + joined
			out_lbl.pixel_size = 0.0055
			out_lbl.font_size  = 34
			out_lbl.modulate = Color(1.0, 0.95, 0.75)
			out_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			out_lbl.no_depth_test = true
			out_lbl.position = Vector3(0.0, bh + 0.55, 0.0)
			out_lbl.font = UITheme.font_icon()
			root.add_child(out_lbl)
			out_lbl.visible = GraphicsSettings.show_icons
			root.set_meta("out_lbl", out_lbl)

	# ── Baustellen-Overlay ──
	if b.is_under_construction:
		var prog_lbl := Label3D.new()
		prog_lbl.text      = "🚧"
		prog_lbl.pixel_size = 0.008
		prog_lbl.font_size  = 48
		prog_lbl.billboard  = BaseMaterial3D.BILLBOARD_ENABLED
		prog_lbl.no_depth_test = true
		prog_lbl.position   = Vector3(0.0, bh + 1.7, 0.0)
		prog_lbl.font = UITheme.font_icon()
		root.add_child(prog_lbl)

	# ── Lager-Füllstandsanzeige (v11.0, Lagersystem) ──
	# Produktionsgebäude haben ein begrenztes lokales Lager für die selbst
	# erzeugte Ressource (siehe BuildingEntity.local_storage) - hier wird der
	# Füllstand direkt am Gebäude als kleiner Balken aus Blockzeichen
	# angezeigt, der von refresh_storage_labels() periodisch aktualisiert
	# wird, ohne das Gebäude komplett neu aufzubauen.
	if not b.is_under_construction and b.local_storage_capacity > 0.0:
		var store_lbl := Label3D.new()
		store_lbl.text       = "░░░░░"
		store_lbl.pixel_size = 0.0065
		store_lbl.font_size  = 38
		store_lbl.billboard  = BaseMaterial3D.BILLBOARD_ENABLED
		store_lbl.no_depth_test = true
		store_lbl.position   = Vector3(0.0, bh + 1.35, 0.0)
		store_lbl.visible = false
		root.add_child(store_lbl)
		_storage_labels[key] = store_lbl

	root.position = wp
	_building_root.add_child(root)
	_building_nodes[key] = root
	root.visible = ExploreSys.is_revealed(b.tile_x, b.tile_y)   # v16.7: Gebäude im Nebel (Nachbardörfer) nicht zeigen

## Feature (v11.0): aktualisiert den Lager-Füllstandsbalken aller
## Produktionsgebäude (grüne → rote Färbung je näher am Limit), ohne die
## Gebäude-Nodes selbst neu aufzubauen - regelmässig (nicht jeden Frame)
## von GameController._process() aufgerufen.
func _world_label(text: String, font_size: int, px: float, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = text; l.font = UITheme.font_icon(); l.font_size = font_size; l.pixel_size = px
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = UITheme.C_TEXT
	l.outline_modulate = Color(UITheme.C_PANEL_DEEP, 0.9); l.outline_size = 14
	l.position = pos
	return l

var _resource_labels: Array = []

## Baufortschritt sichtbar machen: Gerüst ab 20 %, Mauern ab 45 %, Dachstuhl ab 75 %.
func _update_site(root: Node, b: BuildingEntity) -> void:
	var site: Node3D = root.get_meta("site") as Node3D
	var f: float = b.construction_progress / maxf(0.01, b.construction_work_needed)
	for i in 3:
		var st: Node3D = site.find_child("Stufe%d" % (i + 1), true, false) as Node3D
		if st != null: st.visible = f >= [0.20, 0.45, 0.75][i]

## v16.21: entscheidet, welche Symbole in der Welt sichtbar sind.
##  - Gebäude: ausgewählt -> Symbol, Produkt, Lagerbalken. Problem -> Warnsymbol. Sonst nichts.
##  - Fels/Erz: nur, solange man baut (dann hilft es bei der Platzwahl).
func refresh_status_labels(buildings: Array) -> void:
	var all: bool = GraphicsSettings.show_icons
	var placing: bool = not GameState.placement_mode.is_empty()
	for l in _resource_labels:
		if is_instance_valid(l): (l as Label3D).visible = all or placing
	for b in buildings:
		var be: BuildingEntity = b
		var key: String = "%d,%d" % [be.tile_x, be.tile_y]
		if not _building_nodes.has(key): continue
		var root: Node = _building_nodes[key]
		if not is_instance_valid(root) or not root.has_meta("icon_lbl"): continue
		if root.has_meta("site"): _update_site(root, be)
		if root.has_meta("baum"): _baum_stand(root, be)
		var sel: bool = be == selected_building
		var prob: Dictionary = {} if ColonySys.is_npc(be.colony_id) else be.get_problem()
		var lbl: Label3D = root.get_meta("icon_lbl")
		lbl.visible = sel or all or not prob.is_empty()
		lbl.text = str(prob["icon"]) if not prob.is_empty() else str(root.get_meta("base_icon"))
		lbl.modulate = UITheme.C_ACCENT if not prob.is_empty() else UITheme.C_TEXT
		if root.has_meta("out_lbl"): (root.get_meta("out_lbl") as Label3D).visible = sel or all
		if _storage_labels.has(key) and is_instance_valid(_storage_labels[key]):
			(_storage_labels[key] as Label3D).visible = sel or all

func refresh_storage_labels(buildings: Array) -> void:
	refresh_status_labels(buildings)
	for b in buildings:
		var be: BuildingEntity = b
		if be.is_under_construction or be.local_storage_capacity <= 0.0: continue
		var key: String = "%d,%d" % [be.tile_x, be.tile_y]
		if not _storage_labels.has(key): continue
		var lbl: Label3D = _storage_labels[key] as Label3D
		if lbl == null or not is_instance_valid(lbl): continue
		var pct: float = clampf(be.get_local_storage_total() / maxf(1.0, be.local_storage_capacity), 0.0, 1.0)
		var bars: int = int(round(pct * 5.0))
		var bar_str: String = ""
		for i in range(5):
			bar_str += "▓" if i < bars else "░"
		lbl.text = bar_str
		lbl.modulate = Color(0.30, 0.85, 0.30).lerp(Color(0.92, 0.18, 0.12), pct)

## Feature (v16.3, Arbeits-Animationen): startet den "<ID>_Work"-Clip eines
## Gebäudemodells (falls vorhanden – nicht bei DECO_STONES oder dem
## generischen building.glb) und stellt ihn auf Loop. Ob er läuft, richtet
## sich nach dem Arbeitszustand (is_active) – siehe refresh_building_anims().
func _start_building_work_anim(root: Node, model: Node, b: BuildingEntity) -> void:
	var ap: AnimationPlayer = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null: return
	var clip: String = b.aussehen + "_Work"
	if not ap.has_animation(clip): clip = b.id + "_Work"
	if b.btype == "TOWN_HALL": clip = "BAUM_%d_Work" % clampi(b.level, 1, 5)      # Bahn, Aufzug und Dampf heißen nach dem Modell des Baums
	if not ap.has_animation(clip): return
	var a: Animation = ap.get_animation(clip)
	if a != null and a.loop_mode == Animation.LOOP_NONE:
		a.loop_mode = Animation.LOOP_LINEAR
	root.set_meta("work_anim_player", ap)
	root.set_meta("work_anim_clip", clip)
	_update_building_work_anim(root, b.is_active and not b.is_under_construction)

func _update_building_work_anim(root: Node, active: bool) -> void:
	if not root.has_meta("work_anim_player"): return
	active = active or root.has_meta("baum")                 # am Baum bewegt sich immer etwas, auch nachts und während er wächst
	var ap: AnimationPlayer = root.get_meta("work_anim_player", null) as AnimationPlayer
	if ap == null or not is_instance_valid(ap): return
	var clip: String = str(root.get_meta("work_anim_clip", ""))
	if clip == "" or not ap.has_animation(clip): return
	# Die Animation folgt dem Spieltempo: Pause (game_speed 0) friert sie ein, 2x/3x
	# beschleunigt sie (der AnimationPlayer läuft sonst unabhängig von game_speed weiter).
	ap.speed_scale = GameState.game_speed
	if active:
		if not ap.is_playing(): ap.play(clip)
	else:
		if ap.is_playing(): ap.stop()

## Feature (v16.3): spielt/pausiert die Arbeits-Animation aller Gebäude je
## nach Arbeitszustand (is_active aus BuildingEntity.update: Arbeiter
## zugewiesen + Tag; Deko/Lager/Damm/Grab immer aktiv). Wird gedrosselt aus
## GameController._process() aufgerufen (alle 30 Frames, zusammen mit
## refresh_storage_labels()).
func refresh_building_anims(buildings: Array) -> void:
	for b in buildings:
		var be: BuildingEntity = b as BuildingEntity
		if be == null: continue
		var key: String = "%d,%d" % [be.tile_x, be.tile_y]
		if not _building_nodes.has(key): continue
		var root: Node = _building_nodes[key] as Node
		if root == null or not is_instance_valid(root): continue
		_update_building_work_anim(root, be.is_active and not be.is_under_construction)

# ══════════════════════════════════════════════════════════════════════════════
# SELEKTION / GHOST
# ══════════════════════════════════════════════════════════════════════════════
func _create_highlight() -> void:
	_sel_mat = StandardMaterial3D.new()
	_sel_mat.albedo_color     = Color(1.0, 0.92, 0.18, 0.70)
	_sel_mat.transparency     = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sel_mat.emission_enabled = true
	_sel_mat.emission         = Color(1.0, 0.85, 0.0) * 0.4
	_sel_mat.cull_mode        = BaseMaterial3D.CULL_DISABLED

	_highlight_node = MeshInstance3D.new()
	_highlight_node.name = "SelectHighlight"
	var m := BoxMesh.new()
	m.size = Vector3(TILE_SIZE * 0.97, 0.06, TILE_SIZE * 0.97)
	_highlight_node.mesh              = m
	_highlight_node.material_override = _sel_mat
	_highlight_node.visible           = false
	_highlight_node.cast_shadow       = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_highlight_node)

func _create_ghost() -> void:
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.albedo_color = Color(0.45, 0.80, 1.0, 0.42)
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.cull_mode    = BaseMaterial3D.CULL_DISABLED

	_ghost_node = MeshInstance3D.new()
	_ghost_node.name = "Ghost"
	var m := BoxMesh.new()
	m.size = Vector3(TILE_SIZE * 0.82, 2.0, TILE_SIZE * 0.82)
	_ghost_node.mesh              = m
	_ghost_node.material_override = _ghost_mat
	_ghost_node.visible           = false
	_ghost_node.cast_shadow       = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ghost_node)

## Feature (v14.0, Nutzerwunsch "Reichweiten-Vorschau beim Bauen"): dünner,
## flacher Ring auf dem Boden, der beim Platzieren eines Sammelgebäudes
## (Brunnen, Holzfäller, Steinbruch, ...) dessen collection_radius zeigt -
## verhindert genau den Fall, der den Wasser-Bug ausgelöst hat (Brunnen
## versehentlich zu weit vom Wasser weg gebaut, ohne dass man das vorher
## sehen konnte).
var _ghost_radius_node: MeshInstance3D = null
var _ghost_radius_mat: StandardMaterial3D = null

func _create_ghost_radius() -> void:
	_ghost_radius_mat = StandardMaterial3D.new()
	_ghost_radius_mat.albedo_color     = Color(0.55, 0.85, 1.0, 0.30)
	_ghost_radius_mat.transparency     = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_radius_mat.emission_enabled = true
	_ghost_radius_mat.emission         = Color(0.55, 0.85, 1.0) * 0.5
	_ghost_radius_mat.cull_mode        = BaseMaterial3D.CULL_DISABLED
	_ghost_radius_mat.shading_mode     = BaseMaterial3D.SHADING_MODE_UNSHADED

	_ghost_radius_node = MeshInstance3D.new()
	_ghost_radius_node.name = "GhostRadius"
	var ring := TorusMesh.new()
	ring.inner_radius = 1.0; ring.outer_radius = 1.15
	_ghost_radius_node.mesh              = ring
	_ghost_radius_node.material_override = _ghost_radius_mat
	_ghost_radius_node.visible           = false
	_ghost_radius_node.cast_shadow       = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ghost_radius_node)

## Feature (v12.3, Tutorial-Überarbeitung): eigener, auffälliger Marker
## (kräftiges Grün, pulsierend per Tween) für die interaktive
## Tutorial-Anweisung "baue hier" - bewusst GETRENNT von _highlight_node
## (gelb, wird für normale Gebäude-Auswahl/Hover benutzt) und _ghost_node
## (Bau-Vorschau unter der Maus), damit sich die drei Marker nie gegenseitig
## überschreiben/verwirren.
var _tutorial_marker_node: MeshInstance3D = null
var _tutorial_marker_mat: StandardMaterial3D = null
var _tutorial_marker_tween: Tween = null

func _create_tutorial_marker() -> void:
	_tutorial_marker_mat = StandardMaterial3D.new()
	_tutorial_marker_mat.albedo_color     = Color(0.25, 1.0, 0.35, 0.55)
	_tutorial_marker_mat.transparency     = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tutorial_marker_mat.emission_enabled = true
	_tutorial_marker_mat.emission         = Color(0.25, 1.0, 0.35) * 0.8
	_tutorial_marker_mat.cull_mode        = BaseMaterial3D.CULL_DISABLED
	_tutorial_marker_mat.shading_mode     = BaseMaterial3D.SHADING_MODE_UNSHADED

	_tutorial_marker_node = MeshInstance3D.new()
	_tutorial_marker_node.name = "TutorialMarker"
	var m := BoxMesh.new()
	m.size = Vector3(TILE_SIZE * 1.05, 0.10, TILE_SIZE * 1.05)
	_tutorial_marker_node.mesh              = m
	_tutorial_marker_node.material_override = _tutorial_marker_mat
	_tutorial_marker_node.visible           = false
	_tutorial_marker_node.cast_shadow       = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tutorial_marker_node)

## Zeigt den pulsierenden Marker auf Tile (tx,ty) - genau über der
## Terrain-Höhe an dieser Stelle (wie tile_to_world3d(), plus minimaler
## Y-Versatz, damit er sichtbar über dem Boden schwebt statt im Terrain zu
## clippen).
func show_tutorial_marker(tx: int, ty: int) -> void:
	if _tutorial_marker_node == null: return
	var p: Vector3 = tile_to_world3d(tx, ty)
	p.y += 0.08
	_tutorial_marker_node.position = p
	_tutorial_marker_node.visible = true
	if _tutorial_marker_tween: _tutorial_marker_tween.kill()
	_tutorial_marker_tween = create_tween().set_loops()
	_tutorial_marker_tween.tween_property(_tutorial_marker_node, "scale", Vector3(1.15, 1.0, 1.15), 0.6).set_trans(Tween.TRANS_SINE)
	_tutorial_marker_tween.tween_property(_tutorial_marker_node, "scale", Vector3(0.9, 1.0, 0.9), 0.6).set_trans(Tween.TRANS_SINE)

func hide_tutorial_marker() -> void:
	if _tutorial_marker_node == null: return
	_tutorial_marker_node.visible = false
	if _tutorial_marker_tween: _tutorial_marker_tween.kill()

## Feature (v11.1, Logistik-Feinschliff): legt den einmaligen Node für alle
## Hauler-Linien an. Unlit/no_depth_test, damit die dünnen Linien auch durch
## Gebäude/Terrain hindurch klar sichtbar bleiben.
func _create_haul_lines() -> void:
	_haul_line_mesh = ImmediateMesh.new()
	_haul_line_node = MeshInstance3D.new()
	_haul_line_node.name = "HaulLines"
	_haul_line_node.mesh = _haul_line_mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_haul_line_node.material_override = mat
	_haul_line_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_haul_line_node)

## Feature (v11.1, Logistik-Feinschliff): zeichnet für jedes Frettchen, das
## gerade aktiv Material transportiert (Selbst-Abtransport, Bau-Frettchen auf
## Materialsuche, Lagerarbeiter), eine dünne Linie von seiner aktuellen
## Position zum Transportziel - macht das Logistiknetzwerk auf einen Blick
## sichtbar. Farbcodiert nach Transportart:
##   gelb   = Produktions-Hauler trägt zum Lagerhaus (HAUL_TO_WAREHOUSE)
##   blau   = Bau-Frettchen holt Material vom Lagerhaus (FETCH_TO_WAREHOUSE)
##   grün  = Material wird gerade zur Baustelle gebracht (FETCH_TO_SITE/WH_TO_SITE)
##   lila   = Lagerarbeiter holt von einem Produktionsgebäude ab (WH_TO_SOURCE)
const _HAUL_LINE_COLORS: Dictionary = {
	"HAUL_TO_WAREHOUSE":   Color(1.0, 0.85, 0.15, 0.85),
	"FETCH_TO_WAREHOUSE":  Color(0.25, 0.55, 1.0, 0.85),
	"FETCH_TO_SITE":       Color(0.30, 0.90, 0.35, 0.85),
	"WH_TO_SOURCE":        Color(0.75, 0.35, 0.95, 0.85),
	"WH_TO_SITE":          Color(0.30, 0.90, 0.35, 0.85),
}
func refresh_haul_lines(ferrets: Array) -> void:
	if _haul_line_mesh == null: return
	_haul_line_mesh.clear_surfaces()
	# Bug-Fix (v11.2b-Hotfix): surface_end() wirft einen Fehler ("No vertices
	# were added"), wenn kein einziges Frettchen gerade transportiert - also
	# zuerst prüfen, ob überhaupt ein aktiver Haul-Transport vorliegt, und
	# nur dann eine Surface eröffnen.
	var has_lines: bool = false
	for f in ferrets:
		var fe: FerretEntity = f
		if fe.haul_target != null and is_instance_valid(fe.haul_target) \
				and _HAUL_LINE_COLORS.has(fe.work_state):
			has_lines = true; break
	if not has_lines: return
	_haul_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for f in ferrets:
		var fe: FerretEntity = f
		if fe.haul_target == null or not is_instance_valid(fe.haul_target): continue
		var col = _HAUL_LINE_COLORS.get(fe.work_state, null)
		if col == null: continue
		var target: BuildingEntity = fe.haul_target
		var from_wp: Vector3 = tile_to_world3d(int(fe.pos.x), int(fe.pos.y))
		from_wp.y += 0.6
		var to_wp: Vector3 = tile_to_world3d(target.tile_x, target.tile_y)
		to_wp.y += 0.6
		_haul_line_mesh.surface_set_color(col as Color)
		_haul_line_mesh.surface_add_vertex(from_wp)
		_haul_line_mesh.surface_set_color(col as Color)
		_haul_line_mesh.surface_add_vertex(to_wp)
	_haul_line_mesh.surface_end()

## Feature (v11.1, Logistik-Feinschliff): legt den Node für die statische
## Lieferketten-Vorschau an (gestrichelt wirkende, gedimmte Linien - durch
## kürzere, durch Lücken getrennte Liniensegmente simuliert, da ImmediateMesh
## kein echtes Dash-Pattern unterstützt).
func _create_chain_lines() -> void:
	_chain_line_mesh = ImmediateMesh.new()
	_chain_line_node = MeshInstance3D.new()
	_chain_line_node.name = "ChainLines"
	_chain_line_node.mesh = _chain_line_mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_chain_line_node.material_override = mat
	_chain_line_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chain_line_node)

func clear_chain_lines() -> void:
	if _chain_line_mesh: _chain_line_mesh.clear_surfaces()

## Feature (v11.1, Logistik-Feinschliff): zeigt beim Anklicken eines Gebäudes
## dessen potenzielle Lieferkette, unabhängig davon, ob gerade aktiv
## transportiert wird:
##  - Produktionsgebäude → nächstes (nach storage_filter passendes) Lagerhaus
##  - Lagerhaus → alle Produktionsgebäude in Reichweite, die es bedienen
##    könnte, UND alle Baustellen in Reichweite, die noch Material brauchen
##  - Baustelle → nächstes Lagerhaus mit verfügbarem fehlendem Material
func refresh_chain_lines(b: BuildingEntity) -> void:
	clear_chain_lines()
	if b == null or _chain_line_mesh == null: return
	var lines: Array = []  # Array of [Vector3 from, Vector3 to, Color]
	var dim_warehouse := Color(1.0, 0.85, 0.15, 0.55)
	var dim_source    := Color(0.75, 0.35, 0.95, 0.45)
	var dim_site      := Color(0.30, 0.90, 0.35, 0.55)
	var b_wp: Vector3 = tile_to_world3d(b.tile_x, b.tile_y); b_wp.y += 0.55

	if b.local_storage_capacity > 0.0:
		# Produktionsgebäude: Linie zum nächsten passenden Lagerhaus.
		var best_wh: BuildingEntity = null; var best_d: float = INF
		for ob in BuildingSys.buildings:
			var obe: BuildingEntity = ob
			if obe.btype != "STORAGE" or obe.is_under_construction or obe.storage_capacity <= 0.0: continue
			var d: float = Vector2(float(b.tile_x), float(b.tile_y)).distance_to(Vector2(float(obe.tile_x), float(obe.tile_y)))
			if d < best_d: best_d = d; best_wh = obe
		if best_wh != null:
			var wh_wp: Vector3 = tile_to_world3d(best_wh.tile_x, best_wh.tile_y); wh_wp.y += 0.55
			lines.append([b_wp, wh_wp, dim_warehouse])
	elif b.btype == "STORAGE" and b.storage_capacity > 0.0:
		# Lagerhaus: Linien zu potenziellen Quellen und zu Baustellen, die es
		# bedienen könnte.
		for ob in BuildingSys.buildings:
			var obe: BuildingEntity = ob
			if obe.is_under_construction or obe.local_storage_capacity <= 0.0: continue
			var d: float = Vector2(float(b.tile_x), float(b.tile_y)).distance_to(Vector2(float(obe.tile_x), float(obe.tile_y)))
			if d > 70.0: continue
			var src_wp: Vector3 = tile_to_world3d(obe.tile_x, obe.tile_y); src_wp.y += 0.55
			lines.append([src_wp, b_wp, dim_source])
		for site in BuildingSys.get_construction_sites():
			var se: BuildingEntity = site
			if se.is_fully_supplied(): continue
			var d2: float = Vector2(float(b.tile_x), float(b.tile_y)).distance_to(Vector2(float(se.tile_x), float(se.tile_y)))
			if d2 > 70.0: continue
			var site_wp: Vector3 = tile_to_world3d(se.tile_x, se.tile_y); site_wp.y += 0.55
			lines.append([b_wp, site_wp, dim_site])
	elif b.is_under_construction:
		# Baustelle: Linie zum nächsten Lagerhaus mit verfügbarem Material.
		var best_wh2: BuildingEntity = null; var best_d2: float = INF
		for ob in BuildingSys.buildings:
			var obe2: BuildingEntity = ob
			if obe2.btype != "STORAGE" or obe2.is_under_construction or obe2.storage_capacity <= 0.0: continue
			var d3: float = Vector2(float(b.tile_x), float(b.tile_y)).distance_to(Vector2(float(obe2.tile_x), float(obe2.tile_y)))
			if d3 < best_d2: best_d2 = d3; best_wh2 = obe2
		if best_wh2 != null:
			var wh_wp2: Vector3 = tile_to_world3d(best_wh2.tile_x, best_wh2.tile_y); wh_wp2.y += 0.55
			lines.append([wh_wp2, b_wp, dim_site])

	if lines.is_empty(): return
	_chain_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for line in lines:
		var ld: Array = line
		_chain_line_mesh.surface_set_color(ld[2] as Color)
		_chain_line_mesh.surface_add_vertex(ld[0] as Vector3)
		_chain_line_mesh.surface_set_color(ld[2] as Color)
		_chain_line_mesh.surface_add_vertex(ld[1] as Vector3)
	_chain_line_mesh.surface_end()

func set_selection(tx: int, ty: int) -> void:
	selected_tile = Vector2i(tx, ty)
	if tx < 0 or ty < 0 or tx >= world_w or ty >= world_h:
		_highlight_node.visible = false
		return
	var wp := tile_to_world3d(tx, ty)
	_highlight_node.position = Vector3(wp.x, wp.y + 0.07, wp.z)
	var baum: BuildingEntity = (world[tx] as Array)[ty].get("building") as BuildingEntity
	_highlight_node.scale = Vector3(3.12, 1, 3.12) if baum != null and baum.btype == "TOWN_HALL" else Vector3.ONE      # beim Frettchenbaum ein Rahmen um den Platz
	_highlight_node.visible  = true

func clear_selection() -> void:
	selected_tile     = Vector2i(-1, -1)
	selected_building = null
	_highlight_node.visible = false
	clear_chain_lines()

func update_ghost(tx: int, ty: int, building_id: String) -> void:
	if tx < 0 or ty < 0 or tx >= world_w or ty >= world_h or building_id.is_empty():
		_ghost_node.visible = false
		_ghost_radius_node.visible = false
		return
	var wp:  Vector3 = tile_to_world3d(tx, ty)
	var vis: Dictionary = BUILDING_VISUALS.get(
		building_id, {"color": Color(0.5, 0.8, 1.0), "h": 2.0}
	) as Dictionary
	var bh: float = float(vis.get("h", 2.0))
	var m  := BoxMesh.new()
	m.size = Vector3(TILE_SIZE * 0.82, bh, TILE_SIZE * 0.82)
	_ghost_node.mesh     = m
	_ghost_node.position = Vector3(wp.x, wp.y + bh * 0.5, wp.z)
	_ghost_node.visible  = true

	# Feature (v14.0): Reichweiten-Ring bei Sammelgebäuden mit collection_radius.
	var bdata: Dictionary = BuildingData.get_building(building_id)
	# v16.0: der Frettchenbaum zeigt seinen Gebietsradius (territory_radius) als Ring.
	if bdata.has("collection_radius") or bdata.has("territory_radius"):
		var r: float = float(bdata.get("collection_radius", bdata.get("territory_radius", 0))) * TILE_SIZE
		# Gebietsring des Frettchenbaums (sehr groß) deutlich dicker, damit man ihn aus der Ferne sieht.
		var half_w: float = 0.12 if bdata.has("collection_radius") else 0.45
		var ring := TorusMesh.new()
		ring.inner_radius = maxf(0.05, r - half_w)
		ring.outer_radius = r + half_w
		_ghost_radius_node.mesh = ring
		_ghost_radius_node.position = Vector3(wp.x, wp.y + 0.05, wp.z)
		_ghost_radius_node.visible = true
	else:
		_ghost_radius_node.visible = false

func clear_ghost() -> void:
	_ghost_node.visible = false
	_ghost_radius_node.visible = false

# ══════════════════════════════════════════════════════════════════════════════
# FRETTCHEN
# ══════════════════════════════════════════════════════════════════════════════
## v15.6: Ferret-Animation über die Clips des ferret.glb (siehe FerretAnimDirector).
var _anim_signals_connected: bool = false

func _ferret_has_clips(fn: Node3D) -> bool:
	var a: AnimationPlayer = fn.get_meta("anim_player", null) as AnimationPlayer
	return a != null and a.has_animation("Idle")

## v16.25: sichtbarer Arbeitsplatz. Für die Spielregeln steht ein arbeitendes Frettchen in der Mitte seiner Kachel, also
## unsichtbar im Haus oder im Baum. Gezeigt wird es davor. {} = kein Arbeitsplatz, sonst Ort, Blickrichtung und
## "platz" (ob Amboss, Kochtopf usw. dazugehören). Nur Anzeige, die Spielregeln ändern sich nicht.
## v16.26: Seite mit der Tür (Kachel -> Richtung, gesetzt vom InteriorManager). Dort arbeitet niemand, solange woanders Platz ist.
var tuer_seiten: Dictionary = {}
const _SEITEN: Array = [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]
func _arbeitsort(fe: FerretEntity) -> Dictionary:
	var clip: String = FerretAnimDirector.arbeit(fe)
	var kachel: Vector2i
	match fe.work_state:
		"HARVESTING", "TO_NODE":
			kachel = fe.harvest_tile
			var key: String = "%d,%d" % [kachel.x, kachel.y]
			var mitte: Vector3 = tile_to_world3d(kachel.x, kachel.y)
			for d in [_tree_nodes, _bush_nodes, _rock_nodes, _ore_nodes]:
				if d.has(key) and is_instance_valid(d[key]["node"]): mitte = (d[key]["node"] as Node3D).position; break
			var r: float = 0.92 if clip == "Mine" else 0.76
			if clip == "Chop" and _tree_nodes.has(key):          # große Bäume brauchen mehr Abstand
				r = clampf(float(_tree_nodes[key]["base_scale"]) / TREE_BASE_SCALE, 0.75, 1.3)
			var weg: Vector3 = Vector3(-0.80, 0.0, 0.60) if posmod(fe.look_seed, 2) == 0 else Vector3(0.60, 0.0, -0.80)
			return {"ort": mitte + weg * r, "blick": atan2(-weg.x, -weg.z), "platz": not fe.aufgabe in ["PFLEGEN", "GIESSEN"]}   # auf dem Feld steht kein eigenes Beet
		"BUILDING", "TO_SITE":
			if fe.construction_site == null: return {}
			kachel = Vector2i((fe.construction_site as BuildingEntity).tile_x, (fe.construction_site as BuildingEntity).tile_y)
		"WORKING", "TO_BUILDING", "RETURN":
			if fe.assigned_building == null: return {}
			kachel = Vector2i((fe.assigned_building as BuildingEntity).tile_x, (fe.assigned_building as BuildingEntity).tile_y)
		_: return {}
	var nr: int = maxi(0, (fe.assigned_building as BuildingEntity).assigned_workers.find(fe)) if fe.assigned_building != null else 0
	# Freie Seiten zuerst, dabei die zur Kamera gewandten vor den hinteren
	var frei: Array = []; var zu: Array = []
	for s in _SEITEN:
		var n := Vector2i(kachel.x + int(s.x), kachel.y + int(s.y))
		var ok: bool = n.x >= 0 and n.y >= 0 and n.x < world_w and n.y < world_h
		if ok:
			var t: Dictionary = (world[n.x] as Array)[n.y]
			ok = t.get("building") == null and str(t.get("biome", "")) != "WATER"
		(frei if ok else zu).append(s)
	if frei.size() > 1 and tuer_seiten.has(kachel): frei.erase(Vector2(tuer_seiten[kachel]))
	if frei.is_empty(): frei = zu
	var seite: Vector2 = frei[nr % frei.size()]
	var zweiter: bool = (nr / frei.size()) % 2 == 1          # der Zweite an derselben Seite steht gegenüber
	var quer := Vector2(absf(seite.y), absf(seite.x)) * (-1.0 if zweiter else 1.0)   # nach +x/+z, also halb zur Kamera
	var p: Vector2; var blick: Vector2
	if clip in FerretAnimDirector.ZUM_GEBAEUDE:
		p = seite * 0.98 - quer * 0.42; blick = -seite
	else:
		p = seite * 0.96 - quer * 0.52; blick = quer
	var m: Vector3 = tile_to_world3d(kachel.x, kachel.y)
	return {"ort": m + Vector3(p.x, 0.0, p.y), "blick": atan2(blick.x, blick.y), "platz": not zweiter}

## Den Platz nur neu suchen, wenn sich die Aufgabe ändert, sonst alle 30 Bilder (Nachbarn, Tätigkeit).
func _arbeitsort_gemerkt(fn: Node3D, fe: FerretEntity) -> Dictionary:
	if not (fe.work_state in ["WORKING", "HARVESTING", "BUILDING", "TO_NODE", "TO_BUILDING", "TO_SITE", "RETURN"]): return {}
	var alt: Array = fn.get_meta("platz", [])
	var bild: int = Engine.get_process_frames()
	if not alt.is_empty() and alt[0] == fe.work_state and alt[1] == fe.harvest_tile and is_same(alt[2], fe.assigned_building) and is_same(alt[3], fe.construction_site) and bild < int(alt[4]): return alt[5]
	var neu: Dictionary = _arbeitsort(fe)
	fn.set_meta("platz", [fe.work_state, fe.harvest_tile, fe.assigned_building, fe.construction_site, bild + 30, neu])
	return neu

func _drive_ferret_clip(fn: Node3D, anim: AnimationPlayer, fe: FerretEntity, moving: bool, am_platz: bool, platz: bool) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var prev: String = str(fn.get_meta("cur_clip", ""))
	var t0: float = float(fn.get_meta("clip_t0", now))
	var want: String = FerretAnimDirector.pick(fe, moving, prev, now - t0, now, am_platz)
	# Kurze Denkpausen zwischen zwei Wegen nicht zeigen: "Idle" erst, wenn es eine Viertelsekunde so bleibt
	if want == "Idle" and prev != "Idle" and prev != "" and not prev.begins_with("Sleep") and not FerretAnimDirector.is_one_shot(prev):
		if not fn.has_meta("idle_ab"): fn.set_meta("idle_ab", now + 0.25)
		if now < float(fn.get_meta("idle_ab")): want = prev
	elif fn.has_meta("idle_ab"): fn.remove_meta("idle_ab")
	if not anim.has_animation(want): want = "Idle"
	var one_shot: bool = FerretAnimDirector.is_one_shot(want)
	if want != prev:
		anim.play(want, 0.18)     # weicher Übergang
		fn.set_meta("cur_clip", want)
		fn.set_meta("clip_t0", now)
	elif not anim.is_playing() and not one_shot:
		anim.play(want)
	# Bewegungen folgen dem Spieltempo (Pause = Standbild). Gesten und Einschlafen laufen immer gleich schnell.
	anim.speed_scale = 1.0 if (one_shot or want.begins_with("Sleep")) else (1.0 if fe.play_state == "REST" else float(fn.get_meta("anim_base_speed", 1.0))) * GameState.game_speed
	var last: String = FerretAnimDirector.last(fe) if want == "Carry" else ""
	var wz: String = want + last + ("1" if platz else "0")
	if str(fn.get_meta("wz", "")) != wz:
		fn.set_meta("wz", wz); FerretTools.setzen(fn, want, last, platz)

## Ort, Blickrichtung und Bewegung eines Frettchens. p = Ort nach den Spielregeln.
func _ferret_zeigen(fn: Node3D, anim: AnimationPlayer, fe: FerretEntity, p: Vector3, steht: bool, dt: float) -> void:
	var neu: bool = int(fn.get_meta("fe_id", 0)) != fe.get_instance_id()      # Knoten zeigt jetzt ein anderes Frettchen
	if neu: fn.set_meta("fe_id", fe.get_instance_id()); fn.remove_meta("versatz"); fn.remove_meta("platz")
	var platz: Dictionary = {} if fe.is_sleeping else _arbeitsort_gemerkt(fn, fe)
	var ziel := Vector3.ZERO
	if not platz.is_empty():
		ziel = (platz["ort"] as Vector3) - p; ziel.y = 0.0
		if not steht:                                          # auf den letzten Metern schon auf den Platz zulaufen
			ziel = ziel.limit_length(1.4) * clampf(1.0 - (fe.target_pos - fe.pos).length(), 0.0, 1.0)
	var versatz: Vector3 = fn.get_meta("versatz", Vector3.ZERO)
	versatz = versatz.move_toward(ziel, 3.0 * dt)
	fn.set_meta("versatz", versatz)
	var am_platz: bool = steht and versatz.distance_to(ziel) < 0.05
	var ort: Vector3 = p + versatz + Vector3(0.0, FERRET_Y - fe.dig_depth * 1.1, 0.0)
	var kachel: Vector2i = world3d_to_tile(ort)
	if not FarmSys.fields.is_empty() and FarmSys.get_field(kachel.x, kachel.y) != null: ort.y += ACKER_Y
	var schritt: Vector3 = ort - fn.position; schritt.y = 0.0
	fn.position = ort
	if neu: schritt = Vector3.ZERO
	var laeuft: bool = (fe.target_pos - fe.pos).length() > 0.05 if not steht else not am_platz
	var yaw: float = fn.rotation.y
	if am_platz and not platz.is_empty(): yaw = float(platz["blick"])
	elif laeuft and schritt.length() > 0.001: yaw = atan2(schritt.x, schritt.z) + FERRET_ROT_OFFSET
	fn.rotation.y = lerp_angle(fn.rotation.y, yaw, 1.0 - exp(-10.0 * dt))
	_drive_ferret_clip(fn, anim, fe, laeuft, am_platz, bool(platz.get("platz", false)) or fe.play_state == "REST")

func _ferret_world_pos(fe: FerretEntity) -> Vector3:
	var ftx: int = clampi(int(fe.pos.x), 0, world_w - 1)
	var fty: int = clampi(int(fe.pos.y), 0, world_h - 1)
	var wp: Vector3 = tile_to_world3d(ftx, fty)
	return Vector3(wp.x + (fe.pos.x - float(ftx)) * TILE_SIZE, wp.y + FERRET_Y, wp.z + (fe.pos.y - float(fty)) * TILE_SIZE)

## Tod: kurzer "Geist" des Frettchens spielt "Death", bleibt liegen und schrumpft dann weg.
func _on_ferret_died(f: RefCounted, _cause: String) -> void:
	var fe: FerretEntity = f as FerretEntity
	if fe == null or _ferret_root == null: return
	var inst := FERRET_SCENE.instantiate() as Node3D
	var anim: AnimationPlayer = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim == null or not anim.has_animation("Death"):
		inst.free(); return
	inst.scale = Vector3.ONE * FERRET_MODEL_SCALE
	_disable_shadows(inst)
	FerretLook.anziehen(inst, FerretLook.aus_zahl(fe.look_seed), fe.legendary_accessories if fe.is_legendary else [])
	_ferret_root.add_child(inst)
	inst.position = _ferret_world_pos(fe)
	inst.rotation.y = randf() * TAU
	anim.play("Death")
	var tw: Tween = create_tween()
	tw.tween_interval(4.5)
	tw.tween_property(inst, "scale", Vector3.ZERO, 0.9)
	tw.tween_callback(inst.queue_free)

## Geburt: Freudensprung.
func _on_ferret_born(f: RefCounted) -> void:
	var fe: FerretEntity = f as FerretEntity
	if fe == null: return
	fe.react_clip = "Jump_Joy"
	fe.react_until = Time.get_ticks_msec() / 1000.0 + 1.2

## v16.24: kleiner Erdhügel über einem buddelnden Frettchen.
func _update_mound(fn: Node3D, fe: FerretEntity, ground: Vector3) -> void:
	var m: MeshInstance3D = fn.get_meta("mound") as MeshInstance3D if fn.has_meta("mound") else null
	if fe.dig_depth <= 0.02:
		if m != null: m.visible = false
		return
	if m == null:
		m = MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.34; sm.height = 0.36; sm.radial_segments = 7; sm.rings = 3
		var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.36, 0.25, 0.15); mat.roughness = 1.0
		sm.material = mat; m.mesh = sm
		_ferret_root.add_child(m); fn.set_meta("mound", m)
	m.visible = true
	m.position = ground
	m.scale = Vector3.ONE * (0.4 + 0.6 * fe.dig_depth)

var _frettchen_takt: int = 0
var _voll_ort: PackedVector3Array = []             # Ort beim letzten vollen Schritt und der halbe Weg danach (nur bei großen Kolonien)
var _halbschritt: PackedVector3Array = []
func update_ferrets(ferrets: Array, dt: float = 0.016) -> void:
	if not _anim_signals_connected:
		_anim_signals_connected = true
		GameState.ferret_died.connect(_on_ferret_died)
		GameState.ferret_born.connect(_on_ferret_born)
	# Prüfen ob genug Nodes vorhanden, sonst neu erstellen
	while _ferret_nodes.size() < ferrets.size():
		var inst := FERRET_SCENE.instantiate() as Node3D
		inst.scale = Vector3.ONE * FERRET_MODEL_SCALE
		_disable_shadows(inst)
		# Feature (v11.9, Legendäre Frettchen): Anker-Node für Accessoires +
		# "Holy Glow" - mit Gegen-Skalierung (1/FERRET_MODEL_SCALE), damit die
		# in FerretAccessories.gd hinterlegten Offsets/Grössen direkt in
		# Metern gelten, statt vom 2.2x-Frettchen-Scale mit aufgebläht zu
		# werden. Leer, solange das Frettchen nicht legendär ist.
		var fx_anchor := Node3D.new(); fx_anchor.name = "LegendaryFX"
		fx_anchor.scale = Vector3.ONE / FERRET_MODEL_SCALE
		inst.add_child(fx_anchor)
		var anim: AnimationPlayer = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		FerretAnimUtil.ensure_loops(anim)   # v15.4: neues ferret.glb importiert ohne Loop
		if anim and anim.get_animation_list().size() > 0:
			# v15.6: mit den Clips des neuen ferret.glb startet jedes Frettchen im "Idle"
			# (FerretAnimDirector wählt danach pro Frame); alte Modelle: wie bisher "Run".
			var anim_name: String = "Idle" if anim.has_animation("Idle") else ("Run" if anim.has_animation("Run") else anim.get_animation_list()[0])
			anim.play(anim_name)
			anim.speed_scale = randf_range(0.85, 1.2)
			anim.seek(randf() * anim.get_animation(anim_name).length, true)   # nicht alle im Gleichtakt
			inst.set_meta("anim_player", anim)
			inst.set_meta("anim_name", anim_name)
			inst.set_meta("anim_base_speed", anim.speed_scale)
			inst.set_meta("cur_clip", anim_name)
			inst.set_meta("clip_t0", Time.get_ticks_msec() / 1000.0)
		_ferret_root.add_child(inst)
		_ferret_nodes.append(inst)

	var schnitte: Dictionary = {}          # Feld -> wie weit es gerade abgeerntet ist
	# v16.52 (Tempo): In der Kolonie-Ansicht wird bei großen Kolonien nur jedes sechste Mal bewegt, wer gerade nicht im Bild ist
	var kam: Camera3D = get_viewport().get_camera_3d() if ferrets.size() > 40 and is_inside_tree() else null
	if kam != null and kam.projection != Camera3D.PROJECTION_ORTHOGONAL: kam = null
	var bild: Rect2 = get_viewport().get_visible_rect().grow(90.0) if kam != null else Rect2()
	if PopMgr.takt == _frettchen_takt: PopMgr.takt += 1        # Gast im Mehrspieler: dort rechnet PopMgr nicht mit
	_frettchen_takt = PopMgr.takt; var dt_bild: float = dt; var halb: bool = ferrets.size() > PopMgr.HALBTAKT_AB
	while _voll_ort.size() < _ferret_nodes.size(): _voll_ort.append((_ferret_nodes[_voll_ort.size()] as Node3D).position); _halbschritt.append(Vector3.ZERO)
	# Überschüssige Nodes verstecken
	for i in _ferret_nodes.size():
		var fn: Node3D = _ferret_nodes[i] as Node3D
		if i >= ferrets.size():
			fn.visible = false
			if fn.has_meta("mound"): (fn.get_meta("mound") as Node3D).visible = false
			continue
		fn.visible = not platz_da.is_finite() or Vector2(fn.global_position.x - platz_da.x, fn.global_position.z - platz_da.z).length() > 3.0
		var fe: FerretEntity = ferrets[i] as FerretEntity
		dt = dt_bild
		if halb:                                               # die Hälfte, die gerade nicht dran ist, läuft einfach weiter
			if (i + _frettchen_takt) % 2 != 0:
				if fe.schnitt() >= 0.0: schnitte[Vector2i(fe.harvest_tile)] = fe.schnitt()
				fn.position += _halbschritt[i]; continue
			fn.position = _voll_ort[i]; dt = dt_bild * 2.0
		if kam != null and not bild.has_point(kam.unproject_position(fn.global_position)):
			_halbschritt[i] = Vector3.ZERO
			if (i + _frettchen_takt) % 6 != 0:
				if fe.schnitt() >= 0.0: schnitte[Vector2i(fe.harvest_tile)] = fe.schnitt()
				continue
			dt = dt_bild * 6.0
		# pos ist jetzt Tile-Koordinaten (Floats)
		var ftx: int = clampi(int(fe.pos.x), 0, world_w - 1)
		var fty: int = clampi(int(fe.pos.y), 0, world_h - 1)
		var wp3: Vector3 = tile_to_world3d(ftx, fty)
		# Sub-Tile-Offset
		var sub_x: float = (fe.pos.x - float(ftx)) * TILE_SIZE
		var sub_z: float = (fe.pos.y - float(fty)) * TILE_SIZE
		var is_harvesting: bool = fe.work_state == "HARVESTING"
		var is_building: bool = fe.work_state == "BUILDING"
		var is_idle_at_work: bool = fe.work_state == "WORKING" or is_harvesting or is_building

		# Feature (v10.13): nachts legen sich Frettchen schlafen (siehe
		# FerretEntity._update_sleep()) - mit zugewiesenem Haus dort, sonst an
		# Ort und Stelle auf dem Boden. Das ferret.glb hat keine Liege-Pose,
		# daher wird das Modell stattdessen um 90° auf die Seite gekippt und
		# dicht auf den Boden gesetzt; ein sehr langsames Sinus-Wippen
		# deutet ruhiges Atmen an. Die Lauf-Animation wird dabei komplett
		# angehalten (eingefrorene Pose, siehe v10.12-Fix weiter unten).
		if fe.is_sleeping and not _ferret_has_clips(fn):
			var anim_s: AnimationPlayer = fn.get_meta("anim_player", null) as AnimationPlayer
			if anim_s != null and anim_s.is_playing():
				anim_s.stop(true)
			var breathe: float = sin(fe.sleep_anim_t * 1.1) * 0.015
			fn.rotation.x = 0.0
			fn.rotation.z = deg_to_rad(92.0)
			fn.position = Vector3(wp3.x + sub_x, wp3.y + FERRET_Y * 0.32 + breathe, wp3.z + sub_z)
			continue

		# Feature (v10.10/v10.11): das ferret.glb hat nur eine "Run"-Animation
		# (siehe Projektnotizen), keine eigene Ernte-/Arbeitsanimation. Als
		# Ersatz: die Lauf-Animation wird angehalten, sobald das Frettchen am
		# Gebäude/an der Quelle steht (kein Laufen auf der Stelle mehr), und
		# während des Erntens/Arbeitens wird stattdessen eine kleine,
		# prozedurale Pose simuliert - seit v10.11 je nach gesammelter
		# Ressource ein eigenes, passendes Bewegungsmuster (siehe
		# rendering/animations/): Pflücken (BERRIES), Axthieb (WOOD), Schöpfen
		# (WATER). Für STONE/IRON gibt es noch kein eigenes Modul, dafür
		# bleibt das generische Sinus-Wippen als Fallback erhalten.
		var bob_y: float = 0.0
		var rot_x: float = 0.0
		var rot_z: float = 0.0
		var ab_res: String = ""
		if fe.assigned_building != null:
			ab_res = (fe.assigned_building as BuildingEntity).collects_resource

		if is_harvesting:
			match ab_res:
				"BERRIES":
					var pose: Dictionary = BerryHarvestAnimation.compute(fe.harvest_anim_t, FerretEntity.HARVEST_DURATION)
					bob_y = pose.bob_y; rot_x = pose.rot_x; rot_z = pose.rot_z
				"WOOD":
					var pose2: Dictionary = TreeFellingAnimation.compute(fe.harvest_anim_t, FerretEntity.HARVEST_DURATION)
					bob_y = pose2.bob_y; rot_x = pose2.rot_x; rot_z = pose2.rot_z
				_:
					# STONE/IRON (noch kein eigenes Modul) - generisches Wippen
					bob_y = absf(sin(fe.harvest_anim_t * 6.0)) * 0.12
					rot_x = sin(fe.harvest_anim_t * 6.0) * 0.18
		elif fe.work_state == "WORKING" and ab_res == "WATER":
			var pose3: Dictionary = WaterCollectAnimation.compute(fe.work_anim_t, FerretEntity.HARVEST_DURATION)
			bob_y = pose3.bob_y; rot_x = pose3.rot_x; rot_z = pose3.rot_z
		elif is_building:
			# Feature (v10.13): kleines, schnelles Hammer-Wippen für
			# Bau-Frettchen, die gerade physisch an einer Baustelle stehen
			# (work_state == "BUILDING", siehe FerretEntity._update_builder_work()).
			bob_y = absf(sin(fe.work_anim_t * 7.0)) * 0.08
			rot_x = sin(fe.work_anim_t * 7.0) * 0.22

		var anim: AnimationPlayer = fn.get_meta("anim_player", null) as AnimationPlayer
		if anim != null and anim.has_animation("Idle"):
			# v15.6: echte Clips statt Hand-Posen (kein Wippen/Kippen mehr nötig)
			bob_y = 0.0; rot_x = 0.0; rot_z = 0.0
			_ferret_zeigen(fn, anim, fe, Vector3(wp3.x + sub_x, wp3.y, wp3.z + sub_z), is_idle_at_work, dt)
		elif anim != null:
			if is_idle_at_work:
				# Bug-Fix (v10.12): AnimationPlayer hat in Godot 4 keine
				# pause()/is_paused()-Methoden (Engine-Fehler "Nonexistent
				# function 'is_paused'"). stop(true) hält die Wiedergabe an
				# UND friert die aktuell animierte Pose ein (kein Zurücksetzen
				# auf die Standard-Pose) - das ist das Godot-4-Äquivalent zu
				# "pausieren" für AnimationPlayer.
				if anim.is_playing():
					anim.stop(true)
			else:
				if not anim.is_playing():
					anim.play(str(fn.get_meta("anim_name", "Run")))
					anim.speed_scale = float(fn.get_meta("anim_base_speed", 1.0))
		fn.rotation.x = rot_x
		fn.rotation.z = rot_z

		if not _ferret_has_clips(fn):
			fn.position = Vector3(wp3.x + sub_x, wp3.y + FERRET_Y + bob_y - fe.dig_depth * 1.1, wp3.z + sub_z)
			var dir: Vector2 = fe.target_pos - fe.pos
			if dir.length() > 0.05 and not is_idle_at_work:
				fn.rotation.y = atan2(dir.x, dir.y) + FERRET_ROT_OFFSET
		var weg: Vector3 = fn.position - _voll_ort[i]; _voll_ort[i] = fn.position
		_halbschritt[i] = weg * 0.5 if weg.length_squared() < 1.0 and dt < dt_bild * 5.0 else Vector3.ZERO      # weiter Sprung: Knoten zeigt ein anderes Frettchen
		if fe.schnitt() >= 0.0: schnitte[Vector2i(fe.harvest_tile)] = fe.schnitt()
		_update_mound(fn, fe, Vector3(wp3.x + sub_x, wp3.y, wp3.z + sub_z))

		# Feature (v11.9, Legendäre Frettchen): Accessoires + "Holy Glow" nur
		# neu aufbauen, wenn sich das Legendär-Set tatsächlich geändert hat
		# (Performance) - realistisch ändert sich das höchstens 1x pro
		# Frettchen-Leben (beim Legendär-Werden), NIE danach.
		# v16.25: dazu gehören auch Fellfarbe und Alltagskleidung (look_seed). Stirbt ein Frettchen,
		# rutschen die anderen in der Liste nach, der Schlüssel merkt das.
		var legend_key: String = str(fe.look_seed)
		if fe.is_legendary:
			legend_key += "," + ",".join(PackedStringArray(fe.legendary_accessories))
		if str(fn.get_meta("legend_key", "")) != legend_key:
			FerretLook.anziehen(fn, FerretLook.aus_zahl(fe.look_seed), fe.legendary_accessories if fe.is_legendary else [])
			_clear_holy_glow(fn)
			if fe.is_legendary: _attach_holy_glow(fn)
			fn.set_meta("legend_key", legend_key)
		if fe.is_legendary:
			var glow_light: OmniLight3D = fn.get_node_or_null("LegendaryFX/HolyGlowLight") as OmniLight3D
			if glow_light != null:
				# sanftes Pulsieren statt starrem Dauerlicht - "i" streut die
				# Phase zwischen mehreren legendären Frettchen.
				glow_light.light_energy = 1.0 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.0018 + float(i)))
	if _pflanzen != null:
		_pflanzen.schneiden(schnitte)
		if FarmSys.geaendert: FarmSys.geaendert = false; refresh_fields()      # gesät oder geerntet: sofort zeigen

## Entfernt Glow-Licht und -Kugel des LegendaryFX-Ankers. Kleidung und Accessoires räumt FerretLook.anziehen() selbst auf.
func _clear_holy_glow(fn: Node3D) -> void:
	var fx: Node3D = fn.get_node_or_null("LegendaryFX")
	if fx != null:
		for c in fx.get_children():
			fx.remove_child(c); c.queue_free()

## Feature (v11.9, Legendäre Frettchen): "Holy Glow" - ein warmes, goldenes
## Licht (OmniLight3D, in update_ferrets() sanft pulsierend) plus eine kleine
## additiv-transparente, unshaded Glorienschein-Kugel (kein HDR-Bloom im
## Projekt vorausgesetzt, daher eigenständig emissiv statt bloom-abhängig).
func _attach_holy_glow(fn: Node3D) -> void:
	var fx: Node3D = fn.get_node_or_null("LegendaryFX")
	if fx == null: return
	var light := OmniLight3D.new(); light.name = "HolyGlowLight"
	light.light_color = Color(1.0, 0.85, 0.35)
	light.light_energy = 1.1
	light.omni_range = 2.2
	light.position = Vector3(0, 0.25, 0)
	fx.add_child(light)

	var glow := MeshInstance3D.new(); glow.name = "HolyGlowSprite"
	var sm := SphereMesh.new(); sm.radius = 0.22; sm.height = 0.44
	glow.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1.0, 0.9, 0.5, 0.22)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.85, 0.4)
	gm.emission_energy_multiplier = 1.2
	glow.material_override = gm
	glow.position = Vector3(0, 0.22, 0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(glow)

## Feature (v11.9, Frettchen-Klick-Interaktion): da Frettchen keine
## Collision-Shapes haben (siehe FERRET_CLICK_RADIUS_PX weiter oben), wird
## für jedes sichtbare Frettchen-Node dessen 3D-Position auf den Bildschirm
## projiziert (Camera3D.unproject_position()) und der Pixel-Abstand zur
## Klick-Position gemessen - das nächste Frettchen innerhalb des Radius
## gilt als getroffen. Reihenfolge _ferret_nodes[i] <-> ferrets[i] gilt nur
## INNERHALB desselben update_ferrets()-Aufrufs (siehe dortiger Kommentar),
## daher muss "ferrets" hier exakt das Array sein, das zuletzt an
## update_ferrets() übergeben wurde (PopMgr.ferrets - siehe GameController).
func find_ferret_at_screen_pos(screen_pos: Vector2, camera: Camera3D, ferrets: Array) -> FerretEntity:
	if camera == null: return null
	var best: FerretEntity = null
	var best_d: float = FERRET_CLICK_RADIUS_PX
	for i in mini(_ferret_nodes.size(), ferrets.size()):
		var fn: Node3D = _ferret_nodes[i] as Node3D
		if fn == null or not fn.visible: continue
		var world_p: Vector3 = fn.global_position + Vector3(0, 0.3, 0)
		if camera.is_position_behind(world_p): continue
		var screen_p: Vector2 = camera.unproject_position(world_p)
		var d: float = screen_p.distance_to(screen_pos)
		if d < best_d:
			best_d = d; best = ferrets[i] as FerretEntity
	return best

## Schaltet Schatten für ein importiertes Modell (und alle Kind-Meshes) aus,
## da viele kleine Frettchen-Modelle sonst unnötig Rendering-Last erzeugen.
func _disable_shadows(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_disable_shadows(c)

## Feature (v14.4, Nutzerwunsch "Cosy-Interaktionen mit anderen Frettchen"):
## findet das nächstgelegene NPC-Frettchen zu einer 3D-Weltposition (nicht
## bildschirmprojektionsbasiert wie find_ferret_at_screen_pos() - das hier
## läuft unabhängig von der Kamera, damit das Frettchen-Ich auch von hinten/
## seitlich erkennt, wenn ein Kolonie-Frettchen nah genug zum Streicheln ist).
func find_nearest_ferret_3d(world_pos: Vector3, ferrets: Array, max_dist: float) -> FerretEntity:
	var best: FerretEntity = null
	var best_d: float = max_dist
	for i in mini(_ferret_nodes.size(), ferrets.size()):
		var fn: Node3D = _ferret_nodes[i] as Node3D
		if fn == null or not is_instance_valid(fn) or not fn.visible: continue
		var d: float = world_pos.distance_to(fn.global_position)
		if d < best_d:
			best_d = d; best = ferrets[i] as FerretEntity
	return best

func _clear_ferrets() -> void:
	for n in _ferret_nodes:
		if is_instance_valid(n): (n as Node).queue_free()
	_ferret_nodes.clear(); _voll_ort.clear(); _halbschritt.clear()
