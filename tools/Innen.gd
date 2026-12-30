extends Node
## Innenräume (v16.26): läuft durch jede Tür hinein, zum Arbeitsplatz und wieder hinaus.
## Ohne Bild:  godot --headless ... res://_t/Innen.tscn
## Mit Bildern: godot ... res://_t/Innen.tscn -- <ordner/> <GEBÄUDE> [film]   (film = jedes Bild, sonst nur die wichtigen Stellen)
var fehler: int = 0
var gc: Node = null
var ordner: String = ""
var film: bool = false
var nr: int = 0

func ok(c: bool, was: String) -> void:
	print(("[ok]   " if c else "[FAIL] ") + was)
	if not c: fehler += 1

func bild(n: String = "") -> void:
	if ordner == "": return
	await RenderingServer.frame_post_draw
	nr += 1
	get_viewport().get_texture().get_image().save_jpg(ordner + (n if n != "" else "%04d" % nr) + ".jpg", 0.93)

var _zuletzt: BuildingEntity = null

func taste(a: String, an: bool) -> void:
	if an: Input.action_press(a)
	else: Input.action_release(a)

var _vorhanden: BuildingEntity = null
## Ein Haus der Testkolonie, vor dessen Tür nicht gleich die nächste Geländestufe steht
func _vorhandenes() -> String:
	var r: WorldRenderer3D = gc.renderer
	for b: BuildingEntity in BuildingSys.buildings:
		var o := Vector2i(b.tile_x, b.tile_y)
		if b.btype == "TOWN_HALL" or not InteriorData.betretbar(b) or not r.tuer_seiten.has(o): continue
		var frei: bool = not BuildingSys.buildings.any(func(e): return e != b and maxi(absi(e.tile_x - o.x - r.tuer_seiten[o].x * 2), absi(e.tile_y - o.y - r.tuer_seiten[o].y * 2)) <= 2)      # sonst ist die Tür des Nachbarn näher
		for i in range(1, 4):                                    # so weit weg beginnt der Anlauf
			var z: Vector2i = o + Vector2i(r.tuer_seiten[o]) * i
			if z.x < 0 or z.y < 0 or z.x >= r.world_w or z.y >= r.world_h: frei = false; break
			if gc.world[z.x][z.y].get("building") != null or r.tile_to_world3d(z.x, z.y).y > r.tile_to_world3d(o.x, o.y).y + 0.05: frei = false
		if frei: _vorhanden = b; return b.aussehen
	return ""

func haus(id: String, eben: bool) -> BuildingEntity:
	if not eben: return _vorhanden
	var r: WorldRenderer3D = gc.renderer
	var m: Vector2i = Vector2i(gc.world_gen.w / 2, gc.world_gen.h / 2)
	for d in range(3, 14):
		for x in range(m.x - d, m.x + d + 1):
			for y in range(m.y - d, m.y + d + 1):
				if maxi(absi(x - m.x), absi(y - m.y)) != d: continue
				if x < 1 or y < 1 or x >= r.world_w - 2 or y >= r.world_h - 3: continue
				var gut: bool = true
				for o in r.tuer_seiten:                                      # die Treppe eines Nachbarn soll nicht quer in der Bahn stehen
					var v: Vector2i = Vector2i(o) + Vector2i(r.tuer_seiten[o])
					if absi(v.x - x) <= 1 and v.y >= y and v.y <= y + 3: gut = false
				for k in 4:                                                  # freie, gleich hohe Bahn vor der Tür
					var t: Dictionary = gc.world[x][mini(y + k, r.world_h - 1)]
					if t.get("building") != null or t.get("resource_node") != null or str(t.get("biome", "")) == "WATER": gut = false
					if not is_equal_approx(r.tile_to_world3d(x, y + k).y, r.tile_to_world3d(x, y).y): gut = false
				if not gut: continue
				var b: BuildingEntity = BuildingSys.build_free(id, x, y, gc.world)
				if b == null: continue
				r.add_building(b)
				return b
	return null

func schritt() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame
	if film: await bild()

func _ready() -> void:
	Vormacher.aus = true                                                 # Minispiele starten sofort, ohne Anleitung
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: ordner = a[0]
	film = a.size() > 2 and a[2] == "film"
	await get_tree().process_frame
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 10: await get_tree().process_frame
	gc = main.get("_game_ctrl")
	if main.get("_intro") != null: main.get("_intro").skip()
	gc.call("start_new_game", "SMALL", "qa-seed", "QA"); gc.call("bootstrap_test_colony")
	for i in 5: await get_tree().process_frame
	if ordner != "":
		for c in main.find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = false
	DayNight.time = DayNight.day_length * 0.3
	var ids: Array = InteriorData.RAUM.keys() if a.size() < 2 else [a[1]]
	var teil: String = a[1] if a.size() > 1 and "/" in a[1] else ""            # "2/4" = nur das zweite Viertel, so laufen mehrere nebeneinander
	if teil != "":
		var n: int = int(teil.get_slice("/", 1)); var k: int = int(teil.get_slice("/", 0)) - 1; var alle: Array = InteriorData.RAUM.keys()
		ids = range(alle.size()).filter(func(i): return i % n == k).map(func(i): return alle[i])
	gc.innen.tueren_pruefen()                                              # damit haus() die Treppen der Nachbarn schon kennt
	for id in ids:
		if ordner == "" and id == InteriorData.RAUM.keys()[0] and _vorhandenes() != "": await _pruefen(_vorhandenes(), false)      # das vorhandene Haus steht auf einer Geländestufe
		await _pruefen(str(id), true)
		if _zuletzt != null and _zuletzt.btype != "TOWN_HALL" and ids.size() > 1 and not gc.innen.drinnen:         # wieder abreißen, sonst wird auf der kleinen Karte der Platz knapp
			var k := Vector2i(_zuletzt.tile_x, _zuletzt.tile_y); BuildingSys.sell(_zuletzt, gc.world); gc.renderer.remove_building(k.x, k.y); _zuletzt = null
			for i in 3: await get_tree().process_frame
	if ordner == "" and (teil == "" or teil.begins_with("1/")): await _sonderfaelle()
	if ordner == "" and (teil == "" or teil.begins_with("2/")): await _rundherum(["HOUSE", "SAWMILL", "WAREHOUSE"])
	print("[TEST] FERTIG - %d Fehler" % fehler); get_tree().quit(1 if fehler > 0 else 0)

func _pruefen(id: String, eben: bool) -> void:
	var b: BuildingEntity = haus(id, eben)
	if b == null: ok(false, "%s: kein Bauplatz" % id); return
	if eben: _zuletzt = b
	for f in PopMgr.ferrets:
		if b.assigned_workers.size() < mini(2, b.max_workers) and (f as FerretEntity).assigned_building != b: b.assign_worker(f)
	var im: InteriorManager = gc.innen; var p: PlayerController = gc.player
	im.tueren_pruefen()
	print("  Treppe: ", im._tueren.has(b) and im._tueren[b]._treppe != null)
	var t: DoorPortal = im._tueren.get(b)
	ok(t != null, "%s hat eine Tür" % id)
	if t == null: return
	if not bool(gc._fp_mode): gc.call("_toggle_fp_mode")
	var weg: float = 4.2
	p.teleport_to(t.global_transform * Vector3(0.25, 0, weg), t.rotation.y); p.global_position.y -= 1.0
	p._pitch = 0.0
	for i in 500:
		await get_tree().process_frame
		if im.raum != null and im.gebaeude == b: break
		if i == 60 and im.gebaeude != b: p.teleport_to(t.global_transform * Vector3(0.1, 0, 1.5), t.rotation.y); p.global_position.y -= 1.0   # Tür des Nachbarn war näher
	ok(im.raum != null and im.gebaeude == b, "%s: Raum lädt beim Näherkommen" % id)
	if im.raum == null: return
	for ap in im.raum.find_children("*", "AnimationPlayer", true, false):      # keine Bewegung bleibt mittendrin stehen
		var steht: int = 0; var anim: Animation = (ap as AnimationPlayer).get_animation((ap as AnimationPlayer).current_animation) if (ap as AnimationPlayer).is_playing() else null
		if anim == null: continue
		for s in anim.get_track_count():
			if anim.track_get_key_count(s) > 1 and anim.track_get_key_time(s, anim.track_get_key_count(s) - 1) < anim.length - 0.05: steht += 1
		ok(steht == 0 and anim.loop_mode == Animation.LOOP_LINEAR, "%s: alle %d Bewegungen laufen durch" % [id, anim.get_track_count()])
	for w in InteriorData.WAREN[id]:
		for n in ["Arbeit_" + str(w), "Kamera_" + str(w)]: ok(im.raum.anker.has(n), "%s: Anker %s" % [id, n])
	for i in 8: await get_tree().process_frame
	if film:
		Engine.time_scale = 0.4                                              # gemütlich gehen, damit man den Übergang gut sieht
		for i in 14: await schritt()
	if ordner != "" and not film: await bild(id + "_1_vor")
	taste("move_up", true)
	var letzte: Vector3 = p.camera.global_position; var sprung: float = 0.0; var gewechselt: bool = false; var mitte: bool = false
	for i in 400:
		var war: bool = im.drinnen
		if ordner != "" and not film and not mitte and t.global_position.distance_to(p.global_position) < 0.55:
			mitte = true; await bild(id + "_2_schwelle_davor")
		await schritt()
		if im.drinnen != war:
			gewechselt = true; letzte = p.camera.global_position
			ok(absf(p.global_position.y - im.raum.global_position.y) < 0.15, "%s: Füße auf dem Boden (%.2f)" % [id, p.global_position.y - im.raum.global_position.y])
			if ordner != "" and not film: await bild(id + "_3_schwelle_danach")
		sprung = maxf(sprung, letzte.distance_to(p.camera.global_position) - 6.0 * maxf(get_process_delta_time(), 0.02)); letzte = p.camera.global_position
		if im.drinnen and (p.global_position - im.raum.global_position).z < -2.2: break
	taste("move_up", false)
	ok(gewechselt and im.drinnen, "%s: durch die Tür gelaufen (Rest %.2f m)" % [id, t.global_position.distance_to(p.global_position)])
	if not im.drinnen:
		print("  Diagnose: im Türraum ", t.global_transform.affine_inverse() * p.global_position, " offen ", t.offen, " duck ", p.duck, " Maske ", p.collision_mask, " Tempo ", p.velocity, " Blick ", -p.global_basis.z, " Tür ", t.global_transform)
		for i in p.get_slide_collision_count():
			var c := p.get_slide_collision(i); print("  Stoß: ", (c.get_collider() as Node).get_path(), " ", (c.get_collider() as Node3D).global_position, " ", c.get_normal(), " ", c.get_position())
		if ordner != "": await bild(id + "_haengt")
	ok(sprung < 0.25, "%s: Blick springt nicht (größter Sprung %.2f m)" % [id, sprung])
	if not im.drinnen: return
	Engine.time_scale = 1.0
	for i in 12: await schritt()
	if ordner != "":
		for w in ([0, 1, 2, 3] if not film else []):
			p.rotation.y = w * PI * 0.5 + 0.35; p.camera.rotation.x = 0.06
			for i in 3: await get_tree().process_frame
			await bild(id + "_4_blick%d" % w)
		if film:
			for i in 110:
				p.rotation.y += TAU / 110.0; p.camera.rotation.x = 0.10 * sin(i / 110.0 * PI); await schritt()
	# Zurück zur Tür
	p.camera.rotation.x = 0.0
	var ziel: Vector3 = im.raum.global_position
	var wunsch: float = atan2(-(ziel.x - p.global_position.x), -(ziel.z + 0.2 - p.global_position.z))
	var von: float = p.rotation.y
	for i in 24:
		p.rotation.y = lerp_angle(von, wunsch, smoothstep(0.0, 1.0, (i + 1) / 24.0)); await schritt()
	if ordner != "" and not film: await bild(id + "_5_raus")
	if film: Engine.time_scale = 0.4
	taste("move_up", true)
	for i in 400:
		var war2: bool = im.drinnen
		await schritt()
		if war2 and not im.drinnen and ordner != "" and not film: await bild(id + "_6_draussen")
		if not im.drinnen and t.global_position.distance_to(p.global_position) > 1.9: break
	taste("move_up", false); Engine.time_scale = 1.0
	ok(not im.drinnen, "%s: wieder draußen" % id)
	ok(absf(p.global_position.y - t.global_position.y) < 1.3, "%s: steht draußen auf dem Boden" % id)
	for i in 10: await schritt()                                             # erst nach einigen Bildern messen, sonst zählt ein Ruckler als Fehler
	ok(is_equal_approx(p.duck, 1.0), "%s: wieder aufgerichtet" % id)

## Läuft dicht um Häuser herum: Niemand darf versetzt werden oder im Raum landen, der nicht durch die Tür geht
func _rundherum(ids: Array) -> void:
	var im: InteriorManager = gc.innen; var p: PlayerController = gc.player
	for id in ids:
		var b: BuildingEntity = haus(id, true)
		if b == null: ok(false, "%s: kein Bauplatz" % id); continue
		im.tueren_pruefen()
		var t: DoorPortal = im._tueren.get(b)
		if t == null: ok(false, "%s: keine Tür" % id); continue
		if not bool(gc._fp_mode): gc.call("_toggle_fp_mode")
		if im.drinnen: im._hinausstellen()
		for bahn in [[Vector3(1.35, 0, -2.4), Vector3(1.35, 0, 1.6)], [Vector3(-1.35, 0, -2.4), Vector3(-1.35, 0, 1.6)], [Vector3(1.35, 0, 1.6), Vector3(1.35, 0, -2.4)],
				[Vector3(-1.8, 0, -2.3), Vector3(1.8, 0, -2.3)], [Vector3(0.05, 0, -2.6), Vector3(0.05, 0, 0.6)], [Vector3(1.8, 0, 0.0), Vector3(-1.8, 0, 0.0)]]:
			var a: Vector3 = t.global_transform * bahn[0]; var z: Vector3 = t.global_transform * bahn[1]
			p.teleport_to(a, atan2(a.x - z.x, a.z - z.z)); p.global_position.y -= 0.7
			for i in 120:
				await get_tree().physics_frame
				if im.raum != null and im.gebaeude == b and i > 25: break
			var letzte: Vector3 = p.global_position; var sprung: float = 0.0; var wo := Vector3.ZERO; var rein: bool = false; var tief: float = 0.0
			taste("move_up", true)
			for i in 90:
				await get_tree().physics_frame
				var d: float = Vector2(p.global_position.x - letzte.x, p.global_position.z - letzte.z).length()
				if im.drinnen and not rein: rein = true
				elif d > sprung: sprung = d; wo = t.global_transform.affine_inverse() * letzte
				if im.drinnen: tief = minf(tief, p.global_position.y + 300.0)
				letzte = p.global_position
			taste("move_up", false)
			ok(sprung < 0.4 and not rein and tief > -1.0, "%s: von %s nach %s an der Tür vorbei (größter Schritt %.2f m bei %s, offen %.1f, drin %s, Tiefe %.1f)" % [id, bahn[0], bahn[1], sprung, wo, t.offen, rein, tief])
			if im.drinnen: im._hinausstellen()
	# Sicherheitsnetz: neben dem Raum gibt es keinen Boden
	var h: BuildingEntity = haus("HOUSE", true); im.tueren_pruefen(); im.hinlaufen(h)
	for i in 600:
		await get_tree().process_frame
		if im.gebaeude == h and im.raum != null: break
	im._wechseln(true); p.global_position = im.raum.global_position + Vector3(6.0, 0.0, 3.0)
	for i in 5: await get_tree().physics_frame
	ok(not im.drinnen and p.global_position.y > -50.0, "Neben den Raum geraten: steht wieder vor der Tür")

## Kolonie-Ansicht, Speichern, Verkaufen und Laden, während man drinnen ist
func _sonderfaelle() -> void:
	var im: InteriorManager = gc.innen; var p: PlayerController = gc.player
	var b: BuildingEntity = haus("SAWMILL", true)
	im.hinlaufen(b)
	var kachel := Vector2i(b.tile_x, b.tile_y); var vor_tuer: int = 0
	for i in 3:
		var fe: FerretEntity = FerretEntity.create_random(); fe.assigned_building = b; fe.work_state = "WORKING"; b.assigned_workers.append(fe)
	for fe2 in b.assigned_workers:
		var o: Vector3 = (gc.renderer._arbeitsort(fe2) as Dictionary).get("ort", Vector3.ZERO) - gc.renderer.tile_to_world3d(kachel.x, kachel.y)
		if Vector2(o.x, o.z).dot(Vector2(gc.renderer.tuer_seiten.get(kachel, Vector2i.ZERO))) > 0.8: vor_tuer += 1
	ok(gc.renderer.tuer_seiten.has(kachel) and vor_tuer == 0, "Kein Arbeiter steht vor der Tür")
	var t: DoorPortal = im._tueren[b]
	ok(bool(gc._fp_mode) and t.global_position.distance_to(p.global_position) < 3.0, "Hinlaufen: steht vor der Tür")
	for i in 600:
		await get_tree().process_frame
		if im.gebaeude == b and im.raum != null: break
	var offen: float = im.portal.offen
	for seite in [false, true]:                                              # sähe sie ihre eigene Fläche, zerfiele das Bild bei schrägem Blick in Streifen
		im.portal.offen = 1.0; im.portal.zeichnen(p.camera, seite, im._welt_env(), im._env_innen)
		ok(im.portal._kamera.cull_mask & (im.portal._flaeche_aussen.layers | im.portal._flaeche_innen.layers) == 0, "Durchblick-Kamera sieht die Türflächen nicht (%s)" % ("hinaus" if seite else "hinein"))
	ok(p.camera.cull_mask & im.portal._flaeche_aussen.layers != 0, "Spieler sieht die Türfläche")
	im.portal.offen = offen
	p.global_position = t.global_transform * Vector3(0.0, 0.0, -0.05); im._wechseln(true); p.global_position = im.raum.global_position + Vector3(0.0, 0.1, -4.5)      # weit genug hinein, dass die Tür zufällt
	for i in 80: await get_tree().process_frame
	ok(im.drinnen and not (gc._sun_light as Light3D).visible, "Tür zu: draußen wird nicht mehr beleuchtet")
	var s: Array = (gc.call("serialize_player") as Dictionary)["pos"]
	ok(Vector3(s[0], s[1], s[2]).distance_to(t.global_position) < 2.0, "Drinnen gespeichert = vor der Tür")
	gc.call("_toggle_fp_mode")
	for i in 5: await get_tree().process_frame
	ok((gc._sun_light as Light3D).visible and im.drinnen, "Kolonie-Ansicht: Sonne scheint, Frettchen bleibt drin")
	gc.call("_toggle_fp_mode")
	for i in 5: await get_tree().process_frame
	ok(im.drinnen and p.camera.cull_mask == InteriorRoom.EBENE | DoorPortal.EBENE_FLAECHE, "Zurück im Frettchen-Modus: wieder im Raum")
	(gc.world[b.tile_x] as Array)[b.tile_y]["building"] = null; BuildingSys.buildings.erase(b); gc.renderer.remove_building(b.tile_x, b.tile_y)
	im.tueren_pruefen()
	await get_tree().process_frame
	ok(not im.drinnen and p.global_position.y > -50.0 and im.raum == null, "Gebäude weg: Frettchen steht wieder draußen")
	ok(p.camera.cull_mask & InteriorRoom.EBENE == 0 and (gc._sun_light as Light3D).visible, "Sicht und Licht wieder normal")
	im.leeren()
	ok(im._tueren.is_empty(), "Neue Welt: alle Türen abgeräumt")
