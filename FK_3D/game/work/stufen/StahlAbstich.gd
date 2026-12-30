extends "res://game/work/BlastGame.gd"
## Stahl auf Stufe 5: Ein Dampfgebläse ersetzt den Blasebalg, und unter den Kammern sammelt sich flüssiger Stahl. Ist der Kessel voll,
## muss man ganz rechts den Hahn öffnen, sonst läuft er über. Aus jedem Abstich wird ein Träger.

const HAHN: Vector3 = Vector3(0.98, 0.30, 0.12)
var voll: bool = false
var abstiche: int = 0
var verpasst: int = 0
var am_hahn: bool = false
var _kessel: MeshInstance3D = null
var _rad: Node3D = null
var _strahl: CPUParticles3D = null
var _reif: MeshInstance3D = null

func titel() -> String: return "Dampfgebläse und Abstich"
func felder() -> Vector2i: return Vector2i(N + 1, 0)
func hilfe() -> String: return "Kammer wählen, [E]: Dampfluft geben. Ist der Kessel rechts voll, dorthin gehen und mit [E] den Hahn öffnen"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 7, "t": 17.0, "s": [
	["m", "Kammern wählen und Flammen zwischen den Marken halten, wie du es kennst. Das Gebläse läuft jetzt mit Dampf."],
	["s", "Neu: Solange die Glut stimmt, füllt sich rechts der Kessel mit Stahl."],
	["e", "Ist er voll, geh ganz nach rechts und öffne mit [E] den Hahn. Sonst läuft er über!"]]}
func guete() -> float: return clampf(0.72 * super.guete() + 0.28 * float(abstiche) / maxf(3.0 * minf(1.0, kurz * 1.4), abstiche + verpasst), 0.0, 1.0)

func aufbauen() -> void:
	super.aufbauen(); _balg.visible = false; _balg = Node3D.new(); add_child(_balg); _balg.position = Vector3(0, 0.16, 0.34); walze(0.085, 0.16, Color("c98a3f"), Vector3(0, 0.0, 0), _balg); walze(0.095, 0.02, Color("5b6670"), Vector3(0, 0.085, 0), _balg); walze(0.02, 0.10, Color("8f9aa3"), Vector3(0, 0.14, 0), _balg)
	schlauch(PackedVector3Array([Vector3(-1.10, 0.06, 0.42), Vector3(-0.4, 0.05, 0.44), Vector3(0.4, 0.05, 0.44), Vector3(0.80, 0.06, 0.42)]), 0.022, Color("8f9aa3")); walze(0.16, 0.50, Color("c98a3f"), Vector3(-1.12, 0.25, 0.25)); walze(0.05, 0.18, Color("5b6670"), Vector3(-1.12, 0.59, 0.25))
	var d: CPUParticles3D = funken(Color("f4f6f7"), Vector3(-1.12, 0.70, 0.25), 14, 0.045); d.gravity = Vector3(0, 0.6, 0); d.emitting = true
	walze(0.17, 0.46, Color("4a4f55"), Vector3(HAHN.x, 0.42, -0.12)); quader(Vector3(0.10, 0.36, 0.02), Color("2c2321"), Vector3(HAHN.x, 0.44, 0.052)); _kessel = quader(Vector3(0.075, 0.34, 0.02), Color("ff9a3c"), Vector3(HAHN.x, 0.44, 0.062), null, 0.7)
	_rad = Node3D.new(); _rad.position = HAHN + Vector3(0, -0.12, 0.0); add_child(_rad); var r: MeshInstance3D = ring(0.07, 0.014, Color("cf4a3e"), Vector3.ZERO); r.reparent(_rad); r.position = Vector3.ZERO; r.rotation.x = PI * 0.5; quader(Vector3(0.13, 0.014, 0.014), Color("cf4a3e"), Vector3.ZERO, _rad); quader(Vector3(0.014, 0.13, 0.014), Color("cf4a3e"), Vector3.ZERO, _rad)
	_reif = ring(0.115, 0.012, Color("ffc15e"), _rad.position + Vector3(0, 0, 0.02)); _reif.rotation.x = PI * 0.5; _strahl = splitter(Color("ffb04a"), _rad.position + Vector3(0, -0.06, 0.05), 40, 0.02)

func schritt(dt: float) -> void:
	var z: Vector2 = zeiger; var d: bool = gedrueckt; var w: int = clampi(roundi((z.x + 1.0) * 0.5 * N), 0, N); am_hahn = w == N
	zeiger.x = mini(w, N - 1) - 1.0; gedrueckt = d and not am_hahn; super.schritt(dt); zeiger = z; gedrueckt = d
	_reif.visible = am_hahn or voll; toenen(_reif, Color("7ddc7a") if voll else Color("ffc15e")); _balg.visible = not am_hahn; var q: float = 1.0 if voll else clampf(_stahl / 4.0, 0.0, 1.0); _kessel.scale.y = maxf(0.02, q); _kessel.position.y = 0.27 + 0.17 * q
	if voll: _wort = "Kessel voll! Hahn auf!"; _kessel.position.x = HAHN.x + 0.004 * sin(zeit * 40.0)
	if d and am_hahn and _pause <= 0.0:
		_pause = 0.25; var tw: Tween = bewegung(); tw.tween_property(_rad, "rotation:z", _rad.rotation.z - PI, 0.35)
		if voll: voll = false; abstiche += 1; _stahl = 0.0; _wort = "Abstich!"; platzen(_strahl, _strahl.position); super._neuer_traeger()
		else: _wort = "Noch nicht voll"; klang.emit("rustle", 0.8)

## Das Grundspiel meldet: genug gute Glut für einen Träger
func _neuer_traeger() -> void:
	if voll: verpasst += 1; _wort = "Übergelaufen!"; klang.emit("splash", 0.6); platzen(_strahl, _strahl.position); return
	voll = true; klang.emit("anvil", 1.7)

func zug() -> Array:
	if voll: return [Vector2(1, 0), am_hahn and _pause <= 0.0]
	var i: int = 0
	for k in N:
		if float(hitze[k]) - float(mitte[k]) < float(hitze[i]) - float(mitte[i]): i = k
	return [Vector2(i * 2.0 / N - 1.0, 0), wahl == i and not am_hahn and float(hitze[i]) < float(mitte[i]) - 0.07 and _pause <= 0.0]
