extends Node3D
## Bilder jedes betretbaren Gebäudes mit seinem Eingang, von vorn, schräg und mit der Tür an der Seite:  godot ... res://_t/Tuerbild.tscn -- <ordner/> [GEBÄUDE ...]
func _init() -> void: RenderingServer.render_loop_enabled = false      # geht auch bei ausgeschaltetem Bildschirm

## GEBÄUDE@3 = Stufe 3
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var ordner: String = a[0]
	var ids: Array = Array(a.slice(1)) if a.size() > 1 else InteriorData.RAUM.keys()
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-48, 35, 0); l.shadow_enabled = true; l.light_energy = 1.1; add_child(l)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("a9c4d6")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("dfe8f2"); e.ambient_light_energy = 0.6; w.environment = e; add_child(w)
	var b := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); b.mesh = pm; var m := StandardMaterial3D.new(); m.albedo_color = Color("7fae45"); b.material_override = m; add_child(b)
	var cam := Camera3D.new(); cam.fov = 45.0; add_child(cam); cam.current = true
	for id in ids:
		for lage in [["vorn", 0.0, Vector3(0.0, 1.0, 4.4)], ["schraeg", 0.0, Vector3(2.7, 1.7, 3.6)], ["seite", PI * 0.5, Vector3(3.8, 1.7, 2.6)]]:
			var k: PackedStringArray = str(id).split("@"); var st: int = int(k[1]) if k.size() > 1 else 2; var stil: bool = StufenModelle.gibt_es(k[0], st)
			var art: String = BuildingData.aussehen(k[0], st)
			var haus: Node3D = StufenModelle.bauen(k[0], st) if stil else (load(str(WorldRenderer3D.BUILDING_MODEL_OVERRIDES[art]["scene"])) as PackedScene).instantiate() as Node3D; add_child(haus)
			var t := DoorPortal.new(); t.art = art; t.stufe = st if stil else 2; add_child(t)
			var s := Vector3(sin(lage[1]), 0.0, cos(lage[1]))
			t.transform = Transform3D(Basis(Vector3.UP, lage[1]), s * InteriorManager.vorstand_von(haus, Transform3D(Basis(Vector3.UP, lage[1]), Vector3.ZERO)))
			cam.position = lage[2]; cam.look_at(Vector3(0, 0.75, 0))
			for i in 3: await get_tree().process_frame; RenderingServer.force_draw(false, 0.05)
			get_viewport().get_texture().get_image().save_jpg(ordner + "%s_%s.jpg" % [id, lage[0]], 0.93)
			haus.free(); t.free()
	get_tree().quit()
