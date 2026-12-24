## Walka turowa: Ty wybierasz ruch, potem działa Burek, potem wrogowie.
class_name Combat
extends RefCounted

const ENEMIES := {
	"rat": {"name": "Szczur", "hp": 38, "damage": 11},
	"dog": {"name": "Zdziczały pies", "hp": 45, "damage": 12},
	"looter": {"name": "Szabrownik", "hp": 69, "damage": 15},
	"sniper": {"name": "Kusznik", "hp": 52, "damage": 12},
	"brute": {"name": "Król Złomu", "hp": 125, "damage": 19},
	"boss": {"name": "Poborca", "hp": 247, "damage": 22},
}
const SKILLS := {
	"strike": {"name": "Cios łomem", "cooldown": 0},
	"smash": {"name": "Zamach", "cooldown": 2},
	"guard": {"name": "Zasłona", "cooldown": 1},
	"bandage": {"name": "Opatrunek", "cooldown": 0},
	"bite": {"name": "Szarża Burka", "cooldown": 3},
	"bomb": {"name": "Koktajl", "cooldown": 2},
}

var game: Game
var enemies: Array = []
var cooldowns := {}
var round_no := 0


func _init(owner_: Game, kinds: Array, weakened := false) -> void:
	game = owner_
	for kind in kinds:
		var base: Dictionary = ENEMIES[kind]
		var scale := 1.0 + (game.level - 1) * 0.1
		var full := int(base.hp * scale * (0.7 if weakened else 1.0))
		enemies.append({"kind": kind, "name": base.name, "hp": full, "max": full,
			"damage": int(base.damage * scale), "intent": "attack", "stun": false})
	_plan()


func available() -> Array:
	var list := ["strike", "smash", "guard", "bandage"]
	for extra in ["bite", "bomb"]:
		if game.has(extra):
			list.append(extra)
	return list


func can_use(skill: String) -> bool:
	if int(cooldowns.get(skill, 0)) > 0:
		return false
	if skill == "bandage":
		return game.bandages > 0 and game.hp < game.max_hp()
	if skill == "bomb":
		return game.bombs > 0
	return true


func won() -> bool:
	return enemies.all(func(e): return e.hp <= 0)


func over() -> bool:
	return won() or game.hp <= 0


func first_alive() -> int:
	for i in enemies.size():
		if enemies[i].hp > 0:
			return i
	return -1


## Jedna runda. Zwraca listę zdarzeń do pokazania: {who, on, text, value}.
func act(skill: String, target: int) -> Array:
	var events: Array = []
	if over() or not can_use(skill):
		return events
	if target < 0 or target >= enemies.size() or enemies[target].hp <= 0:
		target = first_alive()
	round_no += 1
	for key in cooldowns:
		cooldowns[key] = maxi(0, int(cooldowns[key]) - 1)
	if SKILLS[skill].cooldown > 0:
		cooldowns[skill] = SKILLS[skill].cooldown

	var guarding := skill == "guard"
	match skill:
		"strike":
			_hit(events, "hero", target, game.damage())
		"smash":
			_hit(events, "hero", target, game.damage() * 1.9)
		"guard":
			events.append({"who": "hero", "on": "hero", "text": "Zasłona", "value": 0})
		"bandage":
			game.bandages -= 1
			var heal := mini(game.max_hp() - game.hp, int(game.max_hp() * 0.4))
			game.hp += heal
			events.append({"who": "hero", "on": "hero", "text": "+%d" % heal, "value": heal})
		"bite":
			_hit(events, "burek", target, game.damage() * 1.2)
			enemies[target].stun = true
		"bomb":
			game.bombs -= 1
			for i in enemies.size():
				if enemies[i].hp > 0:
					_hit(events, "hero", i, game.damage() * 1.4)

	if skill != "bite" and not won():
		var alive := first_alive() if enemies[target].hp <= 0 else target
		_hit(events, "burek", alive, (3 + game.level * 2) * (2 if game.has("whistle") else 1))

	for i in enemies.size():
		var enemy: Dictionary = enemies[i]
		if enemy.hp <= 0 or game.hp <= 0:
			continue
		if enemy.stun:
			enemy.stun = false
			events.append({"who": i, "on": i, "text": "Ogłuszony", "value": 0})
			continue
		if enemy.intent == "aim":
			events.append({"who": i, "on": i, "text": "Celuje...", "value": 0})
			continue
		if game.rng.randf() < game.dodge_chance():
			events.append({"who": i, "on": "hero", "text": "Unik!", "value": 0})
			continue
		var power: float = {"attack": 1.0, "heavy": 2.0, "shot": 2.4}[enemy.intent]
		var back := int(enemy.damage * power * game.rng.randf_range(0.85, 1.15) * (0.25 if guarding else 1.0))
		game.hp = maxi(0, game.hp - back)
		events.append({"who": i, "on": "hero", "text": "-%d" % back, "value": back})
	_plan()
	return events


func _hit(events: Array, who: String, target: int, power: float) -> void:
	var enemy: Dictionary = enemies[target]
	var crit := who == "hero" and game.rng.randf() < game.crit_chance()
	var amount := int(power * game.rng.randf_range(0.85, 1.15) * (1.8 if crit else 1.0))
	enemy.hp = maxi(0, enemy.hp - amount)
	events.append({"who": who, "on": target, "value": amount, "crit": crit,
		"text": ("KRYTYK! -%d" if crit else "-%d") % amount})


## Wrogowie zapowiadają następny ruch, żeby można było się przygotować.
func _plan() -> void:
	for enemy in enemies:
		match enemy.kind:
			"sniper":
				enemy.intent = "shot" if enemy.intent == "aim" else "aim"
			"boss":
				enemy.intent = "heavy" if round_no % 3 == 2 else "attack"
			_:
				enemy.intent = "heavy" if game.rng.randf() < 0.25 else "attack"
