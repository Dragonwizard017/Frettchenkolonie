extends WorkGame
## Damm, Schleuse, Aquädukt und Bewässerung: das Schleusentor regeln. Rechts soll das Wasser zwischen den grünen Marken stehen, egal wie viel gebraucht wird.

const OBERWASSER: float = 0.66
const BAND: float = 0.050
const TOR_X: float = 0.0
var stand: float = 0.18
var soll: float = 0.30
var bedarf: float = 1.0
var tor: float = 0.4                            # 0 zu, 1 ganz offen
var gut_t: float = 0.0
var _hin: float = 0.30
var _bis: float = 3.2
var _nr: int = 0
var _tor: Node3D = null
var _rad: Node3D = null
var _links: MeshInstance3D = null
var _rechts: MeshInstance3D = null
var _marken: Array = []
var _ente: Node3D = null
var _strahl: CPUParticles3D = null
var _laut: float = 0.0
var _wort: String = "Tor auf: Es darf mehr Wasser kommen"

func _init() -> void:
	blickpunkt = Vector3(0.05, 0.74, 0.0); feld_kamera = Vector3(0.0, 1.05, 2.35); feld_breite = 1.05

func hilfe() -> String: return "Maus auf und ab oder Pfeiltasten: Tor heben und senken. Das Wasser rechts soll zwischen den grünen Marken bleiben"
func meldung() -> String: return "%s   gut geregelt %d %%" % [_wort, roundi(100.0 * gut_t / maxf(0.1, zeit))]
func guete() -> float: return clampf((gut_t / maxf(4.0, zeit) - 0.18) / 0.60, 0.0, 1.0)
static func _zufluss(t: float, h: float) -> float: return 1.7 * t * t * maxf(0.0, OBERWASSER - h)

func aufbauen() -> void:
	dauer = 30.0; teil("Schleuse"); _tor = teil("Schleusentor"); _rad = teil("Schleusenrad"); _rad.position = Vector3(0.0, 1.32, 0.29)
	var w := BoxMesh.new(); w.size = Vector3(1.0, 1.0, 0.42); var nass: StandardMaterial3D = stoff(Color(0.31, 0.68, 0.86, 0.80), 0.0, true); nass.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_links = form(w, nass, Vector3.ZERO); _rechts = form(w, nass, Vector3.ZERO)
	for s in [-1, 1]:
		var b := BoxMesh.new(); b.size = Vector3(0.90, 0.016, 0.03); _marken.append(form(b, stoff(Color("58d26a"), 1.0), Vector3(0.50, 0.0, 0.225)))
	_ente = Node3D.new(); add_child(_ente)                               # ein Entchen zeigt, wie hoch das Wasser steht
	var k := SphereMesh.new(); k.radius = 0.055; k.height = 0.085; form(k, stoff(Color("f2c14b")), Vector3(0, 0.030, 0), _ente)
	var kopf := SphereMesh.new(); kopf.radius = 0.034; kopf.height = 0.068; form(kopf, stoff(Color("f2c14b")), Vector3(0.045, 0.095, 0), _ente)
	var schnabel := PrismMesh.new(); schnabel.size = Vector3(0.022, 0.045, 0.03); form(schnabel, stoff(Color("d07a3c")), Vector3(0.088, 0.092, 0), _ente).rotation.z = -PI * 0.5
	_strahl = funken(Color("bfe6f7"), Vector3(0.08, 0.05, 0.05), 40, 0.022); _strahl.direction = Vector3(1, 0.35, 0); _strahl.spread = 16.0; _strahl.gravity = Vector3(0, -2.0, 0)

func schritt(dt: float) -> void:
	tor = lerpf(tor, zeiger.y * 0.5 + 0.5, minf(1.0, dt * 6.0)); _bis -= dt
	if _bis <= 0.0:
		_nr += 1; _bis = zufall.randf_range(3.6, 4.6); var alt: float = _hin
		while absf(_hin - alt) < 0.10: _hin = zufall.randf_range(0.14, 0.46)
		bedarf = zufall.randf_range(0.75, 1.5); _wort = "Die Felder brauchen mehr" if _hin > alt else "Weniger, sonst wird es nass"; klang.emit("bubble", 1.3)
	soll = move_toward(soll, _hin, dt * 0.16)
	stand = clampf(stand + (_zufluss(tor, stand) - 0.36 * bedarf * stand) * dt, 0.02, 0.64)
	if absf(stand - soll) < BAND * leicht: gut_t += dt
	_tor.position = Vector3(TOR_X, 0.42 * tor, 0.0); _rad.rotation.z = -tor * 7.0
	_links.position = Vector3(-0.50, OBERWASSER * 0.5, -0.03); _links.scale = Vector3(0.93, OBERWASSER + 0.006 * sin(zeit * 3.0), 1.0)
	_rechts.position = Vector3(0.50, stand * 0.5, -0.03); _rechts.scale = Vector3(0.93, stand, 1.0)
	for i in 2: (_marken[i] as Node3D).position.y = soll + (i * 2 - 1) * BAND * leicht
	_ente.position = Vector3(0.62 + 0.12 * sin(zeit * 0.9), stand + 0.006 * sin(zeit * 4.0), 0.05); _ente.rotation.z = 0.08 * sin(zeit * 3.3)
	_strahl.emitting = tor > 0.12; _strahl.initial_velocity_max = 0.5 + 1.2 * tor; _strahl.position.y = 0.04 + 0.2 * tor
	_laut -= dt
	if _laut <= 0.0 and tor > 0.15: _laut = 1.3; klang.emit("water", 0.8 + 0.4 * tor)
