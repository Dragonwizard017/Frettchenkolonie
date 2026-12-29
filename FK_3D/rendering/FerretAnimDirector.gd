class_name FerretAnimDirector
extends RefCounted
## Wählt pro Frettchen den passenden Animations-Clip des ferret.glb (v15.6).
##
## Clips (tools/gen_bewegungen.py): Idle, Run, Carry (Korb im Maul), Balance_Wobble (geschwächt), Look, Groom, Eat, Jump_Joy, Dance, Sleep_LieDown, Sleep und die
## Arbeiten Chop, Mine, Hammer, Forge, Saw, Stir, Pick, Hoe, Mow, Sow, Shoot, Water, Plant, Pump, Shovel, Read, Sweep, Stack, Scout.
## Aus dem alten Modell: Death, Pet, Nod. Das Werkzeug dazu regelt FerretTools.
##
## Reine Entscheidungslogik ohne Szenen-Zugriff -> headless testbar (tools/AnimDirectorCheck).
## Prioritäten (oben gewinnt):
##   1. Schlafen        Sleep_LieDown (einmal) -> Sleep (Loop)
##   2. Reaktion        fe.react_clip bis fe.react_until (Streicheln: Pet / Jump_Joy, Geburt: Jump_Joy)
##   3. Arbeit          je nach Ressource bzw. Gebäude, nur wenn es wirklich etwas zu tun gibt
##   4. Freizeit        Männchen machen, putzen, knabbern, buddeln
##   5. Bewegung        Carry (trägt Ware) / Balance_Wobble (geschwächt) / Run
##   6. sonst           Idle
##
## Alte Modelle ohne diese Clips: Aufrufer prüft `AnimationPlayer.has_animation()` und fällt auf
## die prozeduralen Posen zurück.

const LIE_DOWN_TIME: float = 1.55         # Länge von Sleep_LieDown (1.6 s) knapp unterschritten
const WEAK_HEALTH: float = 35.0           # darunter: wackeliger Gang

## Welcher Arbeits-Clip passt zur gesammelten Ressource (draußen am Baum, Busch, Fels)?
const HARVEST_CLIPS: Dictionary = {"BERRIES": "Pick", "WOOD": "Chop", "STONE": "Mine", "IRON": "Mine"}
## Was am Gebäude getan wird. Mehrere Einträge: die Arbeiter teilen sich auf.
const ARBEIT: Dictionary = {
	"SAWMILL": ["Saw", "Stack"], "WORKSHOP": ["Forge", "Saw"], "WORKSHOP_ADV": ["Forge", "Saw"], "MACHINE_FACTORY": ["Forge", "Hammer"],
	"SMELTER": ["Shovel", "Forge"], "BLAST_FURNACE": ["Shovel", "Forge"], "DYNAMITE_WORKSHOP": ["Stir", "Stack"],
	"COAL_MINE": ["Mine", "Shovel"],
	"COOKHOUSE": ["Stir"], "TAVERN": ["Stir", "Sweep"], "BATHHOUSE": ["Pump", "Sweep"], "THEATER": ["Dance"], "GATHERING_PLACE": ["Dance"], "STATUE": ["Sweep"],
	"WELL": ["Pump"], "WATER_PUMP": ["Pump"], "WATER_TOWER": ["Pump"], "AQUEDUCT": ["Pump", "Hammer"], "RESERVOIR": ["Pump"], "IRRIGATION": ["Water"],
	"FARMHOUSE": ["Hoe", "Water"], "GARDEN": ["Water", "Hoe"], "GARDEN_ADV": ["Water", "Hoe"], "FORESTER": ["Plant"], "GRAVEYARD": ["Sweep"],
	"DAM": ["Hammer"], "DAM_ADV": ["Hammer"], "WATERWHEEL": ["Hammer"], "ENGINEERS_GUILD": ["Read"], "CONSTRUCTION_OFFICE": ["Read"],
	"TOWN_HALL": ["Read"], "RESEARCH_HUT": ["Read", "Stir"], "OBSERVATORY": ["Scout", "Read"], "EXPEDITION_CAMP": ["Scout", "Stack"], "HUNTER_HUT": ["Scout"],
	"DISTRICT_GATE": ["Scout"], "NURSERY": ["Sweep"], "STATION": ["Stack", "Sweep"], "DEPOT": ["Hammer"]}
## Diese Arbeiten schauen das Gebäude an, alle anderen stehen seitlich davor (dann sieht man sie im Profil).
const ZUM_GEBAEUDE: Array = ["Mine", "Hammer"]

## Bewegung am Arbeitsplatz, "" = gerade nichts zu tun.
static func arbeit(fe: FerretEntity) -> String:
	var b: BuildingEntity = fe.assigned_building as BuildingEntity if fe.assigned_building != null else null
	match fe.work_state:
		"HARVESTING", "TO_NODE":
			if FieldWork.AUFGABEN.has(fe.aufgabe): return str((FieldWork.AUFGABEN[fe.aufgabe] as Dictionary)["clip"])
			return str(HARVEST_CLIPS.get(b.collects_resource if b != null else "", "Mine"))
		"BUILDING", "TO_SITE":
			return ["Hammer", "Saw", "Hammer"][posmod(fe.look_seed, 3)]
		"WORKING", "TO_BUILDING", "RETURN":
			if b == null or b.is_under_construction: return ""
			if b.btype == "BUILDER" or (b.btype == "COLLECTOR" and b.collects_resource in FerretEntity.NODE_RESOURCE_TYPES and not ARBEIT.has(b.aussehen)): return ""   # wartet auf den nächsten Gang
			if fe.work_state == "WORKING" and (not b.is_active or (b.btype == "PROCESSOR" and b.needs_input) or b.is_local_storage_full()): return ""
			var l: Array = ARBEIT.get(b.aussehen, ["Stack"] if b.btype == "STORAGE" else ["Sweep"])
			return str(l[maxi(0, b.assigned_workers.find(fe)) % l.size()])
	return ""

## Ware, die ein Frettchen gerade sichtbar trägt ("" = nichts).
static func last(fe: FerretEntity) -> String:
	if fe.work_state == "RETURN" and fe.assigned_building != null:
		var b: BuildingEntity = fe.assigned_building as BuildingEntity
		return FieldWork.ware(fe, b) if FieldWork.hat(b) else b.collects_resource
	var res: String = ""; var viel: float = 0.5
	for k in fe.carry_inventory:
		if float(fe.carry_inventory[k]) > viel: viel = float(fe.carry_inventory[k]); res = str(k)
	return res

## prev_clip = zuletzt gespielter Clip, clip_elapsed = Sekunden seit dessen Start, moving = bewegt sich,
## now = Time.get_ticks_msec()/1000 (für Reaktionen), am_platz = steht schon an seinem Arbeitsplatz.
static func pick(fe: FerretEntity, moving: bool, prev_clip: String, clip_elapsed: float, now: float, am_platz: bool = true) -> String:
	# 1. Schlafen
	if fe.is_sleeping:
		if prev_clip == "Sleep": return "Sleep"
		if prev_clip == "Sleep_LieDown" and clip_elapsed >= LIE_DOWN_TIME: return "Sleep"
		return "Sleep_LieDown"
	# 2. Reaktionen (einmalige Clips)
	if fe.react_clip != "" and now < fe.react_until:
		return fe.react_clip
	# 3. Arbeit
	if am_platz and fe.work_state in ["HARVESTING", "BUILDING", "WORKING"]:
		var a: String = arbeit(fe)
		if a != "": return a
	# 4. Freizeit
	if fe.play_state == "REST": return fe.play_clip
	if fe.play_state == "DIG": return "Plant"
	# 5. Bewegung
	if moving:
		if last(fe) != "": return "Carry"
		if fe.health < WEAK_HEALTH: return "Balance_Wobble"
		return "Run"
	# 6. Stillstand
	return "Idle"

## Gibt an, ob dieser Clip nach Ablauf stehen bleibt (einmalig) - dann nicht neu starten.
static func is_one_shot(clip: String) -> bool:
	return clip in ["Sleep_LieDown", "Death", "Pet", "Jump_Joy", "Nod"]
