## Zasady gry bez grafiki: bohater, zlecenia, walki, przedmioty, zapis.
class_name Game
extends RefCounted

const FIELDS := ["level", "xp", "tokens", "strength", "vitality", "luck", "rank", "floor_no",
	"equipment", "backpack", "shop", "quests", "active"]
const SLOTS := {"weapon": "Broń", "jacket": "Kurtka", "boots": "Buty", "charm": "Talizman"}
const SLOT_STAT := {"weapon": "strength", "jacket": "vitality", "boots": "vitality", "charm": "luck"}
const STAT_NAMES := {"strength": "Siła", "vitality": "Wytrzymałość", "luck": "Szczęście"}
const ITEM_NAMES := {
	"weapon": ["Łom z pętlą", "Rura z kolcami", "Siekiera strażacka", "Tasak z resoru"],
	"jacket": ["Kurtka kuriera", "Kamizelka z opon", "Płaszcz tramwajarza", "Pancerz z blachy"],
	"boots": ["Stare glany", "Buty drwala", "Kalosze z kevlarem", "Trapery zwiadowcy"],
	"charm": ["Pieczęć poczty", "Kieł sfory", "Nakrętka na sznurku", "Zdjęcie bez twarzy"],
}
const JOBS := ["Leki dla Młynów", "List do wdowy", "Skrzynka bez adresu", "Baterie dla radiowca",
	"Ziarno na zasiew", "Mapa starych tuneli", "Insulina za mur", "Czarna walizka"]
const ENEMIES := {
	"dog": {"name": "Zdziczały pies", "hp": 0.8, "damage": 0.9},
	"looter": {"name": "Szabrownik", "hp": 1.0, "damage": 1.0},
	"brute": {"name": "Król Złomu", "hp": 1.5, "damage": 1.15},
}

var level := 1
var xp := 0
var tokens := 30
var strength := 5
var vitality := 6
var luck := 3
var rank := 100
var floor_no := 1
var equipment := {}
var backpack: Array = []
var shop: Array = []
var quests: Array = []
var active := {}
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()
	refresh_quests()
	refresh_shop()


func total(stat: String) -> int:
	var value: int = get(stat)
	for item in equipment.values():
		if SLOT_STAT[item.slot] == stat:
			value += int(item.power)
	return value


func max_hp() -> int:
	return 40 + total("vitality") * 10


func damage() -> int:
	return 4 + total("strength") * 2


func crit_chance() -> float:
	return minf(0.5, total("luck") * 0.02)


func xp_needed() -> int:
	return 40 + level * 30


func add_xp(amount: int) -> bool:
	var gained := false
	xp += amount
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		strength += 1
		vitality += 1
		luck += 1
		gained = true
	return gained


func train_cost(stat: String) -> int:
	return int(get(stat)) * 4


func train(stat: String) -> bool:
	var cost := train_cost(stat)
	if tokens < cost:
		return false
	tokens -= cost
	set(stat, int(get(stat)) + 1)
	return true


# ---------- przedmioty ----------

func make_item() -> Dictionary:
	var slot: String = SLOTS.keys()[rng.randi() % SLOTS.size()]
	var power := rng.randi_range(1, 3) + int(level / 2.0)
	var names: Array = ITEM_NAMES[slot]
	return {"slot": slot, "name": names[rng.randi() % names.size()], "power": power, "price": 12 + power * 9}


func refresh_shop() -> void:
	shop = [make_item(), make_item(), make_item()]


func buy(index: int) -> bool:
	if index < 0 or index >= shop.size() or backpack.size() >= 6:
		return false
	var item: Dictionary = shop[index]
	if tokens < item.price:
		return false
	tokens -= int(item.price)
	backpack.append(item)
	shop.remove_at(index)
	return true


func equip(index: int) -> void:
	var item: Dictionary = backpack[index]
	backpack.remove_at(index)
	if equipment.has(item.slot):
		backpack.append(equipment[item.slot])
	equipment[item.slot] = item


func sell(index: int) -> void:
	tokens += int(int(backpack[index].price) / 2.0)
	backpack.remove_at(index)


# ---------- zlecenia ----------

func refresh_quests() -> void:
	quests = []
	var jobs := JOBS.duplicate()
	for tier in 3:
		var title: String = jobs.pop_at(rng.randi() % jobs.size())
		quests.append({
			"title": title,
			"risk": ["Niskie", "Średnie", "Wysokie"][tier],
			"seconds": [8, 15, 25][tier],
			"enemy": "dog" if tier == 0 else ("dog" if rng.randf() < 0.4 else "looter"),
			"power": [0.75, 1.0, 1.3][tier],
			"tokens": [14, 24, 40][tier] + level * [3, 5, 8][tier],
			"xp": [20, 34, 55][tier] + level * 3,
			"scene": ["forest", "city", "forest"][tier],
		})


func start_quest(index: int, now: float) -> void:
	if active.is_empty():
		active = quests[index].duplicate()
		active["ends"] = now + float(active.seconds)


func seconds_left(now: float) -> float:
	return 0.0 if active.is_empty() else maxf(0.0, float(active.ends) - now)


# ---------- walka ----------

func make_enemy(kind: String, enemy_level: int, power: float) -> Dictionary:
	var base: Dictionary = ENEMIES[kind]
	return {
		"kind": kind,
		"name": base.name,
		"level": enemy_level,
		"hp": int((64 + enemy_level * 16) * float(base.hp) * power),
		"damage": int((10 + enemy_level * 1.8) * float(base.damage) * power),
	}


## Zwraca przebieg walki; każdy wpis to jeden cios.
func simulate(enemy: Dictionary) -> Dictionary:
	var events: Array = []
	var hero_hp := max_hp()
	var enemy_hp: int = enemy.hp
	var turn := 0
	while hero_hp > 0 and enemy_hp > 0 and turn < 60:
		turn += 1
		var crit := rng.randf() < crit_chance()
		var hit := int(damage() * rng.randf_range(0.85, 1.15) * (2.0 if crit else 1.0))
		enemy_hp = maxi(0, enemy_hp - hit)
		events.append({"who": "hero", "hit": hit, "crit": crit, "hp": enemy_hp})
		if enemy_hp > 0 and turn % 3 == 0:
			var bite := 3 + level * 2
			enemy_hp = maxi(0, enemy_hp - bite)
			events.append({"who": "burek", "hit": bite, "crit": false, "hp": enemy_hp})
		if enemy_hp > 0:
			var back := int(float(enemy.damage) * rng.randf_range(0.85, 1.15))
			hero_hp = maxi(0, hero_hp - back)
			events.append({"who": "enemy", "hit": back, "crit": false, "hp": hero_hp})
	return {"events": events, "won": enemy_hp <= 0}


func finish_quest(won: bool) -> String:
	var quest := active
	active = {}
	refresh_quests()
	if not won:
		return "Ładunek przepadł. Burek wyciągnął Cię z kłopotów."
	tokens += int(quest.tokens)
	var text := "+%d żetonów, +%d PD" % [quest.tokens, quest.xp]
	if add_xp(int(quest.xp)):
		text += "\nAwans na poziom %d!" % level
		refresh_shop()
	if rng.randf() < 0.3 and backpack.size() < 6:
		var item := make_item()
		backpack.append(item)
		text += "\nŁup: %s (+%d)" % [item.name, item.power]
	return text


func finish_arena(won: bool) -> String:
	if not won:
		rank = maxi(1, rank + 3)
		return "Porażka. Spadasz na miejsce %d." % rank
	rank = maxi(1, rank - rng.randi_range(4, 9))
	var reward := 8 + level * 3
	tokens += reward
	add_xp(10)
	return "Zwycięstwo! Miejsce %d.\n+%d żetonów, +10 PD" % [rank, reward]


func finish_floor(won: bool) -> String:
	if not won:
		return "Król Złomu jest za silny. Ulepsz sprzęt i wróć."
	var reward := 40 + floor_no * 25
	tokens += reward
	add_xp(40 + floor_no * 10)
	var story: String = ["Pod hełmem Króla leży kartka z pismem Twojej mentorki.",
		"Znajdujesz część radia. Ktoś wciąż nadaje.",
		"Głos w radiu zna Twoje imię."][(floor_no - 1) % 3]
	floor_no += 1
	return "+%d żetonów\n%s" % [reward, story]


# ---------- zapis ----------

func save(path: String) -> void:
	if path.is_empty():
		return
	var data := {}
	for field in FIELDS:
		data[field] = get(field)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))


func load_from(path: String) -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	for field in FIELDS:
		if not data.has(field):
			continue
		var value = data[field]
		set(field, int(value) if value is float else value)
	for item in equipment.values() + backpack + shop:
		item.power = int(item.power)
		item.price = int(item.price)
