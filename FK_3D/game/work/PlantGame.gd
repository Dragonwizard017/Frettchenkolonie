extends WorkGame
## Garten und Gewächshaus: Beete pflegen. Die Gießkanne gießt, wo sie steht. Pflanzen brauchen genug Wasser, aber nicht zu viel.
## Unkraut mit [E] ausreißen, reife Beeren mit [E] pflücken. Danach wächst dort die nächste Pflanze.

const SPALTEN: int = 4
const REIHEN: int = 2
const N: int = SPALTEN * REIHEN
const BX: float = 0.36                          # wie BEET_X, BEET_Z in tools/gen_innen_dorf.py
const BZ: float = 0.36
const BODEN: float = 0.13
const TROCKEN: float = 0.28
const NASS: float = 0.82
const GIESSEN: float = 0.85                     # Feuchte je Sekunde
const WACHSEN: float = 6.5                      # Sekunden bis zur reifen Pflanze, wenn alles passt
var feuchte: Array = []
var wuchs: Array = []                           # 0..1, 1 = reif
var kraut: Array = []                           # Unkraut da?
var ernte: int = 0
var ziel_ernte: int = 18
var wahl: int = 0
var _durst: Array = []
var _pflanzen: Array = []
var _beeren: Array = []
var _krautbild: Array = []
var _erde: Array = []
var _zeichen: Array = []
var _kanne: Node3D = null
var _wasser: CPUParticles3D = null
var _blatt: CPUParticles3D = null
var _marke: MeshInstance3D = null
var _korb: Node3D = null
var _naechstes: float = 4.0
var _laut: float = 0.0
var _pos: Vector3 = Vector3.ZERO
var _wort: String = "Erst einmal gießen"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.12, 0.0); feld_kamera = Vector3(0.0, 1.20, 1.25); feld_breite = 0.95; feld_hoehe = 0.12

func hilfe() -> String: return "Maus oder Pfeiltasten: Beet gießen, bis der Ring grün ist. [E]: Unkraut ziehen und reife Beeren pflücken"
func meldung() -> String: return "%s   %d gepflückt" % [_wort, ernte]
func guete() -> float: return clampf(float(ernte) / ziel_ernte, 0.0, 1.0)
func felder() -> Vector2i: return Vector2i(SPALTEN, REIHEN)
static func ort(i: int) -> Vector3: return Vector3((i % SPALTEN - (SPALTEN - 1) * 0.5) * BX, BODEN, (0.5 - float(i / SPALTEN)) * BZ)      # Reihe 1 liegt hinten, dorthin geht Pfeil hoch
func reif(i: int) -> bool: return float(wuchs[i]) >= 1.0
func durstig(i: int) -> bool: return float(feuchte[i]) < TROCKEN
func zeiger_fuer(i: int) -> Vector2: return Vector2(i % SPALTEN * 2.0 / (SPALTEN - 1) - 1.0, float(i / SPALTEN) * 2.0 - 1.0)

func aufbauen() -> void:
	var l: float = lerpf(1.0, kurz, 0.8); dauer = 38.0 * l; ziel_ernte = maxi(4, roundi(18.0 * l))
	teil("Beetkasten")
	for i in N:
		feuchte.append(zufall.randf_range(0.15, 0.55)); wuchs.append(zufall.randf_range(0.05, 0.45)); kraut.append(false); _durst.append(zufall.randf_range(0.045, 0.080))
		var c := CylinderMesh.new(); c.top_radius = 0.135; c.bottom_radius = 0.14; c.height = 0.012; c.radial_segments = 18
		_erde.append(form(c, stoff(Color("8a5f3c")), ort(i) + Vector3(0, 0.004, 0)))
		var r: MeshInstance3D = ring(0.162, 0.030, Color(0.4, 0.85, 0.4, 0.95), ort(i) + Vector3(0, 0.012, 0)); r.scale.y = 0.4; _zeichen.append(r)
		var p: Node3D = teil("Beetpflanze"); p.position = ort(i); p.rotation.y = zufall.randf() * TAU; _pflanzen.append(p)
		var bs := Node3D.new(); add_child(bs); bs.position = ort(i); _beeren.append(bs)
		for k in 5:
			var m := SphereMesh.new(); m.radius = 0.030; m.height = 0.058; m.radial_segments = 10; m.rings = 5; var a: float = k * TAU / 5.0 + 0.4
			form(m, stoff(Color("e23b4e"), 0.25), Vector3(cos(a) * 0.105, 0.13 + 0.05 * (k % 2), sin(a) * 0.105), bs)
		var u: Node3D = teil("Unkraut"); u.position = ort(i) + Vector3(0.085, 0, 0.085); u.visible = false; _krautbild.append(u)
	_kanne = teil("Giesskanne")
	_wasser = funken(Color("6cc3ea"), Vector3.ZERO, 34, 0.014); _wasser.lifetime = 0.42; _wasser.direction = Vector3.DOWN; _wasser.spread = 12.0; _wasser.initial_velocity_min = 0.2; _wasser.initial_velocity_max = 0.5
	_wasser.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _wasser.emission_sphere_radius = 0.045
	_blatt = funken(Color("7cc04f"), Vector3.ZERO, 16, 0.022); _blatt.one_shot = true; _blatt.explosiveness = 0.9
	_marke = ring(0.185, 0.014, Color(1.0, 0.95, 0.7, 0.9), Vector3.ZERO); _pos = ort(0)

## Draußen steht der Beetkasten auf einem Steinsockel, der auch am Hang bis in den Boden reicht
func unterbau() -> void:
	var b := BoxMesh.new(); b.size = Vector3(1.52, 1.2, 0.80); form(b, stoff(Color("8d857c")), Vector3(0, -0.59, 0))

func schritt(dt: float) -> void:
	var s: int = clampi(roundi((zeiger.x * 0.5 + 0.5) * (SPALTEN - 1)), 0, SPALTEN - 1); var r: int = clampi(roundi((zeiger.y * 0.5 + 0.5) * (REIHEN - 1)), 0, REIHEN - 1)
	wahl = r * SPALTEN + s; _pos = _pos.lerp(ort(wahl), minf(1.0, dt * 13.0))
	var da: bool = _pos.distance_to(ort(wahl)) < 0.10
	_kanne.position = _pos + Vector3(0.02, 0.50 + 0.008 * sin(zeit * 7.0), 0); _kanne.rotation.z = lerpf(_kanne.rotation.z, 0.42 if da else 0.05, minf(1.0, dt * 9.0))
	_wasser.position = _pos + Vector3(0, 0.47, 0); _wasser.emitting = da; _marke.position = _pos + Vector3(0, 0.02, 0)
	if da:
		feuchte[wahl] = minf(1.0, float(feuchte[wahl]) + dt * GIESSEN); _laut -= dt
		if _laut <= 0.0: _laut = 0.7; klang.emit("water", 1.7)
	if gedrueckt: _greifen(wahl)
	_naechstes -= dt
	if _naechstes <= 0.0:
		_naechstes = zufall.randf_range(2.6, 3.8); var i: int = zufall.randi_range(0, N - 1)
		if not kraut[i] and not reif(i): kraut[i] = true; klang.emit("rustle", 1.7)
	for i in N: _pflanze(i, dt, da and i == wahl)

func _greifen(i: int) -> void:
	_blatt.position = ort(i) + Vector3(0, 0.12, 0)
	if kraut[i]: kraut[i] = false; _wort = "Unkraut weg!"; klang.emit("dig", 1.4); _blatt.restart()
	elif reif(i):
		ernte += 1; wuchs[i] = 0.0; _wort = "Süße Beeren!"; klang.emit("bubble", 1.3 + 0.05 * (ernte % 8)); _blatt.restart()
		for b in (_beeren[i] as Node3D).get_children(): _springt(b as MeshInstance3D, i)
	else: wuchs[i] = maxf(0.0, float(wuchs[i]) - 0.12); _wort = "Noch nicht reif, lass sie wachsen!"; klang.emit("rustle", 0.8)

## Gepflückte Beere hüpft zum Spieler hin aus dem Bild
func _springt(b: MeshInstance3D, i: int) -> void:
	var n: MeshInstance3D = form(b.mesh, b.material_override.duplicate(), ort(i) + b.position)
	werfen(n, Vector3(0.0, 0.25, 1.15) + b.position, 0.35, 0.5, n.queue_free)

func _pflanze(i: int, dt: float, giesst: bool) -> void:
	if not giesst: feuchte[i] = maxf(0.0, float(feuchte[i]) - dt * float(_durst[i]) / leicht)
	var f: float = feuchte[i]; var gut: bool = f >= TROCKEN and f <= NASS; var war: bool = reif(i)
	if gut and not kraut[i]: wuchs[i] = minf(1.0, float(wuchs[i]) + dt / WACHSEN * leicht)
	if reif(i) and not war: _wort = "Da ist etwas reif!"; klang.emit("bubble", 1.9)
	if giesst and f > NASS: _wort = "Halt, zu nass!"
	var g: float = lerpf(0.22, 1.0, float(wuchs[i])); var p: Node3D = _pflanzen[i]
	p.scale = p.scale.lerp(Vector3.ONE * g, minf(1.0, dt * 8.0))
	p.rotation.z = lerpf(p.rotation.z, 0.42 if f < TROCKEN * 0.6 else 0.04 * sin(zeit * 2.0 + i), minf(1.0, dt * 4.0))      # lässt den Kopf hängen
	var b: Node3D = _beeren[i]; b.visible = float(wuchs[i]) > 0.7; b.scale = Vector3.ONE * lerpf(0.72, 1.0, float(wuchs[i])); b.position.y = BODEN + (0.012 * absf(sin(zeit * 6.0)) if reif(i) else 0.0)
	for k in b.get_children(): ((k as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color("e23b4e") if reif(i) else Color("9cc24a"); ((k as MeshInstance3D).material_override as StandardMaterial3D).emission = Color("e23b4e") if reif(i) else Color("55702a")
	(_krautbild[i] as Node3D).visible = kraut[i]; (_krautbild[i] as Node3D).rotation.z = 0.10 * sin(zeit * 5.0 + i)
	((_erde[i] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color("a87444").lerp(Color("2a180f"), clampf(f * 1.1, 0.0, 1.0))
	var m: StandardMaterial3D = (_zeichen[i] as MeshInstance3D).material_override as StandardMaterial3D
	var c: Color = Color(0.40, 0.85, 0.40) if gut else (Color(1.0, 0.72, 0.18) if f < TROCKEN else Color(0.30, 0.55, 1.0))
	m.albedo_color = Color(c, 0.95); m.emission = c
