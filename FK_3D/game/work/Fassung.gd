class_name Fassung
extends WorkGame
## Grundlage der Spielfassungen je Ausbaustufe (v16.47): Punkte, Fortschritt, Meldung und kleine Bauhelfer.

var anzahl: int = 10                            # so viel gibt es zu tun
var nr: int = 0                                 # so viel ist erledigt
var _punkte: float = 0.0
var _wort: String = ""
var _pause: float = 0.0                         # Sperre nach einem Druck
var _schluss: float = -1.0                      # >= 0: Schlussbild läuft

func meldung() -> String: return "%s   (%d von %d)" % [_wort, mini(nr + 1, anzahl), anzahl] if _schluss < 0.0 else _wort
func guete() -> float: return clampf(_punkte / maxf(1.0, anzahl), 0.0, 1.0)
func verlauf() -> float: return clampf(maxf(zeit / dauer, float(nr) / maxf(1.0, anzahl)), 0.0, 1.0)

## So viele wie n, mit Augenklappe oder beim Vormachen weniger
func menge(n: int, mindestens: int = 2) -> int: return maxi(mindestens, roundi(n * kurz))
func strafe(q: float = 0.25) -> void: _punkte = maxf(0.0, _punkte - q)
## Zeigerfeld 0..n-1 und zurück
func feld(n: int) -> int: return clampi(roundi((zeiger.x + 1.0) * 0.5 * (n - 1)), 0, n - 1)
static func feld_x(i: int, n: int) -> float: return i * 2.0 / maxf(1.0, n - 1.0) - 1.0

## Schlussbild: true, solange es läuft. Danach ist die Runde vorbei.
func abschluss(dt: float, sek: float) -> bool:
	if _schluss < 0.0: return false
	_schluss += dt
	if _schluss >= sek: fertig = true
	return true

func quader(gr: Vector3, c: Color, ort: Vector3, eltern: Node3D = null, leuchten: float = 0.0) -> MeshInstance3D:
	var m := BoxMesh.new(); m.size = gr
	return form(m, stoff(c, leuchten), ort, eltern)

func walze(r: float, h: float, c: Color, ort: Vector3, eltern: Node3D = null, leuchten: float = 0.0, oben: float = -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new(); m.bottom_radius = r; m.top_radius = r if oben < 0.0 else oben; m.height = h; m.radial_segments = 20
	return form(m, stoff(c, leuchten), ort, eltern)

func kugel(r: float, c: Color, ort: Vector3, eltern: Node3D = null, leuchten: float = 0.0) -> MeshInstance3D:
	var m := SphereMesh.new(); m.radius = r; m.height = r * 2.0; m.radial_segments = 16; m.rings = 8
	return form(m, stoff(c, leuchten), ort, eltern)

## Rundes Seil oder Rohr durch die Punkte
func schlauch(pts: PackedVector3Array, r: float, c: Color, eltern: Node3D = null, leuchten: float = 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k: int = 8; var n: int = pts.size()
	for i in n:
		var t: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var a: Vector3 = t.cross(Vector3(0.31, 0.12, 0.94)).normalized(); var b: Vector3 = t.cross(a)
		for j in k: var d: Vector3 = a * cos(j * TAU / k) + b * sin(j * TAU / k); st.set_normal(d); st.add_vertex(pts[i] + d * r)
	for i in n - 1:
		for j in k:
			var q: int = (j + 1) % k
			for v in [i * k + j, (i + 1) * k + j, i * k + q, i * k + q, (i + 1) * k + j, (i + 1) * k + q]: st.add_index(v)
	var m: StandardMaterial3D = stoff(c, leuchten); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return form(st.commit(), m, Vector3.ZERO, eltern)

func farbe(n: MeshInstance3D, c: Color, leuchten: float = -1.0) -> void:
	var m: StandardMaterial3D = n.material_override as StandardMaterial3D; m.albedo_color = c
	if m.emission_enabled or leuchten > 0.0: m.emission_enabled = true; m.emission = c
	if leuchten >= 0.0: m.emission_energy_multiplier = leuchten

func schrift(text: String, gr: float, c: Color, ort: Vector3, eltern: Node3D = null) -> Label3D:
	var l := Label3D.new(); l.text = text; l.font = UITheme.font_icon(); l.font_size = 96; l.pixel_size = gr / 96.0; l.modulate = c; l.outline_size = 0; l.position = ort; l.layers = WorkGame._ebene_jetzt
	(eltern if eltern != null else self).add_child(l)
	return l

func splitter(c: Color, ort: Vector3 = Vector3.ZERO, anzahl_: int = 20, gr: float = 0.025) -> CPUParticles3D:
	var p: CPUParticles3D = funken(c, ort, anzahl_, gr); p.one_shot = true; p.explosiveness = 0.95
	return p

func platzen(p: CPUParticles3D, ort: Vector3) -> void: p.position = ort; p.restart()

## Kurz größer werden und zurückfedern
func huepfer(n: Node3D, um: float = 1.25, sek: float = 0.25) -> void:
	var s: Vector3 = n.scale; var t: Tween = bewegung(); n.scale = s * um
	t.tween_property(n, "scale", s, sek).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func aufploppen(n: Node3D, sek: float = 0.3) -> void:
	var s: Vector3 = n.scale; n.scale = s * 0.02
	bewegung().tween_property(n, "scale", s, sek).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func wegwerfen(n: Node3D, ziel: Vector3, hoch: float = 0.3, sek: float = 0.5) -> void: werfen(n, ziel, hoch, sek, n.queue_free)

## Zeitring: zieht sich zusammen und wird im richtigen Moment grün
func zeitring(r: MeshInstance3D, bis: float, vorlauf: float, gut: float) -> void:
	r.visible = bis < vorlauf and bis > -gut * 1.6; r.scale = Vector3.ONE * (1.0 + 1.6 * maxf(0.0, bis) / vorlauf)
	farbe(r, Color("7ddc7a") if absf(bis) < gut else Color("ffc15e"))
