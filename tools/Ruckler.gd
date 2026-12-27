extends Node
## Laeuft die Testkolonie in Echtzeit-Schritten und misst: Spruenge der Frettchen, zu kurze Bewegungen (Flackern), Haeufigkeit je Bewegung.
func _ready() -> void:
	seed(5)
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 5: await get_tree().process_frame
	var gc = main.get("_game_ctrl"); gc.start_new_game("MEDIUM", "qa-seed", "QA"); gc.bootstrap_test_colony(); gc.set_process(false)
	for i in 5: await get_tree().process_frame
	DayNight.time = DayNight.day_length * 0.2
	var pos := {}; var clip := {}; var seit := {}; var hist := {}; var kurz := {}; var spruenge := 0; var dreh := 0; var groesster := 0.0; var beispiele: Array = []; var rot := {}
	var start: int = Time.get_ticks_msec(); var dt := 1.0 / 30.0; var k := 0
	while k < 6000 and Time.get_ticks_msec() - start < 70000:
		k += 1; gc.call("_process", dt)
		for i in PopMgr.ferrets.size():
			var fe: FerretEntity = PopMgr.ferrets[i]; var n: Node3D = gc.renderer._ferret_nodes[i]; var id: int = fe.get_instance_id()
			var c: String = str(n.get_meta("cur_clip", "?")); hist[c] = int(hist.get(c, 0)) + 1
			if pos.has(id):
				var d := Vector2(n.position.x - pos[id].x, n.position.z - pos[id].z).length(); groesster = maxf(groesster, d)
				if d > 0.45:
					spruenge += 1
					if beispiele.size() < 6: beispiele.append([fe.work_state, c, snappedf(d, 0.01)])
				if absf(angle_difference(rot[id], n.rotation.y)) > 1.2: dreh += 1
				if clip[id] != c:
					if k - int(seit[id]) < 6: var p := "%s>%s (%s)" % [clip[id], c, fe.work_state]; kurz[p] = int(kurz.get(p, 0)) + 1
					seit[id] = k
			else: seit[id] = k
			pos[id] = n.position; clip[id] = c; rot[id] = n.rotation.y
		if k % 300 == 0: await get_tree().process_frame
	print("[R] FERTIG Schritte=%d Spruenge=%d groesster=%.2f harte Drehungen=%d" % [k, spruenge, groesster, dreh])
	print("[R] Beispiele ", beispiele); print("[R] sehr kurz: ", kurz); print("[R] Bewegungen: ", hist)
	get_tree().quit()
