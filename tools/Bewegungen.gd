extends Node
## Bildfolge der Frettchen-Bewegungen: je Clip eine Zeile mit 6 Phasen.
## godot ... res://_t/Bewegungen.tscn -- <bild.png> <Clip,Clip,...> [Blickwinkel, Standard 55]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var clips: PackedStringArray = a[1].split(",")
	var w := Node3D.new(); add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; w.add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-48, -35, 0); w.add_child(l)
	var g := DirectionalLight3D.new(); g.rotation_degrees = Vector3(-20, 130, 0); w.add_child(g)
	WarmLight.anwenden(l, g, env.environment, 0.3, 0.0); env.environment.background_color = Color(0.62, 0.74, 0.45)
	for z in clips.size():
		for i in 6:
			var m: Node3D = load("res://assets/ferret.glb").instantiate(); w.add_child(m)
			m.scale = Vector3.ONE * 2.2; m.position = Vector3(i * 1.75, -z * 1.75, -z * 0.0)
			m.rotation_degrees.y = float(a[2]) if a.size() > 2 else 55.0
			var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
			FerretLook.anziehen(m, {"fell": z % 5, "teile": [["Halstuch"], ["Rucksack"], [], ["Strohhut"]][z % 4], "farbe": FerretLook.STOFF[z % 7]})
			ap.play(clips[z]); ap.seek(ap.get_animation(clips[z]).length * i / 6.0, true); ap.pause()
			FerretTools.setzen(m, clips[z], ["WOOD", "STONE", "PLANKS", "BERRIES", "WATER", "IRON_BARS"][i])
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 1.75 * clips.size() + 0.2; w.add_child(c)
	var mitte := Vector3(4.4, -0.875 * (clips.size() - 1) + 0.5, 0)
	c.position = mitte + Vector3(0, 3.0, 9.0); c.look_at(mitte); c.current = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0]); get_tree().quit()
