extends WorkGame
## Försterei: Ahornsamen landen lassen. Die Samen trudeln wie kleine Hubschrauber herab, ein Fächer lenkt sie in den hellen Topf.

const N: int = 5
const B: float = 0.45
const START: float = 1.50
const LAND: float = 0.23                        # Erde im Topf
const TREFFER: float = 0.155
const SCHUB: float = 1.05                       # so schnell schiebt der Fächer (m/s)
var anzahl: int = 10
var gelandet: int = 0
var nr: int = 0
var ziel: int = 2
var x: float = 0.0
var hoch: float = START
var wind: float = 0.0
var fliegt: bool = false
var _vx: float = 0.0
var _pause: float = 0.4
var _winkel: float = 0.0
var _same: Node3D = null
var _voll: Array = [false, false, false, false, false]
var _keime: Array = []
var _marke: MeshInstance3D = null
var _luft: CPUParticles3D = null
var _erde: CPUParticles3D = null
var _wort: String = "Da kommt der erste Samen"

func _init() -> void: blickpunkt = Vector3(0.0, 0.62, 0.0)

func hilfe() -> String: return "Maus oder Pfeiltasten: Wind machen und den Samen in den hellen Topf lenken. Früh gegensteuern"
func meldung() -> String: return "%s   %d eingepflanzt" % [_wort, gelandet]
func verlauf() -> float: return maxf(zeit / dauer, float(nr - (1 if fliegt else 0)) / anzahl)
func guete() -> float: return clampf(float(gelandet) / anzahl, 0.0, 1.0)
static func topf_x(i: int) -> float: return (i - (N - 1) * 0.5) * B

func aufbauen() -> void:
	dauer = 36.0; anzahl = maxi(4, roundi(10.0 * kurz))
	for i in N: teil("Pflanztopf").position = Vector3(topf_x(i), 0.0, 0.0)
	_same = teil("Ahornsamen"); _same.scale = Vector3.ONE * 1.15; _same.visible = false
	_marke = ring(0.20, 0.026, Color(1.0, 0.85, 0.42, 0.95), Vector3.ZERO)
	_luft = funken(Color(1.0, 1.0, 1.0, 0.7), Vector3.ZERO, 26, 0.012); _luft.gravity = Vector3.ZERO; _luft.spread = 8.0; _luft.initial_velocity_min = 1.2; _luft.initial_velocity_max = 1.8
	_luft.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _luft.emission_box_extents = Vector3(0.05, 0.22, 0.08)
	_erde = funken(Color("7a5236"), Vector3.ZERO, 16, 0.02); _erde.one_shot = true; _erde.explosiveness = 0.95

func _neuer() -> void:
	nr += 1
	if not _voll.has(false):                                             # alle Töpfe voll: neue kommen
		for k in _keime: (k as Node3D).queue_free()
		_keime = []; _voll = [false, false, false, false, false]
	var frei: Array = range(N).filter(func(i): return not _voll[i]); ziel = int(frei[zufall.randi_range(0, frei.size() - 1)])
	x = topf_x(ziel)
	while absf(x - topf_x(ziel)) < 0.55: x = zufall.randf_range(-1.0, 1.0)      # nie genau darüber, man muss immer lenken
	hoch = START; wind = zufall.randf_range(-0.16, 0.16); _vx = 0.0; fliegt = true; _same.visible = true; klang.emit("rustle", 1.7)
	_wort = "In den hellen Topf"

func schritt(dt: float) -> void:
	_marke.visible = fliegt; _marke.position = Vector3(topf_x(ziel), 0.26, 0.0); _marke.scale = Vector3.ONE * (1.0 + 0.07 * sin(zeit * 6.0))
	_luft.emitting = fliegt and absf(zeiger.x) > 0.15; _luft.direction = Vector3(signf(zeiger.x), 0, 0); _luft.position = Vector3(x - signf(zeiger.x) * 0.34, hoch, 0.05)
	if not fliegt:
		_pause -= dt
		if _pause <= 0.0:
			if nr >= anzahl: fertig = true
			else: _neuer()
		return
	_vx = lerpf(_vx, zeiger.x * SCHUB + wind, minf(1.0, dt * 5.0)); x = clampf(x + _vx * dt, -1.25, 1.25)
	hoch -= dt * 0.52 / lerpf(1.0, leicht, 0.6); _winkel += dt * 17.0
	_same.position = Vector3(x + 0.025 * cos(_winkel * 0.5), hoch, 0.025 * sin(_winkel * 0.5)); _same.rotation = Vector3(0.25, _winkel, _vx * -0.4)
	if hoch > LAND: return
	fliegt = false; _pause = 0.35; _same.visible = false
	if absf(x - topf_x(ziel)) < TREFFER * leicht:
		gelandet += 1; _voll[ziel] = true; _wort = "Sitzt!"; klang.emit("dig", 1.5); _erde.position = Vector3(topf_x(ziel), 0.24, 0.0); _erde.restart()
		var k: Node3D = teil("Keimling"); k.position = Vector3(topf_x(ziel), 0.215, 0.0); k.scale = Vector3.ONE * 0.05; _keime.append(k)
		create_tween().tween_property(k, "scale", Vector3.ONE * 1.5, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_wort = "Im falschen Topf" if range(N).any(func(i): return absf(x - topf_x(i)) < TREFFER) else "Daneben"; klang.emit("rustle", 0.7)
