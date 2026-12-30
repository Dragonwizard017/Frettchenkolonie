class_name Probe
extends RefCounted
## Probierwelt (v16.26): Jede Änderung am Spiel bringt eine Datei in res://probe/ mit, die von Probe erbt. Sie enthält den Changelog,
## die Testliste und baut eine kleine eigene Welt, in der man genau diese Änderung ausprobiert. Das Hauptmenü zeigt für jede Datei
## im Ordner einen Knopf. Vorlage: tools/probe_vorlage.gd, Regeln: AGENTS.md, Abschnitt "Probierwelt".

const ORDNER: String = "res://probe"
const RADIUS: int = 13                          # so weit um die Mitte ist der Boden eben und leer

static var aktiv: Probe = null                  # läuft gerade eine Probierwelt?

var id: String = ""                             # Dateiname
var gc: Node = null                             # GameController
var mitte: Vector2i = Vector2i.ZERO
var wasser_voll: bool = true                    # Wasser füllt sich von selbst, damit beim Testen niemand verdurstet (in welt() abschaltbar)
var orte: Dictionary = {}                       # Name -> BuildingEntity oder Vector2i (Kachel)

# ── Das füllt jede Änderung aus ─────────────────────────────────────────────

## Kurzer Name für Knopf und Fenster
func titel() -> String: return ""

## Changelog: was ist neu? Kurze, verständliche Sätze
func neues() -> Array: return []

## Testliste: {"text": was man tut und was passieren soll, "wo": Name aus orte (für den Knopf "Hin"), "frettchen": true = im Frettchen-Modus}
func liste() -> Array: return []

## Baut die Umgebung auf. Der Boden ist schon eben, Bauhof, Lager und Frettchenbaum stehen in der Mitte.
func welt() -> void: pass

# ── Helfer für welt() ───────────────────────────────────────────────────────

## Fertiges Gebäude, dx/dy = Kacheln ab der Mitte (ist dort besetzt, die nächste freie Kachel). ort = Name für "wo"
func baue(gebaeude: String, dx: int, dy: int, ort: String = "", arbeiter: int = 0) -> BuildingEntity:
	var p: Vector2i = mitte + Vector2i(dx, dy)
	if kachel(p.x, p.y).get("building") != null: p = gc.call("_find_free_tile_ring", p.x, p.y, gc.get("world"), 1, 6)
	var b: BuildingEntity = BuildingSys.build_free(gebaeude, p.x, p.y, gc.get("world"))
	if b == null:
		push_error("Probierwelt %s: %s lässt sich nicht bauen" % [id, gebaeude]); return null
	if ort != "": orte[ort] = b
	for i in arbeiter: b.assign_worker(frettchen())
	return b

func kachel(x: int, y: int) -> Dictionary: return ((gc.get("world") as Array)[x] as Array)[y] as Dictionary

## Neues Frettchen nahe der Mitte
func frettchen() -> FerretEntity:
	var f: FerretEntity = FerretEntity.create_random()
	f.pos = Vector2(mitte) + Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0)); f.target_pos = f.pos
	PopMgr.ferrets.append(f)
	return f

## Rohstoffe schenken, z. B. vorrat({"WOOD": 50})
func vorrat(mengen: Dictionary) -> void:
	for r in mengen:
		if r == "WATER": ResourceSys.water = float(mengen[r])
		elif r == "SCIENCE": ResourceSys.science = float(mengen[r])
		else: ResourceSys.force_add(str(r), float(mengen[r]))

## Vorkommen auf eine Kachel setzen: WOOD, STONE, BERRIES, IRON, COAL
func vorkommen(art: String, dx: int, dy: int, menge: float = 200.0) -> void:
	kachel(mitte.x + dx, mitte.y + dy)["resource_node"] = {"type": art, "amount": menge, "max_amount": menge, "regen_timer": 0.0, "depleted": false}

## Baustelle, auf der schon alles Material liegt. Ein großer Aufwand, damit sie beim Testen nicht von allein fertig wird
func baustelle(gebaeude: String, dx: int, dy: int, ort: String = "", aufwand: float = 400.0) -> BuildingEntity:
	var b: BuildingEntity = baue(gebaeude, dx, dy, ort)
	if b == null: return null
	b.is_under_construction = true; b.construction_progress = 0.0; b.construction_work_needed = aufwand
	for r in b.costs: b.delivered_resources[r] = float(b.costs[r])
	return b

var baustellen_voll: bool = false               # ist alles fertig gebaut, kommt eine neue belieferte Baustelle dazu
func nachschub() -> void:
	if not baustellen_voll: return
	for s in BuildingSys.get_construction_sites():
		if WorkRewards.zu_tun(s as BuildingEntity): return
	var b: BuildingEntity = baustelle("HOUSE", 9, 1)
	if b != null: (gc.get("renderer") as WorldRenderer3D).add_building(b)

## Eine Kachel stilles Wasser, etwas unter dem Boden (keine Quelle, sonst läuft der Teich über)
func wasser(dx: int, dy: int) -> void:
	var k: Dictionary = kachel(mitte.x + dx, mitte.y + dy)
	k["biome"] = "WATER"; k["height"] = float(k["height"]) - 1.0; k["water_level"] = 0.8; k["is_water_source"] = false; k["resource_node"] = null

## Boden um Stufen heben oder senken (1 Stufe = 1,2 m)
func hoehe(dx: int, dy: int, stufen: int) -> void:
	var k: Dictionary = kachel(mitte.x + dx, mitte.y + dy); k["height"] = float(k["height"]) + float(stufen)

## 0..1, 0.3 = Vormittag
func tageszeit(t: float) -> void: DayNight.time = DayNight.day_length * t

## Alle Epochen und Techniken bis zu dieser Stufe frei
func technik(bis_epoche: int, stufe: int = 7) -> void:
	TechTreeSys.unlocked_epochs = []
	for i in bis_epoche: TechTreeSys.unlocked_epochs.append("EPOCH_%d" % (i + 1))
	for s in TechTreeSys.SECTION_ORDER:
		for t in range(1, stufe + 1):
			var n: String = "%s_%d" % [s, t]
			if TechTreeSys.NODES.has(n) and not TechTreeSys.unlocked.has(n): TechTreeSys.unlocked.append(n)
	BuildingSys.baeume_angleichen()                          # der Frettchenbaum steht immer auf der Stufe der Epoche

# ── Ablauf (nicht überschreiben) ────────────────────────────────────────────

static func alle() -> Array:
	var aus: Array = []
	for d in ResourceLoader.list_directory(ORDNER):
		if not d.ends_with(".gd"): continue
		var s: GDScript = load(ORDNER + "/" + d) as GDScript
		if s == null or not s.can_instantiate(): continue
		var p: Probe = s.new() as Probe
		if p != null: p.id = d.get_basename(); aus.append(p)
	return aus

## Ladeschritte wie bei einer neuen Welt, dazwischen der Aufbau dieser Probe
func schritte(controller: Node) -> Array:
	gc = controller; orte = {}
	var s: Array = gc.call("new_game_steps", "SMALL", "probierwelt", "Probierwelt")
	s.insert(1, {"label": "Platz wird geebnet …", "weight": 1.0, "fn": _ebnen})
	s.insert(3, {"label": "Probierwelt wird aufgebaut …", "weight": 6.0, "fn": _aufbauen})
	s.append({"label": "Testliste wird geschrieben …", "weight": 1.0, "fn": func(): aktiv = self})
	return s

func _ebnen() -> void:
	var w: WorldGenerator = gc.get("world_gen") as WorldGenerator
	@warning_ignore("integer_division")
	mitte = Vector2i(w.w / 2, w.h / 2)
	for x in range(mitte.x - RADIUS, mitte.x + RADIUS + 1):
		for y in range(mitte.y - RADIUS, mitte.y + RADIUS + 1):
			var k: Dictionary = kachel(x, y)
			k["height"] = 2.0; k["biome"] = "PLAINS"; k["water_level"] = 0.0; k["is_water_source"] = false; k["resource_node"] = null

func _aufbauen() -> void:
	tageszeit(0.3)
	welt()
	GoalSys.catch_up()

## Kachel eines Ortes aus der Testliste, (-1, -1) = unbekannt
func kachel_von(ort: String) -> Vector2i:
	var o: Variant = orte.get(ort)
	if o is BuildingEntity: return Vector2i((o as BuildingEntity).tile_x, (o as BuildingEntity).tile_y)
	return o if o is Vector2i else Vector2i(-1, -1)

## Knopf "Hin": Kamera zum Ort, auf Wunsch gleich im Frettchen-Modus davor
func hin(punkt: Dictionary) -> void:
	var k: Vector2i = kachel_von(str(punkt.get("wo", "")))
	if k.x < 0: return
	var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D
	var ort: Vector3 = r.tile_to_world3d(k.x, k.y)
	gc.set("_cam_target", Vector3(ort.x, 0.0, ort.z)); gc.call("_apply_camera")
	if not bool(punkt.get("frettchen", false)): return
	var innen: InteriorManager = gc.get("innen") as InteriorManager
	var ziel: Variant = orte.get(str(punkt["wo"]))
	var b: BuildingEntity = ziel if ziel is BuildingEntity else null
	if b != null and innen != null and (InteriorData.AM_HAUS.has(b.aussehen) or (InteriorData.betretbar(b) and innen.hat_tuer(b))):
		innen.hinlaufen(b); return
	var frei: Vector2i = gc.call("_find_free_tile_ring", k.x, k.y, gc.get("world"), 1, 6)
	var p: PlayerController = gc.get("player") as PlayerController
	var von: Vector3 = r.tile_to_world3d(frei.x, frei.y)
	gc.set("_player_pos_valid", true); p.teleport_to(von, atan2(von.x - ort.x, von.z - ort.z))
	if not bool(gc.get("_fp_mode")): gc.call("_toggle_fp_mode")
