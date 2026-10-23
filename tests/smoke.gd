extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.money = 100
	game.reputation = 50
	game.start_round()
	game.opponent_cheats = false
	game.accuse()
	assert(game.reputation == 46 and game.phase == "watch")
	game.accuse()
	assert(game.reputation == 36 and game.phase == "idle" and game.money == 90)
	game.start_round()
	game.opponent_cheats = true
	game.accuse()
	assert(game.reputation == 39 and game.money == 100)
	game.start_round()
	game.begin_trick()
	game.cursor = 0.5
	game.finish_trick()
	game.resolve_toss()
	assert(game.money == 110 and game.reputation == 39)
	game.start_round()
	game.begin_trick()
	game.cursor = 0.0
	game.finish_trick()
	assert(game.phase == "idle" and game.reputation == 29)
	var rules = load("res://scripts/rules.gd")
	assert(rules.honest_reward(true, false, false) == 3)
	assert(rules.honest_reward(false, false, false) == 1)
	assert(rules.honest_reward(true, true, false) == 0)
	assert(rules.tolerance(100) > rules.tolerance(0))
	assert(rules.opponent_cheat_chance(100) < rules.opponent_cheat_chance(0))
	print("PASS: accusations, reputation, trick success/failure, payouts, scene startup")
	game.queue_free()
	quit()
