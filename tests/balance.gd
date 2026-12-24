## godot --headless -s tests/balance.gd -- [liczba kursów]
extends SceneTree


func _initialize() -> void:
	var count := 100
	for arg in OS.get_cmdline_user_args():
		count = int(arg)
	var wins := 0
	var reached := [0, 0, 0]
	var log_ := {}
	for i in count:
		var run := Run.new()
		run.rng.seed = 500 + i
		if Bot.play(run, ["leki", "listy", "czarna"][i % 3], log_):
			wins += 1
		reached[run.r.pending.get("district", 0)] += 1
	print("kursy: %d, wygrane: %d, koniec w dzielnicy: %s" % [count, wins, reached])
	var keys := log_.keys()
	keys.sort()
	for key in keys:
		var e: Array = log_[key]
		print("%s  walk %d  tur %.1f  strata %.1f  porażki %d" % [key, e[0], float(e[1]) / e[0], float(e[2]) / e[0], e[3]])
	quit()
