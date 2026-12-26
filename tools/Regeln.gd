extends Node
## Prüft die Spielregeln aus v16.20 ff. (Jahreszeiten, Tageslänge, Startposition, Laune ...).
## Aufruf wie die anderen Tests; Ende: "[TEST] FERTIG - 0 Fehler".
var fails: int = 0
var gc: Node = null
func ok(cond: bool, what: String) -> void:
	print("[TEST] %s %s" % ["ok   " if cond else "FEHLER", what])
	if not cond: fails += 1

func _ready() -> void:
	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	for i in 5: await get_tree().process_frame
	if main.get("_intro") != null: main.get("_intro").skip()
	for i in 5: await get_tree().process_frame
	gc = main.get("_game_ctrl")
	set_process(false)
	_fundament()
	_look()
	_faden()
	_verzahnung()
	_leben()
	_versorgung()
	await get_tree().process_frame
	print("[TEST] FERTIG - %d Fehler" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func _season(s: int) -> void:
	DayNight.day_count = s * 8 + 2
	gc.set("_day_prev", DayNight.day_count)
	SeasonSys.update(DayNight.day_count)

func _fundament() -> void:
	print("[TEST] == Fundament (v16.20)")
	for size in ["SMALL", "MEDIUM", "LARGE", "HUGE"]:
		gc.call("start_new_game", size, "qa-seed", "QA")
		var far: float = 0.0
		for f in PopMgr.ferrets: far = maxf(far, (f as FerretEntity).pos.distance_to(Vector2(ColonySys.get_hall_tile(0))))
		ok(far < 12.0, "Startfrettchen nahe am Rathaus (%s, max. %.1f Kacheln)" % [size, far])
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	# Uhr läuft zu jeder Jahreszeit gleich schnell
	for s in 4:
		_season(s); DayNight.time = 0.0
		for i in 100: gc.call("_process", 0.1)
		ok(absf(DayNight.time - 10.0) < 0.2, "Uhr läuft normal in %s" % SeasonSys.get_season_name())
	# Ertrag
	var b: BuildingEntity = BuildingEntity.from_type("BERRY_GATHERER", 5, 5)
	b.is_under_construction = false
	var fe: FerretEntity = FerretEntity.create_random(); fe.trait_id = "TOUGH"
	fe.needs["happiness"] = 50.0; b.assign_worker(fe)
	var got: Array = []
	for s2 in 4:
		_season(s2); b.local_storage = {}
		b._collect(1.0, gc.world); got.append(b.get_local_storage_total())
	ok(got[3] < got[1] * 0.5 and got[3] > 0.0, "Beeren: Winter %.2f < Sommer %.2f" % [got[3], got[1]])
	ok(SeasonSys.yield_for("BERRIES", "GARDEN_ADV") == 1.0, "Gewächshaus ist wetterfest")
	FarmSys.init(); FarmSys.register_field(3, 3, 0)
	var fld: Dictionary = FarmSys.get_field(3, 3); fld["state"] = "GROWING"
	_season(3); FarmSys.update(50.0); ok(float(fld["growth"]) == 0.0, "Felder ruhen im Winter")
	_season(1); FarmSys.update(50.0); ok(float(fld["growth"]) > 0.2, "Felder wachsen im Sommer")
	# Laune
	fe.needs["happiness"] = 100.0; var hi: float = b.get_worker_efficiency()
	fe.needs["happiness"] = 0.0; var lo: float = b.get_worker_efficiency()
	ok(is_equal_approx(hi, 1.2) and is_equal_approx(lo, 0.8), "Laune wirkt aufs Tempo (%.2f / %.2f)" % [lo, hi])
	# ein Tag ist überall ein Tag
	fe.age_days = 0.0; fe.update(DayNight.day_length, gc.world, true)
	ok(is_equal_approx(fe.age_days, 1.0), "Alter zählt in Spieltagen")
	var ex = ExpeditionSys.Expedition.new(); ex.days_total = 2.0
	ok(not ex.update(DayNight.day_length * 1.9) and ex.update(DayNight.day_length * 0.2), "Expedition dauert echte Spieltage")
	# alte Spielstände werden umgerechnet, neue nicht
	var sd: Dictionary = fe.serialize(); sd["age_days"] = 30.0
	ok(is_equal_approx(FerretEntity.deserialize(sd).age_days, 30.0), "neuer Stand: Alter bleibt")
	sd.erase("day_unit")
	ok(is_equal_approx(FerretEntity.deserialize(sd).age_days, 10.0), "alter Stand: Alter umgerechnet")
	ok(DayNight.to_days(DroughtSys.drought_duration) == 3.0, "Dürre dauert 3 Tage")

func _look() -> void:
	print("[TEST] == Look (v16.21)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	SeasonSys.update(0); DayNight.time = 0.0
	(gc.get("_season_vis") as Node).call("_recompute")
	ok(float(gc.get("_season_vis").snow) < 0.01, "kein Schnee am ersten Frühlingstag")
	for p in ["ExpeditionPanel", "LinePanel", "NeighborPanel", "GraveyardPanel"]:
		ok(not FeatureGate.is_open(p), "Knopf für %s am Anfang verborgen" % p)
	ok(FeatureGate.is_open("TechTreePanel"), "Forschung immer sichtbar")
	TechTreeSys.unlocked_epochs = ["EPOCH_1", "EPOCH_2"]
	ok(FeatureGate.is_open("ExpeditionPanel"), "Expeditionen ab Epoche 2 sichtbar")
	var b: BuildingEntity = BuildingEntity.from_type("SAWMILL", 5, 5); b.is_under_construction = false
	ok(str(b.get_problem().get("text", "")) == "Keine Arbeiter", "Problem: keine Arbeiter")
	b.assign_worker(PopMgr.ferrets[0]); ResourceSys.resources["WOOD"] = 0.0
	ok(str(b.get_problem().get("text", "")).contains("Holz"), "Problem: Rohstoff fehlt")
	ResourceSys.resources["WOOD"] = 50.0
	ok(b.get_problem().is_empty(), "kein Problem, wenn alles da ist")
	b.remove_all_workers()

func _faden() -> void:
	print("[TEST] == Roter Faden (v16.22)")
	for size in ["SMALL", "HUGE"]:
		gc.call("start_new_game", size, "qa-seed", "QA")
		GoalSys._check_all()
		ok(GoalSys.chapter == 0 and GoalSys.get_completed_count() == 0, "%s: neue Welt startet mit Kapitel 1" % size)
		var starts: Array = []
		var cb := func(i): starts.append(i)
		var fin: Array = [false]
		var cb2 := func(): fin[0] = true
		GoalSys.chapter_started.connect(cb); GoalSys.finale_reached.connect(cb2)
		var wood: float = float(ResourceSys.resources["WOOD"])
		for c in GoalSys.CHAPTERS.size():
			ok(GoalSys.current_goals().size() >= 4, "%s: Kapitel %d hat %d Ziele" % [size, c + 1, GoalSys.current_goals().size()])
			for g in GoalSys.current_goals():
				GoalSys._progress(g); GoalSys.progress_text(g)   # darf keinen Fehler werfen
				GoalSys.completed[str(g["id"])] = true
			GoalSys._check_all()
		ok(starts == [1, 2, 3, 4] and fin[0] and GoalSys.finished, "%s: alle Kapitel bis zum Finale" % size)
		ok(float(ResourceSys.resources["WOOD"]) == wood + 40.0, "%s: Belohnung erhalten" % size)
		GoalSys.chapter_started.disconnect(cb); GoalSys.finale_reached.disconnect(cb2)
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	BuildingSys.build_free("WELL", 12, 12, gc.world); GoalSys._check_all()
	ok(GoalSys.is_complete("WELL"), "fertiger Brunnen erfüllt das Ziel")
	GoalSys._season_seen = 3; SeasonSys.current_season = 0; GoalSys._on_season_changed("Frühling")
	ok(GoalSys.winters_survived == 1, "überstandener Winter wird gezählt")
	var s: Dictionary = GoalSys.serialize(); GoalSys.init(); GoalSys.deserialize(s)
	ok(GoalSys.is_complete("WELL") and GoalSys.winters_survived == 1, "Aufträge werden gespeichert")
	GoalSys.deserialize({"version": 1, "completed": {"WELL": true}})
	ok(GoalSys.chapter == 0 and GoalSys.is_complete("WELL"), "alter Spielstand ladbar")
	for c2 in GoalSys.CHAPTERS:
		for g2 in (c2["goals"] as Array):
			if str(g2["type"]) != "building": continue
			var found := false
			for e in TechTreeSys.EPOCHS:
				if str(g2["target"]) in (TechTreeSys.EPOCHS[e]["unlocks"] as Array): found = true
			ok(found, "Ziel-Gebäude %s ist freischaltbar" % g2["target"])
	ok("STATION" in (TechTreeSys.EPOCHS["EPOCH_4"]["unlocks"] as Array), "Bahn gehört zu Epoche 4")
	for bid in BuildingData.BUILDINGS:
		for e2 in TechTreeSys.EPOCHS:
			if bid in (TechTreeSys.EPOCHS[e2]["unlocks"] as Array):
				var want: int = int(TechTreeSys.EPOCHS[e2]["epoch"])
				if int(BuildingData.BUILDINGS[bid]["epoch"]) != want: ok(false, "Epoche von %s passt nicht" % bid)

func _verzahnung() -> void:
	print("[TEST] == Verzahnung (v16.23)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	_season(1)
	FarmSys.register_field(20, 20, 0); FarmSys.register_field(20, 38, 0)
	for f in FarmSys.fields.values(): f["state"] = "GROWING"
	var ir: BuildingEntity = BuildingSys.build_free("IRRIGATION", 22, 20, gc.world)
	ir.assign_worker(PopMgr.ferrets[0])
	FarmSys.update(40.0)
	var near: float = float(FarmSys.get_field(20, 20)["growth"]); var far: float = float(FarmSys.get_field(20, 38)["growth"])
	ok(is_equal_approx(near, far * 1.5), "Bewässerung: Feld wächst 50 %% schneller (%.3f / %.3f)" % [near, far])
	DroughtSys.is_drought = true; ResourceSys.water = 0.0
	FarmSys.update(20.0)
	ok(float(FarmSys.get_field(20, 20)["growth"]) - near > (float(FarmSys.get_field(20, 38)["growth"]) - far) * 5.0, "Bewässerte Felder trotzen der Dürre")
	DroughtSys.is_drought = false
	ok(RailSys.TRAIN_COSTS.has("MACHINES"), "Lokomotiven brauchen Maschinen")
	# jedes Produkt hat eine Epoche, in der auch alle Zutaten herstellbar sind
	var made: Dictionary = {"WHEAT": 2, "MEAT": 2, "BERRIES": 1, "WOOD": 1, "STONE": 1}
	for pass_i in 6:
		for bid in BuildingData.BUILDINGS:
			var d: Dictionary = BuildingData.BUILDINGS[bid]
			var out: String = str(d.get("produces", d.get("collects_resource", "")))
			if out != "" and not made.has(out): made[out] = int(d["epoch"])
	for bid2 in BuildingData.BUILDINGS:
		var d2: Dictionary = BuildingData.BUILDINGS[bid2]
		for r in d2["costs"]:
			if int(made.get(r, 99)) > int(d2["epoch"]): ok(false, "%s kostet %s zu früh" % [bid2, r])
		if str(d2.get("produces", "")) != "":
			for r2 in BuildingData.PRODUCTION_CHAINS[d2["produces"]]["inputs"]:
				if int(made.get(r2, 99)) > int(d2["epoch"]): ok(false, "%s braucht %s zu früh" % [bid2, r2])
	# Expeditionen
	gc.call("start_new_game", "HUGE", "qa-seed", "QA")
	var before: float = ExploreSys.fraction()
	var ex = ExpeditionSys.Expedition.new(); ex.days_total = 4.0
	for i in 3: ex.ferrets.append(PopMgr.ferrets.pop_back())
	var pop: int = PopMgr.ferrets.size()
	ExpeditionSys._finish_expedition(ex)
	ok(ExploreSys.fraction() > before, "Expedition deckt Nebel auf (%.0f %% -> %.0f %%)" % [before * 100.0, ExploreSys.fraction() * 100.0])
	ok(PopMgr.ferrets.size() >= pop + 3, "alle Frettchen kommen zurück")
	NeighborSys.check_discovery(2.0)
	var known: int = 0
	for cid in NeighborSys.cids(): if NeighborSys.is_discovered(cid): known += 1
	ok(known >= 1, "lange Expedition findet ein Nachbardorf")

func _leben() -> void:
	print("[TEST] == Leben (v16.24)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	var wa: WorldAudio = gc.get("_world_audio")
	ok(wa != null and wa._streams.size() == 14, "alle 14 Geräusche geladen")
	DayNight.is_day = true; _season(0); var sp: Dictionary = wa.target_levels()
	_season(3); var wi: Dictionary = wa.target_levels()
	ok(float(sp["birds"]) > 0.3 and float(wi["birds"]) == 0.0 and float(wi["wind"]) > float(sp["wind"]), "Vögel im Frühling, Wind im Winter")
	DayNight.is_day = false; _season(1)
	ok(float(wa.target_levels()["crickets"]) > 0.3 and float(wa.target_levels()["birds"]) == 0.0, "Grillen in der Sommernacht")
	for bid in WorldAudio.WORK_SOUNDS:
		if not BuildingData.BUILDINGS.has(bid) or not wa._streams.has(WorldAudio.WORK_SOUNDS[bid]): ok(false, "Geräusch für %s" % bid)
	DayNight.is_day = true; _season(0)
	seed(3)
	var seen: Dictionary = {}
	var deep: float = 0.0
	var bad: int = 0
	for f in PopMgr.ferrets:
		var fe: FerretEntity = f
		fe.needs["happiness"] = 100.0; fe.play_in = 0.1
		for i in 4000:
			fe.needs["happiness"] = 100.0
			fe._wander(0.05, gc.world)
			seen[fe.play_state] = true; deep = maxf(deep, fe.dig_depth)
			if is_nan(fe.pos.x) or fe.pos.distance_to(Vector2(20, 20)) > 60.0: bad += 1
	ok(seen.has("ZOOM") and seen.has("HOP") and seen.has("DIG") and deep > 0.9 and bad == 0, "Frettchen toben, hüpfen und buddeln")
	# Schlafhaufen
	for f2 in PopMgr.ferrets:
		(f2 as FerretEntity).home = null
		for i2 in 900: (f2 as FerretEntity).update(0.05, gc.world, false)
	var mid := Vector2.ZERO
	for f3 in PopMgr.ferrets: mid += (f3 as FerretEntity).pos / float(PopMgr.ferrets.size())
	var spread: float = 0.0
	for f4 in PopMgr.ferrets: spread = maxf(spread, (f4 as FerretEntity).pos.distance_to(mid))
	ok(spread < 1.0 and (PopMgr.ferrets[0] as FerretEntity).is_sleeping, "Ohne Betten schlafen alle auf einem Haufen (%.2f Kacheln)" % spread)
	var idle: FerretEntity = PopMgr.ferrets[0]; idle.play_state = "DIG"; idle.dig_depth = 1.0
	var b: BuildingEntity = BuildingSys.build_free("SAWMILL", 12, 12, gc.world); b.assign_worker(idle)
	idle.update(0.05, gc.world, true)
	ok(idle.play_state == "" and idle.dig_depth == 0.0, "Arbeit beendet das Spielen")

func _versorgung() -> void:
	print("[TEST] == Versorgung zuerst (v16.24)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	BuildingSys.build_free("LUMBERJACK", 12, 12, gc.world)
	PopMgr._assign_work(0, PopMgr.ferrets)
	var w: BuildingEntity = BuildingSys.build_free("WELL", 14, 12, gc.world)
	var bg: BuildingEntity = BuildingSys.build_free("BERRY_GATHERER", 16, 12, gc.world)
	var q: BuildingEntity = BuildingSys.build_free("QUARRY", 18, 12, gc.world)
	PopMgr._assign_work(0, PopMgr.ferrets); PopMgr._balance_staff(0, PopMgr.ferrets)
	ok(w.assigned_workers.size() >= 1 and bg.assigned_workers.size() >= 1, "Brunnen und Beerensammler werden zuerst besetzt")
	var yard: int = 0
	for b in BuildingSys.buildings: if b.btype == "BUILDER": yard += b.assigned_workers.size()
	ok(q.assigned_workers.size() == 1 and yard >= 1, "auch der Steinbruch bekommt jemanden, der Bauhof behält jemanden")
	w.set_worker_cap(0); PopMgr._assign_work(0, PopMgr.ferrets); PopMgr._balance_staff(0, PopMgr.ferrets)
	ok(w.assigned_workers.is_empty(), "von Hand geleerter Brunnen bleibt leer")
	var r: FerretEntity = PopMgr.ferrets[0]; r.move_speed = 2.8; r.pos = Vector2(5, 5)
	var there := false
	for i in 60: there = there or r._move_toward(Vector2(9, 7), 0.25)
	ok(there, "Frettchen kommen auch bei großen Zeitschritten an (3x, wenig FPS)")
