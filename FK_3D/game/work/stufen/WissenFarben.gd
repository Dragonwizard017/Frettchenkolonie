extends Fassung
## Wissen ab Stufe 2: Farben mischen. Dieselben Kolben, derselbe Kessel: Zwei Farben ergeben eine neue. Misch genau die auf der Karte.
## Darauf bauen auf: WissenErhitzen (3), WissenKarussell (4) und WissenKreisel (5).

const FARBEN: Array = [Color("d93a30"), Color("f2c430"), Color("2f6fd0"), Color("f4f1e6")]
const PAARE: Array = [[0, 1, "ee8a26", "Orange"], [1, 2, "3f9a48", "Grün"], [0, 2, "7c3fa0", "Violett"], [0, 3, "e08890", "Rosa"], [2, 3, "78aee0", "Hellblau"], [1, 3, "e2c868", "Hellgelb"]]
var ziel: int = 0
var drin: Array = []
var wahl: int = 0                                # gewählter Kolben (nicht der Platz)
var platz: Array = [0, 1, 2, 3]                  # platz[Kolben] = wo er gerade steht
var _karte: MeshInstance3D = null
var _suppe: MeshInstance3D = null
var _kolben: Array = []
var _guss: Array = [0.0, 0.0, 0.0, 0.0]
var _marke: MeshInstance3D = null
var _dampf: CPUParticles3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.18, 0.0)

func felder() -> Vector2i: return Vector2i(4, 0)
func titel() -> String: return "Farben mischen"
func hilfe() -> String: return "Maus oder Pfeiltasten: Kolben wählen, [E]: gießen. Zwei Farben ergeben zusammen die Farbe auf der Karte"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 14.0, "s": [
	["s", "Die Karte zeigt, welche Farbe entstehen soll."],
	["m", "Links und rechts: einen Kolben wählen. Was ergibt zusammen diese Farbe?"],
	["e", "[E] gießt ihn in den Kessel. Dann den zweiten."]]}

func aufbauen() -> void:
	dauer = 38.0; anzahl = menge(10, 3); blick(Vector3(0.0, 0.80, 1.18), Vector3(0.0, 0.20, 0.0)); teil("Kesselchen").position = Vector3(0, 0, -0.16); _suppe = walze(0.165, 0.01, Color("dfeef0"), Vector3(0, 0.215, -0.16), null, 0.15)
	for i in 4:
		var n := Node3D.new(); n.position = _ort(i); add_child(n); _kolben.append(n); var k: MeshInstance3D = kugel(0.080, FARBEN[i], Vector3(0, 0.072, 0), n); k.scale.y = 0.8; walze(0.026, 0.09, FARBEN[i].lightened(0.35), Vector3(0, 0.165, 0), n); walze(0.032, 0.03, Color("b07a4a"), Vector3(0, 0.215, 0), n)
	quader(Vector3(0.46, 0.36, 0.02), Color("8a5a38"), Vector3(0.0, 0.56, -0.40)); _karte = quader(Vector3(0.38, 0.28, 0.024), Color.WHITE, Vector3(0.0, 0.56, -0.395)); walze(0.015, 0.40, Color("8a5a38"), Vector3(0, 0.20, -0.41))
	_marke = ring(0.115, 0.012, Color("ffc15e"), Vector3.ZERO); _dampf = splitter(Color.WHITE, Vector3(0, 0.25, -0.16), 24, 0.03); _dampf.gravity = Vector3(0, 0.5, 0); _neu()

static func _ort(i: int) -> Vector3: return Vector3((i - 1.5) * 0.31, 0.0, 0.26)

func _neu() -> void: ziel = (ziel + zufall.randi_range(1, 5)) % 6; drin = []; farbe(_karte, Color(PAARE[ziel][2]).darkened(0.30)); farbe(_suppe, Color("dfeef0"), 0.15); _wort = "Bitte: %s" % PAARE[ziel][3]

func schritt(dt: float) -> void:
	_pause -= dt; wahl = platz.find(feld(4)); _marke.position = _ort(platz[wahl]) + Vector3(0, 0.012, 0)
	for i in 4: _guss[i] = maxf(0.0, _guss[i] - dt * 3.0); var k: float = sin(_guss[i] * PI); (_kolben[i] as Node3D).position = _stand(i).lerp(Vector3((float(platz[i]) - 1.5) * 0.12, 0.34, -0.04), k); (_kolben[i] as Node3D).rotation.x = -1.7 * k
	if abschluss(dt, 0.9): return
	if drin.size() == 2:
		_danach(dt)
		return
	if gedrueckt and _pause <= 0.0:
		_pause = 0.26; _guss[wahl] = 1.0; klang.emit("bubble", 1.0 + 0.2 * wahl)
		if drin.has(wahl): _wort = "Davon ist schon etwas drin"; return
		drin.append(wahl)
		if drin.size() == 1: farbe(_suppe, FARBEN[wahl]); return
		drin.sort(); _pause = 0.65; var ist: Color = Color("6b5140")
		for p in PAARE:
			if [p[0], p[1]] == drin: ist = Color(p[2]).darkened(0.30)
		farbe(_suppe, ist, 0.3); ((_dampf.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = ist; platzen(_dampf, _dampf.position)
		var gut: bool = drin == [PAARE[ziel][0], PAARE[ziel][1]]
		if gut: _wort = "%s, genau!" % PAARE[ziel][3]; klang.emit("anvil", 1.4)
		else: _wort = "Das ist eine andere Farbe"; klang.emit("dook", 0.9)
		_gemischt(gut)

func _stand(i: int) -> Vector3: return _ort(platz[i])
## Zwei Farben sind im Kessel. Spätere Stufen machen hier weiter.
func _gemischt(gut: bool) -> void:
	nr += 1; _punkte += 1.0 if gut else 0.0
	if nr >= anzahl: _schluss = 0.0; _wort = "Ein ganzer Regenbogen!"
func _danach(_dt: float) -> void:
	if _pause <= 0.0: _neu()

func zug() -> Array:
	if drin.size() == 2: return [zeiger, false]
	var i: int = PAARE[ziel][0] if not drin.has(PAARE[ziel][0]) else PAARE[ziel][1]; return [Vector2(feld_x(platz[i], 4), 0), wahl == i and _pause <= 0.0]
