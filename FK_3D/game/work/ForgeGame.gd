extends WorkGame
## Werkzeuge: Heiß schmieden. Auf dem Eisen glüht immer eine Stelle auf und kühlt schnell ab. Treffen, solange sie hell ist.

const STELLEN: int = 5
const STUECKE: Array = ["Axt", "Faeustel", "Schaufel"]
var anzahl: int = 16
var heiss: int = -1                             # Stelle, die gerade glüht
var hitze: float = 0.0
var wahl: int = 2
var _nr: int = 0
var _punkte: float = 0.0
var _teile: Array = []
var _hammer: Node3D = null
var _hieb: float = 0.0
var _pause: float = 0.5
var _zuletzt: float = 0.0
var _funken: CPUParticles3D = null
var _marke: MeshInstance3D = null
var _werke: Array = []
var _wort: String = "Triff die hellste Stelle"

func _init() -> void: blickpunkt = Vector3(0.0, 0.10, 0.0)

func felder() -> Vector2i: return Vector2i(STELLEN, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Stelle wählen. [E]: zuschlagen, solange sie hell glüht"
func meldung() -> String: return _wort
func verlauf() -> float: return float(_nr) / anzahl
func guete() -> float: return clampf(_punkte / anzahl, 0.0, 1.0)
func _x(i: int) -> float: return (i - 2) * 0.145

func aufbauen() -> void:
	dauer = 40.0; anzahl = maxi(5, roundi(16.0 * kurz))
	for i in STELLEN:
		var b := BoxMesh.new(); b.size = Vector3(0.142, 0.05, 0.13)
		_teile.append(form(b, stoff(Color("5a4a48"), 0.01), Vector3(_x(i), 0.027, 0.0)))
	_hammer = teil("Faeustel")
	_marke = ring(0.075, 0.010, Color("ffc15e"), Vector3.ZERO)
	_funken = funken(Color("ffc24a"), Vector3.ZERO, 30, 0.014); _funken.one_shot = true; _funken.explosiveness = 0.95; _funken.initial_velocity_max = 2.4

func _glut(h: float) -> Color:
	if h > 0.6: return Color("ff9a2c").lerp(Color("fff0b0"), (h - 0.6) / 0.4)
	return Color("5a4a48").lerp(Color("e0401c"), clampf(h / 0.35, 0.0, 1.0)).lerp(Color("ff9a2c"), smoothstep(0.35, 0.6, h))

func schritt(dt: float) -> void:
	wahl = clampi(roundi((zeiger.x + 1.0) * 0.5 * (STELLEN - 1)), 0, STELLEN - 1)
	_hieb = move_toward(_hieb, 0.0, dt * 5.0); _zuletzt += dt
	var ziel := Vector3(_x(wahl) + 0.01, 0.40 - 0.27 * sin(_hieb * PI), 0.0)
	_hammer.position = _hammer.position.lerp(ziel, minf(1.0, dt * 20.0)); _hammer.rotation = Vector3(0.0, -0.55, 0.5 - 0.5 * sin(_hieb * PI))
	_marke.position = Vector3(_x(wahl), 0.058, 0.0)
	if heiss < 0:
		_pause -= dt
		if _pause <= 0.0:
			if _nr >= anzahl: fertig = true
			else: _aufgluehen()
	else:
		hitze -= dt / (1.75 * leicht)
		if hitze <= 0.12: _wort = "Zu kalt geworden"; _weiter()
	for i in STELLEN:
		var h: float = hitze if i == heiss else 0.20 + 0.03 * sin(zeit * 3.0 + i)
		var m: StandardMaterial3D = (_teile[i] as MeshInstance3D).material_override
		m.albedo_color = _glut(h); m.emission = _glut(h); m.emission_energy_multiplier = 0.05 + h * h * 1.6
	if gedrueckt and _zuletzt > 0.22: _schlagen()

func _aufgluehen() -> void:
	var alt: int = heiss if heiss >= 0 else wahl
	heiss = zufall.randi_range(0, STELLEN - 1)
	if heiss == alt: heiss = (heiss + zufall.randi_range(1, STELLEN - 1)) % STELLEN
	hitze = 1.0; _nr += 1

func _weiter() -> void: heiss = -1; _pause = 0.24

func _schlagen() -> void:
	_hieb = 1.0; _zuletzt = 0.0
	if heiss < 0 or wahl != heiss:
		_punkte = maxf(0.0, _punkte - 0.3); _wort = "Daneben, das Eisen ist dort kalt"; klang.emit("anvil", 0.6); return
	var q: float = clampf((hitze - 0.12) / 0.45, 0.0, 1.0); _punkte += q
	_funken.position = Vector3(_x(heiss), 0.07, 0.0); _funken.restart(); klang.emit("anvil", 0.95 + 0.25 * q)
	_wort = "Heiß getroffen!" if q > 0.9 else "Schon etwas kühl"
	(_teile[heiss] as Node3D).scale = Vector3(1.0, 0.8, 1.12)
	if _nr % 5 == 0: _fertiges()
	_weiter()

func _fertiges() -> void:                                                # ein Werkzeug ist fertig und fliegt auf den Stapel
	var n: Node3D = teil(str(STUECKE[_werke.size() % STUECKE.size()])); _werke.append(n); n.scale = Vector3.ONE * 0.7; n.position = Vector3(0, 0.1, 0)
	werfen(n, Vector3(0.62, 0.02 + 0.05 * _werke.size(), -0.12), 0.25, 0.5); create_tween().tween_property(n, "rotation:z", 1.5, 0.5)
	_wort = "Werkzeug fertig!"
	for t in _teile: (t as Node3D).scale = Vector3.ONE
