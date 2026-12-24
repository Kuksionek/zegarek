## Dane bohatera: poziom, statystyki, ekwipunek i postęp fabuły.
class_name Hero
extends RefCounted

const FIELDS := ["level", "xp", "hp", "strength", "vitality", "charm", "points",
	"tokens", "scrap", "bread", "bandages", "crowbar", "quest"]

var level := 1
var xp := 0
var hp := 100
var strength := 2
var vitality := 3
var charm := 1
var points := 0
var tokens := 0
var scrap := 0
var bread := 1
var bandages := 1
var crowbar := 1
var quest := 0


func max_hp() -> int:
	return 70 + vitality * 10


func damage() -> int:
	return strength + crowbar * 2


func xp_needed() -> int:
	return level * 40


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		points += 2
		hp = max_hp()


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
	if data is Dictionary:
		for field in FIELDS:
			if data.has(field):
				set(field, int(data[field]))
