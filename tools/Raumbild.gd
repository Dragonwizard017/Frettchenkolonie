extends "res://_t/Arbeit.gd"
## Bilder eines Innenraums ohne Kolonie, dauert nur Sekunden:  godot ... res://_t/Raumbild.tscn -- <ordner/> <GEBÄUDE> [raum|spiel]
## raum = von der Tür, aus beiden hinteren Ecken; spiel = drei Bilder je Minispiel, gespielt von gut() aus Arbeit.gd
## Zeichnet nur, wenn ein Bild gebraucht wird: geht auch bei ausgeschaltetem Bildschirm
func _init() -> void: RenderingServer.render_loop_enabled = false

func bild(n: String) -> void:
	for i in 3:
		await get_tree().process_frame
		RenderingServer.force_draw(false, 0.05)
	get_viewport().get_texture().get_image().save_jpg(ordner + n + ".jpg", 0.93)

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); ordner = a[0]; var id: String = BuildingData.aufloesen(a[1])[0]; var art: String = a[2] if a.size() > 2 else ""
	seed(5)
	var b := BuildingEntity.new(); b.id = id; b.level = BuildingData.aufloesen(a[1])[1]; b.aussehen = BuildingData.aussehen(id, b.level); id = b.aussehen; if b.level == 5: b.andenken = {InteriorData.WAREN[id][0]: 3}
	for i in 3:
		var f: FerretEntity = FerretEntity.create_random(); f.look_seed = 7919 * i + 13; b.assigned_workers.append(f)
	var r: InteriorRoom = InteriorRoom.bauen(load(InteriorData.pfad(id)), b); add_child(r)
	var e := Environment.new(); e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var cam := Camera3D.new(); cam.environment = InteriorRoom.umgebung(e); cam.fov = 75.0; add_child(cam); cam.current = true
	r.licht(1.0, 0.0, 0.1)
	var box := AABB()
	for m in r.find_children("*", "MeshInstance3D", true, false): box = box.merge((m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb())
	if art != "spiel":
		var hx: float = box.size.x * 0.5 - 1.1; var hz: float = box.position.z + 2.6
		for v in [["1", Vector3(0, 0.75, -0.35), Vector3(0, 0.95, -4)], ["2", Vector3(-hx, 1.5, hz), Vector3(1.6, 0.5, -1.6)], ["3", Vector3(hx, 1.5, hz), Vector3(-1.6, 0.5, -1.6)]]:
			cam.position = v[1]; cam.look_at(v[2])
			for i in 4: await get_tree().process_frame
			await bild("%s%d_%s" % [id, b.level, v[0]])
	if art != "raum":
		for w in InteriorData.WAREN[id]:
			var weg: Node3D = r.find_child("Weg_" + str(w), true, false) as Node3D
			if weg != null: weg.visible = false
			var g: WorkGame = WorkGame.neu(w, b.level); g.zufall.seed = 3; r.add_child(g); g.transform = r.anker["Arbeit_" + w]
			g.kamera = Transform3D(Basis(), g.transform.affine_inverse() * (r.anker["Kamera_" + w] as Transform3D).origin).looking_at(g.blickpunkt, Vector3.UP)
			g.starten(); cam.fov = 68.0; var z := Vector2.ZERO
			for i in 330:
				var q: Array = gut(g, w); z = z.lerp(q[0], 0.35); g.spielen(1.0 / 30.0, z, q[1])
				cam.global_transform = (g.global_transform * g.kamera).orthonormalized()
				if i % 3 == 0 or i in [70, 180, 300]: await get_tree().process_frame
				if i in [70, 180, 300]: await bild("%s%d_spiel_%s_%d" % [id, b.level, w, i])
				if g.fertig: break
			g.queue_free()
	get_tree().quit()
