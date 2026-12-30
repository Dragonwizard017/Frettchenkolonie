extends Node3D
## Bild von Modellen nebeneinander, mit dem Blick der Spielkamera: -- <bild.jpg> <Abstand> <Spalten> <Bildhöhe in m> <res://...glb> ...
## Vor dem Pfad kann "name-" stehen: Knoten, die so heißen, bleiben weg ("Gekroent-res://assets/baum/baum_5.glb").
func _init() -> void: RenderingServer.render_loop_enabled = false      # selbst zeichnen, dann geht es auch bei ausgeschaltetem Bildschirm

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var d: float = float(a[1]); var sp: int = int(a[2])
	get_window().size = Vector2i(1800, 1100)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("9fb98a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("dfe8f4"); env.ambient_light_energy = 0.55; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var so := DirectionalLight3D.new(); so.rotation_degrees = Vector3(-50, 10, 0); so.light_energy = 1.25; so.light_color = Color("fff1d8"); so.shadow_enabled = true; add_child(so)
	var n: int = a.size() - 4; var rechts := Vector3(1, 0, -1).normalized(); var vorn := Vector3(1, 0, 1).normalized()
	for i in n:
		var w: String = a[4 + i]; var weg: String = w.get_slice("-res://", 0) if "-res://" in w else ""
		var pf: String = w.substr(w.find("res://")); var m: Node3D = StufenModelle.laden(pf) if "/stufen/" in pf else (load(pf) as PackedScene).instantiate(); add_child(m)
		m.position = rechts * d * (i % sp - (mini(sp, n) - 1) * 0.5) + vorn * d * 1.25 * (i / sp - ((n - 1) / sp) * 0.5)
		var k: Node = m.find_child(weg, true, false) if weg != "" else null
		if k != null: k.visible = false
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
		if ap != null and ap.get_animation_list().size() > 0: ap.play(ap.get_animation_list()[-1]); ap.seek(1.5, true)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = float(a[3]); add_child(c)
	c.rotation_degrees = Vector3(float(OS.get_environment("WINKEL")) if OS.has_environment("WINKEL") else -52.0, 45, 0); c.position = c.basis.z * 60.0 + Vector3(0, 1.5, 0); c.current = true
	for i in 6:
		await get_tree().process_frame
		RenderingServer.force_draw(false, 0.05)
	get_viewport().get_texture().get_image().save_jpg(a[0], 0.92); get_tree().quit()
