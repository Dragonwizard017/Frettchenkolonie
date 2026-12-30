extends Fassung
## Kinderstube auf Stufe 5: Zwillinge! Zwei Wiegen wie bisher, jede schwingt in ihrem eigenen Takt. Für jeden guten Schubs
## springt ein Schäfchen von einer Wiege zur anderen.

const Wiege := preload("res://game/work/CradleGame.gd")
const X: float = 0.62
var wiegen: Array = []
var wahl: int = 0
var schafe: int = 0
var _zaehler: Label3D = null
var _marke: MeshInstance3D = null
var _sterne: CPUParticles3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.62, 0.0)
func felder() -> Vector2i: return Vector2i(2, 0)
func titel() -> String: return "Zwillinge und Schäfchen"
func hilfe() -> String: return "Links oder rechts: Wiege wählen. [E]: anschubsen, wenn sie ganz links ist und die Pfote leuchtet"
func meldung() -> String: return "%s   schlafen %d %%" % [_wort, roundi(guete() * 100.0)]
func verlauf() -> float: return clampf(zeit / dauer, 0.0, 1.0)
func guete() -> float: return clampf((wiegen[0].guete() + wiegen[1].guete()) * 0.5, 0.0, 1.0) if wiegen.size() == 2 else 0.0
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 15.0, "s": [
	["s", "Neu: Es sind Zwillinge! Zwei Wiegen, und jede schwingt in ihrem eigenen Takt."],
	["m", "Geh zu der Wiege, die gerade mehr Schwung braucht."],
	["e", "[E]: sanft anschubsen, wenn sie ganz links ist. Jeder gute Schubs lässt ein Schäfchen springen."]]}

func aufbauen() -> void:
	_wort = "Pssst, zwei auf einmal"; blick(Vector3(0.0, 1.05, 2.25), Vector3(0.0, 0.66, 0.0))
	for i in 2:
		var w: WorkGame = Wiege.new(); w.kurz = kurz; w.leicht = leicht * 1.15; w.vorfuehrung = vorfuehrung; w.zufall.seed = zufall.randi(); add_child(w); w.position = Vector3(X * (2 * i - 1), 0, 0); w.scale = Vector3.ONE * 0.74; w.klang.connect(_weiter_klingen); w.aufbauen(); wiegen.append(w)
	var b: WorkGame = wiegen[1]; b.winkel = 0.24; b.schwung = 0.0; dauer = wiegen[0].dauer; _marke = ring(0.30, 0.016, Color("ffc15e"), Vector3.ZERO); _sterne = splitter(Color("fff2a8"), Vector3.ZERO, 16, 0.02); _zaehler = schrift("0", 0.20, Color("fff6d0"), Vector3(0, 0.30, 0.42)); _zaehler.outline_size = 20; _zaehler.outline_modulate = Color("3a2417")

func _weiter_klingen(n: String, hoch: float) -> void: klang.emit(n, hoch)

func schritt(dt: float) -> void:
	wahl = 1 if zeiger.x > 0.0 else 0; _marke.position = Vector3(X * (2 * wahl - 1), 0.02, 0.0)
	for i in 2:
		var w: WorkGame = wiegen[i]; var gut: bool = gedrueckt and i == wahl and w.moment(); w.zeit = zeit; w.zeiger = Vector2.ZERO; w.gedrueckt = gedrueckt and i == wahl; w.schritt(dt)
		if gut: _schaf(i)
	_wort = str(wiegen[wahl]._wort)

func _schaf(i: int) -> void:
	schafe += 1; _zaehler.text = str(schafe); var s: float = 2.0 * i - 1.0; var n: Node3D = teil("Schaefchen"); n.scale = Vector3.ONE * 0.8; n.position = Vector3(X * s * 0.8, 0.98, 0.10)
	if s < 0.0: n.rotation.y = PI
	wegwerfen(n, Vector3(-X * s * 0.8, 0.98, 0.10), 0.28, 0.9); platzen(_sterne, Vector3(0, 1.25, 0.1))

func zug() -> Array:
	var i: int = 0 if float(wiegen[0].weite) <= float(wiegen[1].weite) else 1
	if wiegen[1 - i].moment() and float(wiegen[1 - i].weite) < 0.27: i = 1 - i
	return [Vector2(2.0 * i - 1.0, 0), wahl == i and wiegen[i].moment() and float(wiegen[i].weite) < 0.29]
