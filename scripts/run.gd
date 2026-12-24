## Stan jednego kursu i postęp między kursami. Bez grafiki, w całości zapisywalny.
class_name Run
extends RefCounted

const ROWS := 7

var r := {}  # bieżący kurs ({} gdy go nie ma)
var meta := {}  # wszystko, co zostaje na stałe: sprzęt, poziom, baza
var rng := RandomNumberGenerator.new()

var bag: Array:
	get:
		return meta.gear


func _init() -> void:
	rng.randomize()
	meta = {"stamps": 0, "scrap": 0, "letters": 0, "runs": 0, "wins": 0, "sound": true, "zone_max": 1, "zone": 1,
		"xp": 0, "level": 1, "skills": {}, "choices": 0, "offer": [], "buildings": {}, "gear": [], "uid": 1}


func active() -> bool:
	return not r.is_empty()


## Sprzęt startowy, gdy go jeszcze nie ma.
func outfit() -> void:
	if not meta.gear.is_empty():
		return
	for id in ["lom", "kurtka", "czapka", "bojowki", "glany", "proca", "obroza_skora", "paczka", "bandaz"]:
		add_item(id)


func start(contract: String) -> void:
	outfit()
	r = {"contract": contract, "zone": meta.zone, "district": 0, "row": 0, "col": 0, "map": [], "hp": 1, "max_hp": 1,
		"tokens": 10, "talismans": [], "cargo_hp": 3, "ticks": 0, "sealed": true, "pending": {"kind": "map"}, "nodes": 0,
		"bosses": 0, "events": [], "boon_block": 0, "curse_str": 0, "note": "", "fight": {}, "found": 0, "xp": 0}
	recalc()
	r.hp = r.max_hp
	meta.runs += 1
	make_map()


func zone() -> int:
	return int(r.zone) if active() and r.has("zone") else int(meta.zone)


## O ile silniejsi są wrogowie w wybranej strefie.
func zone_hp() -> float:
	return pow(1.087, zone() - 1)


func zone_dmg() -> float:
	return pow(1.069, zone() - 1)


# ---------- ekwipunek ----------

func def(item: Dictionary) -> Dictionary:
	return Data.ITEMS[item.id]


func tier(item: Dictionary) -> Dictionary:
	return Data.TIERS[int(item.q)]


func item_by_uid(uid: int) -> Dictionary:
	for item in bag:
		if item.uid == uid:
			return item
	return {}


## Przedmiot założony w danym miejscu ({} gdy puste).
func worn(slot: String) -> Dictionary:
	for item in bag:
		if item.on and def(item).slot == slot:
			return item
	return {}


func worn_items() -> Array:
	return bag.filter(func(i): return i.on)


func spare(slot: String) -> Array:
	return bag.filter(func(i): return not i.on and def(i).slot == slot)


func stash_limit() -> int:
	return 90 + building("magazyn") * 30


## Tworzy przedmiot o danej rzadkości z losowymi premiami (nie dodaje do torby).
func make_item(id: String, q := 0) -> Dictionary:
	q = clampi(q, 0, Data.TIERS.size() - 1)
	var aff := {}
	var keys: Array = Data.AFFIXES.keys()
	for i in mini(4, (q + 1) / 2):
		var key: String = keys[rng.randi() % keys.size()]
		keys.erase(key)
		aff[key] = maxi(1, roundi(Data.AFFIXES[key] * (1.0 + q * 0.45) * rng.randf_range(0.8, 1.2)))
	return {"id": id, "q": q, "up": 0, "uid": 0, "on": false, "aff": aff}


## Nowa rzecz trafia do torby; do pustego miejsca zakłada się sama.
func keep(item: Dictionary) -> int:
	item.uid = meta.uid
	meta.uid += 1
	var empty := worn(def(item).slot).is_empty()
	bag.append(item)
	if empty:
		equip(item.uid)
	_trim(item.uid)
	return item.uid


func add_item(id: String, q := 0) -> int:
	return keep(make_item(id, q))


## Pełny magazyn: najsłabsza zapasowa rzecz sama idzie na złom.
func _trim(protect: int) -> void:
	while bag.size() > stash_limit():
		var rest: Array = bag.filter(func(i): return not i.on and i.uid != protect)
		if rest.is_empty():
			return
		rest.sort_custom(func(a, b): return score(a) < score(b))
		salvage(rest[0].uid)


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


func base_hp() -> int:
	return 68 + (int(meta.level) - 1) * 2 + building("lazaret") * 10 + (18 if r.has("talismans") and has_talisman("mleko") else 0) + int(r.get("bonus_hp", 0))


## Maksymalne zdrowie zależy od tego, co masz na sobie. Zmiana stroju nie leczy za darmo.
func recalc() -> void:
	if not r.has("max_hp"):
		return
	var total: int = base_hp() + passive("hp")
	var change: int = total - r.max_hp
	r.max_hp = total
	r.hp = clampi(r.hp + change, mini(1, r.hp), total)


func salvage_value(item: Dictionary) -> int:
	return (int(item.q) + 1) * (int(item.q) + 1) + int(item.up) * 2


## Rozbiera zapasową rzecz na złom.
func salvage(uid: int) -> bool:
	var item := item_by_uid(uid)
	if item.is_empty() or item.on or def(item).get("cargo", false):
		return false
	meta.scrap += salvage_value(item)
	bag.erase(item)
	return true


## Rozbiera wszystko, co jest wyraźnie słabsze od noszonej rzeczy. Zwraca liczbę.
func salvage_worse() -> int:
	var count := 0
	for item in bag.duplicate():
		var current := worn(def(item).slot)
		if not item.on and not current.is_empty() and int(item.q) <= int(current.q) and score(item) < score(current):
			count += 1 if salvage(item.uid) else 0
	return count


func up_cap() -> int:
	return 5 + building("warsztat") * 5


func can_upgrade(item: Dictionary) -> bool:
	return not item.is_empty() and not def(item).get("cargo", false) and int(item.up) < up_cap()


func upgrade_cost(item: Dictionary) -> int:
	return (int(item.up) + 1) * (int(item.q) + 2) * 2


## Ulepszenie za złom (na poczcie i w ekwipunku).
func improve(uid: int) -> bool:
	var item := item_by_uid(uid)
	if not can_upgrade(item) or meta.scrap < upgrade_cost(item):
		return false
	meta.scrap -= upgrade_cost(item)
	item.up += 1
	recalc()
	return true


## Darmowe ulepszenie (obóz, zdarzenie, paczka).
func upgrade(uid: int) -> bool:
	var item := item_by_uid(uid)
	if not can_upgrade(item):
		return false
	item.up += 1
	recalc()
	return true


func forge_cap() -> int:
	return mini(Data.TIERS.size() - 1, 2 + building("kuznia") * 2)


## Grupy po 3 rzeczy tego samego miejsca i rzadkości, które kuźnia może połączyć.
func forge_groups() -> Array:
	var groups := {}
	for item in bag:
		if item.on or def(item).get("cargo", false) or int(item.q) >= forge_cap():
			continue
		var key := "%s|%02d" % [def(item).slot, int(item.q)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(item)
	var out: Array = []
	var keys: Array = groups.keys()
	keys.sort()
	for key in keys:
		if groups[key].size() >= 3:
			var list: Array = groups[key]
			list.sort_custom(func(a, b): return score(a) > score(b))
			out.append({"slot": def(list[0]).slot, "q": int(list[0].q), "count": list.size(), "items": list.slice(0, 3)})
	return out


## Koszt łączenia w złomie rośnie z rzadkością.
func forge_cost(q: int) -> int:
	return 4 * (q + 1) * (q + 1)


## Trzy słabsze w jedną lepszą. Zwraca uid nowej rzeczy albo -1.
func forge(slot: String, q: int) -> int:
	for group in forge_groups():
		if group.slot == slot and group.q == q and meta.scrap >= forge_cost(q):
			meta.scrap -= forge_cost(q)
			var base: Dictionary = group.items[0]
			var up := 0
			for item in group.items:
				up = maxi(up, int(item.up))
				bag.erase(item)
			var made := make_item(base.id, q + 1)
			made.up = up
			return keep(made)
	return -1


func building(id: String) -> int:
	return int(meta.buildings.get(id, 0))


func building_cost(id: String) -> int:
	return int(Data.BUILDINGS[id].cost * pow(1.6, building(id)))


func build(id: String) -> bool:
	if building(id) >= Data.BUILDINGS[id].max or meta.stamps < building_cost(id):
		return false
	meta.stamps -= building_cost(id)
	meta.buildings[id] = building(id) + 1
	recalc()
	return true


func xp_needed() -> int:
	return 60 + int(meta.level) * 60


func gain_xp(amount: int) -> void:
	meta.xp += amount
	while meta.xp >= xp_needed() and meta.level < 100:
		meta.xp -= xp_needed()
		meta.level += 1
		meta.choices += 1
	recalc()


## Trzy umiejętności do wyboru (stałe, dopóki nie wybierzesz).
func skill_offer() -> Array:
	if meta.choices <= 0:
		return []
	if meta.offer.is_empty():
		var pool: Array = Data.SKILLS.keys().filter(func(id): return int(meta.skills.get(id, 0)) < Data.SKILLS[id].max)
		while meta.offer.size() < 3 and not pool.is_empty():
			var id: String = pool[rng.randi() % pool.size()]
			pool.erase(id)
			meta.offer.append(id)
	return meta.offer


func learn(id: String) -> bool:
	if not id in meta.offer:
		return false
	meta.skills[id] = int(meta.skills.get(id, 0)) + 1
	meta.choices -= 1
	meta.offer = []
	recalc()
	return true


## Suma premii: założony sprzęt, umiejętności i baza.
func passive(key: String) -> int:
	var total := 0
	for item in bag:
		if item.on:
			total += item_passive(item, key)
	for id in meta.skills:
		total += int(Data.SKILLS[id].passive.get(key, 0)) * int(meta.skills[id])
	if key == "dog":
		total += building("buda") * 2
	if key == "luck":
		total += building("zwiad") * 2
	return total


func power(item: Dictionary) -> float:
	return Data.TIERS[int(item.q)].mult * (1.0 + int(item.up) * 0.05)


## Premia jednego przedmiotu z uwzględnieniem rzadkości i poziomu.
func item_passive(item: Dictionary, key: String) -> int:
	var total := int(item.get("aff", {}).get(key, 0))
	var base := int(def(item).get("passive", {}).get(key, 0))
	if base > 0:
		if key in ["reroll", "dog_safe"]:
			total += base
		else:
			total += roundi(base * (1.0 + int(item.q) * 0.3) * (1.0 + int(item.up) * 0.05))
	return total


## Stała premia do działania (amulet, umiejętności).
func bonus(item: Dictionary) -> int:
	var total := passive("all")
	if "weapon" in def(item).get("tags", []):
		total += passive("weapon")
	return total


const STAT_NAMES := {"hp": "Zdrowie", "turn_block": "Osłona co turę", "thorns": "Kolce", "bleed_resist": "Odporność na krew",
	"reroll": "Przerzuty", "dog": "Siła Burka", "after_heal": "Leczenie po walce", "weapon": "Premia do broni",
	"all": "Premia do wszystkiego", "six_aoe": "Szóstka rani wszystkich", "dog_safe": "Burka nie da się odpędzić"}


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
		var value := roundi(sum / values.size() * power(item)) + (0 if effect[0] == "thorns" else bonus(item))
		out[names[effect[0]]] = int(out.get(names[effect[0]], 0)) + value
	for key in STAT_NAMES:
		var v := item_passive(item, key)
		if v > 0:
			out[STAT_NAMES[key]] = int(out.get(STAT_NAMES[key], 0)) + v
	return out


## Zgrubna wartość przedmiotu, do podpowiedzi „lepszy/gorszy”.
func score(item: Dictionary) -> float:
	var weights := {"Atak": 2.0, "Atak w tłum": 2.0, "Osłona": 1.4, "Leczenie": 1.0, "Krwawienie": 1.5, "Kolce": 1.2,
		"Zdrowie": 0.6, "Osłona co turę": 2.5, "Odporność na krew": 0.8, "Przerzuty": 12.0, "Siła Burka": 2.0,
		"Leczenie po walce": 0.8, "Premia do broni": 3.0, "Premia do wszystkiego": 4.0, "Szóstka rani wszystkich": 1.2,
		"Burka nie da się odpędzić": 6.0}
	var total: float = int(item.q) * 4.0 + int(item.up)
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
	recalc()


# ---------- losowanie łupów ----------

func item_pool() -> Array:
	return Data.ITEMS.keys().filter(func(id): return Data.ITEMS[id].get("pool", true) and not Data.ITEMS[id].get("cargo", false))


## Rzadkość łupu zależy od strefy, szczęścia i tego, skąd pochodzi.
func roll_tier(boost := 0) -> int:
	var q := int((zone() - 1) / 6.5) + boost
	var luck := 1.0 + passive("luck") * 0.06
	var roll := rng.randf()
	if roll < 0.01 * luck:
		q += 3
	elif roll < 0.06 * luck:
		q += 2
	elif roll < 0.28 * luck:
		q += 1
	elif roll > 0.72:
		q -= 1
	return clampi(q, 0, Data.TIERS.size() - 1)


## Propozycje łupu: gotowe przedmioty, jeszcze nie w torbie.
func pick_items(count: int, boost := 0) -> Array:
	var pool := item_pool()
	var picked: Array = []
	while picked.size() < count and not pool.is_empty():
		var id: String = pool[rng.randi() % pool.size()]
		pool.erase(id)
		picked.append(make_item(id, roll_tier(boost)))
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
	var tokens := 6 + int(enemy_hp / 8.0 / zone_hp())
	if type != "fight":
		tokens += 12
	r.tokens += tokens
	var xp := int(12 * (1.0 + zone() * 0.12)) * (1 if type == "fight" else (2 if type == "elite" else 4))
	r.xp += xp
	gain_xp(xp)
	r.hp = mini(r.max_hp, r.hp + passive("after_heal"))
	r.fight = {}
	var talismans: Array = []
	if type == "elite":
		talismans = pick_talismans(2)
	elif type == "boss":
		talismans = pick_talismans(3)
		r.bosses += 1
		r.hp = mini(r.max_hp, r.hp + int(r.max_hp * 0.5))
	var title: String = "Łup z walki"
	if type == "boss":
		title = "Boss pokonany!"
	var boost := 0 if type == "fight" else (1 if type == "boss" else 0)
	r.pending = {"kind": "reward", "items": pick_items(3, boost), "talismans": talismans,
		"tokens": tokens, "xp": xp, "title": title, "boss": type == "boss"}


## Bierze jedną z propozycji łupu.
func take(index: int) -> int:
	var item: Dictionary = r.pending.items[index]
	r.pending.items = []
	r.found += 1
	return keep(item)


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
	r.bonus_hp = int(r.get("bonus_hp", 0)) + 6
	recalc()
	r.hp = mini(r.max_hp, r.hp + 6)
	r.note = "Noc w bezpiecznym miejscu: +6 maks. zdrowia."
	make_map()


func damage_cargo(amount: int) -> void:
	r.cargo_hp = clampi(r.cargo_hp + amount, 0, 3)


## Koniec kursu: znaczki, listy, nowa strefa i podsumowanie. Sprzęt i poziom zostają.
func finish(won: bool) -> void:
	var z := zone()
	var pay := 0
	var letter := -1
	var unlocked := false
	if won:
		pay = int(Data.CONTRACTS[r.contract].pay * r.cargo_hp / 3.0)
		meta.wins += 1
		if z >= meta.zone_max and meta.letters < Data.LETTERS.size():
			letter = meta.letters
			meta.letters += 1
		if z >= meta.zone_max and z < Data.MAX_ZONE:
			meta.zone_max = z + 1
			meta.zone = meta.zone_max
			unlocked = true
	var stamps := int((r.nodes + r.bosses * 10 + pay) * (1.0 + (z - 1) * 0.08))
	meta.stamps += stamps
	var scrap: int = r.nodes + r.bosses * 5 + z
	meta.scrap += scrap
	r = {"pending": {"kind": "end", "won": won, "stamps": stamps, "scrap": scrap, "pay": pay, "sealed": r.sealed,
		"district": r.district, "cargo_hp": r.cargo_hp, "zone": z, "letter": letter, "unlocked": unlocked, "found": r.found}}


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
				r.bonus_hp = int(r.get("bonus_hp", 0)) + effect[1]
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


func give_item(boost: int) -> String:
	var item: Dictionary = pick_items(1, boost - 1)[0]
	keep(item)
	r.found += 1
	return "Do torby: %s (%s)." % [def(item).name, tier(item).name.to_lower()]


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


func price(item: Dictionary) -> int:
	return int(Data.PRICES[def(item).rarity] * (1.0 + int(item.q) * 0.2))


func buy_item(index: int) -> bool:
	var item: Dictionary = r.pending.items[index]
	if r.tokens < price(item):
		return false
	r.tokens -= price(item)
	r.pending.items.remove_at(index)
	r.found += 1
	keep(item)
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
	var old: Dictionary = _whole(data.get("meta", {}))
	if old.has("gear"):
		meta.merge(old, true)
		r = _whole(data.get("run", {}))
	else:  # zapis sprzed stałego sprzętu: przechodzą tylko znaczki
		meta.stamps = int(old.get("stamps", 0))
		meta.sound = old.get("sound", true)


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
