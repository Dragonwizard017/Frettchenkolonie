extends Node
## Probierwelten (v16.26): öffnet jede Datei aus res://probe/ über ihren Knopf im Hauptmenü und prüft Changelog, Testliste, Orte und "Hin".
## Dazu die Vorlage. Mit Bildern (Fenstermodus): godot ... res://_t/Probe.tscn -- <ordner/> [kurzname]
var fehler: int = 0
var gc: Node = null
var main: Node = null
var ordner: String = ""

func ok(c: bool, was: String) -> void:
	print(("[ok]   " if c else "[FAIL] ") + was)
	if not c: fehler += 1

func bilder(n: int) -> void:
	for i in n: await get_tree().process_frame

func bild(n: String) -> void:
	if ordner == "": return
	await bilder(20); await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(ordner + n + ".jpg", 0.93)

func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0: ordner = a[0]; GraphicsSettings.set_realistic(false)
	await bilder(1)
	main = (load("res://scenes/Main.tscn") as PackedScene).instantiate(); add_child(main)
	await bilder(5); main.get("_intro").skip(); await bilder(10)
	gc = main.get("_game_ctrl")
	await bild("0_menue")
	var dateien: int = 0
	for d in DirAccess.get_files_at("res://probe"): if d.ends_with(".gd"): dateien += 1
	var alle: Array = Probe.alle()
	ok(alle.size() == dateien, "Alle %d Dateien in probe/ lassen sich laden" % dateien)
	var nur: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""      # beim Bildermachen nur eine Welt
	for p in alle:
		if nur == "" or (p as Probe).id == nur: await _pruefen(p as Probe)
	if nur != "": get_tree().quit(1 if fehler > 0 else 0); return
	var v: Probe = (load("res://_t/probe_vorlage.gd") as GDScript).new() as Probe; v.id = "vorlage"
	main.call("_on_probe", v); await _warten(); _inhalt(v)
	GameState.set_state(GameState.State.MAIN_MENU); await bilder(3)
	print("[TEST] FERTIG - %d Fehler" % fehler); get_tree().quit(1 if fehler > 0 else 0)

func _warten() -> void:
	await bilder(6)
	for i in 3000:
		if Probe.aktiv != null and not (main.get("_loading") as Control).visible: break
		await bilder(1)
	await bilder(5)

func _inhalt(p: Probe) -> void:
	ok(p.titel().length() in range(3, 41), "%s: Titel mit höchstens 40 Zeichen" % p.id)
	ok(p.neues().size() > 0 and p.liste().size() > 0, "%s: Changelog und Testliste sind ausgefüllt" % p.id)
	for x in p.liste():
		var punkt: Dictionary = x as Dictionary
		ok(str(punkt.get("text", "")).length() > 5, "%s: Punkt hat einen Text" % p.id)
		if punkt.has("wo"): ok(p.kachel_von(str(punkt["wo"])).x >= 0, "%s: Ort \"%s\" gibt es in der Welt" % [p.id, punkt["wo"]])

func _pruefen(p0: Probe) -> void:
	var knopf: Button = main.find_child("Probe_" + p0.id, true, false) as Button
	ok(knopf != null, "%s: Knopf im Hauptmenü" % p0.id)
	if knopf == null: return
	knopf.pressed.emit(); await _warten()
	var p: Probe = Probe.aktiv
	ok(p != null and p.id == p0.id and GameState.current_state == GameState.State.PLAYING, "%s: Probierwelt läuft" % p0.id)
	if p == null: return
	_inhalt(p)
	var tafel: ProbePanel = main.find_child("ProbePanel", true, false) as ProbePanel
	ok(tafel.visible and tafel._fenster.visible, "%s: Fenster \"Was ist neu?\" ist offen" % p.id)
	await bild(p.id + "_1_neu")
	(tafel.find_child("Los", true, false) as Button).pressed.emit(); await bilder(4)
	ok(tafel._box.visible, "%s: Testliste ist zu sehen" % p.id)
	await bild(p.id + "_2_liste")
	var player: PlayerController = gc.player
	var i: int = 0
	for x in p.liste():
		var punkt: Dictionary = x as Dictionary; i += 1
		if not punkt.has("wo"): continue
		p.hin(punkt); gc.set_process_unhandled_input(false); gc.set_process_input(false); await bilder(8)      # die echte Maus soll den Blick nicht verdrehen
		var k: Vector2i = p.kachel_von(str(punkt["wo"]))
		var ort: Vector3 = (gc.renderer as WorldRenderer3D).tile_to_world3d(k.x, k.y)
		var da: Vector3 = player.global_position if punkt.get("frettchen", false) else gc._cam_target
		ok(Vector2(da.x - ort.x, da.z - ort.z).length() < 8.0 and bool(gc._fp_mode) == bool(punkt.get("frettchen", false)), "%s: \"Hin\" zu Punkt %d" % [p.id, i])
		await bild("%s_3_punkt%d" % [p.id, i])
		if bool(gc._fp_mode): gc.call("_toggle_fp_mode"); await bilder(2)
	var text: String = str((p.liste()[0] as Dictionary)["text"]); var vorher: int = int(tafel._stand.get(text, 0))
	tafel._abhaken(text); ok(int(tafel._stand[text]) == (vorher + 1) % 3 and tafel.ergebnis().contains(text), "%s: abhaken und Ergebnis" % p.id)
	tafel._abhaken(text); tafel._abhaken(text)
	await bilder(120); ok(PopMgr.ferrets.size() >= 5 and GameState.current_state == GameState.State.PLAYING, "%s: läuft weiter" % p.id)
	GameState.set_state(GameState.State.MAIN_MENU); await bilder(3)
	ok(Probe.aktiv == null and not tafel.visible, "%s: im Hauptmenü ist alles wieder aus" % p.id)
