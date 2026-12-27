extends WorkGame
## Badehaus: Badewasser mischen. Warm und kalt so aufdrehen, dass das Wasser zum Wunsch der Badegäste passt. Es reagiert träge.

var warm: float = 0.5                           # Wassertemperatur 0..1
var wunsch: float = 0.5
var _punkte: float = 0.0
var _zeit_gezaehlt: float = 0.0
var _ziel: float = 0.5
var _wechsel: float = 2.0
var _hebel: Node3D = null
var _wasser: MeshInstance3D = null
var _strahl: Array = []
var _saeule: MeshInstance3D = null
var _marke: MeshInstance3D = null
var _dampf: CPUParticles3D = null
var _gaeste: Array = []
var _laut: float = 0.0
var _wort: String = "Genau richtig?"

const SKALA: float = 0.86                       # Höhe des Thermometers
const TREFFER: float = 0.085

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.62, 0.0); feld_kamera = Vector3(0.0, 1.30, 1.95); dauer = 28.0

func hilfe() -> String: return "Maus oder Pfeiltasten: Hebel zwischen kalt und warm. Die rote Säule im grünen Feld halten"
func meldung() -> String: return _wort
func guete() -> float: return clampf((_punkte / maxf(1.0, _zeit_gezaehlt) - 0.12) / 0.70, 0.0, 1.0)
func abstand() -> float: return warm - wunsch

func aufbauen() -> void:
	dauer = 28.0 * lerpf(1.0, kurz, 0.8)
	teil("Wanne"); teil("Mischer"); _hebel = teil("Mischhebel"); _hebel.position = Vector3(0.0, 0.98, -0.52)
	var c := CylinderMesh.new(); c.top_radius = 0.53; c.bottom_radius = 0.53; c.height = 0.02; c.radial_segments = 28
	_wasser = form(c, stoff(Color("4faedc"), 0.10), Vector3(0.0, 0.37, 0.0)); (_wasser.material_override as StandardMaterial3D).roughness = 0.2
	for s in [-1, 1]:
		var z := CylinderMesh.new(); z.top_radius = 0.028; z.bottom_radius = 0.034; z.height = 0.42; z.radial_segments = 10
		_strahl.append(form(z, stoff(Color("6cc3ea") if s < 0 else Color("f0a08a"), 0.2), Vector3(0.24 * s, 0.58, -0.36)))
	var g: Node3D = teil("Thermometer"); g.position = Vector3(0.86, 0.0, 0.0)
	var r := BoxMesh.new(); r.size = Vector3(0.035, 1.0, 0.02)
	_saeule = form(r, stoff(Color("d8382f"), 0.35), Vector3.ZERO)
	var m := BoxMesh.new(); m.size = Vector3(0.15, TREFFER * 2.0 * SKALA * leicht, 0.012); _marke = form(m, stoff(Color(0.40, 0.85, 0.40, 0.75), 0.4, true), Vector3.ZERO)
	_dampf = funken(Color(1, 1, 1, 0.35), Vector3(0, 0.45, 0), 26, 0.05); _dampf.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _dampf.emission_sphere_radius = 0.4
	_dampf.gravity = Vector3(0, 0.25, 0); _dampf.lifetime = 1.8; _dampf.initial_velocity_max = 0.2; _dampf.initial_velocity_min = 0.05; _dampf.mesh.material = stoff(Color(1, 1, 1, 0.22), 0.0, true); _dampf.emitting = true
	for i in 2:                                                          # zwei Gäste schauen aus dem Wasser
		var f: Node3D = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D; f.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE * 0.62; add_child(f)
		f.position = Vector3(-0.22 + 0.46 * i, 0.20, -0.02 + 0.16 * i); f.rotation.y = PI + 0.5 - 1.0 * i
		FerretLook.anziehen(f, FerretLook.aus_zahl(90210 + 77 * i)); ebene(f); _gaeste.append(f)
		var ap: AnimationPlayer = f.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap != null and ap.has_animation("Idle"): ap.play("Idle")

func schritt(dt: float) -> void:
	_wechsel -= dt
	if _wechsel <= 0.0:                                                  # neuer Wunsch, deutlich anders als der alte
		_wechsel = zufall.randf_range(3.6, 4.6); var alt: float = _ziel
		while absf(_ziel - alt) < 0.24: _ziel = zufall.randf_range(0.14, 0.86)
	wunsch = move_toward(wunsch, _ziel, dt * 0.30)
	warm = lerpf(warm, zeiger.x * 0.5 + 0.5, minf(1.0, dt * 1.9))
	_hebel.rotation.z = -zeiger.x * 0.85
	var a: float = absf(abstand()); var gut: bool = a < TREFFER * leicht
	if zeit > 1.5: _zeit_gezaehlt += dt; _punkte += dt if gut else 0.0
	_wort = "Herrlich!" if gut else ("Brrr, wärmer!" if abstand() < 0.0 else "Uff, kälter!")
	_saeule.position = Vector3(0.86, 0.16 + SKALA * warm * 0.5, 0.06); _saeule.scale.y = maxf(0.02, SKALA * warm)
	_marke.position = Vector3(0.86, 0.16 + SKALA * wunsch, 0.045)
	(_wasser.material_override as StandardMaterial3D).albedo_color = Color("3f9bdc").lerp(Color("6fd0c0"), minf(1.0, warm * 2.0)).lerp(Color("e8a48c"), clampf(warm * 2.0 - 1.0, 0.0, 1.0) * 0.6)
	_wasser.position.y = 0.37 + 0.006 * sin(zeit * 3.0); _dampf.speed_scale = 0.4 + warm * 1.4
	for i in 2: (_strahl[i] as Node3D).scale = Vector3(1, 1, 1) * Vector3(maxf(0.05, 1.0 - warm if i == 0 else warm) * 1.3, 1.0, maxf(0.05, 1.0 - warm if i == 0 else warm) * 1.3)
	for i in 2: (_gaeste[i] as Node3D).position.y = 0.20 + 0.012 * sin(zeit * 2.0 + i) + (0.0 if gut else 0.012 * sin(zeit * 30.0 + i * 2.0))
	_laut -= dt
	if _laut <= 0.0: _laut = 1.1; klang.emit("water" if gut else "splash", 1.3 if gut else 1.7)
