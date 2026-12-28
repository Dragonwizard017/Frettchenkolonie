extends Node
## Filmkulisse aus echten Spielmodellen: Menü-Panorama und Einzelbilder der beiden Intro-Videos.
## Fenstermodus (nicht headless):
##   ... --resolution 320x200 res://_t/Film.tscn -- pano  /pfad/f 1536 [front,right,...]
##   ... --resolution 1280x720 res://_t/Film.tscn -- menu|story /ordner <erstes Bild> <letztes Bild> [Schrittweite]
## Alles hängt nur von der Bildnummer ab, darum lassen sich die Bilder in Stücken rendern.
## Zusammenbau: tools/film_schnitt.py (Panorama nähen, Videos mit Musik schreiben).
const FPS: float = 24.0
const MENU_BILDER: int = 688
const BODEN: float = 0.03            # Füße knapp über dem Boden (nicht FERRET_Y, das schwebt)
const STORY_BILDER: int = 672

## Dorf rund um den Platz: [Gebäude, dx, dy]. Alle schauen zur Mitte.
const DORF: Array = [
	["TOWN_HALL", 0, -4], ["HOUSE", -2, -4], ["TAVERN", 2, -4], ["HOUSE_ADV", -4, -3], ["BATHHOUSE", 4, -3],
	["COOKHOUSE", -4, -1], ["WORKSHOP", 4, -1], ["BERRY_GATHERER", -5, 1], ["SAWMILL", 5, 1],
	["STORAGE", -4, 3], ["NURSERY", 4, 3], ["HOUSE", -2, 4], ["RESEARCH_HUT", 0, 5], ["THEATER", 2, 4],
	["FARMHOUSE", -6, -5], ["WATER_TOWER", 6, -4], ["LUMBERJACK", 7, 3], ["WAREHOUSE", -6, 5], ["OBSERVATORY", 7, -7],
	["HOUSE", -7, -2], ["DISTRICT_GATE", 9, 0], ["HOUSE", 6, 6], ["EXPEDITION_CAMP", -3, 7], ["GARDEN", -7, 2], ["GARDEN", -7, 3], ["FORESTER", 3, 7],
	["WELL", 1, 1], ["GATHERING_PLACE", -1, 1], ["DECO_LANTERN", 2, -2], ["DECO_LANTERN", -2, -2], ["DECO_LANTERN", 2, 2], ["DECO_LANTERN", -2, 2],
	["DECO_FLOWERS", 1, -3], ["DECO_FLOWERS", -1, -3], ["DECO_BUSH", 3, -2], ["DECO_BUSH", -3, 2], ["DECO_FLOWERS", -3, 0], ["DECO_MUSHROOM", 6, -1], ["STATUE", -5, -4],
	["HOUSE", 5, -6], ["HOUSE_ADV", -3, -6], ["SMELTER", 7, 0], ["HOUSE", -6, 0], ["CONSTRUCTION_YARD_1", 6, 4], ["LARGE_STORAGE", -5, 5], ["HOUSE", 1, 6]]

var gc: Node
var r: Node3D
var mitte: Vector2i
var h0: float = 0.0
var cam: Camera3D
var frettchen: Array = []      # {n, ap, weg: PackedVector2Array (Kacheln um die Mitte), v, t0, clip}
var wild: bool = false         # Story-Anfang: noch kein Dorf
var blende: ColorRect
var pano: Control = null
var haeuser: Array = []        # Gebäudeknoten in Reihenfolge von DORF

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(5); RenderingServer.render_loop_enabled = false
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 5: await get_tree().process_frame
	main.get("_intro").skip()
	gc = main.get("_game_ctrl"); gc.start_new_game("MEDIUM", "alpha", "Film")
	for i in 3: await get_tree().process_frame
	r = gc.renderer
	wild = a[0] == "story" and int(a[2]) < 336
	_kulisse()
	gc.set_process(false); gc.set_process_unhandled_input(false)
	DayNight.day_count = 12; gc.set("_day_prev", 12); SeasonSys.update(12)
	DayNight.time = DayNight.day_length * 0.61
	GraphicsSettings.set_realistic(OS.get_environment("NORMAL") == "")
	for i in 4: await get_tree().process_frame
	gc._update_day_night_visuals()
	_licht()
	for c in main.find_children("*", "CanvasLayer", true, false): c.visible = false
	for c in main.get_children(): if c is Control: c.visible = false
	for l in main.find_children("*", "Label3D", true, false): l.visible = false
	if r.get("_ferret_root") != null: r._ferret_root.visible = false
	gc.player.visible = false
	if a[0] == "pano": await _pano(a)
	else: await _film(a)
	get_tree().quit()

func _licht() -> void:
	var env: Environment = gc._world_env
	env.volumetric_fog_enabled = false
	env.fog_enabled = true; env.fog_density = 0.0012; env.fog_light_color = Color(0.74, 0.82, 0.92)
	env.fog_sky_affect = 0.05; env.fog_sun_scatter = 0.0
	env.glow_intensity = 0.25
	var rfx = gc.get("_realism")
	if rfx and rfx._sky_mat: rfx._sky_mat.set_shader_parameter("cloud_cover", 0.55)

# ── Kulisse ──────────────────────────────────────────────────────────────────
func _tile(x: int, y: int) -> Dictionary: return gc.world[x][y]

func _kulisse() -> void:
	var w: int = gc.world.size(); mitte = Vector2i(w / 2, w / 2)
	for b in BuildingSys.buildings: _tile(b.tile_x, b.tile_y)["building"] = null
	BuildingSys.buildings.clear()
	h0 = maxf(2.0, floorf(float(_tile(mitte.x, mitte.y)["height"]))) + WorldGenerator.LAND_OFFSET
	var baum: Variant = null; var busch: Variant = null
	for x in w: for y in w:
		var n = _tile(x, y).get("resource_node")
		if n == null: continue
		if baum == null and str(n.get("type", "")) == "WOOD": baum = n
		if busch == null and str(n.get("type", "")) == "BERRIES": busch = n
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for x in w: for y in w:
		var d: float = Vector2(x - mitte.x, y - mitte.y).length()
		if d > 18.0: continue
		var t: Dictionary = _tile(x, y)
		if d < 10.5 or (t["biome"] == "WATER" and d < 13.0):
			t["height"] = h0; t["biome"] = "PLAINS"; t["water_level"] = 0.0
			t["resource_node"] = null
		elif t["biome"] != "WATER":
			t["height"] = roundf(lerpf(h0, float(t["height"]), smoothstep(10.0, 18.0, d)) - WorldGenerator.LAND_OFFSET) + WorldGenerator.LAND_OFFSET
		var z: float = rng.randf()
		if t["biome"] in ["PLAINS", "FOREST"]:
			if d > 8.5 and z < 0.24 and baum != null: t["resource_node"] = (baum as Dictionary).duplicate(true); t["biome"] = "FOREST"
			elif d > 6.5 and z > 0.93 and busch != null: t["resource_node"] = (busch as Dictionary).duplicate(true)
	if wild:      # Aussichtshügel für die zweite Einstellung
		for dx in range(-3, 4): for dy in range(4, 11):
			var hg: Dictionary = _tile(mitte.x + dx, mitte.y + dy)
			hg["height"] = h0 + (2.0 if absi(dx) <= 2 and dy >= 5 else 1.0); hg["biome"] = "PLAINS"; hg["resource_node"] = null
	# Platz und Wege
	for dx in range(-9, 10): for dy in range(-9, 10):
		if wild: break
		var platz: bool = absi(dx) <= 2 and absi(dy) <= 2
		var strasse: bool = dx in [-3, 3] and absi(dy) <= 6 or dy in [-3, 3] and absi(dx) <= 6 or dy == 0 and absi(dx) <= 9
		var t: Dictionary = _tile(mitte.x + dx, mitte.y + dy)
		if platz or strasse: t["biome"] = "BEACH"      # weich ausgefranster Sandweg
		if platz or strasse: t["resource_node"] = null
	for g in ([] if wild else DORF):
		var b = BuildingSys.build_free(g[0], mitte.x + g[1], mitte.y + g[2], gc.world)
		if b == null: print("[FILM] FEHLT ", g)
		_tile(mitte.x + g[1], mitte.y + g[2])["path"] = null
	if not wild:      # Acker neben dem Bauernhof
		for dx in range(-9, -6): for dy in range(-7, -2):
			var ft: Dictionary = _tile(mitte.x + dx, mitte.y + dy)
			if Vector2(dx, dy).length() > 10.3 or ft.get("building") != null or ft["biome"] == "BEACH": continue
			ft["resource_node"] = null; ft["biome"] = "PLAINS"
			FarmSys.register_field(mitte.x + dx, mitte.y + dy, 0)
		_acker(1.0)
	r.build_world()
	for g in DORF:
		var n: Node3D = r._building_nodes.get("%d,%d" % [mitte.x + g[1], mitte.y + g[2]])
		haeuser.append(n)
		if n == null: continue
		var zu := Vector2(-g[1], -g[2])
		n.rotation.y = roundf(atan2(zu.x, zu.y) / (PI / 2.0)) * PI / 2.0
	_besetzung()

## Getreide auf allen Feldern: 0 = leer, 1 = reif (die hinterste Reihe bleibt grün)
func _acker(u: float) -> void:
	for k in FarmSys.fields:
		var f: Dictionary = FarmSys.fields[k]
		var g: float = minf(u, 0.55) if int(f["tile_x"]) == mitte.x - 7 else u
		f["growth"] = g; f["state"] = "EMPTY" if g <= 0.0 else ("READY" if g >= 1.0 else "GROWING")

## Kachelkoordinaten relativ zur Mitte -> Welt
func ort(p: Vector2, hoehe: float = 0.0) -> Vector3:
	var tl: Dictionary = _tile(int(roundf(mitte.x + p.x)), int(roundf(mitte.y + p.y)))
	return Vector3((mitte.x + p.x) * 2.0 + 1.0, float(tl["height"]) * 1.2 + hoehe, (mitte.y + p.y) * 2.0 + 1.0)

func _frettchen(weg: Array, v: float, t0: float, clip: String = "Run") -> Dictionary:
	var n: Node3D = WorldRenderer3D.FERRET_SCENE.instantiate(); n.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE
	add_child(n); FerretLook.anziehen(n, FerretLook.aus_zahl(frettchen.size() * 7 + 3))
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false); FerretAnimUtil.ensure_loops(ap)
	ap.play(clip); ap.pause()
	var f := {"n": n, "ap": ap, "weg": PackedVector2Array(weg), "v": v, "t0": t0, "clip": clip}
	frettchen.append(f); return f

func _besetzung() -> void:
	if wild:
		_frettchen([Vector2(-7, 1), Vector2(40, 1)], 1.7, 0.0)                          # Held
		for i in 4: _frettchen([Vector2(-1.1 + i * 0.75, 6.6 + (i % 2) * 0.5)], 0.0, i * 0.3, "Idle")
		return
	_frettchen([Vector2(-2.3, -0.4), Vector2(2.4, -0.5), Vector2(2.5, 1.9), Vector2(-2.2, 2.2)], 1.5, 0.0)
	_frettchen([Vector2(2.2, -2.7), Vector2(-2.6, -2.9), Vector2(-2.9, 2.8), Vector2(2.8, 3.0)], 1.7, 3.0)
	_frettchen([Vector2(-6, 0.1), Vector2(6, 0.1), Vector2(6, -0.3), Vector2(-6, -0.3)], 1.6, 5.0, "Carry")
	_frettchen([Vector2(3.1, -5), Vector2(3.1, 5), Vector2(2.8, 5), Vector2(2.8, -5)], 1.4, 9.0)
	_frettchen([Vector2(-3.1, 5), Vector2(-3.1, -5), Vector2(-2.8, -5), Vector2(-2.8, 5)], 1.5, 2.0, "Carry")
	for s in [[Vector2(-1.75, 0.3), 0.5, "Idle"], [Vector2(-1.1, 0.15), 0.1, "Jump_Joy"], [Vector2(-0.35, 0.5), -0.6, "Nod"], [Vector2(1.7, 1.3), 4.2, "Groom"],
			[Vector2(0.7, -1.2), 0.2, "Idle"], [Vector2(-0.8, -1.4), 0.9, "Nod"]]:
		var f := _frettchen([s[0]], 0.0, float(s[1]), s[2]); (f["n"] as Node3D).rotation.y = s[1]

func _stelle(t: float) -> void:
	for f in frettchen:
		var n: Node3D = f["n"]; var weg: PackedVector2Array = f["weg"]
		var ap: AnimationPlayer = f["ap"]; var a: Animation = ap.get_animation(f["clip"])
		ap.seek(fposmod(t + f["t0"], a.length), true)
		if weg.size() == 1:
			n.position = ort(weg[0], BODEN); continue
		var lang: float = 0.0
		for i in weg.size(): lang += weg[i].distance_to(weg[(i + 1) % weg.size()])
		var p0: Vector2 = _auf_weg(weg, fposmod(t * f["v"] * 0.5 + f["t0"], lang))
		var p1: Vector2 = _auf_weg(weg, fposmod(t * f["v"] * 0.5 + f["t0"] + 0.35, lang))
		n.position = ort(p0, BODEN)
		n.rotation.y = atan2(p1.x - p0.x, p1.y - p0.y)
	for h in haeuser:
		if h != null and h.has_meta("work_anim_player"):
			var ap2: AnimationPlayer = h.get_meta("work_anim_player"); var c: String = h.get_meta("work_anim_clip")
			if ap2.current_animation != c: ap2.play(c); ap2.pause()
			ap2.seek(fposmod(t, ap2.get_animation(c).length), true)

func _auf_weg(weg: PackedVector2Array, s: float) -> Vector2:
	for i in weg.size():
		var a: Vector2 = weg[i]; var b: Vector2 = weg[(i + 1) % weg.size()]; var l: float = a.distance_to(b)
		if s <= l: return a.lerp(b, s / l)
		s -= l
	return weg[0]

# ── Aufnahme ─────────────────────────────────────────────────────────────────
func _pano(a: PackedStringArray) -> void:
	var px: int = int(a[2]); var seiten := {
		"front": [Vector3(0, 0, -1), Vector3.UP], "right": [Vector3(1, 0, 0), Vector3.UP], "back": [Vector3(0, 0, 1), Vector3.UP],
		"left": [Vector3(-1, 0, 0), Vector3.UP], "up": [Vector3(0, 1, 0), Vector3(0, 0, 1)], "down": [Vector3(0, -1, 0), Vector3(0, 0, -1)]}
	var svp := SubViewport.new(); svp.size = Vector2i(px, px); svp.msaa_3d = Viewport.MSAA_4X
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(svp)
	cam = Camera3D.new(); svp.add_child(cam); cam.fov = 104.0; cam.near = 0.1; cam.far = 600.0; cam.current = true
	get_viewport().disable_3d = true
	# 104 statt 90 Grad: die Seiten überlappen, film_schnitt.py blendet sie ineinander (sonst sieht man Nähte)
	var env: Environment = gc._world_env
	env.ssil_enabled = false; env.ssr_enabled = false; env.sdfgi_enabled = false; env.glow_enabled = false
	_stelle(3.0)
	for k in (a[3].split(",") if a.size() > 3 else PackedStringArray(seiten.keys())):
		cam.look_at_from_position(ort(Vector2(0, 0), 4.4), ort(Vector2(0, 0), 4.4) + seiten[k][0], seiten[k][1])
		RenderingServer.render_loop_enabled = true
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		svp.get_texture().get_image().save_png("%s_%s.png" % [a[1], k]); print("[PANO] ", k)
		RenderingServer.render_loop_enabled = false

func _film(a: PackedStringArray) -> void:
	cam = Camera3D.new(); add_child(cam); cam.current = true; cam.near = 0.1; cam.far = 600.0
	var ebene := CanvasLayer.new(); add_child(ebene)
	blende = ColorRect.new(); blende.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ebene.add_child(blende)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var schritt: int = int(a[4]) if a.size() > 4 else 1
	RenderingServer.render_loop_enabled = true
	var i: int = int(a[2])
	while i <= int(a[3]):
		var t0: int = Time.get_ticks_msec()
		_stelle(i / FPS)
		if a[0] == "menu": _menu(i / FPS)
		else: _story(i / FPS)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[1], i], 0.96)
		print("[FILM] ", i, " ", Time.get_ticks_msec() - t0, " ms")
		i += schritt

## Kamerafahrt: Stützpunkte [Zeit, Kamera, Blickziel, Öffnung], dazwischen weich
func _fahrt(t: float, k: Array) -> void:
	var i: int = 0
	while i < k.size() - 2 and t >= float(k[i + 1][0]): i += 1
	var u: float = clampf((t - float(k[i][0])) / (float(k[i + 1][0]) - float(k[i][0])), 0.0, 1.0)
	var vor: int = maxi(i - 1, 0); var nach: int = mini(i + 2, k.size() - 1)
	if k.size() == 2: u = lerpf(u, smoothstep(0.0, 1.0, u), 0.5)
	var p: Vector3 = (k[i][1] as Vector3).cubic_interpolate(k[i + 1][1], k[vor][1], k[nach][1], u)
	var z: Vector3 = (k[i][2] as Vector3).cubic_interpolate(k[i + 1][2], k[vor][2], k[nach][2], u)
	cam.fov = lerpf(k[i][3], k[i + 1][3], u)
	var b := Vector3((mitte.x) * 2.0 + 1.0, h0 * 1.2, (mitte.y) * 2.0 + 1.0)
	cam.look_at_from_position(b + p, b + z, Vector3.UP)

func _schwarz(a: float) -> void: blende.color = Color(0, 0, 0, clampf(a, 0.0, 1.0))

## Menü-Intro: Anflug, über den Platz, bei den Frettchen, zum Rathaus, Überblendung ins Menübild
func _menu(t: float) -> void:
	_schwarz(maxf(1.0 - t / 0.8, 0.0))
	for i in DORF.size():      # stünde beim Lagerfeuer genau vor der Kamera
		if DORF[i] == ["DECO_LANTERN", -2, 2] and haeuser[i] != null: haeuser[i].visible = t < 15.0 or t >= 20.5
	if t < 9.0: _fahrt(t, [[0.0, Vector3(34, 19, 40), Vector3(0, 0, -2), 46.0], [5.0, Vector3(20, 13, 30), Vector3(0, 0.5, -1), 46.0], [9.0, Vector3(5, 7.5, 23), Vector3(-1, 1, -2), 46.0]])
	elif t < 15.0: _fahrt(t, [[9.0, Vector3(-7.5, 1.9, 5.6), Vector3(-1, 1.0, -3), 48.0], [15.0, Vector3(-0.6, 2.3, 6.6), Vector3(1.0, 1.2, -6), 48.0]])
	elif t < 20.5: _fahrt(t, [[15.0, Vector3(-4.6, 1.5, 6.6), Vector3(-2.0, 0.8, 0.6), 38.0], [20.5, Vector3(-1.0, 1.2, 5.6), Vector3(-2.0, 0.8, 0.4), 38.0]])
	elif t < 25.2:
		_fahrt(t, [[20.5, Vector3(-0.4, 2.6, 1.6), Vector3(0, 1.6, -8), 45.0], [25.2, Vector3(0, 1.3, -5.6), Vector3(0, 1.1, -8), 40.0]])
		_schwarz((t - 24.2) / 0.9)
	else:
		if pano == null:
			pano = PanoramaBackground.new(); blende.get_parent().add_child(pano); blende.get_parent().move_child(pano, 0)
			pano.set_process(false); pano._mat.set_shader_parameter("yaw", 0.35); get_viewport().disable_3d = true
		_schwarz(1.0 - (t - 25.2) / 1.2)

## Story-Intro: ein Frettchen unterwegs, der Hügel, das Dorf entsteht, Blick über die fertige Kolonie
func _story(t: float) -> void:
	_schwarz(maxf(1.0 - t / 1.0, (t - 26.6) / 1.2))
	if t < 9.0:
		var x: float = -14.0 + t * 1.7
		_fahrt(t, [[0.0, Vector3(x + 1.6, 0.9, 5.0), Vector3(x + 0.5, 0.75, 2.0), 40.0], [9.0, Vector3(x + 4.0, 2.6, 7.4), Vector3(x + 1.0, 0.8, 1.0), 44.0]])
	elif t < 14.0: _fahrt(t, [[9.0, Vector3(1.4, 4.4, 18.6), Vector3(0, 3.0, 11), 44.0], [14.0, Vector3(3.4, 6.4, 22.5), Vector3(0, 2.2, 0), 50.0]])
	elif t < 22.0: _fahrt(t, [[14.0, Vector3(10, 5.5, 13), Vector3(0, 0.8, -1), 50.0], [18.0, Vector3(1, 7.5, 16), Vector3(0, 0.8, -1), 50.0], [22.0, Vector3(-9, 9.0, 17), Vector3(0, 0.8, -2), 50.0]])
	else: _fahrt(t, [[22.0, Vector3(14, 9, 20), Vector3(0, 1, -1), 46.0], [28.0, Vector3(27, 18, 33), Vector3(0, 1.5, -3), 46.0]])
	if wild:
		var held: Node3D = frettchen[0]["n"]; held.visible = t < 9.0
		held.position = ort(Vector2((-14.0 + t * 1.7) / 2.0, 1.0), BODEN); held.rotation.y = PI / 2.0
		for i in range(1, 5):
			var n: Node3D = frettchen[i]["n"]; n.rotation.y = PI + (i - 2.5) * 0.25
			if t > 11.5 and frettchen[i]["clip"] == "Idle": frettchen[i]["clip"] = "Jump_Joy"; (frettchen[i]["ap"] as AnimationPlayer).play("Jump_Joy"); (frettchen[i]["ap"] as AnimationPlayer).pause()
	else:
		_acker(clampf((t - 17.0) / 6.0, 0.0, 1.0)); r.refresh_fields()
		# Häuser wachsen nacheinander aus dem Boden, von innen nach außen
		for i in haeuser.size():
			var h: Node3D = haeuser[i]
			if h == null: continue
			var weit: float = Vector2(DORF[i][1], DORF[i][2]).length()
			var u: float = clampf((t - 14.3 - weit * 0.62 - float(i % 3) * 0.25) / 0.7, 0.0, 1.0)
			var g: float = 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0)
			h.visible = u > 0.0; h.scale = Vector3(1.0, maxf(g, 0.01), 1.0) * lerpf(0.75, 1.0, u)
