## GoalSystem.gd (v16.16)
## Kleine, einblendbare Ziele-Liste fuer den Spieleinstieg (Vorstellung).
## Bewusst schlank: vier Ziele, die die Grundversorgung erklaeren
## (Wasser, Essen, Wohnraum, Nachwuchs). Der Zustand wird ueber SaveSystem
## gespeichert; alte Spielstaende ohne "goals"-Block werden beim Laden aus
## dem vorhandenen Weltzustand nachgezogen und bleiben sonst unveraendert.
extends Node

signal goal_completed(id: String)

const GOALS: Array = [
	{"id": "WELL", "icon": "💧", "title": "Brunnen bauen", "hint": "Wasser für alle Frettchen", "type": "building", "target": "WELL"},
	{"id": "BERRY_GATHERER", "icon": "🍓", "title": "Beerensammler bauen", "hint": "Essen sichern", "type": "building", "target": "BERRY_GATHERER"},
	{"id": "HOUSE", "icon": "🏠", "title": "Erstes Wohnhaus", "hint": "Schlafplätze schaffen", "type": "building", "target": "HOUSE"},
	{"id": "POP_10", "icon": "👥", "title": "10 Frettchen", "hint": "Die Kolonie wächst", "type": "population", "target": 10},
]

var completed: Dictionary = {}
var _timer: Timer = null

func _ready() -> void:
	init()
	_timer = Timer.new()
	_timer.name = "GoalCheck"
	_timer.wait_time = 1.0
	_timer.one_shot = false
	add_child(_timer)
	_timer.timeout.connect(_check_all)
	GameState.state_changed.connect(_on_state_changed)
	GameState.building_placed.connect(func(_b): _check_all())
	GameState.ferret_born.connect(func(_f): _check_all())
	GameState.day_changed.connect(func(_d): _check_all())
	if GameState.current_state == GameState.State.PLAYING:
		_timer.start()

func init() -> void:
	completed = {}
	for g in GOALS:
		completed[str((g as Dictionary)["id"])] = false

func _on_state_changed(state: GameState.State) -> void:
	if state == GameState.State.PLAYING:
		if _timer != null: _timer.start()
		_check_all()
	else:
		if _timer != null: _timer.stop()

func is_complete(id: String) -> bool:
	return bool(completed.get(id, false))

func get_completed_count() -> int:
	var n: int = 0
	for g in GOALS:
		if is_complete(str((g as Dictionary)["id"])): n += 1
	return n

func get_total_count() -> int:
	return GOALS.size()

## Prueft alle noch offenen Ziele. "silent" unterdrueckt Meldungen (z. B. beim Laden).
func _check_all(silent: bool = false) -> void:
	if not is_inside_tree(): return
	if GameState.current_state != GameState.State.PLAYING and GameState.current_state != GameState.State.PAUSED:
		return
	for g in GOALS:
		var gd: Dictionary = g as Dictionary
		var id: String = str(gd.get("id", ""))
		if id.is_empty() or is_complete(id): continue
		if _is_met(gd):
			completed[id] = true
			if not silent:
				GameState.notify("Ziel erreicht: " + str(gd.get("title", id)) + " ✅",
					Color(0.18, 0.48, 0.22, 0.95))
			goal_completed.emit(id)

func _is_met(g: Dictionary) -> bool:
	var kind: String = str(g.get("type", ""))
	if kind == "building":
		var want: String = str(g.get("target", ""))
		for b in BuildingSys.buildings:
			if b != null and str(b.id) == want:
				return true
		return false
	if kind == "population":
		return PopMgr.get_count(ColonySys.active_id) >= int(g.get("target", 0))
	return false

# ── Speichern / Laden ─────────────────────────────────────────────────────────
func serialize() -> Dictionary:
	return {"version": 1, "completed": completed.duplicate()}

func deserialize(data) -> void:
	init()
	if data is Dictionary:
		var d: Dictionary = data as Dictionary
		var saved: Dictionary = d.get("completed", {}) as Dictionary
		for g in GOALS:
			var id: String = str((g as Dictionary)["id"])
			if bool(saved.get(id, false)):
				completed[id] = true
	# Alte Spielstaende (ohne "goals") und neue Welten: bereits erfuellte Ziele
	# sofort als erledigt uebernehmen - ohne Meldung, damit Laden nicht spammt.
	_check_all(true)
