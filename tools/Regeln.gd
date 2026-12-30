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
	_traeger(); _halbtakt(); _baum_bau()
	_faden()
	_verzahnung()
	_leben()
	_versorgung()
	_balance()
	_felder()
	_quellen()
	_aussehen()
	_bahn_und_baustelle()
	_bewegungen()
	_gelaende()
	_stufen()
	await _baum()
	await _bauleiste()
	await _untermenues()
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

func _traeger() -> void:
	print("[TEST] == Träger fürs Lager (v16.52)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA"); gc.call("bootstrap_test_colony")
	for b in BuildingSys.buildings: b.local_storage = {}
	for r in ResourceSys.resources: ResourceSys.resources[r] = 0.0
	for f in PopMgr.ferrets: if f.assigned_building != null and f.assigned_building.btype == "STORAGE": f.assigned_building.remove_worker(f)
	var cf: Array = PopMgr.ferrets.filter(func(f): return f.colony_id == 0)
	ok(PopMgr._traeger_fehlt(0, cf.size()) == null, "ohne Stau braucht es keinen Träger")
	var voll: int = 0
	for b in BuildingSys.buildings:
		if b.colony_id == 0 and b.local_storage_capacity > 0.0: b.local_storage["WOOD"] = b.local_storage_capacity; voll += 1
	ok(PopMgr._traeger_fehlt(0, cf.size()) != null, "%d volle Betriebe: Träger fehlt" % voll)
	for i in 5: PopMgr._balance_staff(0, cf)
	var n: int = PopMgr._traeger_zahl(0)
	ok(n >= 1 and n <= cf.size() / 8, "%d Träger bei %d Frettchen" % [n, cf.size()])
	ok(not BuildingSys.buildings.any(func(b): return b.colony_id == 0 and b.btype == "BUILDER" and b.assigned_workers.is_empty() and b.laeuft()), "der Bauhof behält seine Leute")
	# Bedarf: Was knapp ist, wird zuerst besetzt, was reichlich da ist, gibt Leute ab
	ResourceSys.update_capacity(BuildingSys.buildings); ResourceSys.water = 0.0
	for r in ResourceSys.resources: ResourceSys.resources[r] = 0.0
	var not_: Dictionary = PopMgr._bedarf(0, cf.size()); ok(not_["WATER"] == 6.0 and not_["BERRIES"] == 6.0 and not_["IRON_BARS"] == 2.0, "leere Lager: Wasser und Essen sind dringend, Barren knapp")
	ResourceSys.water_capacity = 1000.0
	ResourceSys.water = ResourceSys.water_capacity; ResourceSys.resources["BERRIES"] = 5000.0; ResourceSys.resources["WOOD"] = 5000.0
	var satt: Dictionary = PopMgr._bedarf(0, cf.size()); ok(satt["WATER"] < 0.0 and satt["BERRIES"] < 0.0 and satt["WOOD"] < 0.0, "volle Lager: Wasser, Essen und Holz sind reichlich da")
	for r in ResourceSys.resources: ResourceSys.resources[r] = 5000.0
	for b in BuildingSys.buildings: b.local_storage = {}
	var wasser: Array = BuildingSys.buildings.filter(func(b): return b.colony_id == 0 and b.collects_resource == "WATER"); var dort: int = 0
	for f in cf: if f.assigned_building != null: f.assigned_building.remove_worker(f)
	for b in wasser:
		for f in cf: if f.assigned_building == null and b.assign_worker(f): dort += 1
	ResourceSys.resources["IRON_BARS"] = 0.0
	for i in 40: PopMgr._balance_staff(0, cf)
	var rest: int = 0
	for b in wasser: rest += b.assigned_workers.size()
	ok(rest >= 1 and rest <= dort, "voller Tank: von %d Wasserholern bleiben %d" % [dort, rest])

## v16.52: Große Kolonien rechnen im halben Takt. Hunger, Laune und Wege müssen dabei gleich schnell gehen wie sonst.
## Der Baum wächst in Spieltagen, mit mehr Bauarbeitern schneller, und eine Runde Mitbauen hilft nur ein Stück
func _baum_bau() -> void:
	var tage: Array = []
	for auf in BuildingData.BAUM:
		tage.append(BuildingData.ausbau_arbeit("TOWN_HALL", auf) / BuildingData.TAG); var trupp: float = BuildingData.BAUM_TRUPP[auf]
		ok(is_equal_approx(BuildingData.baum_tempo(auf, trupp), 1.0) and BuildingData.baum_tempo(auf, trupp * 2.0) > 1.4 and BuildingData.baum_tempo(auf, trupp * 0.5) < 0.7 and BuildingData.baum_tempo(auf, 0.0) > 0.0, "Baum auf %d: mehr Bauarbeiter sind schneller, ganz still steht es nie" % auf)
	ok(tage == [1.5, 2.0, 2.0, 2.5, 3.0] and is_equal_approx(BuildingData.TAG, DayNight.day_length), "Baum: Wachszeit in Spieltagen %s" % str(tage))
	var b: BuildingEntity = BuildingEntity.from_type("TOWN_HALL", 0, 0); b.level = 3; b.ausbau_beginnen(); b.delivered_resources = b.costs.duplicate()
	ok(WorkRewards.bau_menge(b) <= b.construction_work_needed * 0.081, "Baum: eine Runde Mitbauen schafft höchstens ein Zwölftel")
	b.construction_progress = b.construction_work_needed * 0.5; ok(b.stand_text() == "Wächst 50 %, noch 1 Tag", "Baum: nennt die Restzeit (%s)" % b.stand_text())

func _halbtakt() -> void:
	print("[TEST] == Halber Takt in großen Kolonien (v16.52)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA"); var h: Vector2 = Vector2(ColonySys.get_hall_tile(0)); var erg: Array = []
	for zahl in [40, 41]:
		PopMgr.ferrets.clear()
		for i in zahl:
			var f := FerretEntity.create_random(); f.trait_id = ""; f.pos = h; f.needs["food"] = 80.0; f.needs["happiness"] = 50.0; PopMgr.ferrets.append(f)
		for r in ResourceSys.resources: ResourceSys.resources[r] = 0.0
		for i in 600: DayNight.time = DayNight.day_length * 0.3; PopMgr.update(1.0 / 60.0, true, gc.world)
		var essen: float = 0.0; var laune: float = 0.0; var alter: float = 0.0
		for f in PopMgr.ferrets: essen += f.needs["food"] / zahl; laune += f.needs["happiness"] / zahl; alter += f.age_days / zahl
		erg.append([essen, laune, alter])
	ok(absf(erg[0][0] - erg[1][0]) < 0.1, "Hunger gleich schnell: %.2f und %.2f" % [erg[0][0], erg[1][0]])
	ok(absf(erg[0][1] - erg[1][1]) < 1.0, "Laune gleich: %.2f und %.2f" % [erg[0][1], erg[1][1]])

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
	ok(RailSys.TRAIN_COSTS.has("STEEL"), "Lokomotiven brauchen Stahl")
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
		if BuildingData.aufloesen(bid)[0] == "" or not wa._streams.has(WorldAudio.WORK_SOUNDS[bid]): ok(false, "Geräusch für %s" % bid)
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

func _balance() -> void:
	print("[TEST] == Durst, Vorrat und Startgebiet")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	var tag: int = DayNight.day_count
	var f: FerretEntity = PopMgr.ferrets[0]; f.trait_id = ""
	DayNight.day_count = 0; f.needs["water"] = 0.0
	ok(is_equal_approx(f.thirst_tempo(), 1.0), "Schonfrist: am ersten Tag bremst Durst nicht")
	DayNight.day_count = 6
	ok(is_equal_approx(f.thirst_tempo(), FerretEntity.THIRST_TEMPO), "ohne Wasser arbeiten Frettchen langsamer")
	var saege: BuildingEntity = BuildingSys.build_free("SAWMILL", 12, 12, gc.world); saege.assign_worker(f)
	var trocken: float = saege.get_worker_mood(); f.needs["water"] = 100.0
	ok(trocken < saege.get_worker_mood() * 0.7, "Durst senkt das Tempo im Betrieb")
	saege.remove_worker(f)
	var brunnen: BuildingEntity = BuildingSys.build_free("WELL", 14, 12, gc.world); brunnen.assign_worker(f)
	var satt: float = brunnen.get_worker_mood(); f.needs["water"] = 0.0
	ok(is_equal_approx(satt, brunnen.get_worker_mood()), "der Brunnen läuft auch bei Durst mit vollem Tempo")
	f.health = 100.0
	for i in 3000: f.needs["food"] = 100.0; f.needs["water"] = 0.0; f.update(0.25, gc.world, true)
	ok(is_equal_approx(f.health, FerretEntity.THIRST_MIN_HEALTH), "Durst schwächt bis %d, aber niemand stirbt (%.1f)" % [int(FerretEntity.THIRST_MIN_HEALTH), f.health])
	for i in 800: f.needs["food"] = 100.0; f.needs["water"] = 100.0; f.update(0.25, gc.world, true)
	ok(f.health > 90.0, "mit Wasser erholt es sich wieder")
	BuildingSys.build_free("HOUSE", 16, 14, gc.world); ResourceSys.force_add("BERRIES", 3000.0)
	for g in PopMgr.ferrets: g.needs = {"food": 100.0, "water": 5.0, "happiness": 100.0}
	PopMgr.colony_happiness[0] = 90.0
	var n: int = PopMgr.ferrets.size(); PopMgr._try_grow(0)
	ok(PopMgr.ferrets.size() == n, "bei Durst kein Nachwuchs")
	for g in PopMgr.ferrets: g.needs["water"] = 90.0
	PopMgr._try_grow(0); ok(PopMgr.ferrets.size() == n + 1, "mit Wasser wieder Nachwuchs")
	var sammler: BuildingEntity = BuildingSys.build_free("BERRY_GATHERER", 18, 14, gc.world); sammler.assign_worker(PopMgr.ferrets[1])
	PopMgr._plenty[0] = true; sammler.local_storage = {}; sammler._collect(1.0, gc.world)
	ok(sammler.get_local_storage_total() == 0.0 and str(sammler.get_problem().get("text", "")).begins_with("Pause"), "volle Vorräte: Beerensammler machen Pause und sagen es")
	PopMgr._plenty[0] = false; sammler._collect(1.0, gc.world)
	ok(sammler.get_local_storage_total() > 0.0, "danach sammeln sie weiter")
	for g in PopMgr.ferrets: g.needs["water"] = 5.0
	ResourceSys.water = 0.0; ResourceSys.water_capacity = 250.0
	var bis_voll: float = 0.0
	while bis_voll < 400.0 and ResourceSys.water < 5.0:                      # ein Brunnen für diese kleine Kolonie
		bis_voll += 0.1; brunnen.is_active = true; ResourceSys.add_water(1.1 * 0.1)
		for g in PopMgr.ferrets: g.needs["water"] = maxf(0.0, float(g.needs["water"]) - 0.043)
		PopMgr._update_colony(0, PopMgr.ferrets, 0.1, false)
	ok(bis_voll < 200.0, "nach großem Durst füllt sich der Tank wieder (nach %.0f s)" % bis_voll)
	for i in 400:
		for g in PopMgr.ferrets: g.needs["water"] = maxf(0.0, float(g.needs["water"]) - 0.043)
		ResourceSys.water = 50.0; PopMgr._update_colony(0, PopMgr.ferrets, 0.1, false)
	ok(PopMgr.ferrets.all(func(g): return float(g.needs["water"]) > 40.0), "auch gemächliches Trinken deckt den Bedarf")
	DayNight.day_count = tag
	for groesse in ["SMALL", "MEDIUM", "HUGE"]:
		var arm: int = 0
		for i in 6:
			var wg := WorldGenerator.new(); var w: Array = wg.generate(groesse, "start%d" % i); var da: Dictionary = {"WASSER": 0, "WOOD": 0, "STONE": 0, "BERRIES": 0}
			@warning_ignore("integer_division")
			var c := Vector2i(wg.w / 2, wg.h / 2)
			for x in range(c.x - 12, c.x + 13): for y in range(c.y - 12, c.y + 13):
				if str(w[x][y]["biome"]) == "WATER": da["WASSER"] += 1
				var nd = w[x][y]["resource_node"]
				if nd != null and da.has(nd["type"]): da[nd["type"]] += 1
			for k in da: if int(da[k]) < 5: arm += 1
			if i == 0:
				var w2: Array = WorldGenerator.new().generate(groesse, "start0")
				ok(var_to_str(w2) == var_to_str(w), "%s: gleicher Name, gleiche Karte" % groesse)
		ok(arm == 0, "%s: Wasser, Holz, Stein und Beeren liegen immer in Startnähe" % groesse)
	var karte: Array = gc.world; var innen = gc.get("innen"); innen.tueren_pruefen(); var tueren: int = innen._tueren.size()
	gc.world = []; innen.tueren_pruefen(); gc.world = karte
	ok(tueren > 0 and innen._tueren.size() == tueren, "Türen warten, solange eine andere Karte lädt (%d Türen)" % tueren)
	gc.call("start_new_game", "MEDIUM", "karte1", "QA")
	for i in 600: WaterSys.update(0.6, gc.world)
	var nass: int = 0
	for x in range(18, 43): for y in range(18, 43): if float(gc.world[x][y]["water_level"]) > 0.05 and str(gc.world[x][y]["biome"]) != "WATER": nass += 1
	ok(nass == 0, "der Teich am Start läuft nicht über (%d nasse Landkacheln)" % nass)

## Pflanzen auf den Feldern folgen dem Stand in FarmSys
func _felder() -> void:
	ok(FieldPlants.stand({"state": "EMPTY"})[0] < 0.0 and FieldPlants.stand({"state": "READY"}) == [1.0, 1.0], "leeres Feld ohne Pflanzen, reifes Feld golden")
	ok(FieldPlants.stand({"state": "GROWING", "growth": 0.8})[1] < 1.0, "wachsendes Feld ist nie ganz golden")
	var vorher: Dictionary = FarmSys.fields; FarmSys.fields = {}
	var r := WorldRenderer3D.new(); add_child(r)
	var welt: Array = []
	for x in 8:
		var spalte: Array = []
		for y in 8: spalte.append({"height": 2.0, "biome": "PLAINS"})
		welt.append(spalte)
	r.world = welt; r.world_w = 8; r.world_h = 8
	var fp: FieldPlants = r.get_node("FieldPlants")
	FarmSys.register_field(1, 1, 0); FarmSys.register_field(2, 1, 0); FarmSys.get_field(2, 1)["state"] = "READY"
	r.refresh_fields()
	ok(fp._halme.multimesh.instance_count == 2 * FieldPlants.JE_FELD and fp._furchen.multimesh.instance_count == 2, "jedes Feld bekommt Furchen und Pflanzen")
	ok(fp._stand["1_1"][0] < 0.0 and fp._stand["2_1"][1] == 1.0, "Pflanzen zeigen den Stand ihres Feldes")
	FarmSys.get_field(2, 1)["state"] = "EMPTY"; r.refresh_fields()
	ok(fp._stand["2_1"][0] < 0.0, "nach der Ernte ist das Feld leer")
	FarmSys.remove_field(1, 1); FarmSys.register_field(5, 5, 0); r.refresh_fields()
	ok(fp._platz.has("5_5") and not fp._platz.has("1_1"), "entferntes Feld verschwindet, neues erscheint")
	r._clear_all()
	ok(fp._halme.multimesh.instance_count == 0, "neue Welt beginnt ohne alte Pflanzen")
	r.queue_free(); FarmSys.fields = vorher

## v16.34: Bauernhof, Försterei, Jagd und Bewässerung arbeiten vor Ort. Nichts ändert sich, solange kein Frettchen dort steht.
func _quellen() -> void:
	print("[TEST] == Arbeit an der Quelle (v16.34)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA"); _season(1); PopMgr.ferrets.clear()
	var w: Array = gc.world
	for x in range(8, 40): for y in range(8, 40):
		w[x][y]["biome"] = "PLAINS"; w[x][y]["resource_node"] = null; w[x][y]["water_level"] = 0.0
	var hof: BuildingEntity = _besetzt("FARMHOUSE", 14, 14, 4)
	var did: int = hof.district_id
	for i in 24: FarmSys.register_field(12 + i % 6, 18 + i / 6, did); FarmSys.setze(12 + i % 6, 18 + i / 6, "READY")
	var fern: Array = [0]; var doppelt: Array = [0]; var geerntet: int = 0; var zeit: float = 0.0
	for n in 900:
		var vorher: Dictionary = {}
		for k in FarmSys.fields: vorher[k] = str(FarmSys.fields[k]["state"])
		_arbeite([hof], 0.1)
		var orte: Dictionary = {}
		for f in hof.assigned_workers:
			if f.work_state in ["TO_NODE", "HARVESTING"]:
				if orte.has(f.harvest_tile): doppelt[0] += 1
				orte[f.harvest_tile] = true
		for k in FarmSys.fields:
			if str(FarmSys.fields[k]["state"]) == vorher[k]: continue
			if vorher[k] == "READY": geerntet += 1
			zeit = n * 0.1
			var p := Vector2(FarmSys.fields[k]["tile_x"] + 0.5, FarmSys.fields[k]["tile_y"] + 0.5)
			if not hof.assigned_workers.any(func(f): return f.pos.distance_to(p) < 0.2): fern[0] += 1
		if hof.get_local_storage_total() > hof.local_storage_capacity * 0.6: hof.local_storage.clear()
	ok(geerntet == 24 and FarmSys.get_district_stats(did)["growing"] == 24, "alle 24 reifen Felder in 90 s geerntet und neu gesät (%d, fertig nach %.0f s)" % [geerntet, zeit])
	ok(fern[0] == 0, "jedes Feld wird von einem Frettchen vor Ort bestellt (%d aus der Ferne)" % fern[0])
	ok(doppelt[0] == 0, "nie zwei Frettchen am selben Feld")
	# Füße am Boden, Blick des Spielers etwa auf Kopfhöhe (v16.34: sie schwebten 35 cm)
	var r: WorldRenderer3D = gc.renderer; var hoch: float = 0.0
	r.update_ferrets(PopMgr.ferrets, 0.05)
	for i in PopMgr.ferrets.size():
		var fn: Node3D = r._ferret_nodes[i]; var k: Vector2i = r.world3d_to_tile(fn.position)
		if PopMgr.ferrets[i].dig_depth <= 0.0: hoch = maxf(hoch, absf(fn.position.y - r.tile_to_world3d(k.x, k.y).y))
	ok(PopMgr.ferrets.size() > 0 and hoch < 0.12, "Frettchen stehen auf dem Boden (%.2f m darüber)" % hoch)
	# Tastatur im Browser: Text landet wie getippt im Spielfeld
	var le := LineEdit.new(); le.max_length = 5; var gemeldet: Array = []; le.text_changed.connect(func(t): gemeldet.append(t))
	WebTastatur.uebernehmen(le, "Brunnen"); WebTastatur.uebernehmen(le, "Brunnen"); ok(le.text == "Brunn" and gemeldet == ["Brunn"], "Browser-Tastatur: Text kommt einmal an, höchstens so lang wie erlaubt"); le.free()
	ok(PlayerController.EYE_HEIGHT > 0.8 and PlayerController.EYE_HEIGHT < 1.06, "Spieler schaut fast auf Kopfhöhe der anderen")
	# Wachsen alle Felder, wird gehackt. Ein entferntes Feld bricht die Arbeit ab
	_arbeite([hof], 0.1, 60)
	ok(hof.assigned_workers.all(func(f): return f.aufgabe == "PFLEGEN"), "wachsende Felder werden gepflegt")
	for k in FarmSys.fields.keys(): FarmSys.fields.erase(k)
	_arbeite([hof], 0.1, 80)
	ok(hof.assigned_workers.all(func(f): return f.work_state == "WORKING"), "ohne Felder warten alle am Hof")
	# Volles Lager: es wird nicht geerntet, nichts geht verloren
	FarmSys.register_field(14, 18, did); FarmSys.setze(14, 18, "READY")
	for n in 150: hof.local_storage = {"WHEAT": hof.local_storage_capacity}; _arbeite([hof], 0.1)      # auch wenn jemand abträgt: immer voll
	ok(str(FarmSys.get_field(14, 18)["state"]) == "READY", "bei vollem Lager bleibt das reife Feld stehen")
	hof.local_storage.clear(); var fe: FerretEntity = hof.assigned_workers[0]
	for n in 300:
		_arbeite([hof], 0.1)
		if hof.assigned_workers.any(func(f): return f.schnitt() > 0.4): break
	for f in hof.assigned_workers: if f.schnitt() > 0.4: fe = f
	ok(fe.schnitt() > 0.4, "die Halme fallen während der Ernte nach und nach")
	fe.update(0.1, w, false)
	ok(fe.schnitt() < 0.0 and str(FarmSys.get_field(14, 18)["state"]) == "READY", "bricht die Nacht herein, bleibt das Feld stehen")
	hof.assigned_workers.clear(); FarmSys.fields.clear()
	# Försterei: der Baum steht dort, wo gepflanzt wurde
	for x in range(26, 31): for y in range(12, 17): w[x][y]["biome"] = "FOREST"
	var forst: BuildingEntity = _besetzt("FORESTER", 24, 14, 2); var frei: int = forst.waldplaetze(w).size(); var weit: int = 0
	for n in 600:
		var davor: Array = forst.waldplaetze(w); _arbeite([forst], 0.1); var danach: Array = forst.waldplaetze(w)
		for p in davor:
			if not danach.has(p) and not forst.assigned_workers.any(func(f): return f.pos.distance_to(Vector2(p) + Vector2(0.5, 0.5)) < 0.2): weit += 1
	var neu: int = frei - forst.waldplaetze(w).size()
	ok(neu >= 9 and neu <= 18 and weit == 0, "Försterei: %d Bäume in 60 s, alle vor Ort gepflanzt (früher 13)" % neu)
	# Jagd: hinaus in den Wald und mit Fleisch zurück
	var jagd: BuildingEntity = _besetzt("HUNTER_HUT", 24, 20, 2); var im_wald: bool = false; var traegt: bool = false
	for n in 300:
		_arbeite([jagd], 0.1)
		for f in jagd.assigned_workers:
			if f.work_state == "HARVESTING" and FerretAnimDirector.arbeit(f) == "Shoot": im_wald = str(w[f.harvest_tile.x][f.harvest_tile.y]["biome"]) == "FOREST" or im_wald
			if f.work_state == "RETURN" and FerretAnimDirector.last(f) == "MEAT": traegt = true
	ok(im_wald and traegt and jagd.get_local_storage_total() > 0.0, "Jäger gehen in den Wald und tragen Fleisch heim")
	# Bewässerung: gießt wachsende Felder in Reichweite
	FarmSys.register_field(32, 32, did); FarmSys.setze(32, 32, "GROWING")
	var kanal: BuildingEntity = _besetzt("IRRIGATION", 30, 30, 1); FarmSys.refresh_watered(); _arbeite([kanal], 0.1, 70)
	ok(kanal.assigned_workers[0].harvest_tile == Vector2i(32, 32) and FerretAnimDirector.arbeit(kanal.assigned_workers[0]) == "Water", "Bewässerung gießt direkt am Feld")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")

func _besetzt(id: String, x: int, y: int, n: int) -> BuildingEntity:
	var b: BuildingEntity = BuildingSys.build_free(id, x, y, gc.world)
	for i in n:
		var f: FerretEntity = FerretEntity.create_random(); f.pos = Vector2(x, y); f.trait_id = "LONER"; PopMgr.ferrets.append(f); b.assign_worker(f)
	return b

func _arbeite(haeuser: Array, dt: float, n: int = 1) -> void:
	for i in n:
		for b in haeuser:
			b.update(dt, true, gc.world)
			for f in b.assigned_workers: f.update(dt, gc.world, true)

func _bewegungen() -> void:
	print("[TEST] == Bewegungen der Frettchen (v16.25)")
	var m: Node3D = WorldRenderer3D.FERRET_SCENE.instantiate(); add_child(m)
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false); FerretAnimUtil.ensure_loops(ap)
	var skel: Skeleton3D = m.find_child("Skeleton3D", true, false)
	ok(skel.find_bone("Brust") >= 0 and skel.find_bone("Werkzeug") >= 0, "Skelett hat Brust und Werkzeug")
	var clips := {}
	for l in FerretAnimDirector.ARBEIT.values() + [FerretAnimDirector.HARVEST_CLIPS.values()]:
		for c in l: clips[c] = true
	for a in FieldWork.AUFGABEN.values(): clips[a["clip"]] = true
	for c in clips:
		ok(ap.has_animation(c) and ap.get_animation(c).loop_mode == Animation.LOOP_LINEAR and FerretAnimDirector.is_one_shot(c) == false, "Bewegung %s vorhanden und endlos" % c)
	for c in FerretEntity.RAST.keys() + ["Idle", "Run", "Carry", "Sleep", "Sleep_LieDown", "Jump_Joy", "Pet", "Nod", "Death", "Balance_Wobble"]: ok(ap.has_animation(c), "Bewegung %s vorhanden" % c)
	for w in FerretTools.CLIPS.values() + [{"last": "x"}]:
		for n in (FerretTools.LASTEN.values() if w.has("last") else w.values()):
			if not FerretTools.hat(n): ok(false, "Werkzeug %s fehlt" % n)
	# Nach einem Wechsel darf keine verbogene Haltung stehen bleiben: Clip B nach A muss aussehen wie B allein
	var krumm: Array = []
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for c in ["Idle", "Pet", "Nod", "Death", "Run", "Sleep"]:
		var allein: Array = []
		for vorher in ["", "Mine", "Sleep", "Stack"]:
			ap.stop()
			if vorher == "": skel.reset_bone_poses()
			else: ap.play(vorher); ap.seek(ap.get_animation(vorher).length * 0.5, true); ap.advance(0.0)
			ap.play(c, 0.0); ap.seek(0.1, true); ap.advance(0.0)
			var lage: Array = range(skel.get_bone_count()).map(func(b): return skel.get_bone_pose(b))
			if vorher == "": allein = lage
			else:
				for b in lage.size():
					if not (lage[b] as Transform3D).origin.is_equal_approx(allein[b].origin) or (lage[b] as Transform3D).basis.get_rotation_quaternion().angle_to(allein[b].basis.get_rotation_quaternion()) > 0.02:
						krumm.append("%s nach %s: %s" % [c, vorher, skel.get_bone_name(b)])
	ok(krumm.is_empty(), "nach dem Wechsel bleibt kein Knochen verbogen %s" % str(krumm.slice(0, 5)))
	# Der Korbhenkel liegt beim Tragen die ganze Zeit im Maul
	var weit: float = 0.0
	ap.play("Carry")
	for i in 12:
		ap.seek(ap.get_animation("Carry").length * i / 12.0, true); skel.force_update_all_bone_transforms()
		var kopf: Transform3D = skel.get_bone_global_pose(skel.find_bone("Head")) * skel.get_bone_global_rest(skel.find_bone("Head")).affine_inverse()
		var maul: Vector3 = kopf * (skel.get_bone_global_rest(skel.find_bone("Head")).origin + Vector3(0, -0.024, 0.088))
		weit = maxf(weit, maul.distance_to(skel.get_bone_global_pose(skel.find_bone("Werkzeug")).origin))
	ok(weit < 0.01, "Korb hängt im Maul (Abstand %.3f)" % weit)
	m.free()
	# Jedes Gebäude mit Arbeitern hat eine Arbeit, außer wer draußen sammelt oder baut
	var ohne: Array = []
	for id in BuildingData.BUILDINGS:
		var b: BuildingEntity = BuildingEntity.from_type(id, 5, 5)
		if b.max_workers <= 0 or b.btype == "BUILDER": continue
		var fe: FerretEntity = FerretEntity.create_random(); fe.assigned_building = b; b.assigned_workers.append(fe); fe.work_state = "WORKING"; b.is_active = true; b.needs_input = false; b.is_under_construction = false
		var draussen: bool = b.btype == "COLLECTOR" and b.collects_resource in FerretEntity.NODE_RESOURCE_TYPES and not id.begins_with("GARDEN")   # Gärtner haben auch ohne Busch zu tun
		if (FerretAnimDirector.arbeit(fe) == "") != draussen: ohne.append(id)
		if draussen and FerretAnimDirector.ARBEIT.has(id): ohne.append(id + " (überflüssig)")
		b.needs_input = true
		if b.btype == "PROCESSOR" and FerretAnimDirector.arbeit(fe) != "": ohne.append(id + " arbeitet ohne Ware")
		fe.work_state = "HARVESTING"
		if draussen and FerretAnimDirector.arbeit(fe) == "": ohne.append(id + " erntet nicht")
	ok(ohne.is_empty(), "jede Arbeit hat ihre Bewegung %s" % str(ohne))

func _bahn_und_baustelle() -> void:
	print("[TEST] == Zug, Kurven und Baustelle (v16.25)")
	var lok: Node = RailRenderer.LOCO_SCENE.instantiate(); var wagen: Node = RailRenderer.WAGON_SCENE.instantiate()
	for n in ["Kamera_Sitz", "Hebel_Gas", "Hebel_Bremse", "Achse_1", "Achse_2", "Achse_3"]: ok(lok.find_child(n, true, false) != null, "Lok hat " + n)
	for n in ["Ladung", "Achse_1", "Achse_2"]: ok(wagen.find_child(n, true, false) != null, "Wagen hat " + n)
	lok.free(); wagen.free()
	# Ein Zug um die Ecke fährt genau auf dem gezeichneten Bogen
	var rr: RailRenderer = gc.get_node("RailRenderer")
	var t := TrainEntity.new(); t.head = Vector2(10, 8); t.heading = Vector2(0, -1); t.trail = [Vector2(10, 10), Vector2(7, 10)]
	var spur: Dictionary = rr._spur(t); var ab: float = 0.0
	for i in 11:
		var q: float = i / 10.0
		var soll: Vector2 = Vector2(10, 10) + Vector2(0, -0.5) * (1.0 - q) * (1.0 - q) + Vector2(-0.5, 0) * q * q
		ab = maxf(ab, soll.distance_to(rr._spur_punkt(t, spur, 1.5 + q)[0]))
	ok(ab < 0.02, "Zug folgt dem Gleisbogen (Abweichung %.3f Kacheln)" % ab)
	# Baustelle wächst mit dem Fortschritt
	var b := BuildingEntity.new(); b.construction_work_needed = 30.0
	var root := Node3D.new(); add_child(root)
	var site: Node = WorldRenderer3D.SITE_SCENE.instantiate(); root.add_child(site); root.set_meta("site", site)
	var stufen: Array = []
	for f in [0.0, 0.3, 0.6, 0.9]:
		b.construction_progress = f * b.construction_work_needed
		gc.renderer._update_site(root, b)
		stufen.append(range(1, 4).filter(func(i): return (site.find_child("Stufe%d" % i, true, false) as Node3D).visible).size())
	ok(stufen == [0, 1, 2, 3], "Baustelle zeigt Gerüst, Mauern, Dachstuhl nacheinander %s" % str(stufen))
	root.queue_free()

func _aussehen() -> void:
	print("[TEST] == Aussehen der Frettchen (v16.25)")
	var felle: Dictionary = {}; var kleider: Dictionary = {}; var nackt: int = 0
	for i in 400:
		var l: Dictionary = FerretLook.aus_zahl(i * 7919 + 13)
		felle[l["fell"]] = true; kleider[str(l["teile"])] = true
		if (l["teile"] as Array).is_empty(): nackt += 1
	ok(felle.size() == 5 and not felle.has(FerretLook.FELL_ICH), "5 Fellfarben in der Kolonie, Silberblau nur fürs Frettchen-Ich")
	ok(kleider.size() == FerretLook.OUTFITS.size(), "alle %d Outfits kommen vor" % kleider.size())
	ok(nackt > 80 and nackt < 170, "etwa jedes dritte Frettchen trägt nichts (%d von 400)" % nackt)
	var f: FerretEntity = FerretEntity.create_random()
	var d: Dictionary = JSON.parse_string(JSON.stringify(f.serialize()))
	ok(FerretEntity.deserialize(d).look_seed == f.look_seed, "Aussehen übersteht Speichern und Laden")
	d.erase("look_seed")
	ok(FerretEntity.deserialize(d).look_seed == FerretEntity.deserialize(d).look_seed, "alter Spielstand: Aussehen folgt aus dem Namen")
	var n: Node3D = WorldRenderer3D.FERRET_SCENE.instantiate(); add_child(n)
	var skel: Skeleton3D = n.find_child("Skeleton3D", true, false)
	for o in FerretLook.OUTFITS:
		FerretLook.anziehen(n, {"fell": 1, "teile": o[1], "farbe": Color.RED})
		if skel.find_children("Kleid_*", "MeshInstance3D", false, false).size() != (o[1] as Array).size(): ok(false, "Outfit %s vollständig" % str(o[1]))
	ok((skel.get_node("Frettchen") as MeshInstance3D).mesh != (skel.get_node("Frettchen") as MeshInstance3D).get_meta("honig"), "Fellfarbe wechselt")
	for aid in FerretAccessories.ACCESSORIES:
		FerretLook.anziehen(n, {"fell": 5, "teile": ["Halstuch"]}, [aid])
		if skel.get_node_or_null("AccessoryItem_" + aid) == null: ok(false, "Accessoire %s sitzt am Skelett" % aid)
	FerretLook.anziehen(n, {"fell": 5, "teile": ["Halstuch"]}, ["CROWN", "SCARF"])
	ok(skel.get_node_or_null("Kleid_Halstuch") == null and skel.get_child_count() == 3, "Schal ersetzt das Halstuch, alte Teile sind weg")
	n.queue_free()

func _gelaende() -> void:
	print("[TEST] == Gelände in Stufen (v16.25)")
	gc.call("start_new_game", "MEDIUM", "qa-seed", "QA")
	var stufen := true; var seen := {}; var land := 0; var paare := 0; var gleich := 0
	for x in gc.world.size() - 1:
		for y in gc.world[x].size():
			var t: Dictionary = gc.world[x][y]
			var hv: float = float(t["height"])
			if t["biome"] == "WATER": continue
			land += 1; seen[hv] = true
			if absf(fposmod(hv, 1.0) - WorldGenerator.LAND_OFFSET) > 0.001 and hv != 0.0: stufen = false
			if gc.world[x + 1][y]["biome"] == "WATER": continue      # Uferkante, kein Land neben Land
			paare += 1
			if is_equal_approx(hv, float(gc.world[x + 1][y]["height"])): gleich += 1
	ok(stufen, "Land liegt nur auf ganzen Stufen (%d Höhen)" % seen.size())
	ok(float(gleich) / float(paare) > 0.7, "große ebene Flächen: %d %% der Nachbarn gleich hoch" % int(100.0 * gleich / paare))
	ok(WorldGenerator.terrace_height("BEACH", 0.26) > 1.0, "Ufer liegt über dem normalen Wasserspiegel")

func _taste(code: Key) -> void:
	var e := InputEventKey.new(); e.keycode = code; e.pressed = true
	get_viewport().push_input(e)

func _bids(bm: Node) -> Array:
	var r: Array = []
	for c in bm._container.get_children(): if c.has_meta("bid"): r.append(str(c.get_meta("bid")))
	return r

## Echter Linksklick auf ein Control (null = mitten in die Welt).
func _klick(c: Control) -> void:
	var vp := get_viewport()
	var pos: Vector2 = c.get_global_rect().get_center() if c != null else vp.get_visible_rect().size * 0.5
	pos = vp.get_final_transform() * pos
	var mm := InputEventMouseMotion.new(); mm.position = pos; mm.global_position = pos
	vp.push_input(mm); await get_tree().process_frame   # ohne Bewegung weiß Godot nicht, was unter der Maus liegt
	for druck in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = druck
		e.position = pos; e.global_position = pos
		vp.push_input(e); await get_tree().process_frame

func _untermenues() -> void:
	print("[TEST] == Untermenüs (v16.25)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	for i in 3: await get_tree().process_frame
	var ui: Node = gc.get_node("GameUI/UIRoot")
	var hud: Node = ui.get_node("HUD")
	# Knöpfe rechts
	ok(not hud._grp_btns["WELT"].visible and hud._grp_btns["FORTSCHRITT"].visible, "neue Welt: leere Gruppen fehlen")
	GameState.dev_all_buildings = true; hud._update_gates()
	ok(hud._grp_btns.values().all(func(b): return b.visible), "alles frei: drei Gruppen sichtbar")
	var fehler: Array = []
	for n in hud._items:
		var it: Dictionary = hud._items[n]
		var b: Button = it["btn"]
		hud._grp_btns[it["gruppe"]].pressed.emit()
		if b.is_visible_in_tree():
			b.pressed.emit()
			var p := ui.get_node(str(it["panel"])) as Control
			if not p.visible or hud._flyout.visible: fehler.append(n)
			p.hide()
		elif FeatureGate.is_open(str(it["panel"])): fehler.append(n + " unsichtbar")
		hud.close_popups()
	ok(hud._items.size() == 9 and fehler.is_empty(), "alle 9 Knöpfe öffnen ihr Fenster (Fehler: %s)" % str(fehler))
	hud.open_group("KOLONIE"); _taste(KEY_ESCAPE)
	ok(hud._gruppe == "" and GameState.is_playing(), "ESC schließt die Gruppe, ohne zu pausieren")
	GameState.dev_all_buildings = false
	hud._bekannt.erase("AchievementBtn"); hud._update_gates()
	ok(hud._grp_btns["FORTSCHRITT"].text.ends_with("•"), "neuer Knopf bekommt einen Punkt")
	hud.open_group("FORTSCHRITT"); hud.open_group("")
	ok(not hud._grp_btns["FORTSCHRITT"].text.ends_with("•"), "Punkt verschwindet nach dem Ansehen")
	# Echte Mausklicks, auch bei größerer Menügröße
	for c in ui.get_node("StoryPanel").get_children(): if c is Control: c.hide()   # Finale aus einem früheren Abschnitt
	(ui.get_node("UnlockExplainer")._queue as Array).clear(); ui.get_node("UnlockExplainer").hide()
	get_window().size = Vector2i(1280, 720)
	for sk in [1.0, 1.15]:
		get_window().content_scale_factor = sk
		for i in 4: await get_tree().process_frame
		await _klick(hud._grp_btns["FORTSCHRITT"])
		var auf: bool = hud._flyout.visible
		await _klick(hud._items["AchievementBtn"]["btn"])
		var ap := ui.get_node("AchievementPanel") as Control
		if not (auf and ap.visible and not hud._flyout.visible): print("  Diagnose: ", auf, " ", ap.visible, " ", hud._flyout.visible, " ", (hud._items["AchievementBtn"]["btn"] as Control).get_global_rect(), " ", get_viewport().gui_get_hovered_control(), " ", get_viewport().gui_get_hovered_control().get_path() if get_viewport().gui_get_hovered_control() != null else "")
		ok(auf and ap.visible and not hud._flyout.visible, "Mausklick: Gruppe auf, Fenster auf, Gruppe zu (Größe %.2f)" % sk)
		ap.hide(); await _klick(hud._waren_btn)
		var w_auf: bool = hud._waren.visible
		await _klick(hud._waren_btn); var w_zu: bool = not hud._waren.visible
		hud.open_goods(true); await get_tree().process_frame; await _klick(null)
		ok(w_auf and w_zu and not hud._waren.visible, "Mausklick: Warenfenster auf, zu und zu durch Klick daneben")
	get_window().content_scale_factor = 1.0
	# Waren
	var alle: Array = []
	for w in hud.ALLE_WAREN: alle.append_array(w[1])
	var fehlt: Array = ResourceSys.resources.keys().filter(func(r): return not r in alle and not r in ["WATER", "SCIENCE"])
	ok(fehlt.is_empty(), "jede Ware steht unter 'Mehr' (fehlt: %s)" % str(fehlt))
	ResourceSys.resources["BERRIES"] = 7.0; ResourceSys.resources["BREAD"] = 5.0; hud.open_goods(true); hud.refresh()
	ok(hud._menge("NAHRUNG") >= 12.0 and hud._waren_lbl["BREAD"][1].text == "5" and hud._chips.size() == 5, "Nahrung zählt alles Essbare, oben stehen nur 5 Waren")
	hud.close_popups()
	# Gebäude-Info
	var bi: Node = ui.get_node("BuildingInfo")
	var geb: BuildingEntity = BuildingSys.buildings[0]
	bi.show_building(geb, gc)
	bi._more_btn.button_pressed = false; bi._refresh()
	ok(not bi._sell_btn.is_visible_in_tree() and bi._upgrade_btn.is_visible_in_tree(), "Gebäude-Info: Verkaufen erst unter 'Mehr'")
	bi._more_btn.button_pressed = true; bi._refresh()
	ok(bi._sell_btn.is_visible_in_tree() and bi._desc_label.is_visible_in_tree() and bi._priority_slider != null and bi._filter_option != null and bi._district_label != null, "'Mehr' zeigt den Rest")
	bi._more_btn.button_pressed = false; bi.hide()
	# Einstellungen
	GameState.toggle_pause()
	var pm: Node = ui.get_node("PauseMenu")
	pm._show_page("NavSettings")
	var hoehen: Array = []
	for t in ["Ton", "Grafik", "Steuerung", "Spiel"]:
		(pm._tab_row.get_node("Tab_" + t) as Button).pressed.emit()
		var offen: Array = pm._tabs.keys().filter(func(k): return pm._tabs[k].is_visible_in_tree())
		if offen != [t]: hoehen.append("falsch: " + str(offen))
		hoehen.append(pm._tabs[t].get_combined_minimum_size().y)
	ok(hoehen.size() == 4 and hoehen.min() == hoehen.max(), "vier Reiter, immer nur einer offen, alle gleich hoch (%s)" % str(hoehen))
	ok(pm._vol_master != null and pm._vol_music != null and pm._vol_sfx != null, "Lautstärkeregler sind verbunden")
	(pm._tabs["Spiel"].get_node("Speed/Btn2") as Button).pressed.emit()
	ok(GameState.game_speed == 2.0 and GameState.is_playing(), "Tempo-Knopf wirkt")
	GameState.set_game_speed(1.0)

## Ausbaustufen (v16.44): eine Rechnung für alles, Ausbau als Baustelle, alte Spielstände
func _stufen() -> void:
	print("[TEST] == Ausbaustufen (v16.44)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	# Preise: jede Stufe braucht eine Ware, die es erst in ihrer Epoche gibt, und wird teurer
	var ab: Dictionary = {"PLANKS": 2, "STONE": 1}
	for id in BuildingData.BUILDINGS:
		var aus: String = str(BuildingData.BUILDINGS[id].get("produces", ""))
		if aus != "": ab[aus] = mini(int(ab.get(aus, 99)), BuildingData.start_stufe(id))
	var falsch: Array = []; var gezaehlt: int = 0
	for id in BuildingData.GROESSE:
		if not BuildingData.BUILDINGS.has(id): falsch.append(id); continue
		for s in range(BuildingData.start_stufe(id) + 1, 6):
			var k: Dictionary = BuildingData.ausbau_kosten(id, s); gezaehlt += 1
			var neu: bool = false
			for r in k:
				if int(ab.get(r, 99)) > s: falsch.append("%s@%d braucht %s zu früh" % [id, s, r])
				if int(ab.get(r, 99)) == s: neu = true
			if not neu: falsch.append("%s@%d ohne neue Ware" % [id, s])
			if BuildingData.ausbau_text(id, s) == "": falsch.append("%s@%d ohne Text" % [id, s])
			var a: Dictionary = BuildingData.werte(id, s - 1); var b: Dictionary = BuildingData.werte(id, s)
			if a.has("production_speed") and str(a["type"]) != "FARMHOUSE" and not is_equal_approx(float(b["production_speed"]), float(a["production_speed"]) * 2.0): falsch.append("%s@%d Ertrag" % [id, s])
	ok(falsch.is_empty() and gezaehlt > 90, "%d Ausbauten: Preis, Ertrag und Text stimmen %s" % [gezaehlt, falsch])
	for alt in BuildingData.FRUEHER: ok(BuildingEntity.from_type(alt, 1, 1).aussehen == alt, "%s heißt jetzt %s Stufe %d" % [alt, BuildingData.FRUEHER[alt][0], BuildingData.FRUEHER[alt][1]])
	ok(BuildingEntity.from_type("QUATSCH@3", 1, 1) == null and BuildingEntity.from_type("HOUSE@99", 1, 1).level == 5, "Unsinnige Kennungen richten nichts an")
	# Ausbau am Lager: Platz bleibt währenddessen, danach mehr
	TechTreeSys.unlocked_epochs.append("EPOCH_2"); ok(TechTreeSys.get_epoch() == 2, "Epoche 2")
	var lager: BuildingEntity = null; var hof: BuildingEntity = null
	for b: BuildingEntity in BuildingSys.buildings:
		if b.colony_id != 0: continue
		if b.btype == "STORAGE" and lager == null: lager = b
		if b.btype == "BUILDER" and hof == null: hof = b
	var h: Vector2i = gc._find_free_tile_ring(lager.tile_x, lager.tile_y, gc.world, 2, 10)
	var haus: BuildingEntity = BuildingSys.build_free("HOUSE", h.x, h.y, gc.world)
	ResourceSys.resources = ResourceSys.resources.duplicate(); ResourceSys.resources["PLANKS"] = 0.0
	ok(BuildingSys.ausbauen(lager) != "" and not lager.is_under_construction, "Ohne Material kein Ausbau")
	ResourceSys.resources["PLANKS"] = 500.0; ResourceSys.resources["STONE"] = 500.0
	ResourceSys.update_capacity(BuildingSys.buildings); var platz: float = ResourceSys.storage_capacity; var betten: int = BuildingSys.get_total_beds(0)
	ok(BuildingSys.ausbauen(lager) == "" and BuildingSys.ausbauen(haus) == "" and BuildingSys.ausbauen(hof) == "", "Lager, Wohnhaus und Bauhof werden ausgebaut")
	ResourceSys.update_capacity(BuildingSys.buildings)
	ok(is_equal_approx(ResourceSys.storage_capacity, platz) and BuildingSys.get_total_beds(0) == betten and hof.laeuft(), "Währenddessen bleiben Platz, Betten und Bauleute")
	ok(BuildingSys.ausbauen(lager) != "", "Kein zweiter Ausbau zugleich")
	var mitten: BuildingEntity = BuildingEntity.deserialize(lager.serialize())
	ok(mitten.is_rebuild and mitten.ziel_stufe == 2 and int(mitten.costs["PLANKS"]) == 60 and int(mitten.costs["STONE"]) == 40 and is_equal_approx(mitten.construction_work_needed, 60.0), "Laufender Ausbau übersteht Speichern und Laden")
	for b in [lager, haus, hof]: b.delivered_resources = b.costs.duplicate(); b.construction_progress = b.construction_work_needed
	gc.call("_process_construction", 0.1); ResourceSys.update_capacity(BuildingSys.buildings)
	ok(lager.level == 2 and lager.name == "Großes Lager" and is_equal_approx(ResourceSys.storage_capacity, platz + 130.0), "Lager Stufe 2: %d Platz" % ResourceSys.storage_capacity)
	ok(haus.level == 2 and haus.max_residents == 4 and hof.max_workers == 4 and hof.bautempo == 1.5, "Fachwerkhaus hat 4 Betten, Großer Bauhof 4 Plätze")
	ok(BuildingSys.ausbau_hindernis(lager).contains("Eisenzeit"), "Stufe 3 wartet auf die Eisenzeit")
	# Forschung darf den Ausbau nicht zurücksetzen (Fehler bis v16.43)
	BuildingSys.recalculate_all_bonuses()
	ok(lager.storage_capacity == 250.0 and haus.max_residents == 4, "Forschung setzt den Ausbau nicht zurück")
	# Abbrechen gibt alles zurück
	TechTreeSys.unlocked_epochs.append("EPOCH_3"); ResourceSys.resources["IRON_BARS"] = 50.0; ResourceSys.storage_capacity = 5000.0
	BuildingSys.ausbauen(haus); haus.delivered_resources = {"STONE": 20.0}; var stein: float = ResourceSys.resources["STONE"]
	ok(BuildingSys.ausbau_abbrechen(haus) and is_equal_approx(ResourceSys.resources["STONE"], stein + 20.0) and haus.level == 2 and not haus.is_under_construction, "Abbrechen: Material zurück, Haus bleibt Stufe 2")
	# Hohe Stufen verlieren auch bei langen Schritten nichts
	var saege: BuildingEntity = BuildingEntity.from_type("SAWMILL@5", 2, 2); ResourceSys.resources["WOOD"] = 5000.0; ResourceSys.storage_capacity = 90000.0
	for i in saege.max_workers: saege.assign_worker(PopMgr.ferrets[i])
	saege._process(30.0); var lang: float = saege.get_local_storage_total(); saege.local_storage = {}; saege.production_progress = 0.0
	for i in 300: saege._process(0.1)
	saege.remove_all_workers()
	ok(lang > 100.0 and absf(lang - saege.get_local_storage_total()) <= lang * 0.05, "Sägewerk Stufe 5: %.0f Bretter in 30 s, egal wie groß die Schritte sind" % lang)
	# Alte Spielstände
	var d: Dictionary = BuildingEntity.from_type("STORAGE", 4, 4).serialize(); d.erase("ziel_stufe"); d["is_under_construction"] = false
	d["id"] = "WAREHOUSE"; d["level"] = 1; var neu_: BuildingEntity = BuildingEntity.deserialize(d); ok(neu_.id == "STORAGE" and neu_.level == 3 and neu_.storage_capacity == 500.0, "Altes Warenlager wird Lager Stufe 3")
	d["id"] = "QUARRY"; d["level"] = 3; ok(BuildingEntity.deserialize(d).level == 3, "Zwei alte Upgrades zählen als zwei Stufen")
	d["level"] = 1; d["is_rebuild"] = true; d["is_under_construction"] = true; d["rebuild_target_id"] = "QUARRY_ADV"; d["costs"] = {"STONE": 5.0}
	neu_ = BuildingEntity.deserialize(d); ok(neu_.is_rebuild and neu_.ziel_stufe == 3 and neu_.costs.has("STONE"), "Alter Umbau läuft als Ausbau auf Stufe 3 weiter")
	neu_.ausbau_fertig(); ok(neu_.level == 3 and neu_.aussehen == "QUARRY_ADV", "und wird der Großsteinbruch")

## Der Frettchenbaum (v16.45): Epoche = Stufe, Material nach und nach, Fest, Platz
func _baum() -> void:
	print("[TEST] == Frettchenbaum (v16.45)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA"); (gc.get_node("GameUI/UIRoot/Tutorial")).call("_finish")
	var b: BuildingEntity = BuildingSys.hauptbaum(); var w: Array = gc.world
	ok(b != null and b.level == 1 and b.name == "Frettchenbaum", "Neue Welt beginnt mit dem Baum der Siedlerzeit")
	var eben: bool = true; var frei: bool = true
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k: Dictionary = w[b.tile_x + dx][b.tile_y + dy]
			eben = eben and is_equal_approx(float(k["height"]), float(w[b.tile_x][b.tile_y]["height"])); frei = frei and (k.get("building") == null or k["building"] == b) and k.get("resource_node") == null
	ok(eben and frei, "Der Platz um den Baum ist eben und frei")
	var x: int = b.tile_x + 1; var y: int = b.tile_y; GameState.dev_all_buildings = true
	gc.call("_place_building", x, y, "WELL"); gc.call("_place_path", x, y, "DIRT", true); gc.call("_place_rail", x, y, "RAIL", true); gc.call("_place_field", x, y, "WHEAT", true)
	ok(w[x][y].get("building") == null and w[x][y].get("path") == null and not RailSys.has_rail(x, y) and not FarmSys.has_field(x, y), "Auf dem Platz lässt sich nichts bauen")
	GameState.dev_all_buildings = false
	ok(BuildingSys.ausbauen(b) != "" and not Auftraege.tun("epoche", ["EPOCH_2"]) and TechTreeSys.get_epoch() == 1, "Ohne Forschung wächst der Baum nicht")
	for s in 5:                                              # Siedlerzeit bis zur goldenen Krone, jedes Mal nur mit einem kleinen Lager
		var e: int = TechTreeSys.get_epoch()
		for tid in TechTreeSys.NODES: if int(TechTreeSys.NODES[tid]["epoch"]) == e and not tid in TechTreeSys.unlocked: TechTreeSys.unlocked.append(tid)
		var ziel: int = b.level + 1
		var los: bool = Auftraege.tun("epoche", ["EPOCH_%d" % ziel]) if ziel < 6 else BuildingSys.ausbauen(b) == ""
		var kosten: Dictionary = b.costs.duplicate(); var schritte: int = 0; var unter: float = INF; var arbeit: float = b.construction_work_needed
		while b.is_rebuild and schritte < 25000:
			for r in kosten:
				if float(ResourceSys.resources.get(r, 0.0)) < 110.0 + FerretEntity.baum_grundstock(r): ResourceSys.resources[r] = 110.0 + FerretEntity.baum_grundstock(r)
			for f in PopMgr.ferrets: for q in f.needs: f.needs[q] = 100.0
			DayNight.time = DayNight.day_length * 0.4; GameState.current_state = GameState.State.PLAYING
			gc.call("_process", 0.1); schritte += 1; b.construction_progress += 0.3 if b.is_fully_supplied() and b.is_rebuild else 0.0
			if not b.is_rebuild: break                                     # fertig: ab jetzt gilt der Grundstock der neuen Epoche
			for r in kosten: unter = minf(unter, float(ResourceSys.resources.get(r, 0.0)) - FerretEntity.baum_grundstock(r))      # Abstand zum Grundstock
		if b.level != ziel:
			print("  steht: ", b.is_rebuild, " da ", b.delivered_resources, " Bau ", b.construction_progress, " Lager ", kosten.keys().map(func(r): return ResourceSys.resources[r]), " Tag ", DayNight.day_count)
			for f in PopMgr.ferrets: print("  ", f.work_state, " ", f.carry_inventory, " bei ", f.pos, " Haus ", f.assigned_building.id if f.assigned_building != null else "-", " Baustelle ", f.construction_site != null)
			break
		ok(los and b.level == ziel and TechTreeSys.get_epoch() == mini(5, ziel) and unter >= -0.01, "%s: %s (Arbeit %d) nach %d s, der Grundstock bleibt im Lager" % [BuildingData.zeitalter(ziel), kosten, int(arbeit), schritte / 10])
		if s == 0:
			for i in 150: gc.call("_process", 0.1)
			var dabei: int = PopMgr.ferrets.filter(func(f): return f.pos.distance_to(Vector2(b.tile_x + 0.5, b.tile_y + 0.5)) < 2.0).size()
			ok(PopMgr.fest_tanz(0) > 0.0 and dabei >= PopMgr.ferrets.size() - 1, "Fest: %d von %d Frettchen tanzen auf dem Platz" % [dabei, PopMgr.ferrets.size()])
			for i in 300: gc.call("_process", 0.1)
			ok(PopMgr.fest_tanz(0) == 0.0 and PopMgr.fest_tempo(0) > 0.0, "Danach geht es wieder an die Arbeit, mit guter Laune")
	# v16.54: Neben anderen Baustellen darf der Baum tiefer ins Lager, sonst stand er in der Dorfzeit tagelang bei „27 von 500 Bretter“
	b.is_under_construction = true; var vor_b: float = float(ResourceSys.resources["PLANKS"]); ResourceSys.resources["PLANKS"] = FerretEntity.baum_grundstock("PLANKS") * 0.5
	var allein: float = FerretEntity._verfuegbar(b, "PLANKS"); var andere: BuildingEntity = BuildingSys.buildings.filter(func(q): return q != b and q.colony_id == b.colony_id and not q.is_under_construction)[0]
	andere.is_under_construction = true; var geteilt: float = FerretEntity._verfuegbar(b, "PLANKS")
	andere.is_under_construction = false; b.is_under_construction = false; ResourceSys.resources["PLANKS"] = vor_b
	ok(allein == 0.0 and geteilt > 0.0, "Knappe Bretter: allein lässt der Baum den Grundstock liegen, neben anderen Baustellen bekommt er seinen Teil (%.0f)" % geteilt)
	ResourceSys.storage_capacity = 1000.0; for r in ResourceSys.resources: ResourceSys.resources[r] = 0.0
	ResourceSys.add("BERRIES", 5000.0); ok(ResourceSys.resources["BERRIES"] == 400.0, "Eine Ware füllt höchstens 40 % des Lagers")
	for r in ["WOOD", "STONE", "FOOD"]: ResourceSys.add(r, 5000.0)
	ResourceSys.add("PLANKS", 500.0); ok(ResourceSys.resources["PLANKS"] >= 150.0, "Auch im vollen Lager ist für jede Ware etwas Platz: %d Bretter" % ResourceSys.resources["PLANKS"])
	ok(BuildingSys.ausbauen(b) != "" and GoalSys._progress({"type": "baum", "count": 6}) >= 6.0, "Mehr als die goldene Krone gibt es nicht")
	var neu: BuildingEntity = BuildingEntity.deserialize(b.serialize()); ok(neu.level == 6 and neu.max_workers == b.max_workers, "Die Krone übersteht Speichern und Laden")
	b.level = 1; TechTreeSys.unlocked_epochs = ["EPOCH_1", "EPOCH_2", "EPOCH_3"]; BuildingSys.baeume_angleichen(); ok(b.level == 3, "Alter Spielstand: Der Baum passt zur erreichten Epoche")

func _bauleiste() -> void:
	print("[TEST] == Bauleiste (v16.25)")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA")
	var bm: Node = gc.get_node("GameUI/UIRoot/BuildMenu")
	# Jedes baubare Gebäude genau einmal in einer Kategorie und mit Vorschaubild
	var alle: Array = []; var doppelt: Array = []
	for k in bm.KATEGORIEN:
		for e in k["items"]:
			if e in alle: doppelt.append(e)
			alle.append(e)
	var fehlt: Array = []; var ohne_bild: Array = []
	for id in BuildingData.BUILDINGS:
		if not id in alle: fehlt.append(id)
		if not ResourceLoader.exists("res://assets/build_icons/%s.png" % id): ohne_bild.append(id)
	ok(bm.KATEGORIEN.size() == 7 and fehlt.is_empty() and doppelt.is_empty(), "7 Kategorien, jedes Gebäude genau einmal (fehlt: %s, doppelt: %s)" % [fehlt, doppelt])
	ok(ohne_bild.is_empty(), "jedes Gebäude hat ein Vorschaubild (fehlt: %s)" % str(ohne_bild))
	# Auf- und zuklappen
	bm.open_category("ROHSTOFFE")
	ok("LUMBERJACK" in _bids(bm) and not "WELL" in _bids(bm) and bm._strip.visible, "Kategorie zeigt nur ihre Gebäude")
	(bm._kat_btns["ROHSTOFFE"] as Button).pressed.emit()
	ok(not bm._strip.visible and _bids(bm).is_empty(), "zweiter Klick schließt die Reihe")
	bm.open_category("ROHSTOFFE"); GameState.cancel_placement()
	_taste(KEY_ESCAPE)
	ok(not bm._strip.visible and GameState.is_playing(), "ESC schließt die Reihe, ohne zu pausieren")
	# Suche
	bm._suchfeld.text = "wasser"; bm.refresh()
	ok("WELL" in _bids(bm) and bm._info.text.contains("Wasserturm"), "Suche nach Ware findet den Brunnen und nennt Gesperrtes")
	bm._suchfeld.text = "xyzxyz"; bm.refresh()
	ok(_bids(bm).is_empty() and bm._info.text == "Nichts gefunden.", "Suche ohne Treffer sagt das")
	bm._suchfeld.text = "holzf"; bm.refresh(); GameState.dev_all_buildings = true
	bm._on_suche_enter("")
	ok(GameState.placement_mode == "BUILDING" and str(GameState.placement_sub) == "LUMBERJACK", "Enter wählt den ersten Treffer")
	GameState.cancel_placement(); GameState.dev_all_buildings = false
	# Beim Tippen darf die Kamera nicht mitlaufen, und 1/2/3/F/Leertaste gehören dem Suchfeld
	bm._suchfeld.text = ""; bm._suchfeld.grab_focus()
	var ziel: Vector3 = gc._cam_target
	Input.action_press("move_right"); gc.call("_handle_camera_keys", 0.5)
	var still: bool = gc._cam_target == ziel
	bm._suchfeld.release_focus(); gc.call("_handle_camera_keys", 0.5); Input.action_release("move_right")
	ok(still and gc._cam_target != ziel, "Kamera steht beim Tippen still und läuft danach wieder")
	# Zuletzt gebaut
	bm._zuletzt.clear()
	for id in ["WELL", "HOUSE", "WELL"]:
		GameState.set_placement("BUILDING", id)
		GameState.building_placed.emit(BuildingEntity.from_type(id, 5, 5))
		GameState.cancel_placement()
	GameState.building_placed.emit(BuildingEntity.from_type("STORAGE", 5, 5))   # geschenktes Gebäude zählt nicht
	bm.open_category("ZULETZT")
	ok(_bids(bm) == ["WELL", "HOUSE"], "Zuletzt gebaut: neueste zuerst, nichts doppelt (%s)" % str(_bids(bm)))
	bm._zuletzt.clear(); bm._lade_zuletzt()
	ok(bm._zuletzt == ["WELL", "HOUSE"], "Zuletzt gebaut bleibt gespeichert")
	bm.open_category("")
	await get_tree().process_frame
