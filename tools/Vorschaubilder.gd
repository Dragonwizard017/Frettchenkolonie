extends Node
## Rendert je Gebäude ein Vorschaubild für die Bauleiste (assets/build_icons/<ID>.png, durchsichtiger Grund). HOUSE_4 = Stufe 4 aus assets/stufen/.
func _init() -> void: RenderingServer.render_loop_enabled = false      # geht auch bei ausgeschaltetem Bildschirm

## Fenstermodus (nicht headless): godot --path . res://_t/Vorschaubilder.tscn -- /zielordner [ID ...]
const GROESSE: int = 176

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = Array(a.slice(1)) if a.size() > 1 else WorldRenderer3D.BUILDING_MODEL_OVERRIDES.keys()
	var vp := SubViewport.new(); vp.size = Vector2i(GROESSE, GROESSE) * 2; vp.transparent_bg = true; vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.95, 0.95, 1.0); env.environment.ambient_light_energy = 0.6; vp.add_child(env)
	var licht := DirectionalLight3D.new(); licht.rotation_degrees = Vector3(-48, -35, 0)
	licht.shadow_enabled = true; licht.light_color = Color(1, 0.95, 0.86); vp.add_child(licht)
	var kam := Camera3D.new(); kam.projection = Camera3D.PROJECTION_ORTHOGONAL; vp.add_child(kam)
	kam.position = Vector3(6, 6.2, 9) * 2.0; kam.look_at_from_position(kam.position, Vector3.ZERO); kam.current = true
	for id in ids:
		var stufe: String = "res://assets/stufen/%s.glb" % id
		var m: Node3D = StufenModelle.laden(stufe) if ResourceLoader.exists(stufe) else (load(WorldRenderer3D.BUILDING_MODEL_OVERRIDES[id]["scene"]) as PackedScene).instantiate(); vp.add_child(m)
		# Modell in Kamerarichtung ausmessen, damit jedes Bild gleich gut gefüllt ist
		var lo := Vector2.INF; var hi := -Vector2.INF
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (mi as MeshInstance3D).get_aabb()
			for i in 8:
				var p: Vector3 = kam.global_transform.affine_inverse() * ((mi as MeshInstance3D).global_transform * bb.get_endpoint(i))
				lo = lo.min(Vector2(p.x, p.y)); hi = hi.max(Vector2(p.x, p.y))
		var mitte: Vector2 = (lo + hi) * 0.5
		m.position -= kam.global_basis.x * mitte.x + kam.global_basis.y * mitte.y
		kam.size = maxf(hi.x - lo.x, hi.y - lo.y) * 1.02
		for i in 3: await get_tree().process_frame; RenderingServer.force_draw(false, 0.05)
		var img: Image = vp.get_texture().get_image()
		var rand: Rect2i = img.get_used_rect()      # auf den sichtbaren Teil zuschneiden, quadratisch, Modell unten
		var k: int = maxi(rand.size.x, rand.size.y) + 4
		var bild := Image.create(k, k, false, img.get_format())
		bild.blit_rect(img, rand, Vector2i((k - rand.size.x) / 2, k - rand.size.y - 2))
		bild.resize(GROESSE, GROESSE, Image.INTERPOLATE_LANCZOS)
		bild.save_png("%s/%s.png" % [a[0], id]); print("[BILD] ", id)
		m.free()
	get_tree().quit()
