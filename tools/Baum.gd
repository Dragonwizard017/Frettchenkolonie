extends "res://_t/Innen.gd"
## Das Innere des Frettchenbaums: läuft auf jeder Stufe hinein, über alle Rampen hinauf, fährt Aufzug, benutzt Karte, Bahn, Fernrohr und Chronik.
##   godot --headless ... res://_t/Baum.tscn            mit Bildern: godot ... res://_t/Baum.tscn -- <ordner/>
var im: InteriorManager = null
var p: PlayerController = null

func _ready() -> void:
	Vormacher.aus = true
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: ordner = a[0]
	await get_tree().process_frame
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 10: await get_tree().process_frame
	gc = main.get("_game_ctrl")
	if main.get("_intro") != null: main.get("_intro").skip()
	gc.call("start_new_game", "SMALL", "qa-seed", "QA"); gc.call("bootstrap_test_colony")
	for i in 5: await get_tree().process_frame
	im = gc.innen; p = gc.player; DayNight.time = DayNight.day_length * 0.3
	var baum: BuildingEntity = null
	for b in BuildingSys.buildings:
		if (b as BuildingEntity).btype == "TOWN_HALL": baum = b
	ok(baum != null, "die Testkolonie hat einen Frettchenbaum")
	for e in BuildingSys.buildings.duplicate():                            # freier Platz vor der Tür, sonst ist die des Nachbarn näher
		var q: BuildingEntity = e
		if q != baum and maxi(absi(q.tile_x - baum.tile_x), absi(q.tile_y - baum.tile_y)) <= 3: BuildingSys.sell(q, gc.world); gc.renderer.remove_building(q.tile_x, q.tile_y)
	im.tueren_pruefen()
	for s in [1, 2, 3, 4, 5]: await _stufe(baum, s)
	_chronik_pruefen()
	print("[TEST] FERTIG - %d Fehler" % fehler); get_tree().quit(1 if fehler > 0 else 0)

func _wo() -> Vector3: return im.raum.to_local(p.global_position)
func _punkt(grad: float, r: float, y: float) -> Vector3: return Vector3(sin(deg_to_rad(grad)) * r, y, cos(deg_to_rad(grad)) * r - 7.09)

## Läuft zu einem Punkt im Raum wie ein Spieler: hinsehen und vorwärts gehen
func gehe(ziel: Vector3, nah: float = 0.35, zeit: int = 400) -> bool:
	for i in zeit:
		var d: Vector3 = ziel - _wo(); d.y = 0.0
		if d.length() < nah: taste("move_up", false); return true
		p.rotation.y = atan2(-d.x, -d.z); taste("move_up", true)
		await get_tree().physics_frame
	taste("move_up", false); print("  hängt bei ", _wo(), " Ziel ", ziel)
	for i in p.get_slide_collision_count(): print("  Stoß: ", (p.get_slide_collision(i).get_collider_shape() as Node3D).position, " ", p.get_slide_collision(i).get_normal())
	return false

func _druecke(k: Key) -> void:
	var e := InputEventKey.new(); e.keycode = k; e.pressed = true; gc._unhandled_input(e)

func _stufe(b: BuildingEntity, s: int) -> void:
	b.level = s; im._raum_schliessen(); im.hinlaufen(b)
	for i in 900:
		await get_tree().process_frame
		if im.raum != null and im.gebaeude == b: break
	ok(im.raum is BaumRaum, "Stufe %d: Raum ist da" % s)
	if not im.raum is BaumRaum: print("  Seite ", im.freie_seite(b), " Tür ", im._tueren.has(b), " fp ", gc._fp_mode, " Abstand ", im._abstand(), " lädt ", im._laedt, " Haus ", im.gebaeude.aussehen if im.gebaeude != null else "-", " Spieler ", p.global_position, " Tür bei ", im._tueren[b].global_position if im._tueren.has(b) else "", " Raum ", im.raum)
	if not im.raum is BaumRaum: return
	var t: DoorPortal = im.portal
	p.teleport_to(t.global_transform * Vector3(0, 0, 1.6), t.rotation.y); p.global_position.y -= 0.9; p._pitch = 0.0
	taste("move_up", true)
	for i in 400:
		await get_tree().physics_frame
		if im.drinnen and _wo().z < -1.2: break
	taste("move_up", false)
	ok(im.drinnen, "Stufe %d: durch die Tür gelaufen" % s)
	if not im.drinnen: return
	var r: BaumRaum = im.raum as BaumRaum
	ok(r.etagen == s, "Stufe %d: %d Etagen" % [s, r.etagen])
	var arbeit: Vector3 = (r.anker["Arbeit_STAMP"] as Transform3D).origin
	ok(r.etage_von(arbeit.y) == mini(s, 2), "Stufe %d: gestempelt wird auf Etage %d" % [s, r.etage_von(arbeit.y)])
	var sichtbar: int = 0
	for k in range(1, 6): sichtbar += int((r._boden[k] as Node3D).visible)
	ok(sichtbar == mini(s, 2), "Stufe %d: unten werden %d Etagen gezeichnet" % [s, sichtbar])
	await gehe(_punkt(70, 4.6, 0))
	for k in range(1, s):                                                # Rampe hinauf, dann hineinschauen
		var a0: float = 40.0 + 180.0 * (k - 1); var y: float = (k - 1) * BaumRaum.HOCH; var gut: bool = true
		gut = await gehe(_punkt(a0 - 6.0, 6.35, y))
		for q in range(1, 17): gut = gut and await gehe(_punkt(a0 + q * 10.0, 6.40, y + BaumRaum.HOCH * q / 16.0), 0.4, 120)
		await gehe(_punkt(a0 + 168.0, 6.3, y + BaumRaum.HOCH))
		ok(gut and absf(_wo().y - k * BaumRaum.HOCH) < 0.12, "Stufe %d: Rampe auf Etage %d (Höhe %.2f)" % [s, k + 1, _wo().y - k * BaumRaum.HOCH])
		if ordner != "": await bild("baum%d_rampe%d" % [s, k + 1])
	if s >= 2 and s < 4: await _runter(s)
	if s == 3: await _karte(r)
	if s == 5: await _oben(r)
	if s >= 4: await _aufzug(r, 1)
	else: im._hinausstellen(); return
	await gehe(_punkt(12, 5.4, 0)); taste("move_up", false)
	await gehe(Vector3(0, 0, -1.2), 0.3); p.rotation.y = PI; taste("move_up", true)
	for i in 300:
		await get_tree().physics_frame
		if not im.drinnen: break
	taste("move_up", false); ok(not im.drinnen, "Stufe %d: mit dem Aufzug nach unten und zur Tür hinaus" % s)

func _runter(s: int) -> void:
	var a0: float = 40.0 + 180.0 * (s - 2); var y: float = (s - 1) * BaumRaum.HOCH; var gut: bool = true
	for q in range(16, -1, -1): gut = gut and await gehe(_punkt(a0 + q * 10.0, 6.40, 0), 0.4, 120)
	ok(gut and absf(_wo().y - y + BaumRaum.HOCH) < 0.5, "Stufe %d: Rampe wieder hinunter" % s)
	for q in range(0, 17): await gehe(_punkt(a0 + q * 10.0, 6.40, 0), 0.4, 120)

func _aufzug(r: BaumRaum, nach: int) -> void:
	var von: int = r.jetzt; var halt: Vector3 = (r.anker["Ort_AUFZUG_E%d" % von] as Transform3D).origin
	p.global_position = r.to_global(halt); p.velocity = Vector3.ZERO
	for i in 5: await get_tree().physics_frame
	ok(im.ziel_ort() == "AUFZUG", "Aufzug auf Etage %d ist in Reichweite" % von)
	im.arbeit_starten(); await get_tree().process_frame
	ok(im.fenster_offen() and im._aufzug.visible, "Aufzug fragt, wohin"); 
	if ordner != "": await bild("aufzug_wahl")
	_druecke(KEY_1 + nach - 1)
	var faehrt: bool = r.faehrt()
	for i in 900:
		await get_tree().physics_frame
		if ordner != "" and i == 110: await bild("aufzug_fahrt")
		if not r.faehrt(): break
	for i in 5: await get_tree().process_frame
	ok(faehrt and r.jetzt == nach and p.movement_enabled and absf(_wo().y - (nach - 1) * BaumRaum.HOCH) < 0.3, "Aufzug von %d nach %d" % [von, nach])

func _karte(r: BaumRaum) -> void:
	var y: float = 2.0 * BaumRaum.HOCH
	await gehe(_punkt(15, 4.4, y)); await gehe(_punkt(70, 4.4, y)); await gehe(_punkt(110, 4.2, y)); await gehe(_punkt(120, 2.9, y))
	ok(im.ziel_ort() == "KARTE", "Kartentisch in Reichweite: " + im.hinweis())
	for i in 120: await get_tree().process_frame
	ok(r.karte._gelaende.mesh != null and r.karte._haeuser.multimesh.visible_instance_count > 0, "Kartentisch zeigt Gelände, %d Häuser und %d Punkte" % [r.karte._haeuser.multimesh.visible_instance_count, r.karte._punkte.multimesh.visible_instance_count])
	if ordner != "": p.camera.rotation.x = -0.25; await bild("kartentisch")
	im.arbeit_starten(); await get_tree().process_frame
	ok(im.fenster_offen() and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not p.movement_enabled, "Karte offen, Maus frei")
	_druecke(KEY_ESCAPE)
	for i in 3: await get_tree().process_frame
	ok(not im.fenster_offen() and bool(gc._fp_mode) and im.drinnen and p.movement_enabled, "Escape schließt nur die Karte")
	im.arbeit_starten(); await get_tree().process_frame
	gc.focus_tile(5, 5); await get_tree().process_frame
	ok(not bool(gc._fp_mode), "Tipp auf die Karte springt in die Kolonie-Ansicht")
	MenuManager.close_all(); gc.call("_toggle_fp_mode"); await get_tree().process_frame
	ok(im.drinnen and p.movement_enabled, "und zurück steht man wieder am Tisch")

func _oben(r: BaumRaum) -> void:
	await _aufzug(r, 4)
	p.global_position = r.to_global(_punkt(150, 2.4, 3 * BaumRaum.HOCH + 0.05))
	for i in 130: await get_tree().process_frame
	ok(im.ziel_ort() == "BAHN" and r.bahn._zuege.size() > 0, "Modellbahn fährt mit %d Zügen" % r.bahn._zuege.size())
	im.arbeit_starten(); ok(r.bahn._gang == 1, "Modellbahn fährt schneller")
	if ordner != "": p.rotation.y = deg_to_rad(150); p.camera.rotation.x = -0.25; await bild("modellbahn")
	await _aufzug(r, 5)
	p.global_position = r.to_global((r.anker["Ort_AUSSICHT_E5"] as Transform3D).origin)
	for i in 5: await get_tree().process_frame
	ok(im.ziel_ort() == "AUSSICHT", "Fernrohr in Reichweite")
	im.arbeit_starten()
	for i in 20: await get_tree().process_frame
	ok(im.ausguck and p.camera.global_position.y > -50.0, "Fernrohr zeigt die Kolonie")
	if ordner != "": await bild("fernrohr")
	_druecke(KEY_E)
	for i in 3: await get_tree().process_frame
	ok(not im.ausguck and im.drinnen and p.movement_enabled and p.camera.global_position.y < -200.0, "Fernrohr beendet")
	p.global_position = r.to_global((r.anker["Ort_CHRONIK_E5"] as Transform3D).origin)
	for i in 5: await get_tree().process_frame
	ok(im.ziel_ort() == "CHRONIK", "Chronik in Reichweite")
	GoalSys.merken("🌳", "Probe"); im.arbeit_starten(); await get_tree().process_frame
	ok(im._chronik.visible and im._chronik._liste.get_child_count() >= 2, "Chronik zeigt %d Zeilen" % im._chronik._liste.get_child_count())
	if ordner != "": await bild("chronik")
	im._chronik.hide()
	for i in 3: await get_tree().process_frame

func _chronik_pruefen() -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(GoalSys.serialize())); var n: int = GoalSys.chronik.size()
	GoalSys.deserialize(d); ok(n > 0 and GoalSys.chronik.size() == n and GoalSys.chronik[0][0] is int, "Chronik übersteht Speichern und Laden")
	d.erase("chronik"); GoalSys.deserialize(d); ok(GoalSys.chronik.is_empty(), "alter Spielstand ohne Chronik lädt")
