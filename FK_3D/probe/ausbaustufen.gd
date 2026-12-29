extends Probe
## Probierwelt zu "Ein Gebäude, fünf Stufen" (Epochen-Plan, Phase 1)

func titel() -> String: return "Gebäude in fünf Stufen ausbauen"

func neues() -> Array: return [
	"Jedes Gebäude wächst mit den Epochen mit: ein Knopf „Ausbauen“, bis zu fünf Stufen. „Umbauen“ und das alte Upgrade gibt es nicht mehr.",
	"Jede Stufe verdoppelt den Ertrag. Lager fassen mehr, Wohnhäuser haben mehr Betten, Bauhöfe bauen schneller.",
	"Jede Stufe braucht eine Ware, die es erst in ihrer Epoche gibt: Bretter, Eisenbarren, Stahl, Maschinen.",
	"Der Ausbau ist eine Baustelle. Lager, Wohnhäuser und Bauhöfe arbeiten dabei weiter, alles andere steht solange still.",
	"Großes Lager, Warenlager, Ingenieursgilde und Konstruktionsamt sind keine eigenen Gebäude mehr, sondern Stufen von Lager und Bauhof.",
	"In der Bauleiste lässt sich wählen, auf welcher Stufe neue Gebäude entstehen. Eine Höchstzahl je Gebäude gibt es nicht.",
	"Das Sägewerk kommt jetzt in der Dorfzeit, die Maschinenfabrik in der Goldenen Zeit. Lokomotiven kosten Stahl und Bretter.",
	"Fehler behoben: Neue Forschung setzte ausgebaute Gebäude zurück, und ein ausgebautes Lager oder Wohnhaus bot nicht mehr Platz.",
]

func liste() -> Array: return [
	{"text": "Sägewerk anklicken und „Ausbauen“ drücken: Material wird hingetragen, dann wird gebaut, am Ende steht oben „Stufe 3“.", "wo": "saege"},
	{"text": "Lager ausbauen: Die Zahl beim Lagerplatz oben darf dabei nicht kleiner werden und ist danach höher.", "wo": "lager"},
	{"text": "Einen Ausbau beginnen und unter „Mehr …“ abbrechen: Das Gebäude bleibt, wie es war, das Material kommt zurück.", "wo": "stein"},
	{"text": "Die fünf Wohnhäuser nebeneinander ansehen: Stufe 1 bis 5. Name, Betten und Größe stimmen? Neue Modelle je Epoche kommen erst später.", "wo": "haus1"},
	{"text": "Bauleiste öffnen und ganz links die Stufe wechseln: Preise und Namen ändern sich. Ein Haus auf Stufe 3 bauen."},
	{"text": "Als Frettchen in das Sägewerk auf Stufe 5 gehen und eine Runde arbeiten: Es gibt achtmal so viel wie auf der ersten Stufe.", "wo": "saege5", "frettchen": true},
	{"text": "Etwas erforschen und danach das Lager auf Stufe 4 anklicken: Der Platz ist noch derselbe oder größer.", "wo": "lager4"},
	{"text": "Einen eigenen alten Spielstand laden: Steht alles noch, und passen die Stufen zu dem, was du vorher ausgebaut hattest?"},
	{"text": "Fühlen sich die Preise richtig an, oder ist eine Stufe viel zu billig oder zu teuer? Bitte dazuschreiben, welche."},
	{"text": "iPhone: Lassen sich „Ausbauen“ und die Stufenwahl in der Bauleiste gut antippen?"},
]

func welt() -> void:
	technik(5, 5)
	for i in 5: baue("HOUSE@%d" % (i + 1), -6 + i * 3, -7, "haus%d" % (i + 1))
	baue("SAWMILL", -5, 0, "saege", 2); baue("SAWMILL@5", 5, 0, "saege5", 2); baue("QUARRY", -8, 3, "stein", 2)
	baue("STORAGE", -4, 5, "lager"); baue("STORAGE@4", 2, 6, "lager4", 2); baue("STORAGE@5", 6, 6); baue("STORAGE@5", 9, 6)
	baue("CONSTRUCTION_YARD_1@4", 6, 3, "", 6); baue("RESEARCH_HUT", 9, -3, "", 2)
	for p in [Vector2i(-9, 5), Vector2i(-10, 4), Vector2i(-10, 2)]: vorkommen("STONE", p.x, p.y)
	ResourceSys.update_capacity(BuildingSys.buildings)
	vorrat({"BERRIES": 150, "WOOD": 200, "PLANKS": 1800, "STONE": 1500, "IRON_BARS": 60, "STEEL": 60, "MACHINES": 40, "WATER": 150, "SCIENCE": 200})
