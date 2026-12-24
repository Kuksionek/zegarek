## Ekran walki: scena, kości, komendy Burka i założony sprzęt.
class_name FightView
extends VBoxContainer

var main
var run: Run
var fight: Fight
var die := -1
var target := 0
var busy := false
var stage: Control
var actors := {}
var hp_bar: ProgressBar
var hp_text: Label
var dice_row: HBoxContainer
var bag: BagView
var hint: Label
var buttons: HBoxContainer
var dog_row: HBoxContainer


func _init(main_, fight_: Fight = null) -> void:
	main = main_
	run = main.run
	fight = fight_ if fight_ else Fight.new(run)
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	stage = Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var hp := Control.new()
	hp.custom_minimum_size = Vector2(0, 34)
	add_child(hp)
	hp_bar = UI.bar(run.r.hp, run.r.max_hp, Color("7c9a4e"), hp, 34)
	hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_text = UI.label("", 22, hp)
	hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dice_row = UI.hbox(self, 12)
	dice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dice_row.custom_minimum_size = Vector2(0, 104)
	bag = BagView.new(run, 672, 448)
	bag.item_tapped.connect(tap_item)
	add_child(bag)
	buttons = UI.hbox(self, 8)
	stage.resized.connect(refresh)
	die = _first_die()
	target = fight.alive()[0] if not fight.alive().is_empty() else 0
	refresh()
	if fight.s.result != "":
		main.fight_over.call_deferred(fight.s.result == "won", fight.s.type, fight.s.total_hp)
		return
	_roll_anim()


func _first_die() -> int:
	for i in fight.s.dice.size():
		if not fight.s.dice[i].used:
			return i
	return -1


# ---------- rysowanie ----------

func refresh() -> void:
	if not is_inside_tree() or busy or run.r.fight.is_empty():
		return
	if die < 0 or die >= fight.s.dice.size() or fight.s.dice[die].used:
		die = _first_die()
	if not target in fight.alive() and not fight.alive().is_empty():
		target = fight.alive()[0]
	_stage()
	_status()
	_dice()
	_bag()
	_buttons()


func _stage() -> void:
	for child in stage.get_children():
		stage.remove_child(child)
		child.queue_free()
	actors = {}
	var width := stage.size.x
	var height := stage.size.y
	if width < 100:
		return
	var ground := height - 12.0
	var head := UI.hbox(stage, 8)
	head.size = Vector2(width, 40)
	var district := UI.label("%s  •  tura %d" % [Data.DISTRICTS[run.r.district].name, fight.s.turn], 20, head, UI.GOLD, false)
	district.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	district.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var menu := UI.button("Menu", main.pause, head, 44)
	menu.name = "menu"
	menu.size_flags_horizontal = Control.SIZE_SHRINK_END
	menu.add_theme_font_size_override("font_size", 18)
	menu.custom_minimum_size = Vector2(130, 48)

	var hero := UI.picture("res://art/courier.png", stage)
	var tall := minf(440.0, height - 130.0)
	hero.size = Vector2(width * 0.34, tall)
	hero.position = Vector2(0, ground - tall)
	actors["hero"] = hero
	var dog := UI.picture("res://art/burek.png", stage)
	dog.size = Vector2(width * 0.2, tall * 0.46)
	dog.position = Vector2(width * 0.19, ground - tall * 0.44)
	actors["dog"] = dog

	var count: int = fight.s.enemies.size()
	var slot := width * 0.6 / maxi(1, count)
	for i in count:
		var enemy: Dictionary = fight.s.enemies[i]
		var info := fight.info(enemy)
		var high := minf(float(info.tall) * clampf(height / 440.0, 1.0, 1.3), height - 150.0)
		var box := Control.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.position = Vector2(width * 0.4 + slot * i, ground - high)
		box.size = Vector2(slot, high)
		stage.add_child(box)
		actors[i] = box
		if enemy.hp <= 0:
			box.visible = false
			continue
		var art := UI.picture(UI.art(info.art), box)
		var wide := maxf(slot, minf(280.0, high * 1.3))
		art.size = Vector2(wide, high)
		art.position = Vector2((slot - wide) / 2.0, 0)
		if info.has("tint"):
			art.self_modulate = Color(info.tint[0], info.tint[1], info.tint[2])
		var touch := Button.new()
		touch.name = "enemy%d" % i
		touch.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed"]:
			touch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		touch.size = box.size
		touch.pressed.connect(tap_enemy.bind(i), CONNECT_DEFERRED)
		box.add_child(touch)

		var tag := VBoxContainer.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_constant_override("separation", 1)
		tag.size = Vector2(slot - 4, 104)
		tag.position = Vector2(2, -108)
		box.add_child(tag)
		var intent := fight.intent(enemy)
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", UI.flat(Color(0.36, 0.08, 0.05, 0.94) if intent.warn else Color(0.08, 0.07, 0.05, 0.9),
			Color("e8855a") if intent.warn else Color("7a5c3a"), 2, 8))
		tag.add_child(badge)
		UI.label(intent.text, 23 if slot > 160 else 19, badge, Color("ffd9c4") if intent.warn else UI.PALE)
		var name_ := UI.label(info.name, 18, tag, UI.GOLD if i == target else UI.PALE)
		name_.clip_text = true
		name_.autowrap_mode = TextServer.AUTOWRAP_OFF
		var status: Array = ["%d/%d" % [enemy.hp, enemy.max]]
		if enemy.block > 0:
			status.append("osł. %d" % enemy.block)
		if enemy.bleed > 0:
			status.append("krew %d" % enemy.bleed)
		UI.bar(enemy.hp, enemy.max, Color("a8453a"), tag, 14)
		UI.label(" ".join(status), 17, tag, UI.PALE, false)
		if i == target:
			var mark := Panel.new()
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.add_theme_stylebox_override("panel", UI.flat(Color(1, 0.8, 0.3, 0.7), Color("ffd35a"), 0, 6))
			mark.position = Vector2(slot * 0.15, high + 2)
			mark.size = Vector2(slot * 0.7, 8)
			box.add_child(mark)

	# komendy Burka pojawiają się po wybraniu jego kości
	if die >= 0 and fight.s.dice[die].dog:
		dog_row = UI.hbox(stage, 6)
		dog_row.position = Vector2(0, ground - 70)
		dog_row.size = Vector2(width, 70)
		var power := fight.dog_power(fight.s.dice[die].v)
		for entry in [["bite", "Gryź %d" % power], ["guard", "Osłaniaj %d" % power], ["growl", "Warcz (4+)"]]:
			var button := UI.button(entry[1], command.bind(entry[0]), dog_row, 70, fight.can_dog(die, entry[0]))
			button.name = "dog_" + entry[0]
			button.add_theme_font_size_override("font_size", 21)

	hint = UI.label("", 18, stage, UI.PALE)
	hint.position = Vector2(0, 46)
	hint.size = Vector2(width, 60)


func _status() -> void:
	hp_bar.max_value = run.r.max_hp
	hp_bar.value = run.r.hp
	var text := "Zdrowie %d/%d" % [run.r.hp, run.r.max_hp]
	if fight.s.block > 0:
		text += "   Osłona %d" % fight.s.block
	if fight.s.bleed > 0:
		text += "   Krew %d" % fight.s.bleed
	if run.r.cargo_hp > 0:
		text += "   Ładunek %d/3" % run.r.cargo_hp
	hp_text.text = text


func _dice() -> void:
	for child in dice_row.get_children():
		dice_row.remove_child(child)
		child.queue_free()
	for i in fight.s.dice.size():
		var d: Dictionary = fight.s.dice[i]
		var button := Die.new(d.v, d.dog, d.used, i == die)
		button.name = "die%d" % i
		if fight.s.dice.size() > 6:
			button.custom_minimum_size = Vector2(72, 96)
		button.pressed.connect(tap_die.bind(i), CONNECT_DEFERRED)
		dice_row.add_child(button)


func _bag() -> void:
	var state := {}
	var values := {}
	var threatened := fight.threatened()
	for item in run.worn_items():
		values[item.uid] = BagView.short_value(run, item)
		if fight.locked(item.uid):
			state[item.uid] = "locked"
		elif die >= 0 and fight.can_use(die, item.uid):
			state[item.uid] = "ready"
		elif item.uid in threatened:
			state[item.uid] = "threat"
		elif run.def(item).req != "":
			state[item.uid] = "off"
	bag.refresh(state, values)


func _buttons() -> void:
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	var reroll := UI.button("Przerzuć (%d)" % fight.s.rerolls, reroll_dice, buttons, 84,
		fight.s.rerolls > 0 and _first_die() >= 0 and fight.s.result == "")
	reroll.name = "reroll"
	var undo := UI.button("Cofnij", undo_move, buttons, 84, fight.can_undo())
	undo.name = "undo"
	var end := UI.button("Koniec tury", end_turn, buttons, 84, fight.s.result == "")
	end.name = "end"


# ---------- dotyk ----------

func tap_die(index: int) -> void:
	if busy:
		return
	die = index
	main.sfx.play("click")
	refresh()


func tap_enemy(index: int) -> void:
	if busy:
		return
	target = index
	main.sfx.play("click")
	refresh()
	hint.text = "%s: %s" % [fight.info(fight.s.enemies[index]).name, fight.intent(fight.s.enemies[index]).help]


func tap_item(uid: int) -> void:
	if busy:
		return
	var item := run.item_by_uid(uid)
	if item.is_empty():
		return
	if die >= 0 and fight.can_use(die, uid):
		var seal: bool = item.id == "paczka"
		if seal:
			main.confirm("Złamać pieczęć paczki?\nZrobisz to tylko raz i zmieni to zakończenie.", "Łamię pieczęć",
				func(): _do(fight.use(die, uid, target)))
		else:
			_do(fight.use(die, uid, target))
	else:
		hint.text = BagView.describe(run, item)


func command(action: String) -> void:
	if busy:
		return
	if action == "bite":
		main.sfx.play("bark")
	_do(fight.dog(die, action, target))


func reroll_dice() -> void:
	if busy or not fight.reroll():
		return
	main.save()
	refresh()
	_roll_anim()


func undo_move() -> void:
	if busy or not fight.undo():
		return
	main.sfx.play("click")
	die = _first_die()
	main.save()
	refresh()


func end_turn() -> void:
	if busy or fight.s.result != "":
		return
	var events := fight.end_turn()
	die = -1
	await _do(events)
	if is_inside_tree() and fight and not run.r.fight.is_empty() and fight.s.result == "":
		_roll_anim()


func _roll_anim() -> void:
	main.sfx.play("roll")
	for child in dice_row.get_children():
		if child is Die and not child.used:
			child.roll(0.35 / main.speed)


# ---------- efekty ----------

func _do(events: Array) -> void:
	if events.is_empty() and fight.s.result == "":
		refresh()
		return
	busy = true
	main.save()
	for event in events:
		if not is_inside_tree():
			return
		await _play(event)
	busy = false
	if not is_inside_tree():
		return
	if fight.s.result != "":
		busy = true
		await main.wait(0.45)
		main.fight_over(fight.s.result == "won", fight.s.type, fight.s.total_hp)
		return
	refresh()


func _play(event: Dictionary) -> void:
	var who = event.get("who", "")
	var on = event.on
	var attacker: Control = actors.get(who)
	var victim: Control = actors.get(on)
	if victim == null:
		victim = actors.get("hero")
	if victim == null:
		return
	var type: String = event.type
	if attacker and attacker != victim:
		var home := attacker.position
		var step_ := Vector2(-55 if who is int else 55, 0)
		var lunge := create_tween()
		lunge.tween_property(attacker, "position", home + step_, 0.09 / main.speed).set_trans(Tween.TRANS_BACK)
		lunge.tween_property(attacker, "position", home, 0.14 / main.speed)
		await main.wait(0.09)
	var color := UI.PALE
	var heavy: bool = int(event.get("v", 0)) >= 14
	match type:
		"hit":
			color = Color("ffd35a")
			main.sfx.play("big" if heavy else ("hit" if int(event.v) > 0 else "block"))
		"hurt":
			color = Color("ff6a55")
			main.sfx.play("big" if heavy else ("hurt" if int(event.v) > 0 else "block"))
		"block":
			color = UI.BLUE
			main.sfx.play("block")
		"heal":
			color = UI.GREEN
			main.sfx.play("heal")
		"die":
			main.sfx.play("place")
		"seal":
			color = UI.GOLD
			main.sfx.play("big")
			main.flash(Color(1, 0.8, 0.4, 0.8))
		_:
			main.sfx.play("place")
	if type in ["hit", "hurt"] and int(event.get("v", 0)) > 0:
		victim.modulate = Color(3, 3, 3)
		var fade := create_tween()
		fade.tween_property(victim, "modulate", Color(1, 0.45, 0.4), 0.06 / main.speed)
		fade.tween_property(victim, "modulate", Color.WHITE, 0.2 / main.speed)
		var home := victim.position
		var knock := create_tween()
		knock.tween_property(victim, "position", home + Vector2(18 if type == "hit" else -18, 0), 0.05 / main.speed)
		knock.tween_property(victim, "position", home, 0.12 / main.speed)
		if heavy:
			main.shake(16.0)
	if event.get("kill", false):
		var fall := create_tween().set_parallel()
		fall.tween_property(victim, "modulate:a", 0.0, 0.4 / main.speed)
		fall.tween_property(victim, "position:y", victim.position.y + 60, 0.4 / main.speed)
	if event.text != "":
		var number := UI.label(event.text, 46 if heavy else 32, stage, color, false)
		number.position = victim.position + Vector2(victim.size.x * 0.1, victim.size.y * 0.25)
		number.z_index = 5
		var rise := create_tween().set_parallel()
		rise.tween_property(number, "position:y", number.position.y - 90, 0.6 / main.speed)
		rise.tween_property(number, "modulate:a", 0.0, 0.6 / main.speed).set_ease(Tween.EASE_IN)
		rise.chain().tween_callback(number.queue_free)
	_status()
	await main.wait(0.22 if type != "die" else 0.08)
