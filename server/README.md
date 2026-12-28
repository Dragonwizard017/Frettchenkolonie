# Vermittler auf einem eigenen Server
Reicht nur Nachrichten zwischen den Spielern eines Raums weiter. Speichert nichts, kennt keine Welten.

1. `compose.yml` in CasaOS importieren (**+** ➡ Install a customized app ➡ Import) oder `docker compose up -d`.
   Der Container holt beim Start Godot und die Dateien hier aus dem Repo, jeweils mit fester Prüfsumme.
2. Einmal auf dem Server freigeben, nur für das eigene Tailscale-Netz (nie `funnel`, das wäre öffentlich):
   `sudo tailscale serve --bg --set-path /raum http://127.0.0.1:8070`
3. Im Spiel beim Eröffnen und beim Beitreten den Schalter „Server über Tailscale“ einschalten. Beim ersten Mal fragt das Spiel
   nach der Adresse, z. B. `meinserver.xyz.ts.net`, danach merkt sich das Gerät sie.

**Neue Fassung:** Ändert sich `Vermittler.gd` oder etwas hier, in `compose.yml` `STAND` (Commit) und die Prüfsummen anpassen und neu importieren.

Entfernen: Container in CasaOS löschen, Freigabe mit `sudo tailscale serve --set-path /raum off` beenden.
