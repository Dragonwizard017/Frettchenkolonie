class_name WorldAudio
extends Node
## Geräuschkulisse der Welt (v16.24), Kind des GameControllers.
##  - vier leise Schleifen (Vögel, Grillen, Wind, Wasser), gemischt nach Tageszeit, Jahreszeit und Ort
##  - Arbeitsgeräusche der Gebäude in der Nähe des Blickpunkts (Säge, Hammer, Spitzhacke, Kochtopf ...)
## Lautstärke: Regler "Effekte". Alle Dateien erzeugt tools/gen_welt_sfx.py.

const LOOPS: Array = ["birds", "crickets", "wind", "water"]
const HEAR_RADIUS: float = 15.0          # Kacheln um den Blickpunkt
const VOICES: int = 4
## Vogelstimmen, Grillen, Wind je Jahreszeit [Frühling, Sommer, Herbst, Winter]
const BIRDS: Array = [1.0, 0.85, 0.35, 0.0]
const CRICKETS: Array = [0.5, 1.0, 0.45, 0.0]
const WIND: Array = [0.22, 0.12, 0.45, 0.75]
const WORK_SOUNDS: Dictionary = {
	"LUMBERJACK": "chop", "SAWMILL": "saw", "WORKSHOP": "hammer", "WORKSHOP_ADV": "hammer",
	"QUARRY": "pick", "QUARRY_ADV": "pick", "IRON_MINE": "pick", "COAL_MINE": "pick",
	"SMELTER": "anvil", "BLAST_FURNACE": "anvil", "MACHINE_FACTORY": "anvil",
	"COOKHOUSE": "bubble", "TAVERN": "bubble", "BATHHOUSE": "splash",
	"WELL": "splash", "WATER_TOWER": "splash", "WATER_PUMP": "splash", "WATERWHEEL": "splash",
	"BERRY_GATHERER": "rustle", "GARDEN": "rustle", "GARDEN_ADV": "rustle", "FARMHOUSE": "rustle", "FORESTER": "dig",
}
var _streams: Dictionary = {}
var _loops: Dictionary = {}              # Name -> AudioStreamPlayer
var _level: Dictionary = {}              # Name -> aktueller Pegel 0..1
var _voices: Array = []
var _next_voice: int = 0
var _work_in: float = 1.0
var _water_in: float = 0.0
var _water_near: float = 0.0
var focus_tile: Vector2 = Vector2.ZERO

func _ready() -> void:
	for n in LOOPS + ["chop", "saw", "hammer", "pick", "anvil", "bubble", "splash", "rustle", "dig", "dook"]:
		var s: AudioStreamWAV = load("res://assets/sfx/world_%s.wav" % n) as AudioStreamWAV
		if s == null: continue
		if n in LOOPS:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * float(s.mix_rate))
		_streams[n] = s
	for n2 in LOOPS:
		if not _streams.has(n2): continue
		var p := AudioStreamPlayer.new(); p.name = "Loop_" + str(n2)
		p.stream = _streams[n2]; p.volume_db = -80.0
		add_child(p)
		_loops[n2] = p; _level[n2] = 0.0
	for i in VOICES:
		var v := AudioStreamPlayer.new(); v.name = "Voice%d" % i
		add_child(v); _voices.append(v)
	GameState.ferret_born.connect(func(f): play_at("dook", (f as FerretEntity).pos, 0.8))

func _master() -> float:
	return clampf(SoundSys.master_vol * SoundSys.sfx_vol, 0.0, 1.0)

## Zielpegel der Schleifen für den aktuellen Zustand (ohne Audio testbar).
## v16.26: 1 = draußen, kleiner = im Innenraum (Wände dämpfen)
var draussen: float = 1.0

func target_levels() -> Dictionary:
	var s: int = SeasonSys.current_season
	var day: float = 1.0 if DayNight.is_day else 0.0
	return {
		"birds": float(BIRDS[s]) * day * 0.5,
		"crickets": float(CRICKETS[s]) * (1.0 - day) * 0.5,
		"wind": float(WIND[s]) * 0.6,
		"water": _water_near * (0.0 if s == SeasonSys.WINTER else 0.55),
	}

## Pro Frame vom GameController; focus = Weltpunkt, auf den man schaut (bzw. Position im Frettchenmodus).
func tick(delta: float, focus: Vector3, world: Array) -> void:
	focus_tile = Vector2(focus.x, focus.z) / WorldRenderer3D.TILE_SIZE
	_water_in -= delta
	if _water_in <= 0.0:
		_water_in = 1.0
		_water_near = _water_amount(world)
	var l: Dictionary = target_levels()
	if draussen < 1.0:
		for k in l: l[k] = float(l[k]) * draussen
	_mix(delta, l)
	if GameState.game_speed <= 0.0: return
	_work_in -= delta
	if _work_in <= 0.0:
		_work_in = randf_range(0.35, 1.1)
		_play_work()

## Spiel verlassen/pausiert: Kulisse ausblenden.
func fade_out(delta: float) -> void:
	_mix(delta, {})

func _mix(delta: float, target: Dictionary) -> void:
	for n in _loops:
		var p: AudioStreamPlayer = _loops[n]
		_level[n] = move_toward(float(_level[n]), float(target.get(n, 0.0)), delta * 0.35)
		var lin: float = float(_level[n]) * _master()
		if lin > 0.002:
			if not p.playing: p.play(randf() * p.stream.get_length())
			p.volume_db = linear_to_db(lin)
		elif p.playing: p.stop()

func _water_amount(world: Array) -> float:
	var hits: int = 0
	for dx in range(-6, 7, 2):
		for dy in range(-6, 7, 2):
			var x: int = int(focus_tile.x) + dx; var y: int = int(focus_tile.y) + dy
			if x < 0 or y < 0 or x >= world.size() or y >= (world[x] as Array).size(): continue
			if str(((world[x] as Array)[y] as Dictionary).get("biome", "")) == "WATER" and ExploreSys.is_revealed(x, y): hits += 1
	return clampf(float(hits) / 8.0, 0.0, 1.0)

func _play_work() -> void:
	var near: Array = []
	for b in BuildingSys.buildings:
		var be: BuildingEntity = b
		if be.is_under_construction:
			if be.is_fully_supplied() and Vector2(be.tile_x, be.tile_y).distance_to(focus_tile) < HEAR_RADIUS: near.append([be, "hammer"])
			continue
		if not be.is_active or not WORK_SOUNDS.has(be.aussehen): continue
		if Vector2(be.tile_x, be.tile_y).distance_to(focus_tile) < HEAR_RADIUS: near.append([be, WORK_SOUNDS[be.aussehen]])
	if near.is_empty(): return
	var pick: Array = near[randi() % near.size()]
	play_at(str(pick[1]), Vector2((pick[0] as BuildingEntity).tile_x, (pick[0] as BuildingEntity).tile_y), 0.42)

## Einzelgeräusch an einer Kachel; leiser mit Abstand, leicht variierte Tonhöhe.
func play_at(sound: String, tile: Vector2, vol: float = 0.5) -> void:
	if not _streams.has(sound): return
	var fall: float = 1.0 - clampf(tile.distance_to(focus_tile) / HEAR_RADIUS, 0.0, 1.0)
	var lin: float = vol * fall * _master()
	if lin < 0.004: return
	var p: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	p.stream = _streams[sound]
	p.volume_db = linear_to_db(lin)
	p.pitch_scale = randf_range(0.92, 1.08)
	p.play()
