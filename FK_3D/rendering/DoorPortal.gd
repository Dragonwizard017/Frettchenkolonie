class_name DoorPortal
extends Node3D
## Tür zwischen Kolonie und Innenraum (v16.26). Eine zweite Kamera zeichnet die andere Seite in die Türöffnung, deshalb gibt es
## beim Durchlaufen keinen Schnitt. Draußen ist alles MASS-mal kleiner als drinnen: das Frettchen duckt sich vor der Tür
## (PlayerController.duck) und die Verbindung rechnet Ort, Blick und Tempo um.
## Der Knoten selbst steht auf der Schwelle, +z zeigt nach draußen.

const MASS: float = 2.2                         # wie MASS in tools/gen_innen.py
const R: float = 0.23                           # halbe Türbreite draußen
const H: float = 0.37                           # Höhe bis zum Bogenansatz draußen
const TIEFE: float = 0.06                       # so flach, dass kein Sockel davor liegt; tiefer als der Nahbereich der Kamera
const EBENE_TUER: int = 1 << 11                 # Eingang und Gebäude: für den Blick von drinnen nach draußen unsichtbar
const EBENE_FLAECHE: int = 1 << 12             # Durchblick-Flächen: nur für die Spielerkamera. Sähe die Durchblick-Kamera sie, enthielte ihr Bild sich selbst (versetzte Streifen)
const ORDNER: String = "res://assets/innen/"
## Vorbau im Stil des Gebäudes: eingang_<id>.glb aus tools/gen_innen_eingang.py. Fehlt er noch, steht dort der einfache Türstock.
## Türblatt, wenn es nicht das grüne sein soll
const BLATT: Dictionary = {"RESEARCH_HUT": "blatt_blau", "SAWMILL": "blatt_holz", "BERRY_GATHERER": "blatt_holz", "CONSTRUCTION_YARD_1": "blatt_holz",
	"CONSTRUCTION_YARD_1_ADV": "blatt_holz", "QUARRY": "blatt_eisen", "QUARRY_ADV": "blatt_eisen", "IRON_MINE": "blatt_eisen",
	"FARMHOUSE": "blatt_rot", "HUNTER_HUT": "blatt_holz", "TAVERN": "blatt_rot", "BATHHOUSE": "blatt_blau", "TOWN_HALL": "blatt_blau", "LARGE_STORAGE": "blatt_holz",
	"GARDEN_ADV": "blatt_holz", "EXPEDITION_CAMP": "blatt_blau", "CONSTRUCTION_YARD_2": "blatt_holz", "DISTRICT_GATE": "blatt_eisen",
	"COAL_MINE": "blatt_eisen", "SMELTER": "blatt_eisen", "BLAST_FURNACE": "blatt_eisen", "MACHINE_FACTORY": "blatt_holz", "DYNAMITE_WORKSHOP": "blatt_rot",
	"STORAGE": "blatt_holz", "STORAGE_ADV": "blatt_holz", "WAREHOUSE": "blatt_eisen", "STATION": "blatt_blau", "DEPOT": "blatt_holz", "OBSERVATORY": "blatt_holz",
	"ENGINEERS_GUILD": "blatt_blau", "CONSTRUCTION_OFFICE": "blatt_lila", "THEATER": "blatt_rot", "NURSERY": "blatt_blau"}
const SHADER: String = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D bild : filter_linear, repeat_disable;
uniform vec3 schein = vec3(1.0, 0.72, 0.42);
uniform float an = 0.0;
void fragment() { ALBEDO = mix(schein * 0.55, textureLod(bild, SCREEN_UV, 0.0).rgb, an); }"""

const TREPPE: PackedScene = preload("res://assets/innen/treppe.glb")

var art: String = ""                           # Gebäude-ID, vor add_child setzen
var stufe: int = 2                              # Baustil des Vorbaus, vor add_child setzen
var raum: InteriorRoom = null
var offen: float = 0.0                          # 0 = zu, 1 = ganz offen
var _eingang: Node3D = null
var _angel_aussen: Node3D = null
var _angel_innen: Node3D = null
var _flaeche_aussen: MeshInstance3D = null
var _flaeche_innen: MeshInstance3D = null
var _fenster: SubViewport = null
var _kamera: Camera3D = null
var _mat: ShaderMaterial = null

func _ready() -> void:
	var datei: String = ORDNER + "eingang_%s.glb" % art.to_lower()
	_eingang = (load(datei if ResourceLoader.exists(datei) else ORDNER + "eingang.glb") as PackedScene).instantiate() as Node3D; add_child(_eingang)
	StufenModelle.umkleiden(_eingang, stufe)
	_nur_ebene(_eingang, EBENE_TUER)
	_angel_aussen = _angel(self, 1.0, 1)
	var sh := Shader.new(); sh.code = SHADER
	_mat = ShaderMaterial.new(); _mat.shader = sh
	_flaeche_aussen = _flaeche(self, 1.0, -1.0, EBENE_FLAECHE)

func _fenster_bauen() -> void:
	_fenster = SubViewport.new(); _fenster.name = "Durchblick"; _fenster.size = Vector2i(64, 64)
	_fenster.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_fenster.use_hdr_2d = true                  # Licht unverändert übergeben, die Hauptkamera macht daraus das fertige Bild
	add_child(_fenster)
	_kamera = Camera3D.new(); _fenster.add_child(_kamera); _kamera.current = true
	_mat.set_shader_parameter("bild", _fenster.get_texture())

var _treppe: Node3D = null
## Steht das Gebäude auf einer Geländestufe, führt eine Holztreppe zur Tür. Begehbar ist eine glatte Schräge.
func treppe(an: bool) -> void:
	if an == (_treppe != null): return
	if not an: _treppe.queue_free(); _treppe = null; return
	_treppe = TREPPE.instantiate() as Node3D; add_child(_treppe)
	var k := StaticBody3D.new(); k.collision_layer = 1; k.collision_mask = 0; _treppe.add_child(k)
	var form := BoxShape3D.new(); form.size = Vector3(0.86, 0.2, Vector2(1.65, 1.2).length() + 0.1)
	var cs := CollisionShape3D.new(); cs.shape = form; k.add_child(cs)
	var b := Basis(Vector3.RIGHT, atan2(1.2, 1.65))
	cs.transform = Transform3D(b, Vector3(0.0, -0.6, 0.87) - b.y * 0.1)

## Darstellungsebene wechseln, ohne dass Godot abstürzt (v16.43): Godot 4.7 löst mit Forward+ die Verknüpfung von Lampe und Objekt nicht,
## wenn das Objekt inzwischen auf einer Ebene liegt, die die Lampe nicht beleuchtet. Ist die Lampe dann weg, greift der nächste Wechsel ins Leere.
## Kurz ab- und wieder anmelden löst alles vorher sauber. Zu sehen ist das nicht, gezeichnet wird erst danach.
static func auf_ebene(v: VisualInstance3D, ebene: int) -> void:
	if v.layers == ebene: return
	var an: bool = v is GeometryInstance3D and v.is_visible_in_tree()
	if an: RenderingServer.instance_set_visible(v.get_instance(), false)
	v.layers = ebene
	if an: RenderingServer.instance_set_visible(v.get_instance(), true)

static func _nur_ebene(n: Node, ebene: int) -> void:
	if n is VisualInstance3D: auf_ebene(n as VisualInstance3D, ebene)
	for c in n.get_children(): _nur_ebene(c, ebene)

func _angel(eltern: Node3D, s: float, ebene: int) -> Node3D:
	var a := Node3D.new(); a.position = Vector3(-R * s, 0.0, 0.0); a.scale = Vector3.ONE * s
	var b: Node3D = (load(ORDNER + str(BLATT.get(art, "blatt")) + ".glb") as PackedScene).instantiate() as Node3D; a.add_child(b); _nur_ebene(b, ebene)
	eltern.add_child(a)
	return a

## Fläche, auf der man die andere Seite sieht: ein flacher Kasten in Türform. Seine Seiten verhindern, dass beim Durchlaufen etwas aufblitzt.
func _flaeche(eltern: Node3D, s: float, richtung: float, ebene: int) -> MeshInstance3D:
	var p: PackedVector2Array = [Vector2(R + 0.003, -0.02)]
	for i in 17: p.append(Vector2((R + 0.003) * cos(PI * i / 16.0), H + (R + 0.003) * sin(PI * i / 16.0)))
	p.append(Vector2(-R - 0.003, -0.02))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z: float = TIEFE * richtung * s
	for i in p.size():
		var a: Vector2 = p[i] * s; var b: Vector2 = p[(i + 1) % p.size()] * s
		for v in [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, z), Vector3(a.x, a.y, 0), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z)]: st.add_vertex(v)
		for v in [Vector3(0, H * s * 0.5, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z)]: st.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = _mat; mi.layers = ebene
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(mi)
	return mi

## Raum dahinter anschließen (er steht mit seiner Schwelle an raum.global_transform).
func verbinden(r: InteriorRoom) -> void:
	raum = r
	if _fenster == null: _fenster_bauen()
	_flaeche_innen = _flaeche(r, MASS, 1.0, EBENE_FLAECHE)
	_angel_innen = _angel(r, MASS, InteriorRoom.EBENE)
	_winkel()

func trennen() -> void:
	raum = null; _angel_innen = null; _flaeche_innen = null; offen = 0.0
	_durchblick(false); _winkel()

## Ort draußen -> Ort drinnen (mit Maßstab) und zurück
func hinein() -> Transform3D:
	return raum.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * MASS), Vector3.ZERO) * global_transform.affine_inverse()

func hinaus() -> Transform3D:
	return hinein().affine_inverse()

func bewegen(auf: bool, dt: float) -> void:
	offen = move_toward(offen, 1.0 if auf else 0.0, dt * 2.6)
	_winkel()

func _winkel() -> void:
	var w: float = -deg_to_rad(112.0) * smoothstep(0.0, 1.0, offen)
	_angel_aussen.rotation.y = w
	if _angel_innen != null:
		_angel_innen.rotation.y = w
		_angel_innen.visible = offen <= 0.0     # offen sieht man durch die Öffnung das äußere Türblatt

func _durchblick(an: bool) -> void:
	if _fenster == null: return
	_fenster.render_target_update_mode = SubViewport.UPDATE_ALWAYS if an else SubViewport.UPDATE_DISABLED
	_mat.set_shader_parameter("an", 1.0 if an else 0.0)

## Jedes Bild nach der Bewegung des Spielers: Durchblick-Kamera passend zur Spielerkamera stellen.
func zeichnen(cam: Camera3D, drinnen: bool, env_aussen: Environment, env_innen: Environment) -> void:
	var an: bool = raum != null and offen > 0.0 and not GraphicsSettings.door_simple and _sichtbar(cam, drinnen)
	_durchblick(an)
	if not an: return
	var vp: Viewport = get_viewport()
	var g: Vector2i = Vector2i(vp.get_visible_rect().size) if not (vp is Window) else (vp as Window).size
	if _fenster.size != g: _fenster.size = g
	_fenster.msaa_3d = vp.msaa_3d
	var t: Transform3D = (hinaus() if drinnen else hinein()) * cam.global_transform
	_kamera.global_transform = Transform3D(t.basis.orthonormalized(), t.origin)
	_kamera.fov = cam.fov; _kamera.keep_aspect = cam.keep_aspect
	# Alles zwischen Kamera und Schwelle ausblenden: kleinster Abstand der Türecken in Blickrichtung
	var ziel: Transform3D = global_transform if drinnen else raum.global_transform
	var s: float = 1.0 if drinnen else MASS
	var nah: float = 1e9
	for x in [-R, R]:
		for y in [0.0, H + R]: nah = minf(nah, (ziel * Vector3(x * s, y * s, 0.0) - t.origin).dot(-_kamera.global_basis.z))
	_kamera.near = clampf(nah * 0.97, 0.01, 50.0); _kamera.far = 400.0 if drinnen else 60.0
	_kamera.cull_mask = (0xFFFFF & ~InteriorRoom.EBENE & ~EBENE_TUER & ~EBENE_FLAECHE) if drinnen else InteriorRoom.EBENE
	_kamera.environment = _roh(env_aussen if drinnen else env_innen)

var _roh_env: Environment = null
## Gleiche Beleuchtung, aber ohne Bildbearbeitung: die kommt erst einmal, in der Hauptkamera.
func _roh(e: Environment) -> Environment:
	if _roh_env == null: _roh_env = Environment.new()
	for k in ["background_mode", "background_color", "background_energy_multiplier", "sky", "ambient_light_source", "ambient_light_color",
			"ambient_light_energy", "ambient_light_sky_contribution", "reflected_light_source", "fog_enabled", "fog_light_color", "fog_light_energy",
			"fog_density", "fog_sky_affect", "fog_aerial_perspective", "fog_sun_scatter", "ssao_enabled", "ssao_radius", "ssao_intensity", "ssao_power", "ssao_detail"]:
		_roh_env.set(k, e.get(k))
	return _roh_env

func _sichtbar(cam: Camera3D, drinnen: bool) -> bool:
	var t: Transform3D = raum.global_transform if drinnen else global_transform
	var s: float = MASS if drinnen else 1.0
	var l: Vector3 = t.affine_inverse() * cam.global_position
	if (l.z > 0.05) if drinnen else (l.z < -0.05): return false        # von der Rückseite
	if l.length() < 1.5 * s: return true
	for x in [-R, 0.0, R]:
		for y in [0.0, (H + R) * 0.5, H + R]:
			if cam.is_position_in_frustum(t * Vector3(x * s, y * s, 0.0)): return true
	return false
