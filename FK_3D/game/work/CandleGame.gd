extends WorkGame
## Rathaus: Festkerzen anzünden. Der Zugwind bläst sie aus: Wo eine Flamme zittert, schützend die Pfote davorhalten.

const KERZEN: int = 7
const B: float = 0.225
var an: Array = []
var zug: Array = []                             # Sekunden, bis sie ausgeht; -1 = kein Zug
var wahl: int = 3
var _takt: float = 2.6
var _summe: float = 0.0
var _gezaehlt: float = 0.0
var _flammen: Array = []
var _kerzen: Array = []
var _lampen: OmniLight3D = null
var _span: Node3D = null
var _pfote: MeshInstance3D = null
var _x: float = 0.0
var _rauch: CPUParticles3D = null
var _wort: String = "Alle anzünden"

const WARNUNG: float = 1.35

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.46, 0.0); feld_kamera = Vector3(0.0, 0.95, 1.65)

func hilfe() -> String: return "Maus oder ◀ ▶: Kerze wählen, [E] anzünden. Zittert eine Flamme, dort bleiben und schützen"
func meldung() -> String: return "%s   %d von %d brennen" % [_wort, an.count(true), KERZEN]
func guete() -> float: return clampf((_summe / maxf(1.0, _gezaehlt) - 0.60) / 0.30, 0.0, 1.0)
func felder() -> Vector2i: return Vector2i(KERZEN, 1)
static func _px(i: int) -> float: return (i - (KERZEN - 1) * 0.5) * B
static func _py(i: int) -> float: return 0.20 + 0.055 * (3 - absi(i - 3))

func aufbauen() -> void:
	dauer = 28.0 * lerpf(1.0, kurz, 0.8)
	teil("Leuchter")
	for i in KERZEN:
		var k: Node3D = teil("Kerze"); k.position = Vector3(_px(i), _py(i), 0.0); _kerzen.append(k)
		var m := SphereMesh.new(); m.radius = 0.024; m.height = 0.085; m.radial_segments = 10; m.rings = 6
		_flammen.append(form(m, stoff(Color("ffc24a"), 2.2), Vector3(_px(i), _py(i) + 0.285, 0.0)))
		an.append(false); zug.append(-1.0)
	_lampen = OmniLight3D.new(); _lampen.position = Vector3(0, 0.85, 0.45); _lampen.light_color = Color(1.0, 0.78, 0.45); _lampen.omni_range = 2.6; _lampen.light_cull_mask = _ebene_jetzt; add_child(_lampen)
	_span = teil("Kienspan")
	var r := TorusMesh.new(); r.inner_radius = 0.075; r.outer_radius = 0.088; r.rings = 24; r.ring_segments = 6
	_pfote = form(r, stoff(Color(1.0, 0.95, 0.75, 0.8), 0.4, true), Vector3.ZERO)
	_rauch = funken(Color(0.8, 0.8, 0.8), Vector3.ZERO, 10, 0.018); _rauch.gravity = Vector3(0, 0.5, 0); _rauch.one_shot = true

func schritt(dt: float) -> void:
	var neu: int = clampi(roundi((zeiger.x * 0.5 + 0.5) * (KERZEN - 1)), 0, KERZEN - 1)
	wahl = neu; _x = lerpf(_x, _px(wahl), minf(1.0, dt * 18.0))
	_span.position = Vector3(_x, _py(wahl) + 0.33, 0.05); _pfote.position = Vector3(_x, _py(wahl) + 0.10, 0.0)
	if gedrueckt and not an[wahl]: an[wahl] = true; zug[wahl] = -1.0; klang.emit("rustle", 1.8); _wort = "Alle brennen!" if an.count(true) == KERZEN else "Brennt"
	_takt -= dt
	if _takt <= 0.0:
		_takt = zufall.randf_range(1.15, 1.75); var brennt: Array = []
		for i in KERZEN:
			if an[i] and float(zug[i]) < 0.0 and i != wahl: brennt.append(i)
		if brennt.size() > 1: zug[brennt[zufall.randi_range(0, brennt.size() - 1)]] = WARNUNG * leicht; klang.emit("wind", 1.9)
	for i in KERZEN:
		var f: MeshInstance3D = _flammen[i]; f.visible = an[i]
		if float(zug[i]) >= 0.0 and an[i]:
			zug[i] = float(zug[i]) - dt * (1.0 if i != wahl else 0.0)
			if i == wahl: zug[i] = -1.0; _wort = "Beschützt!"; klang.emit("bubble", 1.4)
			elif float(zug[i]) < 0.0:
				an[i] = false; _wort = "Ausgeblasen!"; klang.emit("wind", 1.3); _rauch.position = f.position; _rauch.restart()
		var z: bool = float(zug[i]) >= 0.0
		f.rotation.z = (0.9 + 0.35 * sin(zeit * 27.0)) if z else 0.06 * sin(zeit * 5.0 + i * 1.3); f.scale = Vector3.ONE * (0.75 + 0.2 * sin(zeit * 31.0) if z else 1.0 + 0.08 * sin(zeit * 9.0 + i))
		(f.material_override as StandardMaterial3D).emission = Color("ff7a3a") if z else Color("ffc24a")
	_lampen.light_energy = 0.22 * an.count(true)
	if zeit > 4.0: _gezaehlt += dt; _summe += dt * an.count(true) / KERZEN
