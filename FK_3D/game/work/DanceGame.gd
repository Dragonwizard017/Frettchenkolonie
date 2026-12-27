extends WorkGame
## Taverne: Tanzen. Die Lampen am Boden zeigen den nächsten Schritt. Rechtzeitig auf die leuchtende Platte hüpfen.

const PLATTEN: int = 4
const B: float = 0.62
const FARBEN: Array = [Color("e0574a"), Color("f0b93c"), Color("58b26a"), Color("4c8fd0")]
var schritte: Array = []
var takt: float = 0.95                          # Sekunden je Schritt, wird schneller
var treffer: int = 0
var gezaehlt: int = 0
var folge: int = 0
var wahl: int = 1
var _t: float = -0.6
var _platten: Array = []
var _tanz: Node3D = null
var _uhr: MeshInstance3D = null
var _konfetti: CPUParticles3D = null
var _x: float = 0.0
var _hopp: float = 0.0
var _wort: String = "Und eins, zwei ..."

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.42, 0.0); feld_kamera = Vector3(0.0, 1.25, 2.35)

func hilfe() -> String: return "Maus oder ◀ ▶: auf die leuchtende Platte hüpfen, bevor der Ring sich schließt"
func meldung() -> String: return _wort if folge < 3 else "%s   %d in Folge" % [_wort, folge]
func verlauf() -> float: return float(gezaehlt) / maxf(1.0, schritte.size())
func guete() -> float: return clampf((float(treffer) / maxf(1.0, schritte.size()) - 0.2) / 0.75, 0.0, 1.0)
func felder() -> Vector2i: return Vector2i(PLATTEN, 1)
## Die gerade leuchtende Platte, -1 = noch keine
func dran() -> int: return int(schritte[gezaehlt]) if _t >= 0.0 and gezaehlt < schritte.size() else -1
static func _px(i: int) -> float: return (i - (PLATTEN - 1) * 0.5) * B

func aufbauen() -> void:
	dauer = 38.0
	var n: int = maxi(8, roundi(30.0 * kurz)); var alt: int = 1
	for i in n:
		var s: int = alt
		while s == alt: s = clampi(alt + zufall.randi_range(-2, 2), 0, PLATTEN - 1)
		schritte.append(s); alt = s
	for i in PLATTEN:
		var p: Node3D = teil("Platte"); p.position = Vector3(_px(i), 0.0, 0.0)
		var m := CylinderMesh.new(); m.top_radius = 0.225; m.bottom_radius = 0.225; m.height = 0.02; m.radial_segments = 24
		_platten.append(form(m, stoff(FARBEN[i], 0.05), Vector3(_px(i), 0.062, 0.0)))
	_uhr = ring(1.0, 0.07, Color(1.0, 0.96, 0.8, 0.9), Vector3.ZERO)
	_tanz = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D; _tanz.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE; add_child(_tanz)
	FerretLook.anziehen(_tanz, FerretLook.aus_zahl(4711)); ebene(_tanz)
	var ap: AnimationPlayer = _tanz.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null and ap.has_animation("Dance"): FerretAnimUtil.ensure_loops(ap); ap.play("Dance")
	_konfetti = funken(Color("ffd76a"), Vector3.ZERO, 18, 0.028); _konfetti.one_shot = true; _konfetti.explosiveness = 0.9

func schritt(dt: float) -> void:
	var neu: int = clampi(roundi((zeiger.x * 0.5 + 0.5) * (PLATTEN - 1)), 0, PLATTEN - 1)
	if neu != wahl: wahl = neu; _hopp = 1.0
	_hopp = move_toward(_hopp, 0.0, dt * 4.5); _x = lerpf(_x, _px(wahl), minf(1.0, dt * 14.0))
	_tanz.position = Vector3(_x, 0.075 + 0.16 * sin(_hopp * PI), 0.0)
	takt = lerpf(0.98, 0.70, verlauf()); _t += dt
	var d: int = dran(); var q: float = clampf(_t / takt, 0.0, 1.0)
	for i in PLATTEN: ((_platten[i] as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 1.5 if i == d else 0.05
	_uhr.visible = d >= 0
	if d >= 0: _uhr.position = Vector3(_px(d), 0.085, 0.0); _uhr.scale = Vector3.ONE * lerpf(0.42, 0.235, q)
	if _t < takt or d < 0: return
	_t = 0.0; gezaehlt += 1
	if wahl == d:
		treffer += 1; folge += 1; _wort = "Schwungvoll!" if folge >= 6 else "Im Takt"; klang.emit("bubble", [1.0, 1.25, 1.5, 1.9][d])
		_konfetti.position = Vector3(_px(d), 0.2, 0.1); _konfetti.restart()
	else: folge = 0; _wort = "Aus dem Takt"; klang.emit("rustle", 0.7)
	if gezaehlt >= schritte.size(): fertig = true
