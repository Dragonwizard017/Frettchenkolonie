## TouchControlsSettings.gd – Autoload: speichert, ob Touch-Controls aktiv sind.
## Trennt die Einstellung bewusst vom Overlay selbst, damit sie auch im
## Hauptmenü abfragbar ist (das Overlay existiert nur im Spiel-Screen).
extends Node

const SAVE_FILE := "user://touch_controls.cfg"

var enabled: bool = false

signal changed(is_enabled: bool)

func _ready() -> void:
	_load()
	if OS.has_feature("web"): add_child(WebTastatur.new())      # Bildschirmtastatur im Browser

func set_enabled(val: bool) -> void:
	if enabled == val:
		return
	enabled = val
	_save()
	changed.emit(enabled)

## Bedienhinweise für Finger umschreiben. Die Texte im Spiel nennen Maus und Tasten, die Knöpfe heißen wie im TouchOverlay.
## Reihenfolge zählt: lange Wendungen zuerst.
const WORTE: Array = [
	["Bewege die Kamera mit WASD oder den Pfeiltasten. Mit dem Mausrad zoomst du, mit gedrückter rechter Maustaste ziehst du die Ansicht.",
		"Mit einem Finger verschiebst du die Karte, mit zwei Fingern zoomst du. Dafür gibt es auch die Knöpfe + und −."],
	["Unten siehst du die Bauleiste", "Oben siehst du die Bauleiste"], ["Am Boden siehst du eine grün markierte Kachel. Klicke unten auf", "Am Boden siehst du eine grün markierte Kachel. Tippe oben auf"],
	["Drücke [F], um", "Tippe rechts auf 'Als Frettchen', um"], ["Mit [ESC] oder erneut [F] kommst", "Mit ✖ kommst"], ["Im Frettchenmodus ([F])", "Im Frettchenmodus"],
	["siehst dich mit der Maus um", "siehst dich mit Wischen um"], ["mit gedrückter Maustaste", "mit dem Finger"],
	["Maus oder Pfeiltasten nach rechts: gießen, nach links: aufhören", "Nach rechts wischen: gießen, nach links: aufhören"],
	["Maus auf und ab oder Pfeiltasten im Wechsel", "Auf und ab wischen"], ["Maus auf und ab oder Pfeiltasten", "Auf und ab wischen"],
	["Maus hoch oder Pfeil nach oben", "Nach oben wischen"], ["mit Maus oder Pfeiltasten", "mit Wischen"],
	["Umsehen: Maus oder wischen", "Umsehen: wischen"], ["Mausrad oder ⬆ ⬇", "⬆ ⬇"],
	["Maus oder Pfeiltasten", "Wischen"], ["Maus oder Pfeile", "Wischen"], ["Pfeiltasten", "Wischen"],
	["[E] drücken", "E-Knopf drücken"], ["[E] = ", "E-Knopf = "], ["[H]", "?"], ["[G]", "🔄"],
	["[E] für", "E-Knopf für"], ["mit [E]", "mit dem E-Knopf"], ["dann [E]", "dann E-Knopf drücken"], ["[E], wenn", "E-Knopf drücken, wenn"],
	["[E] aufdecken", "aufdecken mit dem E-Knopf"], ["[E] absetzen", "absetzen mit dem E-Knopf"], ["[E] stempeln", "stempeln mit dem E-Knopf"],
	["[E] hochwerfen, wenn", "Mit dem E-Knopf hochwerfen, wenn"], ["drücke [E]", "drücke den E-Knopf"], ["[E]:", "E-Knopf:"], ["[E] ", "E-Knopf: "], ["[E]", "E-Knopf"],
	["[W]/[S]", "⬆/⬇"], ["[W]", "⬆"], ["[S]", "⬇"], ["[T]", "Auto-Knopf:"], ["[ESC]", "✖"], ["ESC = ", "✖ = "],
	["Klicken/Halten", "Tippen oder wischen"], ["ein zweiter Klick", "ein zweiter Tipp"], ["Ein Klick", "Ein Tipp"], ["ein Klick", "ein Tipp"], ["Klicke ", "Tippe "], ["klicke ", "tippe "], ["Klicken ", "Tippen "]]

func text(s: String) -> String:
	if enabled:
		for w in WORTE: s = s.replace(w[0], w[1])
	return s

func toggle() -> void:
	set_enabled(not enabled)

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("touch", "enabled", enabled)
	cfg.save(SAVE_FILE)

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_FILE) == OK:
		enabled = bool(cfg.get_value("touch", "enabled", false))
