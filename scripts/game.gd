## Stan gry bez grafiki: bohater, przedmioty, talenty, zapis.
class_name Game
extends RefCounted

const FIELDS := ["level", "xp", "tokens", "strength", "vitality", "luck", "hp", "bandages", "bombs",
	"skill_points", "skills", "equipment", "backpack", "shop", "location", "cleared", "flags"]
const SLOTS := {"weapon": "Broń", "jacket": "Kurtka", "boots": "Buty", "charm": "Talizman"}
const SLOT_STAT := {"weapon": "strength", "jacket": "vitality", "boots": "vitality", "charm": "luck"}
const STAT_NAMES := {"strength": "Siła", "vitality": "Wytrzymałość", "luck": "Szczęście"}
const ITEM_NAMES := {
	"weapon": ["Łom z pętlą", "Rura z kolcami", "Siekiera strażacka", "Tasak z resoru"],
	"jacket": ["Kurtka kuriera", "Kamizelka z opon", "Płaszcz tramwajarza", "Pancerz z blachy"],
	"boots": ["Stare glany", "Buty drwala", "Kalosze z kevlarem", "Trapery zwiadowcy"],
	"charm": ["Pieczęć poczty", "Kieł sfory", "Nakrętka na sznurku", "Zdjęcie bez twarzy"],
}
## Talenty: nazwa, gałąź, opis, wymagany wcześniejszy talent.
const TALENTS := {
	"fist": {"name": "Twarda skóra", "branch": "Twardziel", "text": "+25% zdrowia", "needs": ""},
	"bomb": {"name": "Koktajl", "branch": "Twardziel", "text": "Butelka rani wszystkich wrogów", "needs": "fist"},
	"shadow": {"name": "Cień", "branch": "Cień", "text": "+18% szansy na unik", "needs": ""},
	"strike": {"name": "Precyzja", "branch": "Cień", "text": "+20% szansy na cios krytyczny", "needs": "shadow"},
	"bite": {"name": "Szarża Burka", "branch": "Treser", "text": "Burek gryzie i ogłusza wroga", "needs": ""},
	"whistle": {"name": "Tresura", "branch": "Treser", "text": "Burek bije dwa razy mocniej", "needs": "bite"},
}

var level := 1
var xp := 0
var tokens := 30
var strength := 5
var vitality := 6
var luck := 3
var hp := 100
var bandages := 3
var bombs := 1
var skill_points := 1
var skills: Array = []
var equipment := {}
var backpack: Array = []
var shop: Array = []
var location := "post"
var cleared: Array = []
var flags := {}
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()
	refresh_shop()
	hp = max_hp()


func total(stat: String) -> int:
	var value: int = get(stat)
	for item in equipment.values():
		if SLOT_STAT[item.slot] == stat:
			value += int(item.power)
	return value


func max_hp() -> int:
	return int((40 + total("vitality") * 10) * (1.25 if has("fist") else 1.0))


func damage() -> int:
	return 4 + total("strength") * 2


func crit_chance() -> float:
	return minf(0.6, total("luck") * 0.02 + (0.2 if has("strike") else 0.0))


func dodge_chance() -> float:
	return 0.18 if has("shadow") else 0.0


func has(talent: String) -> bool:
	return talent in skills


func can_learn(talent: String) -> bool:
	var needs: String = TALENTS[talent].needs
	return skill_points > 0 and not has(talent) and (needs.is_empty() or has(needs))


func learn(talent: String) -> bool:
	if not can_learn(talent):
		return false
	var before := max_hp()
	skills.append(talent)
	skill_points -= 1
	hp += max_hp() - before
	return true


func xp_needed() -> int:
	return 30 + level * 25


func add_xp(amount: int) -> bool:
	var gained := false
	xp += amount
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		strength += 1
		vitality += 1
		luck += 1
		skill_points += 1
		gained = true
	if gained:
		hp = max_hp()
		refresh_shop()
	return gained


func train_cost(stat: String) -> int:
	return int(get(stat)) * 4


func train(stat: String) -> bool:
	var cost := train_cost(stat)
	if tokens < cost:
		return false
	var before := max_hp()
	tokens -= cost
	set(stat, int(get(stat)) + 1)
	hp += max_hp() - before
	return true


# ---------- przedmioty ----------

func make_item() -> Dictionary:
	var slot: String = SLOTS.keys()[rng.randi() % SLOTS.size()]
	var power := rng.randi_range(1, 3) + int(level / 2.0)
	var names: Array = ITEM_NAMES[slot]
	return {"slot": slot, "name": names[rng.randi() % names.size()], "power": power, "price": 12 + power * 9}


func loot() -> String:
	if backpack.size() >= 6:
		tokens += 15
		return "Plecak pełny: +15 żetonów"
	var item := make_item()
	backpack.append(item)
	return "Łup: %s (+%d)" % [item.name, item.power]


func refresh_shop() -> void:
	shop = [make_item(), make_item()]


func buy(index: int) -> bool:
	if index < 0 or index >= shop.size() or backpack.size() >= 6 or tokens < shop[index].price:
		return false
	tokens -= int(shop[index].price)
	backpack.append(shop[index])
	shop.remove_at(index)
	return true


func buy_supply(kind: String) -> bool:
	var price := 15 if kind == "bandages" else 25
	if tokens < price:
		return false
	tokens -= price
	set(kind, int(get(kind)) + 1)
	return true


func equip(index: int) -> void:
	var item: Dictionary = backpack[index]
	backpack.remove_at(index)
	if equipment.has(item.slot):
		backpack.append(equipment[item.slot])
	equipment[item.slot] = item
	hp = mini(hp, max_hp())


func sell(index: int) -> void:
	tokens += int(int(backpack[index].price) / 2.0)
	backpack.remove_at(index)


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
