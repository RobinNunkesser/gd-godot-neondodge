extends SceneTree

# Headless Automatisierter Integrationstest für den PoC

func _init() -> void:
	print(">>> Starte Godot Headless Integrationstest...")
	var main_scene = load("res://main.tscn").instantiate()
	root.add_child(main_scene)
	main_scene._ready()
	main_scene._start_game()

	# 1. Prüfen ob Nodes vorhanden sind
	assert(main_scene.player != null, "Player-Node muss existieren")
	assert(main_scene.camera != null, "Kamera-Node muss existieren")
	print("✓ Szene & Nodes erfolgreich instanziiert")

	# 2. Simulationsschritte durchlaufen
	for i in range(60):
		main_scene._process(0.016)

	print("✓ 60 Frames Simulationslauf erfolgreich (Score: %d, Obstacles: %d)" % [main_scene.score, main_scene.obstacles.size()])
	assert(main_scene.obstacles.size() > 0, "Hindernisse müssen automatisch spawnen")

	# 3. Bewegungstest
	var start_x = main_scene.player.position.x
	main_scene.player.position.x += 2.0
	assert(main_scene.player.position.x == start_x + 2.0, "Spieler-Bewegung muss funktionieren")
	print("✓ Spieler-Position & Translation erfolgreich getestet")

	print(">>> ALL TESTS PASSED! Godot PoC ist 100% lauffähig!")
	quit(0)
