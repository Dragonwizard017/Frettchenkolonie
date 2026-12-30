extends "res://_t/Raumbild.gd"
## Bilder aus dem Inneren des Frettchenbaums ohne Kolonie:  godot ... res://_t/Baumbild.tscn -- <ordner/> <Stufe> [Etagen, z. B. 135]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); ordner = a[0]; var s: int = int(a[1]); var welche: String = a[2] if a.size() > 2 else "12345"
	seed(5)
	for i in 14: PopMgr.ferrets.append(FerretEntity.create_random())
	var b := BuildingEntity.new(); b.id = "TOWN_HALL"; b.btype = "TOWN_HALL"; b.level = s; b.aussehen = BuildingData.aussehen("TOWN_HALL", s)
	var r: BaumRaum = InteriorRoom.bauen(load(InteriorData.pfad("TOWN_HALL")), b) as BaumRaum; add_child(r)
	var e := Environment.new(); e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var cam := Camera3D.new(); cam.environment = InteriorRoom.umgebung(e); cam.fov = 78.0; add_child(cam); cam.current = true
	var mitte := Vector3(0, 0, -7.09)
	for k in range(1, r.etagen + 1):
		if not str(k) in welche: continue
		r.blick(Vector3(0, (k - 1) * BaumRaum.HOCH, 0), true); r.licht(float(a[3]) if a.size() > 3 else 1.0, 0.0, 0.1)
		var y: float = (k - 1) * BaumRaum.HOCH
		for i in 4:
			var w: float = deg_to_rad([0.0, 90.0, 180.0, 270.0][i] + (8.0 if k > 1 else 0.0))
			cam.position = mitte + Vector3(sin(w) * 5.0, y + 1.5, cos(w) * 5.0); cam.look_at(mitte + Vector3(-sin(w) * 2.0, y + 1.0, -cos(w) * 2.0))
			for n in 4: await get_tree().process_frame
			await bild("baum%d_%d_%d" % [s, k, i])
	get_tree().quit()
