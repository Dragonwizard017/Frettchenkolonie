class_name BaumRaum
extends InteriorRoom
## Das Innere des Frettchenbaums (v16.51): bis zu fünf Etagen im hohlen Stamm (tools/gen_innen_baum.py). Je Stufe des Baums kommt eine dazu.
## Man läuft über Rampen an der Wand hinauf, ab der Eisenbahnzeit fährt ein Aufzug. Gezeichnet werden nur die eigene Etage und ihre Nachbarn.

const HOCH: float = 4.6                         # Etagenhöhe
const NAMEN: Array = ["Wurzelhalle", "Ratsstube", "Kartenraum", "Maschinenraum", "Sternenkuppel"]
const WOZU: Array = ["Feuer, Schlafmulden und Vorräte", "Ratstisch und Archiv", "Kartentisch mit der ganzen Kolonie", "Dampfkessel und Modellbahn", "Fernrohr, Chronik und Erinnerungen"]
const AUFZUG_AB: int = 4                        # ab dieser Stufe fährt der Aufzug
## Orte, an denen es etwas zu sehen gibt -> wie nah man stehen muss
const REICHT: Dictionary = {"AUFZUG": 1.5, "KARTE": 3.3, "BAHN": 3.1, "AUSSICHT": 1.6, "CHRONIK": 1.6}

var etagen: int = 1
var jetzt: int = 0                              # Etage, von der aus gerade gezeichnet wird
var karte: Kartentisch = null
var bahn: Modellbahn = null
var _boden: Dictionary = {}                     # Etage -> Knoten aus dem Modell
var _licht_auf: Dictionary = {}                 # Etage -> Lampen
var _kabine: Node3D = null
var _fahrt: Dictionary = {}                     # leer = der Aufzug steht

func _anker_lesen(modell: Node3D) -> void:
	etagen = clampi(gebaeude.level if gebaeude != null else 1, 1, 5)
	super(modell)
	for k in range(1, 6): _boden[k] = modell.get_node("Etage_%d" % k); _licht_auf[k] = []
	for l in _lampen: (_licht_auf[etage_von((l[0] as Node3D).position.y)] as Array).append(l[0])

## "Kol_12_E3" gehört zu Etage 3. Was der Baum noch nicht hat, gibt es auch nicht. Gestempelt wird im Ratssaal, sobald er da ist.
func _anker_name(n: String) -> String:
	var i: int = n.rfind("_E")
	if i < 0 or not n.substr(i + 2).is_valid_int(): return n
	var k: int = int(n.substr(i + 2)); var kurz: String = n.substr(0, i)
	if k > etagen: return ""
	if kurz.begins_with("Arbeit_") or kurz.begins_with("Kamera_"): return kurz if k == mini(etagen, 2) else ""
	return n if kurz.begins_with("Ort_") or kurz.begins_with("Gast_") else kurz

func _einrichten(modell: Node3D) -> void:
	for k in range(1, 6):
		var zu: Node3D = modell.find_child("Zu_%d" % k, true, false) as Node3D
		if zu != null: zu.visible = etagen < AUFZUG_AB
		var weg: Node = modell.find_child("Weg_STAMP_E%d" % k, true, false)
		if weg != null and k == mini(etagen, 2): weg.name = "Weg_STAMP"
	var deckel: Node3D = modell.get_node("Deckel") as Node3D
	deckel.visible = etagen < 5; deckel.position.y = etagen * HOCH + 0.06
	_kabine = modell.get_node("Kabine") as Node3D; _kabine.visible = etagen >= AUFZUG_AB
	if anker.has("Ort_KARTE_E3"):
		karte = Kartentisch.new(); karte.position = (anker["Ort_KARTE_E3"] as Transform3D).origin; add_child(karte)
	if anker.has("Ort_BAHN_E4"):
		bahn = Modellbahn.new(); bahn.position = (anker["Ort_BAHN_E4"] as Transform3D).origin; add_child(bahn)
	_himmel_malen(_boden[5])
	_gaeste()
	blick(Vector3.ZERO, true)

## Frettchen der Kolonie, die gerade im Baum sind: schlafen, lesen, am Feuer sitzen. Bei jedem Besuch andere.
func _gaeste() -> void:
	if gebaeude == null: return
	var alle: Array = PopMgr.ferrets_of(gebaeude.colony_id).duplicate(); alle.shuffle()
	for n in anker:
		if not str(n).begins_with("Gast_"): continue
		if alle.is_empty(): return
		var fe: FerretEntity = alle.pop_back(); var t: Transform3D = anker[n]; var clip: String = str(n).get_slice("_", 1)
		var inst: Node3D = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D; var auf: Node3D = _boden[etage_von(t.origin.y)]
		auf.add_child(inst); inst.transform = ((auf.get_parent() as Node3D).transform * auf.transform).affine_inverse() * t; inst.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE
		FerretLook.anziehen(inst, FerretLook.aus_zahl(fe.look_seed))
		var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		FerretAnimUtil.ensure_loops(ap)
		if ap != null and ap.has_animation(clip): ap.play(clip); ap.seek(randf() * 2.0)
		FerretTools.setzen(inst, clip)

## Durch die Glaskuppel sieht man den Himmel der Tageszeit, nachts mit Sternen
const HIMMEL: String = """shader_type spatial; render_mode unshaded, cull_disabled;
uniform vec3 oben; uniform vec3 unten; uniform float sterne;
void fragment() {
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz); vec3 f = mix(unten, oben, smoothstep(0.05, 0.75, r.y));
	vec3 g = r * 22.0; vec3 z = floor(g); float w = fract(sin(dot(z, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float s = smoothstep(0.17, 0.02, length(g - z - vec3(0.3 + 0.4 * w, 0.3 + 0.4 * fract(w * 7.0), 0.3 + 0.4 * fract(w * 13.0)))) * step(0.35, w) * (0.7 + 0.3 * sin(TIME * (1.0 + 2.0 * w) + w * 40.0));
	ALBEDO = f + vec3(1.0, 0.95, 0.8) * s * sterne;
}"""
var _kuppel: ShaderMaterial = null
func _himmel_malen(auf: Node3D) -> void:
	_kuppel = ShaderMaterial.new(); _kuppel.shader = Shader.new(); _kuppel.shader.code = HIMMEL
	for m in auf.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name == "M_Scheibe": mi.set_surface_override_material(i, _kuppel)

func licht(hell: float, abend: float, dt: float) -> void:
	super(hell, abend, dt)
	var tag: Color = Color(0.36, 0.62, 0.88).lerp(Color(0.42, 0.36, 0.60), abend); var rand_: Color = Color(0.70, 0.84, 0.93).lerp(Color(0.95, 0.56, 0.32), abend)
	var o: Color = Color(0.025, 0.035, 0.11).lerp(tag, hell); var u: Color = Color(0.07, 0.10, 0.24).lerp(rand_, hell)
	o = o.srgb_to_linear(); u = u.srgb_to_linear()
	_kuppel.set_shader_parameter("oben", Vector3(o.r, o.g, o.b)); _kuppel.set_shader_parameter("unten", Vector3(u.r, u.g, u.b)); _kuppel.set_shader_parameter("sterne", clampf(1.0 - hell * 1.6, 0.0, 1.0))

func etage_von(y: float) -> int: return clampi(floori((y + 0.35) / HOCH) + 1, 1, 5)

## ort = Füße des Spielers im Raum
func blick(ort: Vector3, sofort: bool = false) -> void:
	var k: int = mini(etage_von(ort.y), etagen)
	if karte != null: karte.an = absi(k - 3) <= 1
	if bahn != null: bahn.an = absi(k - 4) <= 1
	if k == jetzt and not sofort: return
	jetzt = k
	for i in _boden:
		var an: bool = i <= etagen and absi(i - k) <= 1
		(_boden[i] as Node3D).visible = an
		for l in _licht_auf[i]: (l as Light3D).visible = an
	if karte != null: karte.visible = karte.an
	if bahn != null: bahn.visible = bahn.an
	if _fahrt.is_empty(): _kabine.position.y = (k - 1) * HOCH             # die Kabine wartet immer da, wo man ist

## Nächster Ort in Reichweite: AUFZUG, KARTE ... oder ""
func ort_bei(p: Vector3) -> String:
	var best: String = ""; var best_d: float = 1.0
	for n in anker:
		if not str(n).begins_with("Ort_"): continue
		var art: String = str(n).get_slice("_", 1); var o: Vector3 = (anker[n] as Transform3D).origin
		if absf(o.y - p.y) > 1.6 or (art == "AUFZUG" and etagen < AUFZUG_AB): continue
		var d: float = Vector2(o.x - p.x, o.z - p.z).length() / float(REICHT[art])
		if d < best_d: best_d = d; best = art
	return best

# ── Aufzug ──────────────────────────────────────────────────────────────────

func faehrt() -> bool: return not _fahrt.is_empty()

func fahren(p: PlayerController, nach: int) -> void:
	var von: int = etage_von(to_local(p.global_position).y)
	if faehrt() or nach == von or nach < 1 or nach > etagen: return
	var halt: Transform3D = anker["Ort_AUFZUG_E%d" % von]
	var hinaus: Vector3 = halt.basis.z.normalized(); var drin: Vector3 = halt.origin - hinaus * 1.95
	_fahrt = {"p": p, "t": 0.0, "start": to_local(p.global_position), "drin": drin, "yaw0": p.rotation.y, "yaw": atan2(-hinaus.x, -hinaus.z),
		"hoch": (nach - von) * HOCH, "dauer": 0.8 + 1.0 * absi(nach - von), "ziel": (anker["Ort_AUFZUG_E%d" % nach] as Transform3D).origin}
	p.movement_enabled = false; p.velocity = Vector3.ZERO

## Hineingehen und umdrehen, fahren, hinausgehen. Läuft auch weiter, wenn man zwischendurch in die Kolonie-Ansicht wechselt.
const EIN: float = 0.9
func _physics_process(dt: float) -> void:
	if _fahrt.is_empty(): return
	var f: Dictionary = _fahrt; var p: PlayerController = f["p"]
	f["t"] = float(f["t"]) + dt
	var t: float = f["t"]; var lang: float = f["dauer"]; var drin: Vector3 = f["drin"]
	if t < EIN:
		var q: float = smoothstep(0.0, 1.0, t / EIN)
		p.global_position = to_global((f["start"] as Vector3).lerp(drin, q)); p.rotation.y = lerp_angle(f["yaw0"], f["yaw"], q)
	elif t < EIN + lang:
		var h: float = smoothstep(0.0, 1.0, (t - EIN) / lang) * float(f["hoch"])
		_kabine.position.y = drin.y + h; p.global_position = to_global(drin + Vector3.UP * h)
	elif t < EIN * 2.0 + lang:
		var oben: Vector3 = drin + Vector3.UP * float(f["hoch"]); _kabine.position.y = oben.y
		p.global_position = to_global(oben.lerp(f["ziel"], smoothstep(0.0, 1.0, (t - EIN - lang) / EIN)))
	else:
		p.global_position = to_global(f["ziel"]); _fahrt = {}; p.velocity = Vector3.ZERO
		angekommen.emit()
signal angekommen
