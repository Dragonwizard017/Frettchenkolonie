extends Fassung
## Pläne ab Stufe 3: Ein Modell der neuen Steinbrücke. Links und rechts müssen gleich schnell wachsen, sonst passt der Schlussstein nicht.

const TISCH: float = -0.47                      # Tischplatte unter dem Ursprung
const R0: float = 0.42
const R1: float = 0.60
const START: float = 0.10                       # Winkel, bei dem die Steine anfangen
const EINHEIT: float = (PI * 0.5 - START - 0.17) / 6.0
const MUSTER: Array = [[[3, 1, 2], 3], [[2, 2], 2], [[3, 2, 1], 3], [[1, 1], 1], [[2, 1, 1], 2], [[3, 3], 3]]
var schlange: Array = []
var seite: Array = [0, 0]
var _steine: Array = []
var _wartend: Array = []
var _kipp: float = 0.0
var _bogen: Node3D = null
var _geister: Array = []
var _bruecken: int = 0

func titel() -> String: return "Eine Brücke mauern"
func felder() -> Vector2i: return Vector2i(2, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Seite wählen. [E]: Stein setzen. Am Ende müssen beide Seiten gleich hoch sein"
func meldung() -> String: return "%s   (Brücke %d von %d)" % [_wort, mini(nr + 1, anzahl), anzahl]
func wahl() -> int: return 0 if zeiger.x < 0.0 else 1
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 18.0, "v": 9.0, "s": [
	["s", "Vorn liegt der nächste Stein, daneben der übernächste. Es gibt kleine, mittlere und große."],
	["m", "Nach links und rechts: Wähle die Seite, die gerade niedriger ist."],
	["e", "[E] drücken: Der Stein wird gesetzt. Sind beide Seiten gleich hoch, passt der goldene Schlussstein."]]}

func aufbauen() -> void:
	dauer = 37.0; anzahl = menge(4, 2); blick(Vector3(0.0, 0.42, 1.42), Vector3(0.0, -0.12, 0.0)); _wort = "Setz auf die niedrigere Seite"
	quader(Vector3(1.9, 0.02, 0.62), Color("6fb8ee"), Vector3(0, TISCH + 0.012, -0.05)); quader(Vector3(2.0, 0.018, 0.72), Color("5c9443"), Vector3(0, TISCH + 0.008, -0.05)); _neu()

func _neu() -> void:
	_bogen = Node3D.new(); _bogen.position = Vector3(0, TISCH + 0.06, -0.05); add_child(_bogen); seite = [0, 0]; schlange = []; _steine = []; _wartend = []; var rest: int = 6
	for s in [-1.0, 1.0]: quader(Vector3(0.24, 0.10, 0.30), Color("8f8476"), Vector3(0.51 * s, -0.01, 0), _bogen)
	while rest > 0:
		var m: Array = MUSTER[zufall.randi_range(0, MUSTER.size() - 1)]
		if int(m[1]) <= rest: schlange.append_array(m[0]); rest -= int(m[1])
	for s in 2:
		var g: MeshInstance3D = keil(1, Color("ffe08a"), _bogen, 0.6); _geister.append(g)
	for i in mini(3, schlange.size()): _vorrat()
	_ruecken(); _pause = 0.3

## Ein Bogenstein mit dem Winkel n * EINHEIT, von 0 an gegen den Uhrzeigersinn
func keil(n: float, c: Color, eltern: Node3D, leuchten: float = 0.0, tiefe: float = 0.26) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var w: float = n * EINHEIT - 0.012; var k: int = 4; var z: float = tiefe * 0.5
	var q: Callable = func(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, nn: Vector3):
		for v in [a, cc, b, a, d, cc]: st.set_normal(nn); st.add_vertex(v)
	for i in k:
		var a0: float = w * i / k; var a1: float = w * (i + 1) / k; var e0 := Vector3(cos(a0), sin(a0), 0); var e1 := Vector3(cos(a1), sin(a1), 0); var v := Vector3(0, 0, z)
		q.call(e0 * R0 + v, e0 * R1 + v, e1 * R1 + v, e1 * R0 + v, Vector3.BACK); q.call(e0 * R1 + v, e0 * R1 - v, e1 * R1 - v, e1 * R1 + v, (e0 + e1).normalized()); q.call(e0 * R0 - v, e0 * R0 + v, e1 * R0 + v, e1 * R0 - v, -(e0 + e1).normalized())
	for a in [[0.0, -1.0], [w, 1.0]]:
		var e := Vector3(cos(a[0]), sin(a[0]), 0); var v := Vector3(0, 0, z); var nn: Vector3 = Vector3(-e.y, e.x, 0) * float(a[1]); q.call(e * R0 + v, e * R1 + v, e * R1 - v, e * R0 - v, nn)
	var m: StandardMaterial3D = stoff(c, leuchten); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return form(st.commit(), m, Vector3.ZERO, eltern)

const FARBEN: Array = ["b59a72", "9a8160", "7f6a50"]
func _vorrat() -> void:
	var i: int = _wartend.size(); var n: int = int(schlange[i]); var k: MeshInstance3D = keil(n, Color(FARBEN[n - 1]), self); _wartend.append(k)

func _ruecken() -> void:
	for i in _wartend.size():
		var k: MeshInstance3D = _wartend[i]; var gr: float = 0.95 if i == 0 else 0.6; var n: int = int(schlange[i])
		k.scale = Vector3.ONE * gr; k.rotation = Vector3(0, 0, PI * 0.5 - n * EINHEIT * 0.5); k.position = Vector3([0.0, 0.34, 0.60][i], TISCH + 0.04 - R0 * gr, 0.42)
	for s in 2:
		var g: MeshInstance3D = _geister[s]
		if schlange.is_empty(): g.visible = false; continue
		var n: int = int(schlange[0]); g.visible = s == wahl(); g.scale = Vector3(1, 1, 1.04); _setzen(g, s, int(seite[s]), n)

func _setzen(k: Node3D, s: int, ab: int, n: int) -> void:
	var a: float = START + ab * EINHEIT
	if s == 1: k.rotation = Vector3(0, 0, a)
	else: k.rotation = Vector3(0, 0, PI - a - n * EINHEIT + 0.012)

func schritt(dt: float) -> void:
	_pause -= dt; var d: int = int(seite[1]) - int(seite[0]); _kipp = lerpf(_kipp, -0.035 * d, minf(1.0, dt * 4.0))
	if _bogen != null: _bogen.rotation.z = _kipp + 0.006 * sin(zeit * 7.0) * absi(d)
	if schlange.is_empty() and _pause <= 0.0:
		if nr >= anzahl: fertig = true
		else: _neu()
		return
	for s in 2: (_geister[-2 + s] as Node3D).visible = s == wahl() and not schlange.is_empty() and fmod(zeit, 0.5) < 0.34
	if gedrueckt and _pause <= 0.0 and not schlange.is_empty(): _legen(wahl())

func _legen(s: int) -> void:
	var n: int = int(schlange.pop_front()); var k: MeshInstance3D = _wartend.pop_front(); k.get_parent().remove_child(k); _bogen.add_child(k); k.position = Vector3.ZERO; k.scale = Vector3.ONE; _setzen(k, s, int(seite[s]), n); seite[s] += n; huepfer(k, 1.08); _pause = 0.24
	klang.emit("pick", 0.7 + 0.08 * int(seite[s])); var d: int = absi(int(seite[0]) - int(seite[1])); _wort = "Gleich hoch" if d == 0 else "Jetzt die andere Seite"
	for i in mini(3, schlange.size()):
		if _wartend.size() <= i: _vorrat()
	if d >= 4 or int(seite[s]) > 7: _einsturz(); return
	if schlange.is_empty(): _schlussstein(d)
	else: _geister = _geister.slice(-2); _ruecken()

func _schlussstein(d: int) -> void:
	nr += 1; _punkte += [1.0, 0.45, 0.2, 0.0][mini(3, d)]; _pause = 1.0
	for s in 2: (_geister[-2 + s] as Node3D).visible = false
	var k: MeshInstance3D = keil(0.34 / EINHEIT, Color("f2b632"), _bogen, 0.25, 0.30); k.rotation.z = PI * 0.5 - 0.17; k.position.y = 0.5; bewegung().tween_property(k, "position:y", 0.0 if d == 0 else 0.10, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if d == 0: klang.emit("anvil", 1.4); _wort = "Der Schlussstein sitzt!"
	else: klang.emit("hammer", 0.6); _wort = "Der Schlussstein klemmt"
	_weg(0.75)

func _weg(nach: float) -> void:
	var alt: Node3D = _bogen; _bogen = null; var t: Tween = bewegung(); t.tween_interval(nach); t.tween_property(alt, "position", Vector3(-1.0 if _bruecken % 2 == 0 else 1.0, TISCH - 0.1, -0.9), 0.35); t.parallel().tween_property(alt, "scale", Vector3.ONE * 0.05, 0.35); t.tween_callback(alt.queue_free); _bruecken += 1

func _einsturz() -> void:
	nr += 1; _pause = 1.0; _wort = "Zu einseitig, alles rutscht!"; klang.emit("chop", 0.5); schlange = []
	for k in _wartend: (k as Node).queue_free()
	_wartend = []; bewegung().tween_property(_bogen, "rotation:z", signf(_kipp) * 0.5, 0.4); _weg(0.5)

func zug() -> Array:
	if schlange.is_empty(): return [zeiger, false]
	var s: int = 0 if int(seite[0]) < int(seite[1]) or (int(seite[0]) == int(seite[1]) and nr % 2 == 0) else 1
	return [Vector2(-0.8 if s == 0 else 0.8, 0), wahl() == s and _pause <= -0.18]
