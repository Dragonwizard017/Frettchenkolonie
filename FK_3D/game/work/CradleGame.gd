extends WorkGame
## Kinderstube: die Wiege schaukeln. Genau dann schubsen, wenn sie umkehrt, und nur so viel, dass der Zeiger im grünen Bereich pendelt.

const TAKT: float = 3.3                         # Schwingungen (rad/s)
const BREMSE: float = 0.30
const GUT_VON: float = 0.21                     # so weit soll sie ausschlagen (rad)
const GUT_BIS: float = 0.36
const STOSS: float = 0.72
var winkel: float = 0.0
var schwung: float = 0.80
var weite: float = 0.24                         # Ausschlag gerade
var schlaf: float = 0.0                         # Sekunden im grünen Bereich
var geweckt: int = 0
var _pause: float = 0.0
var _hand: float = 0.0
var _wiege: Node3D = null
var _baby: Node3D = null
var _pfote: MeshInstance3D = null
var _noten: CPUParticles3D = null
var _marken: Array = []
var _wort: String = "Ganz sanft anschubsen"

func _init() -> void: blickpunkt = Vector3(0.0, 0.62, 0.0)

func hilfe() -> String: return "[E]: anschubsen, wenn die Wiege ganz links ist. Der Zeiger soll im grünen Bereich umkehren"
func meldung() -> String: return "%s   schläft %d %%" % [_wort, roundi(guete() * 100.0)]
func guete() -> float: return clampf(schlaf / (dauer * 0.82) - geweckt * 0.05, 0.0, 1.0)
## Jetzt schubsen? Die Wiege ist links und kehrt gerade um.
func moment() -> bool: return _pause <= 0.0 and winkel < -0.55 * weite and absf(schwung) < 0.42 * weite * TAKT * leicht

func aufbauen() -> void:
	dauer = 27.0 * lerpf(1.0, kurz, 0.5); weite = 0.24; winkel = 0.0; schwung = weite * TAKT
	teil("Wiegengestell"); _wiege = teil("Wiege"); _wiege.position = Vector3(0, 0.86, 0)
	_baby = teil("Wiegenbaby", _wiege); _baby.position = Vector3(-0.27, -0.33, 0.0)
	var stab := BoxMesh.new(); stab.size = Vector3(0.018, 0.42, 0.018); form(stab, stoff(Color("4a3a33")), Vector3(0, 0.21, 0.26), _wiege)
	var k := SphereMesh.new(); k.radius = 0.034; k.height = 0.068; form(k, stoff(Color("f2c14b"), 0.4), Vector3(0, 0.43, 0.26), _wiege)
	for i in range(-14, 15):                                             # Bogen über der Wiege: grün = gut, rot = zu wild
		var a: float = i * 0.04; var b := BoxMesh.new(); b.size = Vector3(0.019, 0.045, 0.012)
		var gut_: bool = absf(a) >= GUT_VON - 0.01 and absf(a) <= GUT_BIS + 0.01
		var m: MeshInstance3D = form(b, stoff(Color("58b26a") if gut_ else (Color("cf4a3e") if absf(a) > GUT_BIS else Color("d8bc86")), 0.45), Vector3(0.52 * sin(a), 0.86 + 0.52 * cos(a), 0.26)); m.rotation.z = -a; _marken.append(m)
	var p := SphereMesh.new(); p.radius = 0.06; p.height = 0.09; _pfote = form(p, stoff(Color("9c6a45")), Vector3(-0.80, 0.52, 0.10))
	_noten = funken(Color("b9c8ff"), Vector3(-0.27, 0.72, 0.0), 6, 0.035); _noten.lifetime = 1.6; _noten.gravity = Vector3(0.05, 0.25, 0); _noten.initial_velocity_max = 0.3; _noten.initial_velocity_min = 0.1

func schritt(dt: float) -> void:
	_pause -= dt; schwung += (-TAKT * TAKT * winkel - BREMSE * schwung) * dt; winkel += schwung * dt
	weite = sqrt(winkel * winkel + (schwung / TAKT) * (schwung / TAKT))
	_wiege.rotation.z = -winkel
	_hand = maxf(0.0, _hand - dt); _pfote.position.x = -0.80 + 0.17 * sin(clampf(_hand / 0.25, 0.0, 1.0) * PI) - 0.10 * winkel
	(_pfote.material_override as StandardMaterial3D).albedo_color = Color("ffd76a") if moment() else Color("9c6a45")
	var ruhig: bool = weite >= GUT_VON - 0.02 * leicht and weite <= GUT_BIS + 0.02 * leicht
	if ruhig: schlaf += dt
	_noten.emitting = ruhig
	_baby.rotation.x = 0.0 if weite < GUT_BIS + 0.06 else 0.18 * sin(zeit * 14.0)
	if _pause <= 0.0: _wort = "Schlaf schön" if ruhig else ("Zu wild, auslaufen lassen" if weite > GUT_BIS else "Ein bisschen mehr")
	if gedrueckt and _pause <= 0.0: _schubsen()

func _schubsen() -> void:
	_hand = 0.25
	if moment(): schwung = maxf(schwung, 0.0) * 0.5 + STOSS; _pause = 0.35; klang.emit("rustle", 1.2); return
	schwung *= 0.45; geweckt += 1; _pause = 0.7; _wort = "Huch! Gegen den Schwung"; klang.emit("dook", 1.7)
