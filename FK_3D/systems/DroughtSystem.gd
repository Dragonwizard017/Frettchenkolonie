## DroughtSystem.gd
extends Node

var is_drought: bool = false
var timer: float = 0.0
# Dauer in Spieltagen (Umrechnung über DayNight.day_length)
var wet_duration: float = 6.0 * 180.0
var transition_duration: float = 1.0 * 180.0
var drought_duration: float = 3.0 * 180.0
const FIRST_DELAY: float = 3.0 * 180.0
var phase: String = "WET"  # WET, TRANSITION, DROUGHT
var hud_color: Color = Color(0.2, 0.7, 1.0)
var display_text: String = ""

func init() -> void:
	is_drought = false
	timer = -FIRST_DELAY   # die erste Dürre kommt später, damit eine junge Kolonie vorsorgen kann
	phase = "WET"

func update(dt: float) -> void:
	# v16.24: Winter und Dürre nie gleichzeitig - eine Prüfung nach der anderen.
	if SeasonSys.current_season == SeasonSys.WINTER:
		if phase == "WET": return
		if phase == "TRANSITION": phase = "WET"; timer = wet_duration * 0.7; return
		timer = maxf(timer, drought_duration)
	timer += dt
	match phase:
		"WET":
			display_text = ""
			hud_color = Color(0.2, 0.7, 1.0)
			if timer >= wet_duration:
				timer = 0.0
				phase = "TRANSITION"
				GameState.notify("⚠️ Dürre naht! Fülle dein Wasserreservoir! 🪣", Color(0.9, 0.6, 0.1))
		"TRANSITION":
			var pct := timer / transition_duration
			hud_color = Color(1.0, 0.7 - pct * 0.5, 0.1)
			display_text = "Dürre in %s" % _span(transition_duration - timer)
			if timer >= transition_duration:
				timer = 0.0
				phase = "DROUGHT"
				is_drought = true
				GameState.drought_started.emit()
				GameState.notify("🔥 DÜRRE! Wasserversorgung kritisch!", Color(0.85, 0.2, 0.1))
		"DROUGHT":
			hud_color = Color(0.85, 0.2, 0.1)
			display_text = "🔥 Dürre: noch %s" % _span(drought_duration - timer)
			if timer >= drought_duration:
				timer = 0.0
				phase = "WET"
				is_drought = false
				GameState.drought_ended.emit()
				GameState.notify("🌧️ Dürre vorbei! Wasser fließt wieder!", Color(0.2, 0.7, 1.0))

## Restzeit in Spielzeit statt Sekunden ("2 Tage" / "14 Std.").
func _span(seconds: float) -> String:
	var d: float = DayNight.to_days(maxf(0.0, seconds))
	if d > 1.0: return "%d Tage" % int(ceil(d))
	return "%d Std." % int(ceil(d * 24.0))

func force_drought() -> void:
	phase = "DROUGHT"
	is_drought = true
	timer = 0.0
	GameState.drought_started.emit()

func serialize() -> Dictionary:
	return {"phase": phase, "timer": timer, "is_drought": is_drought}

func deserialize(data: Dictionary) -> void:
	phase = data.get("phase", "WET")
	timer = data.get("timer", 0.0)
	is_drought = data.get("is_drought", false)
