extends WorkGame
## Eintopf: Rezept rühren. Zeiger unten = Zutat wählen und hineinwerfen, Zeiger oben = im Kessel rühren. Wer zu lange nicht rührt, lässt anbrennen.

const ZUTATEN: Array = [["Karotte", "Karotte"], ["Kartoffel", "Kartoffel"], ["Pilz", "Pilz"], ["Zwiebel", "Zwiebel"], ["Kraut", "Kräuter"]]
const R: float = 0.32
var anzahl: int = 7
var gesucht: int = 0
var geschafft: int = 0
var falsch: int = 0
var hitze: float = 0.0                          # 1 = angebrannt
var ruehren: float = 1.0                        # 1 = Zutat ist untergerührt, die nächste darf hinein
var wahl: int = -1
var _angebrannt: float = 0.0
var _loeffel: Node3D = null
var _regal: Array = []
var _marke: MeshInstance3D = null
var _suppe: MeshInstance3D = null
var _blasen: CPUParticles3D = null
var _drin: Array = []
var _kochen: float = 0.0
var _laut: float = 0.0

func _init() -> void: blickpunkt = Vector3(0.0, 0.12, 0.24)

func felder() -> Vector2i: return Vector2i(5, 0) if zeiger.y <= -0.25 else Vector2i.ZERO
func hilfe() -> String: return "Unten: Zutat wählen und mit [E] hineinwerfen. Oben: Löffel bewegen und rühren"
func meldung() -> String:
	if hitze > 0.75: return "Rühren, es brennt an!"
	if ruehren < 1.0: return "Gut unterrühren ..."
	return "Als Nächstes: %s" % ZUTATEN[gesucht][1]

func guete() -> float:
	return clampf(0.75 * float(geschafft) / float(anzahl) + 0.25 * clampf(1.0 - _angebrannt / 4.0, 0.0, 1.0) * minf(1.0, geschafft) - 0.07 * falsch, 0.0, 1.0)

func aufbauen() -> void:
	dauer = 28.0; anzahl = maxi(2, roundi(7.0 * kurz))
	var holz: StandardMaterial3D = stoff(Color("b07b4a"))
	var brett := BoxMesh.new(); brett.size = Vector3(1.55, 0.05, 0.34); form(brett, holz, Vector3(0, -0.10, 0.80))
	for x in [-0.70, 0.70]:
		var bein := BoxMesh.new(); bein.size = Vector3(0.09, 0.93, 0.26); form(bein, holz, Vector3(x, -0.58, 0.80))
	for i in ZUTATEN.size():
		var n := Node3D.new(); n.position = _platz(i); add_child(n); _regal.append(n)
		teil("Schale", n).scale = Vector3.ONE * 0.72
		for k in 2: teil(str(ZUTATEN[i][0]), n).transform = Transform3D(Basis(Vector3.UP, k * 2.0) * Basis(Vector3.FORWARD, 0.35 - 0.7 * k), Vector3(-0.035 + 0.07 * k, 0.05, 0.0))
	_marke = ring(0.15, 0.014, Color("ffc15e"), Vector3.ZERO)
	var d := CylinderMesh.new(); d.top_radius = 0.45; d.bottom_radius = 0.45; d.height = 0.01
	_suppe = form(d, stoff(Color("d98236")), Vector3(0, 0.005, 0))
	_loeffel = teil("Loeffel")
	_blasen = funken(Color("f0b060"), Vector3(0, 0.01, 0), 14, 0.03); _blasen.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_blasen.emission_sphere_radius = 0.3; _blasen.initial_velocity_max = 0.7; _blasen.emitting = true
	gesucht = zufall.randi_range(0, ZUTATEN.size() - 1)

func _platz(i: int) -> Vector3: return Vector3((i - 2) * 0.30, -0.07, 0.80)

func schritt(dt: float) -> void:
	var im_topf: bool = zeiger.y > -0.25
	wahl = -1 if im_topf else clampi(roundi((zeiger.x + 1.0) * 0.5 * 4.0), 0, 4)
	_marke.visible = wahl >= 0
	if wahl >= 0: _marke.position = _platz(wahl) + Vector3(0, 0.09, 0)
	var ziel: Vector3 = Vector3(zeiger.x * R, 0.0, -remap(clampf(zeiger.y, -0.25, 1.0), -0.25, 1.0, -R, R))
	if im_topf:
		_loeffel.position = _loeffel.position.lerp(ziel, minf(1.0, dt * 14.0))
		var kraft: float = minf(tempo, 5.0)
		hitze = maxf(0.0, hitze - kraft * dt * 0.42 * leicht)
		if ruehren < 1.0: ruehren = minf(1.0, ruehren + kraft * dt * 0.25)
		_laut -= dt * kraft
		if _laut <= 0.0 and kraft > 0.5: _laut = 3.0; klang.emit("bubble", 1.1)
	_loeffel.rotation = Vector3(-0.25 + _loeffel.position.z * 0.5, 0.0, -_loeffel.position.x * 0.8)
	hitze = minf(1.0, hitze + dt * 0.15)
	if hitze >= 1.0: _angebrannt += dt
	(_suppe.material_override as StandardMaterial3D).albedo_color = Color("d98236").lerp(Color("4a2a18"), smoothstep(0.55, 1.0, hitze))
	_blasen.speed_scale = 0.6 + hitze * 1.8
	_kochen += dt
	for i in _drin.size():                                              # Zutaten kreisen in der Suppe
		var n: Node3D = _drin[i]; var a: float = i * 2.4 + _kochen * 0.5
		n.position = Vector3(cos(a), 0.0, sin(a)) * (0.12 + 0.03 * (i % 6)) + Vector3(0, -0.05 + 0.012 * sin(_kochen * 3.0 + i), 0)
	for i in _regal.size():                                             # die gesuchte Zutat hüpft leicht
		var hopp: float = absf(sin(zeit * 5.0)) * 0.05 if i == gesucht and ruehren >= 1.0 else 0.0
		(_regal[i] as Node3D).position = _platz(i) + Vector3(0, hopp, 0)
	if gedrueckt and wahl >= 0 and ruehren >= 1.0: _hinein(wahl)

func _hinein(i: int) -> void:
	var n: Node3D = teil(str(ZUTATEN[i][0])); n.position = _platz(i)
	if i == gesucht:
		geschafft += 1; ruehren = 0.0
		werfen(n, Vector3(0, -0.04, 0), 0.35, 0.4, func(): klang.emit("splash", 1.3); _drin.append(n))
		var alt: int = gesucht
		while gesucht == alt: gesucht = zufall.randi_range(0, ZUTATEN.size() - 1)
		if geschafft >= anzahl: fertig = true
	else:
		falsch += 1; klang.emit("rustle", 0.8)
		werfen(n, _platz(i) + Vector3(0.0, -0.9, 0.35), 0.5, 0.6, n.queue_free)
