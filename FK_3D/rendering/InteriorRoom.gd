class_name InteriorRoom
extends Node3D
## Ein Innenraum (v16.26): stellt das Modell aus tools/gen_innen.py auf und baut aus seinen Ankern Kollision, Lampen und Arbeitsplätze.
## Ursprung ist die Türschwelle: der Raum liegt in Richtung -z, durch die Tür hinaus geht es nach +z.

const GRUNDLICHT: float = 0.85
const EBENE: int = 1 << 10                      # eigene Darstellungsebene: Sonne und Kolonie-Kamera sehen den Raum nicht
const SCHEIBE_TAG: Color = Color(1.0, 0.93, 0.74)
const SCHEIBE_ABEND: Color = Color(1.0, 0.66, 0.38)
const SCHEIBE_NACHT: Color = Color(0.16, 0.22, 0.42)

var gebaeude: BuildingEntity = null
var anker: Dictionary = {}                      # Name -> Transform3D im Raum
var _lampen: Array = []                         # [Licht, Grundstärke, flackert]
var _scheiben: Array = []
var _himmel: DirectionalLight3D = null          # weiches Tageslicht aus den Fenstern, gibt Formen eine helle und eine dunkle Seite
var _arbeiter: Array = []                       # [Frettchen-Knoten, FerretEntity]
var _t: float = 0.0
var raeder: Array = []                          # drehende Teile der Schaustücke (InteriorStil)

static func bauen(szene: PackedScene, b: BuildingEntity) -> InteriorRoom:
	var r: InteriorRoom = BaumRaum.new() if b != null and b.id == "TOWN_HALL" else InteriorRoom.new(); r.name = "Innenraum"; r.gebaeude = b
	var modell: Node3D = szene.instantiate() as Node3D
	r.add_child(modell)
	var tuer: Node3D = modell.find_child("Tuer", true, false) as Node3D
	if tuer != null: modell.position = -tuer.position
	r._anker_lesen(modell)
	var ap: AnimationPlayer = modell.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		for n in ap.get_animation_list():
			if not str(n).ends_with("_Work"): continue
			gleichlaufend(ap.get_animation(n)); ap.play(n)
	for m in modell.find_children("*", "MeshInstance3D", true, false): r._scheiben_suchen(m as MeshInstance3D)
	r._himmel = DirectionalLight3D.new(); r._himmel.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	r._himmel.light_cull_mask = EBENE; r._himmel.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; r.add_child(r._himmel)
	InteriorStil.anwenden(r, modell, b)
	r._einrichten(modell)
	r._ebene_setzen(r)
	r._arbeiter_stellen()
	return r

## Alle Bewegungen eines Raums stecken in einem Ablauf, sind aber verschieden lang. Kurze (Sägeblatt, Pendel) blieben sonst stehen, bis die längste
## fertig ist. Darum wiederholt sich hier jede so oft, wie sie hineinpasst, ganz leicht gestreckt, damit der Anfang nahtlos ans Ende passt.
static func gleichlaufend(a: Animation) -> void:
	if a.loop_mode == Animation.LOOP_LINEAR: return                      # schon erledigt, das Modell wird geteilt
	a.loop_mode = Animation.LOOP_LINEAR
	for t in a.get_track_count():
		var n: int = a.track_get_key_count(t)
		if n < 2: continue
		var zeiten: Array = []; var werte: Array = []
		for k in n: zeiten.append(a.track_get_key_time(t, k)); werte.append(a.track_get_key_value(t, k))
		var lang: float = zeiten[-1]
		if lang < 0.05: continue
		var mal: int = maxi(1, roundi(a.length / lang)); var takt: float = a.length / mal
		if mal == 1 and absf(takt - lang) < 0.01: continue
		for k in range(n - 1, -1, -1): a.track_remove_key(t, k)
		for m in mal:
			for k in n:
				var z: float = m * takt + float(zeiten[k]) / lang * takt
				if k == n - 1 and m < mal - 1: z -= 0.001                      # Förderbänder springen hier zurück an den Anfang
				a.track_insert_key(t, z, werte[k])

func _anker_lesen(modell: Node3D) -> void:
	var koerper := StaticBody3D.new(); koerper.name = "Kollision"; koerper.collision_layer = 2; koerper.collision_mask = 0
	add_child(koerper)
	for k in modell.get_children():
		var n: Node3D = k as Node3D
		if n == null or n is MeshInstance3D: continue
		var t: Transform3D = modell.transform * n.transform
		var name_: String = _anker_name(str(n.name))
		if name_ == "": continue
		if name_.begins_with("Kol_"):
			var form := BoxShape3D.new(); form.size = t.basis.get_scale().abs()
			var cs := CollisionShape3D.new(); cs.shape = form
			cs.transform = Transform3D(t.basis.orthonormalized(), t.origin); koerper.add_child(cs)
		elif name_.begins_with("Licht_") or name_.begins_with("Feuer_"):
			var feuer: bool = name_.begins_with("Feuer_")
			var l := OmniLight3D.new(); l.position = t.origin
			l.light_color = Color(1.0, 0.60, 0.28) if feuer else Color(1.0, 0.82, 0.56)
			l.omni_range = 4.5 if feuer else 9.0
			l.omni_attenuation = 1.1
			l.light_cull_mask = EBENE
			l.shadow_enabled = not feuer and _lampen.is_empty()      # ein Schattenwurf genügt und spart Leistung
			add_child(l); _lampen.append([l, 1.4 if feuer else 2.4, feuer])
		elif name_.begins_with("Kristall_"):
			var k2 := OmniLight3D.new(); k2.position = t.origin; k2.omni_range = 3.6; k2.light_cull_mask = EBENE
			k2.light_color = Color(0.70, 0.52, 1.0) if name_.begins_with("Kristall_2") else Color(0.40, 0.85, 1.0)
			add_child(k2); _lampen.append([k2, 1.3, false])
		else:
			anker[name_] = t

## Für Räume mit mehreren Etagen (BaumRaum): Name ohne Zusatz oder "", wenn es diesen Anker hier nicht gibt
func _anker_name(n: String) -> String: return n
func _einrichten(_modell: Node3D) -> void: pass
func blick(_ort: Vector3, _sofort: bool = false) -> void: pass
func ort_bei(_p: Vector3) -> String: return ""
func faehrt() -> bool: return false

func _scheiben_suchen(mi: MeshInstance3D) -> void:
	for i in mi.mesh.get_surface_count():
		var m: BaseMaterial3D = mi.mesh.surface_get_material(i) as BaseMaterial3D
		if m != null and str(m.resource_name).begins_with("M_Kristall"):
			var g: BaseMaterial3D = m.duplicate() as BaseMaterial3D
			g.emission_enabled = true; g.emission = m.albedo_color; g.emission_energy_multiplier = 0.55; mi.set_surface_override_material(i, g)
		if m == null or m.resource_name != "M_Scheibe": continue
		var neu: BaseMaterial3D = m.duplicate() as BaseMaterial3D
		neu.emission_enabled = true
		mi.set_surface_override_material(i, neu); _scheiben.append(neu)

func _ebene_setzen(n: Node) -> void:
	if n is VisualInstance3D and not (n is Light3D): DoorPortal.auf_ebene(n as VisualInstance3D, EBENE)
	for c in n.get_children(): _ebene_setzen(c)

## Die echten Arbeiter des Gebäudes, mit eigenem Fell und Kleidung.
func _arbeiter_stellen() -> void:
	if gebaeude == null: return
	var i: int = 0
	for w in gebaeude.assigned_workers:
		i += 1
		if not anker.has("Platz_%d" % i): break
		var fe: FerretEntity = w as FerretEntity
		var inst: Node3D = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D
		inst.transform = anker["Platz_%d" % i]; inst.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE   # so groß wie draußen
		add_child(inst)
		FerretLook.anziehen(inst, FerretLook.aus_zahl(fe.look_seed))
		var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		FerretAnimUtil.ensure_loops(ap)
		var l: Array = FerretAnimDirector.ARBEIT.get(gebaeude.aussehen, ["Sweep"])
		var clip: String = str(l[(i - 1) % l.size()])
		if ap != null and ap.has_animation(clip): ap.play(clip)
		FerretTools.setzen(inst, clip)
		_ebene_setzen(inst)
		_arbeiter.append([inst, fe])

## hell = 0 (Nacht) bis 1 (Tag), abend = 0..1
func licht(hell: float, abend: float, dt: float) -> void:
	_t += dt
	for n in raeder: (n as Node3D).rotation.z = _t * 1.4
	var c: Color = SCHEIBE_NACHT.lerp(SCHEIBE_TAG.lerp(SCHEIBE_ABEND, abend), hell)
	_himmel.light_color = c.lerp(Color.WHITE, 0.3); _himmel.light_energy = lerpf(0.18, 0.75, hell) if not _scheiben.is_empty() else 0.30
	for m in _scheiben:
		(m as BaseMaterial3D).emission = c; (m as BaseMaterial3D).emission_energy_multiplier = lerpf(0.35, 0.78, hell)
	for e in _lampen:
		var f: float = 1.0 + (0.10 * sin(_t * 9.0) + 0.07 * sin(_t * 23.0 + 1.3) if e[2] else 0.0)
		(e[0] as Light3D).light_energy = float(e[1]) * f * (lerpf(1.25, 1.0, hell) if not unter_tage() else 1.7)

## Unter Tage gibt es keine Fenster: weniger Tageslicht, dafür mehr Lampen und Kristalle.
func unter_tage() -> bool:
	return _scheiben.is_empty()

static func umgebung(aussen: Environment) -> Environment:
	var e: Environment = aussen.duplicate() as Environment
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.05, 0.035, 0.025)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.88, 0.74); e.ambient_light_energy = GRUNDLICHT
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_enabled = false; e.volumetric_fog_enabled = false
	return e
