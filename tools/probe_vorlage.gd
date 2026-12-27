extends Probe
## VORLAGE für eine Probierwelt. Nach FK_3D/probe/<kurzname>.gd kopieren und ausfüllen (siehe AGENTS.md, Abschnitt "Probierwelt").
## Alle Helfer für welt() stehen in FK_3D/systems/Probe.gd. Geprüft wird sie mit tools/Probe.tscn.

func titel() -> String: return "Kurzer Name"

func neues() -> Array: return [
	"Ein Satz je Neuerung, so dass man ihn ohne Programmieren versteht.",
]

func liste() -> Array: return [
	{"text": "Was soll man tun, und woran sieht man, dass es klappt?", "wo": "haus"},
	{"text": "Dasselbe zu Fuß", "wo": "haus", "frettchen": true},
]

func welt() -> void:
	technik(2)
	vorrat({"WOOD": 80, "STONE": 60, "BERRIES": 60, "WATER": 40})
	baue("SAWMILL", 5, 0, "haus", 2)
