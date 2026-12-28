extends WorkGame
## Theater: der Scheinwerfer. Den Star auf der Bühne im Licht halten, und beim Kunststück Konfetti werfen.

const WEIT: float = 2.0                         # Bühne: x von -WEIT bis WEIT
const TIEF: float = 0.80
const KREIS: float = 0.36
const KUNST: float = 1.15                       # so lange dauert ein Kunststück
const RUHE: float = 0.4
var im_licht: float = 0.0
var gespielt: float = 0.0
var kunst: float = -1.0                         # > 0: Kunststück läuft
var kuenste: int = 0
var konfetti: int = 0
var ort: Vector2 = Vector2.ZERO                 # Star, x und z
var licht: Vector2 = Vector2.ZERO               # Scheinwerfer
var _hin: Vector2 = Vector2.ZERO
var _tempo: float = 0.8
var _bis_kunst: float = 3.6
var _geworfen: bool = false
var _wer: int = 0
var _star: Node3D = null
var _kreis: MeshInstance3D = null
var _kegel: MeshInstance3D = null
var _lampe: SpotLight3D = null
var _stern: MeshInstance3D = null
var _papier: CPUParticles3D = null
var _wort: String = "Vorhang auf!"

func _init() -> void: blickpunkt = Vector3(0.0, 0.55, -0.1)

func hilfe() -> String: return "Maus oder Pfeiltasten: Licht auf den Star richten. Leuchtet ein Stern über ihm: [E] für Konfetti"
func meldung() -> String: return "%s   im Licht %d %%" % [_wort, roundi(100.0 * im_licht / maxf(0.1, gespielt))]
func guete() -> float:
	if gespielt < 0.5: return 0.0
	return clampf(((im_licht / gespielt - 0.18) / 0.68) * 0.8 + 0.2 * float(konfetti) / maxf(1.0, kuenste), 0.0, 1.0)
func zeiger_fuer(p: Vector2) -> Vector2: return Vector2(p.x / WEIT, -p.y / TIEF)

func aufbauen() -> void:
	dauer = 28.0; _auftritt()
	var c := CylinderMesh.new(); c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 0.006; c.radial_segments = 40
	_kreis = form(c, stoff(Color(1.0, 0.93, 0.62, 0.42), 0.0, true), Vector3.ZERO)
	var k := CylinderMesh.new(); k.top_radius = 0.05; k.bottom_radius = 1.0; k.height = 1.0; k.cap_bottom = false; k.cap_top = false; k.radial_segments = 32
	_kegel = form(k, stoff(Color(1.0, 0.95, 0.70, 0.10), 0.0, true), Vector3.ZERO); (_kegel.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	_lampe = SpotLight3D.new(); _lampe.light_cull_mask = _ebene_jetzt; _lampe.light_color = Color(1.0, 0.92, 0.68); _lampe.light_energy = 5.0; _lampe.spot_range = 5.0; _lampe.spot_angle = 11.0; add_child(_lampe)
	var s := PrismMesh.new(); s.size = Vector3(0.13, 0.13, 0.03); _stern = form(s, stoff(Color("ffd76a"), 1.2), Vector3.ZERO)
	_papier = funken(Color("e88c8c"), Vector3.ZERO, 60, 0.035); _papier.one_shot = true; _papier.explosiveness = 0.85; _papier.lifetime = 1.3; _papier.gravity = Vector3(0, -1.6, 0); _papier.color_ramp = null
	var g := Gradient.new(); g.colors = PackedColorArray([Color("cf4a3e"), Color("f2c14b"), Color("4c79b8"), Color("6e9b4b")]); g.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0]); _papier.color_initial_ramp = g
	((_papier.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = Color.WHITE; ((_papier.mesh as BoxMesh).material as StandardMaterial3D).vertex_color_use_as_albedo = true; ((_papier.mesh as BoxMesh).material as StandardMaterial3D).emission_enabled = false

func _auftritt() -> void:
	if _star != null: _star.queue_free()
	_star = teil("Tanzpuppe_%d" % (_wer % 3)); _star.scale = Vector3.ONE * 1.35; _wer += 1

func _neues_ziel() -> void:
	var alt: Vector2 = _hin
	for v in 10:
		_hin = Vector2(zufall.randf_range(-WEIT + 0.3, WEIT - 0.3), zufall.randf_range(-TIEF + 0.12, TIEF - 0.12))
		if _hin.distance_to(alt) > 0.8: break
	_tempo = zufall.randf_range(0.75, 1.15) + 0.35 * zeit / dauer

func schritt(dt: float) -> void:
	licht = licht.lerp(Vector2(zeiger.x * WEIT, -zeiger.y * TIEF), minf(1.0, dt * 12.0))
	if kunst > 0.0: _kunststueck(dt)
	else:
		_bis_kunst -= dt; var weg_: Vector2 = _hin - ort
		if weg_.length() < 0.06: _neues_ziel()
		else: ort += weg_.normalized() * minf(weg_.length(), _tempo * dt)
		_star.rotation = Vector3(0, lerp_angle(_star.rotation.y, atan2(weg_.x, weg_.y), minf(1.0, dt * 7.0)), 0.10 * sin(zeit * 11.0)); _star.position.y = 0.05 * absf(sin(zeit * 11.0))
		if _bis_kunst <= 0.0 and zeit < dauer - KUNST: kunst = KUNST; kuenste += 1; _geworfen = false; _wort = "Kunststück!"; klang.emit("bubble", 1.8)
	_star.position.x = ort.x; _star.position.z = ort.y
	var r: float = KREIS * leicht; var drin: bool = licht.distance_to(ort) < r; gespielt += dt
	if drin: im_licht += dt
	if kunst <= 0.0: _wort = "Der Star strahlt" if drin else "Wo ist der Star?"
	_kreis.position = Vector3(licht.x, 0.012, licht.y); _kreis.scale = Vector3(r, 1.0, r)
	var oben := Vector3(licht.x * 0.4, 3.1, 1.6); var unten := Vector3(licht.x, 0.0, licht.y); var d: Vector3 = oben - unten
	_kegel.transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(r, d.length(), r)), (oben + unten) * 0.5)
	_lampe.position = oben; _lampe.look_at_from_position(global_transform * oben, global_transform * unten, Vector3.UP)
	_stern.visible = kunst > 0.0 and not _geworfen; _stern.position = Vector3(ort.x, 1.22 + _star.position.y, ort.y); _stern.rotation.y = zeit * 5.0

func _kunststueck(dt: float) -> void:
	kunst -= dt; var q: float = 1.0 - kunst / KUNST
	_star.rotation = Vector3(0, q * TAU * 2.0, 0); _star.position.y = 0.55 * 4.0 * q * (1.0 - q)
	if gedrueckt and not _geworfen:
		_geworfen = true
		if licht.distance_to(ort) < KREIS * leicht * 1.3: konfetti += 1; _wort = "Bravo!"; _papier.position = Vector3(ort.x, 0.9, ort.y); _papier.restart(); klang.emit("dook", 1.25)
		else: _wort = "Konfetti im Dunkeln"; klang.emit("rustle", 0.8)
	if kunst <= 0.0: _bis_kunst = 3.9; _star.position.y = 0.0; _auftritt(); _star.position = Vector3(ort.x, 0, ort.y)
