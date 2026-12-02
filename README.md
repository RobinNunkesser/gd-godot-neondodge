# NeonDodge 3D (Godot 4)

Die Arcade-Ansichten zeigen einzelne Highscores und eine ewige Rangliste nach Punkten mit Überlebenszeit. Beide beginnen neu; alte Daten bleiben erhalten.

> **Didaktisches Showcase-Projekt:** Interaktive Grafikanwendungen (IGA)  
> **Technologie:** Godot 4.x (Forward+ / Mobile), GDScript 2.0  
> **Kategorie:** `artifacts/consumers/education/gd-godot-neondodge`

---

## 🎮 Spielkonzept

Ein 3D-Cyberpunk-Endless-Runner, implementiert in Godot 4:
* **Spieler:** Raumschiff/Keil mit dynamischem Roll-Banking auf Ausweichmanövern.
* **Optik:** Dark Void mit leuchtenden Neon-Rails, Dynamic Glow / Bloom (`WorldEnvironment`).
* **Hindernisse:** Dynamisches Spawning prozeduraler Hindernisse mit ansteigender Geschwindigkeit.
* **Kamera:** 3D Perspective Chase-Camera mit Screen-Shake bei Kollision.

## 🕹️ Steuerung
* `[A]` / `[D]` oder `[Pfeiltasten Links/Rechts]`: Schiff seitlich steuern
* `[R]` oder `[Leertaste]`: Neustart nach Game Over

## 🧪 Tests
Headless-Testlauf:
```bash
godot --headless -s test_gameplay.gd
```
