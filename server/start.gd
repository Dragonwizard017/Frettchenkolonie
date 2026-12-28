extends Node
## Startet den Vermittler allein (ohne Spiel), z. B. im Container. Vermittler.gd kommt beim Bauen aus FK_3D/systems/netz/ dazu.

func _ready() -> void:
	Engine.max_fps = 60
	var v: Node = (load("res://Vermittler.gd") as GDScript).new(); add_child(v)
	v.fehlversuche = 20                 # hinter Tailscale haben alle dieselbe Adresse, sonst sperrt einer alle aus
	if v.starten(8070, "*"): print("Vermittler bereit"); return      # im Container. Nach außen gibt compose.yml nur 127.0.0.1 frei
	printerr("Port 8070 ist belegt"); get_tree().quit(1)
