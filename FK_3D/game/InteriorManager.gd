class_name InteriorManager
extends Node3D
## Innenräume betreten und verlassen (v16.26). Hängt am GameController und kümmert sich um das nächste betretbare Gebäude:
## Eingang an einer freien Seite, Raum im Hintergrund laden, Tür öffnen, über die Schwelle führen (ohne Schnitt), Licht und Klang umstellen.

const LADEN_AB: float = 7.0                     # Meter bis zur Tür
const AUF_AB: float = 2.3
const RAUM_ORT: Vector3 = Vector3(0.0, -300.0, 0.0)
const SEITEN: Array = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
const BRUNNEN = preload("res://game/work/WellGame.gd")
const SCHWELLE: float = 0.985                   # Abstand der Schwelle von der Kachelmitte

signal gewechselt(drinnen: bool)

var gc: Node = null                             # GameController
var player: PlayerController = null
var drinnen: bool = false
var gebaeude: BuildingEntity = null             # Gebäude, dessen Raum gerade geladen ist
var portal: DoorPortal = null                   # zugehörige Tür
var raum: InteriorRoom = null
var _tueren: Dictionary = {}                    # Gebäude -> DoorPortal
var _laedt: String = ""
var _env_innen: Environment = null
var _anpassung: float = 1.0                     # 0..1 Augen gewöhnen sich ans andere Licht
var _env_misch: Environment = null
var _neu_t: float = 0.0
var _ton: AudioStreamPlayer = null

func _tuer_ton(auf: bool) -> void:
	_ton.stream = load("res://assets/sfx/world_door_open.wav" if auf else "res://assets/sfx/world_door_close.wav") as AudioStream
	_ton.volume_db = linear_to_db(maxf(0.0001, SoundSys.sfx_vol)); _ton.play()

func setup(controller: Node, p: PlayerController) -> void:
	add_to_group("innen")
	gc = controller; player = p
	add_to_group("innenraeume")
	process_priority = 200; process_physics_priority = 200     # nach dem Spieler
	player.camera.cull_mask = 0xFFFFF & ~InteriorRoom.EBENE
	for l in ["_sun_light", "_fill_light"]:                       # die Sonne scheint nicht durch die Wände
		var d: Light3D = gc.get(l) as Light3D
		if d != null: d.light_cull_mask = 0xFFFFF & ~InteriorRoom.EBENE
	_ton = AudioStreamPlayer.new(); add_child(_ton)

func _welt_env() -> Environment:
	return gc.get("_world_env") as Environment

# ── Eingänge ────────────────────────────────────────────────────────────────

## Seite, an der die Tür steht: möglichst vorn, nicht zugebaut, nicht am Wasser, Boden gleich hoch oder eine Stufe tiefer (Treppe).
func freie_seite(b: BuildingEntity) -> Vector2i:
	var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D
	var world: Array = gc.get("world")
	var h0: float = r.tile_to_world3d(b.tile_x, b.tile_y).y
	var best: Vector2i = Vector2i.ZERO; var best_w: float = 1e9
	for i in SEITEN.size():
		var s: Vector2i = SEITEN[i]; var x: int = b.tile_x + s.x; var y: int = b.tile_y + s.y
		if x < 0 or y < 0 or x >= r.world_w or y >= r.world_h: continue
		var k: Dictionary = (world[x] as Array)[y] as Dictionary
		if k.get("building") != null or str(k.get("biome", "")) == "WATER": continue
		var dh: float = r.tile_to_world3d(x, y).y - h0
		if dh > 0.1 or dh < -WorldRenderer3D.HEIGHT_SCALE - 0.1: continue
		var w: float = absf(dh) * 10.0 + float(i) * 0.5
		if k.get("resource_node") != null: w += 3.0
		if w < best_w: best_w = w; best = s
	return best

## Stellt Türen auf bzw. weg. Läuft alle halbe Sekunde, Kosten: eine Liste durchgehen.
func tueren_pruefen() -> void:
	var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D
	if r == null or (gc.get("world") as Array).size() != r.world_w: return      # mitten im Laden: Karte und Häuser passen noch nicht zusammen
	var da: Dictionary = {}
	for e in BuildingSys.buildings:
		var b: BuildingEntity = e as BuildingEntity
		if not InteriorData.betretbar(b): continue
		var s: Vector2i = freie_seite(b)
		if s == Vector2i.ZERO and not _tueren.has(b): continue
		da[b] = true
		if b == gebaeude: _haus_ebene(DoorPortal.EBENE_TUER)        # nach einem Ausbau steht dort ein neues Modell
		if b == gebaeude and _tueren.has(b): continue              # Tür in Benutzung bleibt, wo sie ist
		var p: DoorPortal = _tueren.get(b)
		if p != null and (p.art != _tuer_art(b) or p.stufe != _tuer_stufe(b)): p.queue_free(); p = null         # umgebaut: anderer Vorbau
		if p == null:
			p = DoorPortal.new(); p.art = _tuer_art(b); p.stufe = _tuer_stufe(b); p.name = "Tuer_%d_%d" % [b.tile_x, b.tile_y]; add_child(p); _tueren[b] = p
		if s == Vector2i.ZERO: continue
		var o: Vector3 = (gc.get("renderer") as WorldRenderer3D).tile_to_world3d(b.tile_x, b.tile_y)
		p.treppe((gc.get("renderer") as WorldRenderer3D).tile_to_world3d(b.tile_x + s.x, b.tile_y + s.y).y < o.y - 0.1)
		(gc.get("renderer") as WorldRenderer3D).tuer_seiten[Vector2i(b.tile_x, b.tile_y)] = s
		p.transform = Transform3D(Basis(Vector3.UP, atan2(float(s.x), float(s.y))), o + Vector3(s.x, 0.0, s.y) * _vorstand(b, s))
	for b2 in _tueren.keys():
		if da.has(b2): continue
		if b2 == gebaeude: _raum_schliessen()
		(gc.get("renderer") as WorldRenderer3D).tuer_seiten.erase(Vector2i((b2 as BuildingEntity).tile_x, (b2 as BuildingEntity).tile_y))
		(_tueren[b2] as Node).queue_free(); _tueren.erase(b2)

## Abstand der Schwelle von der Kachelmitte: so weit vorn, dass kein Sockel oder Stapel des Gebäudes in die Öffnung ragt.
func _vorstand(b: BuildingEntity, s: Vector2i) -> float:
	var haus: Node3D = ((gc.get("renderer") as WorldRenderer3D).get("_building_nodes") as Dictionary).get("%d,%d" % [b.tile_x, b.tile_y]) as Node3D
	if haus == null: return SCHWELLE
	var key: String = "%s|%d|%s" % [b.id, b.level, s]
	if _vor.has(key): return _vor[key]
	_vor[key] = vorstand_von(haus, Transform3D(Basis(Vector3.UP, atan2(float(s.x), float(s.y))), (gc.get("renderer") as WorldRenderer3D).tile_to_world3d(b.tile_x, b.tile_y)))
	return _vor[key]
var _vor: Dictionary = {}

## Vorbau im Stil der Stufe, passend zum Haus (rendering/StufenModelle.gd). 2 = wie gebaut
static func _tuer_stufe(b: BuildingEntity) -> int: return b.level if b.btype != "TOWN_HALL" and StufenModelle.gibt_es(b.id, b.level) else 2
static func _tuer_art(b: BuildingEntity) -> String: return "BAUM" if b.btype == "TOWN_HALL" else b.aussehen

## Der Platz um den Frettchenbaum und das Gerüst gehören nicht zur Wand, an der die Tür sitzt.
static func _ist_platz(n: Node, haus: Node) -> bool:
	while n != null and n != haus:
		if str(n.name).begins_with("Platz_") or str(n.name).begins_with("Ring") or str(n.name).ends_with("_Zug") or str(n.name).begins_with("Stufe") or str(n.name).begins_with("baum_geruest"): return true
		n = n.get_parent()
	return false

static func vorstand_von(haus: Node3D, mitte: Transform3D) -> float:
	var weit: float = SCHWELLE; var in_tuer: Transform3D = mitte.affine_inverse()
	for m in haus.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		if _ist_platz(mi, haus): continue
		if mi.mesh == null: continue
		var t: Transform3D = in_tuer * mi.global_transform
		var f: PackedVector3Array = mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var k: AABB = AABB(t * f[i], Vector3.ZERO).expand(t * f[i + 1]).expand(t * f[i + 2])
			if k.position.x < 0.32 and k.end.x > -0.32 and k.position.y < 0.66 and k.end.y > -0.05: weit = maxf(weit, k.end.z + DoorPortal.TIEFE + 0.01)
	return minf(weit, 1.3)

func leeren() -> void:
	abbrechen(true)
	_raum_schliessen()
	for b in _tueren: (_tueren[b] as Node).queue_free()
	_tueren.clear()
	var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D
	if r != null: r.tuer_seiten.clear()

# ── Ablauf ──────────────────────────────────────────────────────────────────

func _physics_process(_dt: float) -> void:
	if player == null or portal == null or raum == null or not bool(gc.get("_fp_mode")) or player.is_riding(): return
	_schwelle()

var _warm: bool = false                          # sind alle Gegenstände der Minispiele geladen?
func _exit_tree() -> void: WorkGame.kits_weg()

func _process(dt: float) -> void:
	if player == null: return
	if not _warm: _warm = WorkGame.vorwaermen()
	_klang_pruefen(dt)
	if spiel != null: _arbeiten(dt)
	_orte(dt)
	_neu_t -= dt
	if _neu_t <= 0.0:
		_neu_t = 0.5; tueren_pruefen()
	if not bool(gc.get("_fp_mode")):
		# Kolonie-Ansicht: das Frettchen darf drinnen bleiben, draußen ist aber alles wie immer
		if portal != null: portal._durchblick(false)
		_aussen_an(true)
		var wa: WorldAudio = gc.get("_world_audio") as WorldAudio
		if wa != null: wa.draussen = 1.0
		return
	if player.is_riding():
		# Der Zug fährt mitten durch den Bahnhof: Ohne diese Sperre landet man dabei in dessen Innenraum
		if gebaeude != null: _raum_schliessen()
		return
	if not drinnen: _naechste_tuer()
	_laden_pruefen()
	var d: float = _abstand()
	if portal != null and raum != null:
		var auf: bool = d < AUF_AB * (DoorPortal.MASS * 0.75 if drinnen else 1.0)
		if auf and portal.offen <= 0.0: _tuer_ton(true)
		var vorher: float = portal.offen
		portal.bewegen(auf, dt)
		if vorher > 0.0 and portal.offen <= 0.0: _tuer_ton(false)
	_ducken(d)
	_licht(dt)
	if ausguck: _ausguck_schritt(dt); return
	if portal != null and raum != null:
		portal.zeichnen(player.camera, drinnen, _welt_env(), _env_innen)

func _abstand() -> float:
	if portal == null: return 1e9
	var t: Transform3D = raum.global_transform if drinnen else portal.global_transform
	return t.origin.distance_to(player.global_position)

func _naechste_tuer() -> void:
	var best: BuildingEntity = null; var best_d: float = LADEN_AB
	for b in _tueren:
		var q: Vector3 = (_tueren[b] as DoorPortal).global_transform.affine_inverse() * player.global_position
		var d: float = q.length() + absf(q.x) * 0.4 + (1.5 if q.z < -0.15 else 0.0)      # die Tür, vor der man steht, nicht die des Nachbarn um die Ecke
		if b == gebaeude: d -= 0.6                                    # nicht zwischen zwei Türen hin und her springen
		if d < best_d: best_d = d; best = b
	if best == gebaeude: return
	_raum_schliessen()
	if best == null: return
	gebaeude = best; portal = _tueren[best]
	_laedt = InteriorData.pfad(best.aussehen)
	ResourceLoader.load_threaded_request(_laedt)

func _laden_pruefen() -> void:
	if _laedt == "" or raum != null: return
	match ResourceLoader.load_threaded_get_status(_laedt):
		ResourceLoader.THREAD_LOAD_LOADED:
			var s: PackedScene = ResourceLoader.load_threaded_get(_laedt) as PackedScene
			_laedt = ""; _raum_oeffnen(s)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_warning("Innenraum fehlt: " + _laedt); _laedt = ""

func _raum_oeffnen(s: PackedScene) -> void:
	raum = InteriorRoom.bauen(s, gebaeude)
	add_child(raum); raum.global_position = RAUM_ORT
	portal.verbinden(raum)
	_haus_ebene(DoorPortal.EBENE_TUER)
	_env_innen = InteriorRoom.umgebung(_welt_env())

func _raum_schliessen() -> void:
	if spiel != null and _feld == null: abbrechen(true)
	_orte_ende()
	if drinnen: _hinausstellen()
	_haus_ebene(1)
	if portal != null: portal.trennen()
	if raum != null: raum.queue_free()
	raum = null; portal = null; gebaeude = null
	if _laedt != "":
		ResourceLoader.load_threaded_get(_laedt); _laedt = ""      # angefangenes Laden zu Ende führen
	if player != null: player.duck = 1.0
	_aussen_an(true)

## Das Gebäude selbst darf den Blick aus der Tür nicht verdecken (nur die Durchblick-Kamera blendet diese Ebene aus).
func _haus_ebene(ebene: int) -> void:
	if gebaeude == null: return
	var n: Node = ((gc.get("renderer") as WorldRenderer3D).get("_building_nodes") as Dictionary).get("%d,%d" % [gebaeude.tile_x, gebaeude.tile_y])
	if n != null and is_instance_valid(n): DoorPortal._nur_ebene(n, ebene)

## Vor der Tür schrumpfen Blickhöhe und Schritte bis auf 1 / MASS. Drinnen ist das Frettchen wieder normal groß.
func _ducken(d: float) -> void:
	if drinnen or portal == null or raum == null:
		player.duck = move_toward(player.duck, 1.0, get_process_delta_time() * 3.0) if not drinnen else 1.0
		return
	var l: Vector3 = portal.global_transform.affine_inverse() * player.global_position
	var q: float = smoothstep(0.35, 1.7, d) if l.z > -0.1 else 1.0
	player.duck = lerpf(1.0 / DoorPortal.MASS, 1.0, q)

## Läuft das Auge durch die Öffnung, wird der Spieler auf die andere Seite gesetzt. Bild, Blick und Tempo passen genau.
var _z_vorher: float = 1.0
func _schwelle() -> void:
	var t: Transform3D = raum.global_transform if drinnen else portal.global_transform
	var s: float = DoorPortal.MASS if drinnen else 1.0
	var l: Vector3 = t.affine_inverse() * player.camera.global_position / s
	var fuss: Vector3 = t.affine_inverse() * player.global_position
	if not drinnen:
		# In der Türöffnung darf man durch die Gebäudewand, mit leichter Führung zur Mitte
		var frei: bool = portal.offen > 0.5 and l.z < 0.9 and l.z > -0.2 and absf(l.x) < DoorPortal.R * 1.25 and absf(fuss.y) < 0.8
		player.gebaeude_durchlassen(frei)
	if drinnen and (fuss.z > 1.0 or fuss.y < -2.0):                  # neben den Raum geraten: dort ist kein Boden
		_hinausstellen(); return
	var davor: bool = absf(l.x) < DoorPortal.R * 1.6 and absf(fuss.y) < 0.8 * s      # nur in der Öffnung, nicht irgendwo neben dem Haus auf gleicher Höhe
	if davor and portal.offen > 0.3 and absf(l.z) < 0.35:
		_fuehren(t, l.x * s, s)
		l = t.affine_inverse() * player.camera.global_position / s
	var z: float = -l.z if drinnen else l.z                          # > 0 = noch auf dieser Seite
	var durch: bool = _z_vorher > 0.0 and z <= 0.0 and davor and absf(l.x) < DoorPortal.R * 1.4 and portal.offen > 0.3
	_z_vorher = z
	if durch: _wechseln(not drinnen)

func _fuehren(t: Transform3D, x: float, s: float) -> void:
	var grenze: float = 0.10 * s
	if absf(x) > grenze: player.global_position -= t.basis.x.normalized() * (x - signf(x) * grenze)

func _wechseln(hinein: bool) -> void:
	var m: Transform3D = portal.hinein() if hinein else portal.hinaus()
	var s: float = DoorPortal.MASS if hinein else 1.0 / DoorPortal.MASS
	var auge: Vector3 = m * player.camera.global_position
	var dreh: float = m.basis.orthonormalized().get_euler().y
	drinnen = hinein; player.drinnen = hinein
	player.duck = 1.0 if hinein else 1.0 / DoorPortal.MASS
	player.rotation.y += dreh
	player.velocity = m.basis.orthonormalized() * player.velocity * s
	player.global_position += auge - player.camera.global_position
	player.gebaeude_durchlassen(false)
	_z_vorher = 0.001
	_anpassung = 0.0
	_sicht_umstellen()
	gewechselt.emit(hinein)

func _sicht_umstellen() -> void:
	player.camera.cull_mask = InteriorRoom.EBENE | DoorPortal.EBENE_FLAECHE if drinnen else 0xFFFFF & ~InteriorRoom.EBENE
	player.camera.environment = _env_innen if drinnen else null

## Ohne Durchlaufen nach draußen vor die Tür (Gebäude verkauft, neue Welt, Laden).
func _hinausstellen() -> void:
	_orte_ende()
	drinnen = false; player.drinnen = false; player.duck = 1.0
	player.global_position = vor_der_tuer(); player.velocity = Vector3.ZERO
	_sicht_umstellen(); gewechselt.emit(false)

## Ort vor der Tür: dorthin wird gespeichert, solange man drinnen ist.
func vor_der_tuer() -> Vector3:
	if portal == null: return player.global_position
	return portal.global_transform * Vector3(0.0, 0.25, 1.1)

func hat_tuer(b: BuildingEntity) -> bool:
	return _tueren.has(b) or freie_seite(b) != Vector2i.ZERO

## Aus der Kolonie-Ansicht: das eigene Frettchen vor die Tür stellen und in den Frettchen-Modus wechseln.
func hinlaufen(b: BuildingEntity) -> void:
	if spiel != null or RailSys.riding != null: return
	if b != null and InteriorData.AM_HAUS.has(b.aussehen) and not b.is_under_construction:
		if drinnen: _hinausstellen()
		var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D; var mitte: Vector3 = r.tile_to_world3d(b.tile_x, b.tile_y)
		var s: Vector2i = freie_seite(b)
		if s == Vector2i.ZERO: s = Vector2i(0, 1)
		GameState.building_deselected.emit(); gc.set("_player_pos_valid", true)
		player.teleport_to(Vector3(mitte.x + s.x * 1.6, r.tile_to_world3d(b.tile_x + s.x, b.tile_y + s.y).y, mitte.z + s.y * 1.6), atan2(float(s.x), float(s.y)))
		player.global_position.y -= 1.0
		if not bool(gc.get("_fp_mode")): gc.call("_toggle_fp_mode")
		return
	if not InteriorData.betretbar(b): return
	tueren_pruefen()
	if not _tueren.has(b): return
	if drinnen: _hinausstellen()
	var t: DoorPortal = _tueren[b]
	GameState.building_deselected.emit()
	gc.set("_player_pos_valid", true)
	player.teleport_to(t.global_transform * Vector3(0.0, -1.2 if t._treppe != null else 0.0, 2.3), t.rotation.y)
	player.global_position.y -= 1.0
	if not bool(gc.get("_fp_mode")): gc.call("_toggle_fp_mode")

# ── Orte im Frettchenbaum: Aufzug, Kartentisch, Modellbahn, Fernrohr, Chronik ──

const ORT_SATZ: Dictionary = {"AUFZUG": "[E] 🛗 Aufzug: Etage wählen", "KARTE": "[E] 🧭 Kartentisch: Karte öffnen und hinspringen",
	"BAHN": "[E] 🚂 Modellbahn: pfeifen und schneller fahren", "AUSSICHT": "[E] 🔭 Fernrohr: über die Kolonie schauen", "CHRONIK": "[E] 📖 Chronik der Kolonie lesen"}
const AUSGUCK_SATZ: String = "Umsehen: Maus oder wischen  ·  Fernrohr: Mausrad oder ⬆ ⬇  ·  [E] zurück"
var ausguck: bool = false                       # Blick durch das Fernrohr über die echte Kolonie
var _guck: Vector2 = Vector2.ZERO               # Drehung und Neigung
var _guck_fov: float = 60.0
var _fenster: Control = null                    # offenes Fenster (Karte, Chronik, Aufzug): solange steht das Frettchen, die Maus ist frei
var _aufzug: AufzugPanel = null
var _chronik: ChronikPanel = null

func ziel_ort() -> String:
	if not drinnen or raum == null or spiel != null or _fenster != null or raum.faehrt(): return ""
	return raum.ort_bei(raum.to_local(player.global_position))

func _ort_benutzen(ort: String) -> bool:
	match ort:
		"AUFZUG":
			if _aufzug == null: _aufzug = AufzugPanel.new(); _aufzug.gewaehlt.connect(_aufzug_los); _ui().add_child(_aufzug)
			_aufzug.zeigen((raum as BaumRaum).etagen, (raum as BaumRaum).jetzt); _fenster_auf(_aufzug)
		"KARTE":
			var k: Control = _ui().get_node_or_null("WorldMapPanel") as Control
			if k == null: return false
			k.call("open"); _fenster_auf(k)
		"CHRONIK":
			if _chronik == null: _chronik = ChronikPanel.new(); _ui().add_child(_chronik)
			_chronik.zeigen(); _fenster_auf(_chronik)
		"BAHN": (raum as BaumRaum).bahn.schneller(); _klang("dook", 1.7)
		"AUSSICHT": _ausguck_an()
		_: return false
	return true

func _ui() -> Node:
	var ui: Node = gc.get_node_or_null("GameUI/UIRoot")
	return ui if ui != null else self

func fenster_offen() -> bool: return _fenster != null

func _fenster_auf(c: Control) -> void:
	_fenster = c; player.movement_enabled = false; player.velocity = Vector3.ZERO; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _orte(_dt: float) -> void:
	if drinnen and raum is BaumRaum: AchievementSys.report_player_etage((raum as BaumRaum).jetzt)
	if _fenster == null or _fenster.visible: return
	_fenster = null
	if bool(gc.get("_fp_mode")):
		if not GameState.is_playing(): return
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; player.movement_enabled = raum == null or not raum.faehrt()

func _aufzug_los(etage: int) -> void:
	if raum == null or not raum is BaumRaum: return
	var b: BaumRaum = raum as BaumRaum
	b.fahren(player, etage); _tuer_ton(false)
	if not b.angekommen.is_connected(_aufzug_da): b.angekommen.connect(_aufzug_da)

func _aufzug_da() -> void:
	_tuer_ton(true); player.movement_enabled = bool(gc.get("_fp_mode")) and _fenster == null

## Alles beenden, was den Spieler festhält (Baum verlassen, neue Welt, Laden)
func _orte_ende() -> void:
	if ausguck: _ausguck_ende()
	if _fenster != null: _fenster.hide(); _orte(0.0)
	if raum != null and raum.faehrt(): player.movement_enabled = bool(gc.get("_fp_mode"))

func _ausguck_an() -> void:
	ausguck = true; _guck = Vector2(player.rotation.y, -0.35); _guck_fov = 60.0
	player.movement_enabled = false; player.velocity = Vector3.ZERO
	player.camera.cull_mask = 0xFFFFF & ~InteriorRoom.EBENE; player.camera.environment = null

func _ausguck_schritt(dt: float) -> void:
	_aussen_an(true)
	_guck_fov = clampf(_guck_fov - Input.get_axis("move_down", "move_up") * dt * 35.0, 12.0, 70.0)
	_guck.x -= Input.get_axis("move_left", "move_right") * dt * 1.4 * _guck_fov / 60.0
	var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D
	var o: Vector3 = r.tile_to_world3d(gebaeude.tile_x, gebaeude.tile_y) + Vector3.UP * (float(WorldRenderer3D.BAUM_HOEHE[4]) + 1.6)
	player.camera.fov = _guck_fov
	player.camera.global_transform = Transform3D(Basis.from_euler(Vector3(_guck.y, _guck.x, 0.0)), o)

func _ausguck_ende() -> void:
	ausguck = false; player.camera.fov = PlayerController.FOV
	player.camera.transform = Transform3D(Basis(Vector3.RIGHT, player._pitch), Vector3(0.0, PlayerController.EYE_HEIGHT * player.duck, 0.0))
	_sicht_umstellen(); player.movement_enabled = bool(gc.get("_fp_mode"))

## Maus, Finger und Tasten am offenen Fenster oder am Fernrohr. true = verbraucht.
func _ort_eingabe(e: InputEvent) -> bool:
	if _fenster != null:
		var t: InputEventKey = e as InputEventKey
		if t != null and t.pressed and not t.echo:
			if t.keycode in [KEY_ESCAPE, KEY_E]: _fenster.hide()
			elif _fenster == _aufzug and t.keycode >= KEY_1 and t.keycode <= KEY_5: _aufzug.waehlen(t.keycode - KEY_1 + 1)
		return true
	if not ausguck: return raum != null and raum.faehrt() and drinnen and not e is InputEventMouse
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: return true
	var zug := Vector2.ZERO
	if e is InputEventMouseMotion: zug = (e as InputEventMouseMotion).relative
	elif e is InputEventScreenDrag: zug = (e as InputEventScreenDrag).relative * 1.6
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		match (e as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP: _guck_fov = maxf(12.0, _guck_fov - 5.0)
			MOUSE_BUTTON_WHEEL_DOWN: _guck_fov = minf(70.0, _guck_fov + 5.0)
	elif e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo and (e as InputEventKey).keycode in [KEY_E, KEY_ESCAPE, KEY_SPACE]: _ausguck_ende()
	_guck -= zug * 0.0028 * _guck_fov / 60.0
	_guck.y = clampf(_guck.y, -1.35, 0.6)
	return true

# ── Arbeiten ────────────────────────────────────────────────────────────────

const REICHWEITE: float = 1.75                  # so nah muss man am Arbeitsplatz stehen
signal fertig_gearbeitet(ware: String, menge: float, guete: float)
signal vorkommen_leer()

var spiel: WorkGame = null
var ware: String = ""
var _hud: WorkHud = null
var _lehrer: WorkLehrer = null                  # Tafel mit bewegtem Bild: was die Hand tut
var _vormacher: Vormacher = null                # das Spiel macht sich gerade selbst vor, null = der Spieler ist dran
var _auge: Vector3 = Vector3.ZERO
var _platz: float = 0.0                         # 1 = Kamera rückt zur Seite, damit die Tafel nichts verdeckt
var _anlauf: float = 0.0                        # kurze Pause zwischen Vormachen und eigener Runde
var _zeiger: Vector2 = Vector2.ZERO
var _druck: bool = false
var _gleiten: float = 0.0                       # 0 = Spielerblick, 1 = Blick auf die Arbeit
var _nachlauf: float = 0.0                      # Ergebnis kurz stehen lassen
var _grenze: float = 0.0
var _blick: Transform3D = Transform3D()         # Blick auf die Arbeit, folgt dem Spiel weich
var _toene: Array = []
# Draußen an Baum, Fels, Busch, Ufer oder Baustelle: dieselben Spiele direkt vor dem Frettchen
var _feld: Node3D = null                        # Arbeitsplatz unter freiem Himmel, null = im Gebäude
var _knoten: Dictionary = {}                    # Vorkommen der Kachel, leer = Wasser oder Baustelle
var _bau: BuildingEntity = null
var _ziel: Vector2i = Vector2i(-1, -1)          # Kachel, an der draußen gearbeitet wird
var _haus: BuildingEntity = null                # Spiel am echten Gebäude (Brunnen)
var _versteckt: Node3D = null                   # Teil des Gebäudes, das solange das Spiel zeigt

func arbeitet() -> bool: return spiel != null

## Ware am nächsten Arbeitsplatz in Reichweite, "" = keiner
func ziel_ware() -> String:
	if not drinnen or raum == null or spiel != null or GameState.nur_zuschauer(): return ""
	var best: String = ""; var best_d: float = REICHWEITE
	for w in InteriorData.WAREN.get(gebaeude.aussehen, []):
		var a: Transform3D = raum.global_transform * (raum.anker.get("Arbeit_" + str(w), Transform3D()) as Transform3D)
		var k: Transform3D = raum.global_transform * (raum.anker.get("Kamera_" + str(w), Transform3D()) as Transform3D)
		if absf(a.origin.y - 0.6 - player.global_position.y) > 2.2: continue      # andere Etage
		var p: Vector2 = Vector2(player.global_position.x, player.global_position.z)
		var d: float = minf(p.distance_to(Vector2(a.origin.x, a.origin.z)), p.distance_to(Vector2(k.origin.x, k.origin.z)))
		if d < best_d: best_d = d; best = str(w)
	return best

## Hinweis unterm Fadenkreuz
func hinweis() -> String:
	if ausguck: return AUSGUCK_SATZ
	var w: String = ziel_ware()
	if w == "": return ORT_SATZ.get(ziel_ort(), "")
	var m: Dictionary = WorkRewards.moeglich(gebaeude, w)
	var icon: String = WorkRewards.zeichen(w)
	if not (m["fehlt"] as Array).is_empty(): return "%s %s: Es fehlt %s" % [icon, _titel(w), " und ".join(m["fehlt"])]
	var kosten: PackedStringArray = []
	var k: Dictionary = WorkRewards.kosten(w, float(m["menge"]))
	for r in k: kosten.append("%d %s" % [maxi(1, roundi(float(k[r]))), BuildingData.res_name(str(r))])
	return "[E] %s %s: bis zu %d %s%s" % [icon, _titel(w), roundi(float(m["menge"])), WorkRewards.name_von(w),
		_wofuer(w) if kosten.is_empty() else " (braucht bis zu %s)" % " und ".join(kosten)]

## Beim Mitbauen: wohin geht die Arbeit?
func _wofuer(w: String) -> String:
	if WorkRewards.ist_laune(w): return " für alle Frettchen, dazu Feststimmung (alle arbeiten schneller)"
	if w == "SEED": return " im Umkreis der Försterei"
	w = WorkRewards._echt(w)
	if w == "PACK": return " aus den Betrieben ins Lager" if WorkRewards.abzuholen(gebaeude.colony_id) >= 1.0 else ", die beim Aufräumen auftauchen"
	if w != "BUILD": return ""
	var s: BuildingEntity = WorkRewards.baustelle(gebaeude)
	if s == null: return " als Fertigteile für die nächste Baustelle"
	return " für die Baustelle %s%s" % [s.name, "" if s.is_fully_supplied() else " (Material fehlt noch)"]

func _titel(w: String) -> String:
	var f: int = _fassung(w)                                             # mit [G] kann das eine ältere sein als die der Ausbaustufe
	if not FASSUNG_TITEL.has([w, f]): var g: WorkGame = WorkGame.neu(w, f); FASSUNG_TITEL[[w, f]] = g.titel(); g.free()
	return str(FASSUNG_TITEL[[w, f]])
static var FASSUNG_TITEL: Dictionary = {}
static var gewaehlt: Dictionary = {}            # Ware -> Fassung, die der Spieler mit [G] gewählt hat (gilt bis zum Beenden)

func _stufe() -> int:
	var b: BuildingEntity = _haus if _haus != null else (gebaeude if _feld == null else null)
	return b.level if b != null else 1

## Neueste Fassung, die es auf dieser Ausbaustufe gibt, oder die gewählte ältere. Der Ertrag ist derselbe.
func _fassung(w: String) -> int:
	var a: Array = WorkGame.auswahl(w, _stufe()); var g: int = int(gewaehlt.get(w, 0))
	return g if g in a else int(a[0])

func andere_fassung() -> bool: return spiel != null and WorkGame.auswahl(ware, _stufe()).size() > 1

func _fassung_wechseln() -> void:
	var a: Array = WorkGame.auswahl(ware, _stufe())
	if a.size() < 2: return
	gewaehlt[ware] = a[(a.find(spiel.fassung) + 1) % a.size()]
	if gewaehlt[ware] == a[0]: gewaehlt.erase(ware)                      # die neueste gilt auch nach dem nächsten Ausbau
	_von_vorn(false)
	if Vormacher.noetig(spiel.merkname()): _von_vorn(true)

func arbeit_starten() -> bool:
	if ausguck: _ausguck_ende(); return false
	var w: String = ziel_ware()
	if w == "": return _ort_benutzen(ziel_ort())
	var m: Dictionary = WorkRewards.moeglich(gebaeude, w)
	if not (m["fehlt"] as Array).is_empty():
		GameState.notify("Dafür fehlt %s" % " und ".join(m["fehlt"]), Color(0.8, 0.6, 0.2)); return false
	if not GameState.dev_unlimited_storage and WorkRewards.platz(gebaeude, w) < 1.0:
		GameState.notify(_voll_text(w), Color(0.8, 0.6, 0.2)); return false
	spiel = WorkGame.neu(w, _fassung(w)); raum.add_child(spiel)
	spiel.transform = raum.anker["Arbeit_" + w]
	var auge: Vector3 = spiel.transform.affine_inverse() * (raum.anker["Kamera_" + w] as Transform3D).origin
	_beginnen(w, float(m["menge"]), auge)
	return true

static func _voll_text(w: String) -> String:
	return "Der Wasserspeicher ist voll" if WorkRewards._echt(w) in ["WATER", "PUMP"] else "Das Lager ist voll"

func _beginnen(w: String, grenze: float, auge: Vector3) -> void:
	ware = w; _grenze = grenze; _auge = auge; _anlauf = 0.0
	var zeigt: bool = Vormacher.noetig(spiel.merkname())                               # beim ersten Mal
	_aufstellen(zeigt)
	_weg(false)
	_blick = spiel.global_transform * spiel.kamera
	_zeiger = Vector2.ZERO; _druck = false; _gleiten = 0.0; _nachlauf = 0.0; _richtung = [0, 0]
	get_viewport().gui_release_focus()                                  # sonst schluckt ein angeklickter Knopf Tasten
	player.movement_enabled = false; player.velocity = Vector3.ZERO
	if _hud == null:
		_hud = WorkHud.new(); var ui: Node = gc.get_node_or_null("GameUI/UIRoot")
		(ui if ui != null else self).add_child(_hud)
	_hud.zeigen(spiel, ware, andere_fassung()); _fp_anzeige(true); _lehren(zeigt)

func _aufstellen(zeigt: bool) -> void:
	spiel.name = "Minispiel"; spiel.vorfuehrung = zeigt; _vormacher = Vormacher.new(ware) if zeigt else null
	spiel.kamera = Transform3D(Basis(), _auge).looking_at(spiel.blickpunkt, Vector3.UP)
	spiel.klang.connect(_klang); spiel.starten()

## Tafel zeigen: beim Vormachen und in der eigenen Runde gleich danach
func _lehren(zeigt: bool) -> void:
	if not zeigt and _anlauf <= 0.0:
		if _lehrer != null: _lehrer.hide()
		return
	if _lehrer == null: _lehrer = WorkLehrer.new(); _lehrer.theme = UITheme.get_theme(); _hud.get_parent().add_child(_lehrer)
	_lehrer.zeigen(spiel.anleitung(), zeigt)

## Dasselbe Spiel noch einmal frisch hinstellen: zum Vormachen ([H]) oder danach für den Spieler. Verbraucht ist dabei nichts.
func _von_vorn(zeigt: bool) -> void:
	var alt: WorkGame = spiel; alt.ausklingen(); _klang_aus(); alt.name = "Vorbei"; alt.hide()
	spiel = WorkGame.neu(ware, _fassung(ware)); spiel.im_freien = alt.im_freien; spiel.am_haus = alt.am_haus
	alt.get_parent().add_child(spiel); spiel.transform = alt.transform; alt.queue_free()
	_aufstellen(zeigt); _anlauf = 0.0 if zeigt else 1.1
	_zeiger = Vector2.ZERO; _druck = false; _richtung = [0, 0]
	_hud.zeigen(spiel, ware, andere_fassung()); _lehren(zeigt)

func _vormachen(dt: float) -> void:
	if _druck: _vormacher.mitmachen(); _druck = false
	_vormacher.schritt(spiel, minf(dt, 0.05))
	_lehrer.stand(_vormacher.zeiger, _vormacher.art, _vormacher.halt > 0.0, dt, false, _vormacher.sprung)
	_hud.stand()
	if _vormacher.fertig or spiel.fertig: _selbst()

## Vormachen vorbei oder übersprungen: Jetzt spielt der Spieler
func _selbst() -> void: Vormacher.gesehen(spiel.merkname()); _von_vorn(false)

## Am echten Gebäude im Freien (Brunnen), ohne Innenraum. Bringt so viel wie ein Arbeitsplatz drinnen.
func arbeit_am_haus(b: BuildingEntity) -> bool:
	if spiel != null or drinnen or b == null or not InteriorData.AM_HAUS.has(b.aussehen): return false
	var w: String = str(InteriorData.AM_HAUS[b.aussehen])
	var haus: Node3D = _haus_modell(b)
	var winde: Node3D = haus.find_child("*_Winde", true, false) as Node3D if haus != null and b.id == "WELL" else null
	if winde == null and b.id == "WELL": return false
	if WorkRewards.platz(b, w) < 1.0:
		GameState.notify(_voll_text(w), Color(0.8, 0.6, 0.2)); return false
	_haus = b; spiel = WorkGame.neu(w, _fassung(w)); spiel.im_freien = true; spiel.am_haus = winde != null
	_feld = Node3D.new(); _feld.name = "Feldarbeit"; add_child(_feld); _feld.add_child(spiel)
	if winde == null:                                                    # Garten, Pumpe, Reservoir, Wasserrad, Schleuse: der Arbeitsplatz steht davor
		_feld.global_transform = _feldplatz(Vector2i(b.tile_x, b.tile_y), spiel.feld_breite); _feld.global_position.y += spiel.feld_hoehe
		(gc.get("renderer") as WorldRenderer3D).platz_da = _feld.global_position
		_gewaechs_weg(spiel.feld_breite)
		_beginnen(w, float(WorkRewards.moeglich(b, w)["menge"]), spiel.feld_kamera)
		return true
	var s: float = winde.global_basis.get_scale().x; var ort: Vector3 = winde.global_position
	var vorn: Vector3 = haus.global_basis.z; vorn.y = 0.0                # von der Seite aus, auf der das Frettchen steht; die Pfosten stehen links und rechts
	if vorn.dot(player.global_position - ort) < 0.0: vorn = -vorn
	_feld.global_transform = Transform3D(Basis(Vector3.UP, atan2(vorn.x, vorn.z)).scaled(Vector3.ONE * s), ort - Vector3(0.0, BRUNNEN.WINDE * s, 0.0))
	winde.visible = false; _versteckt = winde; (gc.get("renderer") as WorldRenderer3D).platz_da = ort
	_beginnen(w, float(WorkRewards.moeglich(b, w)["menge"]), spiel.feld_kamera)
	return true

func _haus_modell(b: BuildingEntity) -> Node3D:
	return ((gc.get("renderer") as WorldRenderer3D).get("_building_nodes") as Dictionary).get("%d,%d" % [b.tile_x, b.tile_y]) as Node3D

## Draußen: ziel = Kachel mit Vorkommen, Wasser oder Baustelle.
func arbeit_draussen(w: String, ziel: Vector2i, baustelle: BuildingEntity = null) -> bool:
	if spiel != null or drinnen or not WorkGame.SPIELE.has(w): return false
	_knoten = {}; _bau = baustelle; _ziel = ziel
	var k: Dictionary = ((gc.get("world") as Array)[ziel.x] as Array)[ziel.y] as Dictionary
	if w not in ["WATER", "BUILD"]:
		if k.get("resource_node") == null: return false
		_knoten = k["resource_node"]
	var menge: float = WorkRewards.bau_menge(_bau) if w == "BUILD" else WorkRewards.draussen(w, _knoten)
	if menge < 0.5: return false
	if w != "BUILD" and WorkRewards._frei(w) < 1.0:
		GameState.notify(_voll_text(w), Color(0.8, 0.6, 0.2)); return false
	spiel = WorkGame.neu(w); spiel.im_freien = true
	_feld = Node3D.new(); _feld.name = "Feldarbeit"; add_child(_feld); _feld.add_child(spiel)
	_feld.global_transform = _feldplatz(ziel, spiel.feld_breite); _feld.global_position.y += spiel.feld_hoehe
	_beginnen(w, menge, spiel.feld_kamera)
	return true

const FELD_ABSTAND: float = 1.35                 # Arbeitsplatz ab der Mitte der Zielkachel
const FELD_KAMERA: float = 1.7                   # so weit dahinter muss auch noch Platz für den Blick sein
## Ebener, freier Platz neben dem Ziel, möglichst auf der Seite des Frettchens. +z zeigt zum Betrachter.
## breite: halbe Breite des Arbeitsplatzes. Breite Plätze meiden Hänge und stehen notfalls auf dem höchsten Boden darunter.
func _feldplatz(ziel: Vector2i, breite: float = 0.0) -> Transform3D:
	var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D
	var m: Vector3 = r.tile_to_world3d(ziel.x, ziel.y)
	var hin: Vector3 = player.global_position - m; hin.y = 0.0
	if hin.length() < 0.1: hin = player.global_basis.z
	var start: float = atan2(hin.x, hin.z)
	var best: Transform3D = Transform3D(); var best_w: float = 1e9
	for i in 16:
		var a: float = start + TAU * i / 16.0
		var d: Vector3 = Vector3(sin(a), 0.0, cos(a))
		var ort: Vector3 = m + d * FELD_ABSTAND
		var boden: float = _boden(ort)
		var w: float = absf(wrapf(a - start, -PI, PI)) * 0.6 + absf(boden - (player.global_position.y)) * 1.5
		w += _belegt(ort, ziel) * 6.0 + _belegt(m + d * (FELD_ABSTAND + FELD_KAMERA), Vector2i(-1, -1)) * 2.0
		if absf(_boden(m + d * (FELD_ABSTAND + FELD_KAMERA)) - boden) > 0.4: w += 2.0
		var hoch: float = boden
		if breite > 0.0:
			for e in [Vector2(-1, -0.5), Vector2(1, -0.5), Vector2(-1, 0.5), Vector2(1, 0.5), Vector2(-1, 1.6), Vector2(1, 1.6), Vector2(0, 1.6)]:
				var h: float = _boden(ort + d.cross(Vector3.UP) * e.x * breite + d * e.y * breite); hoch = maxf(hoch, h); w += minf(2.0, absf(h - boden)) * 3.0
		for s in [-0.75, 0.75]:                                          # nicht an der Kante einer Stufe
			if absf(_boden(ort + d.cross(Vector3.UP) * float(s)) - boden) > 0.4: w += 1.2
		if w < best_w: best_w = w; best = Transform3D(Basis(Vector3.UP, a), Vector3(ort.x, hoch, ort.z))
	return best

func _boden(p: Vector3) -> float:
	var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D
	var t: Vector2i = r.world3d_to_tile(p)
	t = t.clamp(Vector2i.ZERO, Vector2i(r.world_w - 1, r.world_h - 1))
	var h: float = r.tile_to_world3d(t.x, t.y).y
	var tief: float = float((((gc.get("world") as Array)[t.x] as Array)[t.y] as Dictionary).get("water_level", 0.0))
	return h + tief * WorldRenderer3D.HEIGHT_SCALE - 0.1 if tief > 0.02 else h      # im Wasser zählt die Oberfläche

func _belegt(p: Vector3, ausser: Vector2i) -> float:
	var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D
	var t: Vector2i = r.world3d_to_tile(p)
	if t == ausser: return 0.0
	if t.x < 0 or t.y < 0 or t.x >= r.world_w or t.y >= r.world_h: return 1.0
	var k: Dictionary = ((gc.get("world") as Array)[t.x] as Array)[t.y] as Dictionary
	if k.get("building") != null or str(k.get("biome", "")) == "WATER": return 1.0
	return 0.5 if k.get("resource_node") != null else 0.0

## Bäume, Büsche und Felsen, die im breiten Arbeitsplatz oder vor der Kamera stehen, sind solange unsichtbar
var _gewaechse: Array = []
func _gewaechs_weg(breite: float) -> void:
	if breite <= 0.0: return
	var r: WorldRenderer3D = gc.get("renderer") as WorldRenderer3D
	for art in ["_tree_nodes", "_bush_nodes", "_rock_nodes", "_ore_nodes"]:
		for e in (r.get(art) as Dictionary).values():
			var n: Node3D = (e as Dictionary)["node"] as Node3D
			if n == null or not is_instance_valid(n) or not n.visible: continue
			var o: Vector3 = _feld.global_transform.affine_inverse() * n.global_position
			if absf(o.x) < breite + 0.9 and o.z > -1.3 and o.z < 2.6: n.visible = false; _gewaechse.append(n)

## Was auf dem Arbeitsplatz steht, solange niemand arbeitet (Knoten Weg_<WARE> im Raum)
func _weg(sichtbar: bool) -> void:
	if raum == null or _feld != null: return
	var n: Node3D = raum.find_child("Weg_" + ware, true, false) as Node3D
	if n != null: n.visible = sichtbar

func abbrechen(sofort: bool = false) -> void:
	if spiel == null: return
	spiel.ausklingen(); _klang_aus()
	_vormacher = null
	if _lehrer != null: _lehrer.hide()
	if _nachlauf <= 0.0: _hud.ergebnis("Abgebrochen", "Nichts verbraucht, nichts verdient", false); _nachlauf = 0.6
	if sofort: _arbeit_ende()

func _arbeiten(dt: float) -> void:
	if not GameState.is_playing(): return
	if _feld != null and ware == "WATER" and _haus == null:                              # steigt das Wasser während des Spiels, steigt der Brunnen mit
		_feld.global_position.y = maxf(_feld.global_position.y, _boden(_feld.global_position) + spiel.feld_hoehe)
	var ziel: Transform3D = (spiel.global_transform * spiel.kamera).orthonormalized()
	_blick = _blick.orthonormalized().interpolate_with(ziel, minf(1.0, dt * 5.0))
	var zurueck: bool = _nachlauf < 0.0
	_gleiten = move_toward(_gleiten, 0.0 if zurueck else 1.0, dt * 1.7)
	var selbst: Transform3D = player.global_transform.orthonormalized() * Transform3D(Basis(Vector3.RIGHT, player._pitch), Vector3(0.0, PlayerController.EYE_HEIGHT * player.duck, 0.0))
	player.camera.global_transform = selbst.interpolate_with(_blick, smoothstep(0.0, 1.0, _gleiten))
	_platz = move_toward(_platz, 1.0 if _lehrer != null and _lehrer.visible else 0.0, dt * 2.0)
	var weg: float = smoothstep(0.0, 1.0, _platz)
	player.camera.fov = lerpf(PlayerController.FOV, lerpf(68.0, WorkLehrer.FOV, weg), smoothstep(0.0, 1.0, _gleiten))
	player.camera.h_offset = -WorkLehrer.versatz(spiel, get_viewport().get_visible_rect().size) * weg * _gleiten
	if zurueck:
		if _gleiten <= 0.0: _arbeit_ende()
		return
	if _nachlauf > 0.0:
		_nachlauf -= dt
		if _nachlauf <= 0.0: _nachlauf = -1.0; _hud.hide()
		return
	if _gleiten < 1.0: _druck = false; return
	if _vormacher != null: _vormachen(dt); return
	if _anlauf > 0.0: _anlauf -= dt; _druck = false; _lehrer.stand(_zeiger, "", false, dt); return
	_tasten(dt)
	if _lehrer != null and _lehrer.visible: _lehrer.stand(_zeiger, "", false, dt, _druck)
	spiel.spielen(dt, _zeiger, _druck); _druck = false
	_hud.stand()
	if spiel.fertig: _abrechnen()

const TASTEN: Array = [["move_left", "move_right"], ["move_down", "move_up"]]
var _richtung: Array = [0, 0]                   # zuletzt gedrückte Richtung je Achse: Drückt man die zweite Taste, bevor die erste los ist, gilt die neue
var _halte: Array = [0.0, 0.0]                  # so lange ist sie schon unten
## Pfeiltasten und WASD. Auswahlspiele springen je Tastendruck genau ein Feld (gehalten: weiter), sonst gleitet der Zeiger und beschleunigt.
func _tasten(dt: float) -> void:
	var f: Vector2i = spiel.felder()
	for achse in 2:
		var neu: int = 0
		for i in 2:
			if Input.is_action_just_pressed(TASTEN[achse][i]): neu = i * 2 - 1
		var alt: int = _richtung[achse]
		if neu != 0: _richtung[achse] = neu; _halte[achse] = 0.0
		elif alt != 0 and not Input.is_action_pressed(TASTEN[achse][(alt + 1) / 2]):
			_richtung[achse] = -alt if Input.is_action_pressed(TASTEN[achse][(1 - alt) / 2]) else 0; _halte[achse] = 0.0
		elif alt == 0:                                                   # war schon vor dem Spiel gedrückt
			for i in 2:
				if Input.is_action_pressed(TASTEN[achse][i]): _richtung[achse] = i * 2 - 1
		var r: int = neu if neu != 0 else int(_richtung[achse])
		if r == 0: continue
		var vor: float = _halte[achse]; _halte[achse] = vor + dt
		var n: int = f[achse]
		if n > 1:
			var weiter: bool = neu != 0 or (vor >= 0.32 and floorf((vor - 0.32) / 0.14) != floorf((vor + dt - 0.32) / 0.14))
			if weiter: _zeiger[achse] = clampf(roundf((_zeiger[achse] + 1.0) * 0.5 * (n - 1)) + r, 0.0, n - 1.0) / (n - 1.0) * 2.0 - 1.0
		else:
			_zeiger[achse] += r * spiel.tasten_tempo * (spiel.fein() if achse == 0 else 1.0) * ((0.05 if neu != 0 else 0.0) + dt * lerpf(1.4, 2.6, minf(1.0, vor / 0.4))); _zeiger = spiel.einfangen(_zeiger)

func _abrechnen() -> void:
	if _lehrer != null: _lehrer.hide()
	var g: float = spiel.guete()
	var e: Dictionary = {}
	spiel.ausklingen(); _klang_aus()
	var wort: String = "Meisterhaft!" if g > 0.9 else ("Sehr gut!" if g > 0.7 else ("Ordentlich" if g > 0.4 else "Übung macht den Meister"))
	if GameState.gast:                                                   # gerechnet wird beim Gastgeber, antwort() zeigt das Ergebnis
		var am: BuildingEntity = _haus if _haus != null else (gebaeude if _feld == null else null)
		var ort: Vector2i = Vector2i(am.tile_x, am.tile_y) if am != null else _ziel
		_wort = wort; _hud.ergebnis(wort, "Wird eingelagert …", true); _nachlauf = 5.0
		Auftraege.tun("arbeit", [ort.x, ort.y, ware, roundi(g * 100.0)]); return
	var netz: Mehrspieler = gc.get("netz")
	WorkRewards.gemeinsam = WorkRewards.ZUSAMMEN if netz != null and netz.zusammen(netz.nr) else 1.0
	if _haus != null: e = WorkRewards.abrechnen(_haus, ware, g, _grenze)
	elif _feld == null: e = WorkRewards.abrechnen(gebaeude, ware, g, _grenze)
	elif ware == "BUILD": e = WorkRewards.bauen(_bau, g, _grenze)
	else: e = WorkRewards.abrechnen_draussen(ware, g, _grenze, _knoten)
	e["gemeinsam"] = WorkRewards.gemeinsam > 1.0; WorkRewards.gemeinsam = 1.0
	if bool(e.get("leer", false)): vorkommen_leer.emit()
	var hier: BuildingEntity = _haus if _haus != null else (gebaeude if _feld == null else _bau)
	if hier != null and ColonySys.fremd(hier.colony_id) and float(e.get("menge", 0.0)) >= 0.5:      # beim Freund mitgeholfen: Der Ertrag bleibt bei ihm
		Handel.geholfen(hier.colony_id, (gc.get("netz") as Mehrspieler).mein_name_oder(), "+%d %s" % [roundi(float(e["menge"])), WorkRewards.name_von(ware)], hier.name)
	_zeige_ergebnis(wort, e)
	SoundSys.play_notify()
	fertig_gearbeitet.emit(ware, float(e["menge"]), g)

var _wort: String = ""
static func _ertrag_text(w: String, e: Dictionary) -> String:
	var zu_zweit: String = "  ·  Zusammen: +%d %%" % roundi((WorkRewards.ZUSAMMEN - 1.0) * 100.0) if bool(e.get("gemeinsam", false)) else ""
	if e.has("von"): return WorkRewards.fest_text(e) + zu_zweit
	return "+%d %s %s%s%s" % [roundi(float(e["menge"])), WorkRewards.zeichen(w), WorkRewards.name_von(w), "  ·  Lager voll" if bool(e["voll"]) else "", zu_zweit]

func _zeige_ergebnis(wort: String, e: Dictionary) -> void:
	_hud.ergebnis(wort, _ertrag_text(ware, e), true); _nachlauf = 3.4 if e.has("von") else 2.2

## Antwort des Gastgebers auf eine fertige Arbeit. Leer = hat nicht geklappt. Geprüft in Mehrspieler._antwort.
func antwort(e: Dictionary) -> void:
	if _wort == "": return
	var wort: String = _wort; _wort = ""
	if spiel != null and _nachlauf > 0.0 and (e.is_empty() or e["ware"] == ware):
		if e.is_empty(): _hud.ergebnis(wort, "Das ließ sich leider nicht einlagern", false); _nachlauf = 2.2
		else: _zeige_ergebnis(wort, e)
	elif not e.is_empty(): GameState.notify(_ertrag_text(e["ware"], e), Color(0.45, 0.85, 0.5))

func _arbeit_ende() -> void:
	_klang_aus()
	if raum != null and gebaeude != null and _feld == null: InteriorStil.nachstellen(raum, gebaeude)
	if spiel != null: spiel.queue_free()
	_weg(true)
	if _feld != null: _feld.queue_free()
	if _versteckt != null and is_instance_valid(_versteckt): _versteckt.visible = true
	(gc.get("renderer") as WorldRenderer3D).platz_da = Vector3.INF
	for n in _gewaechse:
		if is_instance_valid(n): (n as Node3D).visible = true
	_gewaechse = []
	_feld = null; _knoten = {}; _bau = null; _haus = null; _versteckt = null
	spiel = null; ware = ""; _fp_anzeige(false); player.camera.fov = PlayerController.FOV; player.camera.h_offset = 0.0; _platz = 0.0
	_vormacher = null
	if _hud != null: _hud.hide()
	if _lehrer != null: _lehrer.hide()
	player.camera.transform = Transform3D(Basis(Vector3.RIGHT, player._pitch), Vector3(0.0, PlayerController.EYE_HEIGHT * player.duck, 0.0))
	player.movement_enabled = bool(gc.get("_fp_mode"))

var _tipp: float = -1.0                         # Weg des Fingers seit dem Aufsetzen, -1 = keiner da
## Maus, Finger und Tasten während der Arbeit. true = verbraucht.
func eingabe(e: InputEvent) -> bool:
	if spiel == null: return _ort_eingabe(e)
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: return true      # kommt vom Finger, zählt unten als Wischen oder Tippen
	if e is InputEventScreenTouch:                                        # kurz tippen = [E]. Wischen darf nichts auslösen, deshalb zählt erst das Loslassen
		if (e as InputEventScreenTouch).pressed: _tipp = 0.0
		elif _tipp >= 0.0 and _tipp < 14.0: _druck = true; _tipp = -1.0
		return false                                                      # der GameController zählt die Finger mit
	if e is InputEventScreenDrag: _tipp += (e as InputEventScreenDrag).relative.length()
	if e is InputEventMouseMotion: _zeiger += (e as InputEventMouseMotion).relative * Vector2(spiel.fein(), -1) * 0.0032
	elif e is InputEventScreenDrag: _zeiger += (e as InputEventScreenDrag).relative * Vector2(spiel.fein(), -1) * 0.0045
	elif e is InputEventMouseButton:
		if (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT: _druck = true
	elif e is InputEventKey:
		var k: InputEventKey = e as InputEventKey
		if not k.pressed or k.echo: return true
		if k.keycode == KEY_ESCAPE: abbrechen()
		elif k.keycode == KEY_H and _nachlauf == 0.0 and _gleiten >= 1.0:
			if _vormacher == null: _von_vorn(true)
			else: _selbst()
		elif k.keycode == KEY_G and _nachlauf == 0.0 and _gleiten >= 1.0: _fassung_wechseln()
		elif k.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]: _druck = true
	else: return false
	_zeiger = spiel.einfangen(_zeiger)
	return true

func _fp_anzeige(arbeit: bool) -> void:
	var h: Node = gc.get("_fp_hud") as Node
	if h != null and h.has_method("arbeit"): h.call("arbeit", arbeit)
	var n: Control = gc.get_node_or_null("GameUI/UIRoot/Notifications") as Control
	if n != null: n.visible = not arbeit                              # keine Meldungen mitten im Spiel

func _klang(n: String, hoehe: float) -> void:
	if _toene.is_empty():
		for i in 4:
			var p := AudioStreamPlayer.new(); add_child(p); _toene.append(p)
	var s: AudioStream = load("res://assets/sfx/world_%s.wav" % n) as AudioStream; var dauernd: bool = n in DAUERTON
	if dauernd:                                                          # läuft schon: nur verlängern, nicht noch einmal übereinander starten
		_dauer_rest = DAUERTON_REST
		for q: AudioStreamPlayer in _toene:
			if q.playing and q.stream == s: q.pitch_scale = clampf(hoehe, 0.4, 2.5); return
	var t: AudioStreamPlayer = _toene.pop_front(); _toene.append(t)
	t.stream = s; t.pitch_scale = clampf(hoehe, 0.4, 2.5)
	t.volume_db = linear_to_db(maxf(0.0001, SoundSys.sfx_vol * 0.9 * (0.5 if dauernd else 1.0))); t.play()

## Wasser, Wind und Co. sind Endlosschleifen (WorldAudio). Sie laufen nur weiter, solange das Spiel sie immer wieder anfordert.
const DAUERTON: Array = ["water", "wind", "birds", "crickets"]
const DAUERTON_REST: float = 1.6
var _dauer_rest: float = 0.0
func _klang_pruefen(dt: float) -> void:
	if _dauer_rest <= 0.0: return
	_dauer_rest -= dt
	if _dauer_rest <= 0.0 or not GameState.is_playing(): _klang_aus()

func _klang_aus() -> void:
	_dauer_rest = 0.0
	for t: AudioStreamPlayer in _toene:
		if t.playing and t.stream != null and (t.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED: t.stop()

func _licht(dt: float) -> void:
	if raum == null: return
	var pct: float = DayNight.time / maxf(0.01, DayNight.day_length)
	var nacht: float = float(gc.get("_nacht_jetzt"))
	raum.blick(raum.to_local(player.global_position) if drinnen else Vector3.ZERO)
	raum.licht(1.0 - nacht, smoothstep(0.44, 0.66, pct) * (1.0 - nacht), dt)
	# Bildbearbeitung (Realismus-Modus) wie draußen, damit an der Schwelle nichts umspringt
	var w: Environment = _welt_env()
	for k in ["tonemap_mode", "tonemap_exposure", "tonemap_white", "glow_enabled", "glow_intensity", "glow_strength", "glow_bloom", "glow_hdr_threshold",
			"glow_blend_mode", "adjustment_enabled", "adjustment_contrast", "adjustment_saturation", "ssao_enabled"]:
		_env_innen.set(k, w.get(k))
	# Augen gewöhnen sich: von draußen wirkt der Raum etwas dunkler, drinnen wird es langsam heller (kein Sprung an der Schwelle)
	_anpassung = minf(1.0, _anpassung + dt * 0.9) if drinnen else 0.0
	_env_innen.ambient_light_energy = InteriorRoom.GRUNDLICHT * (0.88 if raum.unter_tage() else 1.0) * lerpf(0.75, 1.0, _anpassung)
	var wa: WorldAudio = gc.get("_world_audio") as WorldAudio
	if wa != null: wa.draussen = 0.22 if drinnen and portal.offen <= 0.0 else (0.55 if drinnen else 1.0)
	# Ist die Tür hinter einem zu, sieht niemand die Kolonie: Sonne samt Schatten sparen
	_aussen_an(not drinnen or portal.offen > 0.0)

func _aussen_an(an: bool) -> void:
	for l in ["_sun_light", "_fill_light"]:
		var d: Light3D = gc.get(l) as Light3D
		if d != null: d.visible = an
