## godot --headless -s tests/career.gd -- [kursy]  Symuluje długą grę i szacuje, na ile godzin starcza.
extends SceneTree


func _initialize() -> void:
	var count := 300
	for arg in OS.get_cmdline_user_args():
		count = int(arg)
	var run := Run.new()
	run.rng.seed = 77
	run.outfit()
	var seconds := 0.0
	var wins_before := 0
	for i in count:
		Bot.tend(run)
		run.meta.zone = run.meta.zone_max
		# po serii porażek gracz cofa się po łupy
		if i % 4 == 3:
			run.meta.zone = maxi(1, run.meta.zone_max - 2)
		var log_ := {}
		Bot.play(run, ["leki", "listy", "czarna"][i % 3], log_)
		for key in log_:
			seconds += log_[key][1] * 14.0 + log_[key][0] * 15.0
		seconds += run.r.pending.get("found", 0) * 8.0 + 150.0
		run.r = {}
		if i % 10 == 9:
			var best := 0
			for item in run.worn_items():
				best = maxi(best, int(item.q))
			print("kurs %d  ~%.1f h  strefa %d  poziom %d  wygrane %d (w ostatniej 10: %d)  najlepsza rzadkość %s" % [i + 1, seconds / 3600.0, run.meta.zone_max, run.meta.level, run.meta.wins, run.meta.wins - wins_before, Data.TIERS[best].name])
			wins_before = run.meta.wins
	quit()
