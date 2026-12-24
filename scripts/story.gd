## Rozdział 1: miejsca na mapie, wydarzenia i wybory.
class_name Story
extends RefCounted

## pos: położenie na mapie (ułamek szerokości i wysokości obrazu).
const PLACES := {
	"post": {"name": "Poczta", "pos": Vector2(0.60, 0.79), "art": "post", "links": ["depot", "tunnel"]},
	"depot": {"name": "Zajezdnia", "pos": Vector2(0.19, 0.57), "art": "depot", "links": ["post", "forest"]},
	"tunnel": {"name": "Metro", "pos": Vector2(0.81, 0.58), "art": "tunnel", "links": ["post", "bridge"]},
	"forest": {"name": "Martwy las", "pos": Vector2(0.22, 0.21), "art": "forest", "links": ["depot", "bridge"]},
	"bridge": {"name": "Most", "pos": Vector2(0.52, 0.36), "art": "bridge", "links": ["tunnel", "forest", "mill"]},
	"mill": {"name": "Młyny", "pos": Vector2(0.67, 0.11), "art": "mill", "links": ["bridge"]},
}
const TOLL := 90


static func goal(game: Game) -> String:
	if game.flags.has("delivered"):
		return "Rozdział 1 ukończony. Przeszukuj miejsca i rośnij w siłę."
	if "bridge" in game.cleared:
		return "Droga wolna. Zanieś leki do Młynów."
	return "Zanieś leki do Młynów. Most trzyma Poborca."


static func can_go(game: Game, place: String) -> bool:
	if not place in PLACES[game.location].links:
		return false
	return place != "mill" or "bridge" in game.cleared


static func _choice(id: String, label: String, enabled := true) -> Dictionary:
	return {"id": id, "label": label, "enabled": enabled}


## Co czeka w miejscu, w którym stoi kurier.
static func event(game: Game) -> Dictionary:
	var place := game.location
	var done := place in game.cleared
	var text := ""
	var choices: Array = []
	match place:
		"post":
			text = "Stary Hieronim pilnuje sortowni. „Leki muszą dotrzeć do Młynów. A tej tykającej paczki po mentorce nie otwieraj.”"
			choices = [_choice("rest", "Odpocznij (pełne zdrowie)", game.hp < game.max_hp())]
		"depot":
			if not game.flags.has("depot"):
				text = "Pod zawaloną belką leży stary szabrownik. „Pomóż... znam Poborcę.” Obok leży jego pełna torba."
				choices = [_choice("help", "Pomóż mu (1 opatrunek)", game.bandages > 0),
					_choice("rob", "Zabierz torbę i odejdź")]
			else:
				text = "Między wrakami tramwajów ktoś się kręci."
				choices = [_choice("fight", "Przeszukaj zajezdnię (walka)")]
		"tunnel":
			text = "Czarna woda, przewrócony wagon i piski w ciemności."
			choices = [_choice("fight", "Zejdź do środka (walka)")]
			if not done:
				text += " W wagonie coś błyszczy."
		"forest":
			text = "Między martwymi drzewami błyska szkiełko lunety."
			choices = [_choice("fight", "Zapoluj na kusznika (walka)")]
		"bridge":
			if done:
				text = "Barykada Poborcy stoi pusta."
			else:
				text = "Poborca zagradza most. „Każda przesyłka płaci. Albo żetonami, albo krwią.”"
				choices = [_choice("fight", "Walcz z Poborcą"),
					_choice("pay", "Zapłać %d żetonów" % TOLL, game.tokens >= TOLL)]
				if game.flags.get("depot") == "help":
					text += "\nZnasz jego słaby punkt od rannego z zajezdni."
		"mill":
			if game.flags.has("delivered"):
				text = "Młyny żyją. Kobieta z lampą kiwa Ci głową."
			else:
				text = "Kobieta z lampą czeka na ganku. „Mamy dwunastu chorych. Zapłacić możemy niewiele.”"
				choices = [_choice("give", "Oddaj leki za darmo"), _choice("sell", "Zażądaj zapłaty")]
	return {"title": PLACES[place].name, "art": PLACES[place].art, "text": text, "choices": choices}


## Skutek wyboru: {text} albo {fight: [wrogowie], weakened}.
static func choose(game: Game, id: String) -> Dictionary:
	match [game.location, id]:
		["post", "rest"]:
			game.hp = game.max_hp()
			return {"text": "Zupa i suchy kąt. Zdrowie odzyskane."}
		["depot", "help"]:
			game.bandages -= 1
			game.flags["depot"] = "help"
			game.add_xp(40)
			return {"text": "„Poborca ma dziurę w pancerzu pod lewą pachą.” Będzie o 30% słabszy.\n+40 PD"}
		["depot", "rob"]:
			game.flags["depot"] = "rob"
			game.tokens += 35
			game.bombs += 1
			return {"text": "W torbie: 35 żetonów i butelka. Stary przeklina Cię, gdy odchodzisz."}
		["depot", "fight"]:
			return {"fight": ["dog", "looter"] if game.level < 4 else ["brute"]}
		["tunnel", "fight"]:
			return {"fight": ["rat", "rat"] if not "tunnel" in game.cleared else ["rat", "rat", "rat"]}
		["forest", "fight"]:
			return {"fight": ["dog", "sniper"]}
		["bridge", "fight"]:
			var helped: bool = game.flags.get("depot") == "help"
			return {"fight": ["boss"], "weakened": helped}
		["bridge", "pay"]:
			game.tokens -= TOLL
			game.cleared.append("bridge")
			return {"text": "Poborca przelicza żetony i odsuwa wrak. Droga wolna."}
		["mill", "give"]:
			game.flags["delivered"] = "give"
			game.add_xp(120)
			game.bandages += 4
			return {"text": "Pakują Ci bandaże na drogę. „Twoja mentorka też nie brała zapłaty.”\nPaczka w plecaku zaczyna tykać głośniej.\n\nKONIEC ROZDZIAŁU 1\n+120 PD, +4 opatrunki"}
		["mill", "sell"]:
			game.flags["delivered"] = "sell"
			game.add_xp(60)
			game.tokens += 150
			return {"text": "Liczą żetony w milczeniu. Nikt Cię nie odprowadza.\nPaczka w plecaku zaczyna tykać głośniej.\n\nKONIEC ROZDZIAŁU 1\n+60 PD, +150 żetonów"}
	return {"text": ""}


## Nagroda lub kara po walce.
static func after_fight(game: Game, combat: Combat) -> String:
	if not combat.won():
		var lost := int(game.tokens * 0.2)
		game.tokens -= lost
		game.location = "post"
		game.hp = game.max_hp()
		return "Burek dowlókł Cię na pocztę.\nZgubione żetony: %d" % lost
	var xp := 0
	var money := 0
	for enemy in combat.enemies:
		xp += int(enemy.max * 0.5)
		money += int(enemy.max * 0.3)
	var first := not game.location in game.cleared
	var lines: Array = ["+%d żetonów, +%d PD" % [money, xp]]
	game.tokens += money
	if first:
		game.cleared.append(game.location)
		lines.append(game.loot())
	elif game.rng.randf() < 0.3:
		lines.append(game.loot())
	if game.add_xp(xp):
		lines.append("AWANS! Poziom %d, nowy punkt talentu." % game.level)
	return "\n".join(lines)
