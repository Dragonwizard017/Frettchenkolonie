extends "res://game/work/stufen/BadSchaum.gd"
## Badehaus auf Stufe 5: Die Badelandschaft. Temperatur und Schaum wie bisher, dazu eine Wasserrutsche. Jedes Kind, das hineinplatscht,
## bringt kaltes Wasser mit und schlägt Schaum weg. Wer es kommen sieht, dreht rechtzeitig wärmer.

var _bahn: PackedVector3Array = PackedVector3Array()
var _kind: Node3D = null
var _rutscht: float = -1.0
var _bis: float = 3.0
var _wieviel: int = 0
var _platsch: CPUParticles3D = null

func titel() -> String: return "Die große Badelandschaft"
func hilfe() -> String: return "Temperatur und Schaum halten. Platscht ein Kind von der Rutsche, wird es kälter und der Schaum weniger: gleich nachregeln"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 15.0, "s": [
	["m", "Temperatur mit dem Hebel halten, wie du es kennst."],
	["s", "Neu: Kinder rutschen ins Becken. Platsch, schon ist das Wasser kälter und der Schaum weniger."],
	["e", "Schnell wärmer drehen und mit [E] Seife nachpumpen."]]}

func aufbauen() -> void:
	super.aufbauen()
	for i in 17: var q: float = i / 16.0; _bahn.append(Vector3(lerpf(-1.02, -0.36, q), 0.52 + 0.86 * pow(1.0 - q, 1.6), -0.62 + 0.42 * q + 0.16 * sin(q * PI)))
	schlauch(_bahn, 0.060, Color("e0a12e")); quader(Vector3(0.05, 1.36, 0.05), Color("8a5a38"), Vector3(-1.04, 0.68, -0.66)); _platsch = splitter(Color("a9dcf4"), Vector3(-0.28, 0.46, -0.12), 46, 0.032); _naechstes()

func _naechstes() -> void: _wieviel += 1; _kind = teil("Badekind_%d" % (1 + _wieviel % 3)); _kind.position = _bahn[0] + Vector3(0, 0.07, 0); aufploppen(_kind, 0.25)

func schritt(dt: float) -> void:
	super.schritt(dt); _bis -= dt
	if _rutscht < 0.0:
		if _kind == null and _bis < 2.2: _naechstes()
		if _bis <= 0.0 and _kind != null: _rutscht = 0.0; klang.emit("dook", 1.6)
		return
	_rutscht += dt / 0.8; _kind.position = _bahn[clampi(int(_rutscht * 16.0), 0, 16)] + Vector3(0, 0.07, 0)
	if _rutscht < 1.0: return
	_rutscht = -1.0; _bis = zufall.randf_range(4.6, 5.8) * lerpf(1.0, leicht, 0.5); warm = maxf(0.0, warm - 0.16); schaum = maxf(0.0, schaum - 0.14); platzen(_platsch, _platsch.position); klang.emit("splash", 1.0); _wort = "Platsch!"; var n: Node3D = _kind; _kind = null; wegwerfen(n, Vector3(0.05, 0.15, 0.05), 0.10, 0.3)
