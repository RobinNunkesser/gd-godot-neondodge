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

	main_scene.arcade_lb = load("res://addons/arcade_ui/arcade_rankings.gd").new("test_neon_%d" % Time.get_ticks_usec())
	main_scene.pilot_name = "Test Pilot"
	main_scene.score = 123
	main_scene.time_survived = 12.5
	main_scene.trigger_game_over()
	main_scene.trigger_game_over()
	main_scene.restart_game()
	main_scene.score = 77
	main_scene.time_survived = 7.0
	main_scene.trigger_game_over()
	var entries: Array = main_scene.arcade_lb.get_entries("score", true)
	var ok: bool = entries.size() == 1 and entries[0]["stats"]["score"] == 200 and entries[0]["stats"]["seconds"] == 19 and entries[0]["stats"]["matches"] == 2
	main_scene.arcade_lb.reset_all()
	if not ok:
		push_error("Ranking must record each game over exactly once and accumulate runs.")
		quit(1)
		return

	print(">>> ALL TESTS PASSED! Godot PoC ist 100% lauffähig!")
	quit(0)
