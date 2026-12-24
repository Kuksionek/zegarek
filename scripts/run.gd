## Stan jednego kursu i postęp między kursami. Bez grafiki, w całości zapisywalny.
class_name Run
extends RefCounted

const ROWS := 7

var r := {}  # bieżący kurs ({} gdy go nie ma)
var meta := {"stamps": 0, "unlocked": [], "letters": 0, "runs": 0, "wins": 0, "best": 0, "sound": true, "level": 0}
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


func active() -> bool:
	return not r.is_empty()


func has_unlock(id: String) -> bool:
	return id in meta.unlocked


func buy_unlock(id: String) -> bool:
	var cost: int = Data.UNLOCKS[id].cost
	if has_unlock(id) or meta.stamps < cost:
		return false
	meta.stamps -= cost
	meta.unlocked.append(id)
	return true


func start(contract: String) -> void:
	var max_hp := 68 + (12 if has_unlock("hp") else 0)
	r = {"contract": contract, "district": 0, "row": 0, "col": 0, "map": [], "hp": max_hp, "max_hp": max_hp,
		"base_hp": max_hp, "tokens": 35 if has_unlock("tokens") else 10, "bag": [], "uid": 1, "talismans": [],
		"cargo_hp": 3, "ticks": 0, "sealed": true, "pending": {"kind": "map"}, "nodes": 0, "bosses": 0,
		"events": [], "boon_block": 0, "curse_str": 0, "note": "", "fight": {}}
	for id in ["lom", "kurtka", "czapka", "bojowki", "glany", "proca", "obroza_skora", "paczka", "bandaz"]:
		add_item(id)
	r.hp = r.max_hp
	meta.runs += 1
	make_map()


# ---------- ekwipunek ----------

func def(item: Dictionary) -> Dictionary:
	return Data.ITEMS[item.id]


func item_by_uid(uid: int) -> Dictionary:
	for item in r.bag:
		if item.uid == uid:
			return item
	return {}


## Przedmiot założony w danym miejscu ({} gdy puste).
func worn(slot: String) -> Dictionary:
	for item in r.bag:
		if item.on and def(item).slot == slot:
			return item
	return {}


func worn_items() -> Array:
	return r.bag.filter(func(i): return i.on)


## Rzeczy w torbie pasujące do miejsca.
func spare(slot: String) -> Array:
	return r.bag.filter(func(i): return not i.on and def(i).slot == slot)


## Nowa rzecz trafia do torby; do pustego miejsca zakłada się sama.
func add_item(id: String) -> int:
	var item := {"id": id, "up": 0, "uid": r.uid, "on": false}
	r.uid += 1
	var empty := worn(Data.ITEMS[id].slot).is_empty()
	r.bag.append(item)
	if empty:
		equip(item.uid)
	return item.uid


func equip(uid: int) -> bool:
	var item := item_by_uid(uid)
	if item.is_empty() or item.on:
		return false
	var old := worn(def(item).slot)
	if not old.is_empty():
		old.on = false
	item.on = true
	recalc()
	return true


## Maksymalne zdrowie zależy od tego, co masz na sobie. Zmiana stroju nie leczy za darmo.
func recalc() -> void:
	var total: int = r.base_hp + passive("hp")
	var change: int = total - r.max_hp
	r.max_hp = total
	r.hp = clampi(r.hp + change, mini(1, r.hp), total)


func remove_item(uid: int) -> void:
	var item := item_by_uid(uid)
	if item.is_empty():
		return
	r.bag.erase(item)
	if item.on:
		var rest := spare(def(item).slot)
		if not rest.is_empty():
			rest.sort_custom(func(a, b): return score(a) > score(b))
			equip(rest[0].uid)
		recalc()


func sell_value(item: Dictionary) -> int:
	return int(Data.PRICES[def(item).rarity] / 2.0)


func sell(uid: int) -> bool:
	var item := item_by_uid(uid)
	if item.is_empty() or item.on or def(item).get("cargo", false):
		return false
	r.tokens += sell_value(item)
	r.bag.erase(item)
	return true


## Premia do działania przedmiotu: ulepszenia i założony amulet.
func bonus(item: Dictionary) -> int:
	var total: int = int(item.up) * 3 + passive("all")
	if "weapon" in def(item).get("tags", []):
		total += passive("weapon")
	return total


func passive(key: String) -> int:
	var total := 0
	for item in r.bag:
		if item.on:
			total += int(def(item).get("passive", {}).get(key, 0))
	return total


## Statystyki do pokazania i porównania: nazwa -> liczba.
func stats(item: Dictionary) -> Dictionary:
	var d: Dictionary = def(item)
	var out := {}
	var values: Array = [1, 2, 3, 4, 5, 6].filter(func(v): return Fight.matches(d.get("req", ""), v))
	var names := {"dmg": "Atak", "aoe": "Atak w tłum", "block": "Osłona", "heal": "Leczenie", "bleed": "Krwawienie", "thorns": "Kolce"}
	for effect in d.get("fx", []):
		if not names.has(effect[0]) or values.is_empty():
			continue
		var sum := 0.0
		for v in values:
			sum += v * effect[1] + effect[2]
		var extra: int = 0 if effect[0] == "thorns" else bonus(item)
		out[names[effect[0]]] = int(out.get(names[effect[0]], 0)) + roundi(sum / values.size()) + extra
	var labels := {"hp": "Zdrowie", "turn_block": "Osłona co turę", "thorns": "Kolce", "bleed_resist": "Odporność na krew",
		"reroll": "Przerzuty", "dog": "Siła Burka", "after_heal": "Leczenie po walce", "weapon": "Premia do broni",
		"all": "Premia do wszystkiego", "six_aoe": "Szóstka rani wszystkich", "dog_safe": "Burka nie da się odpędzić"}
	for key in d.get("passive", {}):
		out[labels[key]] = int(out.get(labels[key], 0)) + int(d.passive[key])
	return out


## Zgrubna wartość przedmiotu, do podpowiedzi „lepszy/gorszy”.
func score(item: Dictionary) -> float:
	var weights := {"Atak": 2.0, "Atak w tłum": 2.5, "Osłona": 1.4, "Leczenie": 1.2, "Krwawienie": 1.5, "Kolce": 1.5,
		"Zdrowie": 0.8, "Osłona co turę": 2.5, "Odporność na krew": 1.0, "Przerzuty": 7.0, "Siła Burka": 2.0,
		"Leczenie po walce": 1.0, "Premia do broni": 2.5, "Premia do wszystkiego": 4.0, "Szóstka rani wszystkich": 1.2,
		"Burka nie da się odpędzić": 5.0}
	var total: float = def(item).rarity * 3.0 + int(item.up)
	var own := stats(item)
	for key in own:
		total += own[key] * weights.get(key, 1.0)
	return total


func has_better(slot: String) -> bool:
	var current := worn(slot)
	return spare(slot).any(func(i): return current.is_empty() or score(i) > score(current) + 0.5)


func has_talisman(id: String) -> bool:
	return id in r.talismans


func add_talisman(id: String) -> void:
	r.talismans.append(id)
	if id == "mleko":
		r.base_hp += 18
		recalc()


func upgrade(uid: int) -> bool:
	var item := item_by_uid(uid)
	if item.is_empty() or not can_upgrade(item):
		return false
	item.up += 1
	return true


func can_upgrade(item: Dictionary) -> bool:
	var d: Dictionary = def(item)
	if d.get("req", "") == "" or d.get("cargo", false) or int(item.up) >= 2:
		return false
	return d.fx.any(func(f): return f[0] in ["dmg", "aoe", "block", "heal", "bleed"])


# ---------- losowanie łupów ----------

func item_pool(min_rarity := 0) -> Array:
	var pool: Array = []
	for id in Data.ITEMS:
		var d: Dictionary = Data.ITEMS[id]
		if d.get("pool", true) == false or d.get("cargo", false):
			continue
		if d.get("locked", false) and not has_unlock(id):
			continue
		if d.rarity >= min_rarity:
			pool.append(id)
	return pool


func pick_items(count: int, min_rarity := 0) -> Array:
	var pool := item_pool(min_rarity)
	var picked: Array = []
	while picked.size() < count and not pool.is_empty():
		# rzadsze rzeczy częściej w dalszych dzielnicach
		var want := 0
		var roll := rng.randf()
		if roll < 0.10 + r.district * 0.10:
			want = 2
		elif roll < 0.50 + r.district * 0.10:
			want = 1
		var options: Array = pool.filter(func(id): return Data.ITEMS[id].rarity == want)
		if options.is_empty():
			options = pool
		var id: String = options[rng.randi() % options.size()]
		pool.erase(id)
		picked.append(id)
	return picked


func pick_talismans(count: int) -> Array:
	var pool: Array = Data.TALISMANS.keys().filter(func(id): return not has_talisman(id))
	var picked: Array = []
	while picked.size() < count and not pool.is_empty():
		var id: String = pool[rng.randi() % pool.size()]
		pool.erase(id)
		picked.append(id)
	return picked


# ---------- mapa ----------

func make_map() -> void:
	var rows: Array = []
	for row in ROWS:
		var count := 1 if row == 0 or row == ROWS - 1 else rng.randi_range(2, 3)
		var nodes: Array = []
		for c in count:
			nodes.append({"type": _node_type(row), "links": [], "x": (c + 0.5) / count})
		rows.append(nodes)
	# obóz przed bossem i przynajmniej jeden elitarny wróg
	rows[ROWS - 2][rng.randi() % rows[ROWS - 2].size()].type = "camp"
	if not (rows[3] + rows[4]).any(func(n): return n.type == "elite"):
		rows[3][rng.randi() % rows[3].size()].type = "elite"
	for row in ROWS - 1:
		for node in rows[row]:
			for c in rows[row + 1].size():
				if absf(rows[row + 1][c].x - node.x) <= 0.34 or rows[row].size() == 1 or rows[row + 1].size() == 1:
					node.links.append(c)
	for row in range(1, ROWS):
		for c in rows[row].size():
			if not rows[row - 1].any(func(n): return c in n.links):
				var best := 0
				for p in rows[row - 1].size():
					if absf(rows[row - 1][p].x - rows[row][c].x) < absf(rows[row - 1][best].x - rows[row][c].x):
						best = p
				rows[row - 1][best].links.append(c)
	r.map = rows
	r.row = 0
	r.col = 0


func _node_type(row: int) -> String:
	if row == 0:
		return "start"
	if row == ROWS - 1:
		return "boss"
	var roll := rng.randf()
	match row:
		1:
			return "fight"
		2:
			return "event" if roll < 0.35 else ("cache" if roll < 0.47 else "fight")
		3:
			return "elite" if roll < 0.2 else ("event" if roll < 0.45 else ("trader" if roll < 0.6 else "fight"))
		4:
			return "elite" if roll < 0.25 else ("event" if roll < 0.5 else ("camp" if roll < 0.62 else "fight"))
		_:
			return "trader" if roll < 0.4 else ("fight" if roll < 0.55 else "camp")


func node() -> Dictionary:
	return r.map[r.row][r.col]


func can_enter(row: int, col: int) -> bool:
	return active() and r.pending.kind == "map" and row == r.row + 1 and col in node().links


## Wejście na pole mapy ustawia, co teraz robi gracz.
func enter(row: int, col: int) -> bool:
	if not can_enter(row, col):
		return false
	r.row = row
	r.col = col
	r.nodes += 1
	r.note = ""
	tick(1)
	var d: Dictionary = Data.DISTRICTS[r.district]
	match node().type:
		"fight":
			var list: Array = d.fights
			var i := rng.randi() % list.size()
			if r.district == 0 and row == 1:
				i = rng.randi() % 2
			start_fight(list[i], "fight")
		"elite":
			start_fight(d.elites[rng.randi() % d.elites.size()], "elite")
		"boss":
			start_fight(d.boss, "boss")
		"event":
			var pool: Array = Data.EVENTS.keys().filter(func(id): return not id in r.events)
			if pool.is_empty():
				r.events = []
				pool = Data.EVENTS.keys()
			var id: String = pool[rng.randi() % pool.size()]
			r.events.append(id)
			r.pending = {"kind": "event", "id": id}
		"camp":
			r.pending = {"kind": "camp"}
		"trader":
			r.pending = {"kind": "trader", "items": pick_items(3), "talisman": pick_talismans(1)}
		"cache":
			r.pending = {"kind": "reward", "items": pick_items(3, 1), "talismans": [], "tokens": 0, "title": "Skrytka kurierska"}
	return true


## Paczka tyka z każdym etapem i co kilka etapów coś robi.
func tick(amount: int) -> void:
	var before: int = r.ticks
	r.ticks += amount
	if not r.sealed or int(before / 4.0) == int(r.ticks / 4.0):
		return
	match rng.randi() % 4:
		0:
			r.boon_block = 10
			r.note = "Paczka cicho szumi. Następną walkę zaczniesz z 10 osłony."
		1:
			r.curse_str = 2
			r.note = "Paczka tyka głośniej. Coś Cię słyszy: następni wrogowie będą silniejsi."
		2:
			var items: Array = worn_items().filter(can_upgrade)
			if not items.is_empty():
				var item: Dictionary = items[rng.randi() % items.size()]
				item.up += 1
				r.note = "Z paczki sączy się rdzawe światło. Ulepszony przedmiot: %s." % def(item).name
		3:
			r.hp = mini(r.max_hp, r.hp + 12)
			r.note = "Paczka jest ciepła. Odzyskujesz 12 zdrowia."


func start_fight(kinds: Array, type: String) -> void:
	var fight := Fight.new(self)
	fight.begin(kinds, type)
	r.pending = {"kind": "fight"}


# ---------- po walce ----------

## Wywoływane po wygranej. Ustawia ekran nagrody.
func win_fight(type: String, enemy_hp: int) -> void:
	var tokens := 6 + int(enemy_hp / 8.0)
	if type != "fight":
		tokens += 12
	r.tokens += tokens
	r.hp = mini(r.max_hp, r.hp + passive("after_heal"))
	r.fight = {}
	var talismans: Array = []
	if type == "elite":
		talismans = pick_talismans(2)
	elif type == "boss":
		talismans = pick_talismans(3)
		r.bosses += 1
		r.hp = mini(r.max_hp, r.hp + int(r.max_hp * 0.5))
		meta.letters = maxi(meta.letters, mini(Data.LETTERS.size() - 1, r.bosses + 1))
	var title: String = "Łup z walki"
	if type == "boss":
		title = "Boss pokonany!"
	r.pending = {"kind": "reward", "items": pick_items(3, 1 if type != "fight" else 0), "talismans": talismans,
		"tokens": tokens, "title": title, "boss": type == "boss"}


## Zamyka ekran nagrody; po bossie przechodzi dalej.
func leave_reward() -> void:
	var was_boss: bool = r.pending.get("boss", false)
	r.pending = {"kind": "map"}
	if not was_boss:
		return
	if r.district >= Data.DISTRICTS.size() - 1:
		finish(true)
		return
	r.district += 1
	r.base_hp += 6
	recalc()
	r.hp = mini(r.max_hp, r.hp + 6)
	r.note = "Noc w bezpiecznym miejscu: +6 maks. zdrowia."
	make_map()


func damage_cargo(amount: int) -> void:
	r.cargo_hp = clampi(r.cargo_hp + amount, 0, 3)


## Koniec kursu: znaczki, listy i podsumowanie.
func finish(won: bool) -> void:
	var pay := 0
	if won:
		pay = int(Data.CONTRACTS[r.contract].pay * r.cargo_hp / 3.0)
		meta.wins += 1
		meta.level = mini(5, meta.level + 1)
		meta.letters = Data.LETTERS.size()
	var stamps: int = r.nodes + r.bosses * 10 + pay
	meta.stamps += stamps
	meta.letters = maxi(meta.letters, 1)
	var progress: int = r.district * (ROWS - 1) + r.row
	meta.best = maxi(meta.best, progress)
	r = {"pending": {"kind": "end", "won": won, "stamps": stamps, "pay": pay, "sealed": r.sealed,
		"district": r.district, "cargo_hp": r.cargo_hp}}


# ---------- zdarzenia, obóz, handlarz ----------

func option_enabled(option: Dictionary) -> bool:
	var need = option.get("need")
	if need == null:
		return true
	if need is String:
		return r.cargo_hp > 0
	return r.tokens >= need


## Wykonuje wybór ze zdarzenia. Zwraca opis skutku.
func choose(index: int) -> String:
	var event: Dictionary = Data.EVENTS[r.pending.id]
	var option: Dictionary = event.options[index]
	if not option_enabled(option):
		return ""
	var lines: Array = []
	if option.after != "":
		lines.append(option.after)
	var elite := false
	for effect in option.do:
		match effect[0]:
			"hp":
				r.hp = clampi(r.hp + effect[1], 1, r.max_hp)
			"maxhp":
				r.base_hp += effect[1]
				recalc()
			"tokens":
				r.tokens = maxi(0, r.tokens + effect[1])
			"letter_tokens":
				r.tokens += rng.randi_range(14, 30)
			"ticks":
				tick(effect[1])
			"cargo":
				damage_cargo(effect[1])
			"item":
				lines.append(give_item(effect[1]))
			"talisman":
				var found := pick_talismans(1)
				if not found.is_empty():
					add_talisman(found[0])
					lines.append("Talizman: %s (%s)" % [Data.TALISMANS[found[0]].name, Data.TALISMANS[found[0]].text])
			"upgrade":
				var items: Array = worn_items().filter(can_upgrade)
				if not items.is_empty():
					var item: Dictionary = items[rng.randi() % items.size()]
					item.up += 1
					lines.append("Ulepszono: %s" % def(item).name)
			"gamble_hp":
				if rng.randf() < 0.6:
					r.hp = mini(r.max_hp, r.hp + effect[1])
					lines.append("Czysta. +%d zdrowia." % effect[1])
				else:
					r.hp = maxi(1, r.hp + effect[2])
					lines.append("Skażona. %d zdrowia." % effect[2])
			"gamble_item":
				if rng.randf() < 0.55:
					lines.append("Nie budzi się. " + give_item(1))
				else:
					lines.append("Otwiera oczy. Uciekasz z rozciętym ramieniem: -15 zdrowia.")
					r.hp = maxi(1, r.hp - 15)
			"fight_elite":
				elite = true
	if elite:
		var d: Dictionary = Data.DISTRICTS[r.district]
		start_fight(d.elites[rng.randi() % d.elites.size()], "elite")
		return ""
	r.pending = {"kind": "map"}
	return "\n".join(lines)


func give_item(min_rarity: int) -> String:
	var id: String = pick_items(1, min_rarity)[0]
	add_item(id)
	return "Do torby: %s." % Data.ITEMS[id].name


func camp_heal() -> int:
	return int(r.max_hp * (0.6 if has_talisman("mleko") else 0.4))


func camp_rest() -> void:
	r.hp = mini(r.max_hp, r.hp + camp_heal())
	r.pending = {"kind": "map"}


func camp_upgrade(uid: int) -> bool:
	if not upgrade(uid):
		return false
	r.pending = {"kind": "map"}
	return true


func buy_item(index: int) -> bool:
	var id: String = r.pending.items[index]
	var price: int = Data.PRICES[Data.ITEMS[id].rarity]
	if r.tokens < price:
		return false
	add_item(id)
	r.tokens -= price
	r.pending.items.remove_at(index)
	return true


func buy_talisman() -> bool:
	if r.pending.talisman.is_empty() or r.tokens < 70:
		return false
	r.tokens -= 70
	add_talisman(r.pending.talisman.pop_back())
	return true


func buy_service(kind: String) -> bool:
	if kind == "heal" and r.tokens >= 18 and r.hp < r.max_hp:
		r.tokens -= 18
		r.hp = mini(r.max_hp, r.hp + 25)
		return true
	if kind == "cargo" and r.tokens >= 30 and r.cargo_hp < 3 and r.cargo_hp > 0:
		r.tokens -= 30
		r.cargo_hp += 1
		return true
	return false


# ---------- zapis ----------

func save(path: String) -> void:
	if path.is_empty():
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"run": r, "meta": meta}))


func load_from(path: String) -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	r = _whole(data.get("run", {}))
	if r.has("bag_w"):
		r = {}  # kurs ze starego plecaka w kratkę nie pasuje do slotów
	meta.merge(_whole(data.get("meta", {})), true)


## JSON zamienia liczby całkowite na ułamkowe; przywracamy int.
func _whole(value):
	if value is float and value == floorf(value):
		return int(value)
	if value is Array:
		return value.map(_whole)
	if value is Dictionary:
		var out := {}
		for key in value:
			out[key] = _whole(value[key])
		return out
	return value
