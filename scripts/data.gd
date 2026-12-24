## Cała zawartość gry: przedmioty, talizmany, wrogowie, ładunki, zdarzenia i listy.
class_name Data
extends RefCounted

## Wymagana kość.
const REQ_TEXT := {"any": "dowolna", "low": "1-3", "high": "4-6", "even": "parzysta", "odd": "nieparz.", "six": "tylko 6", "": "stały"}

## fx: [działanie, mnożnik kości, dodatek]. uses: ile razy na turę. per_fight: limit na walkę.
const ITEMS := {
	# broń
	"lom": {"name": "Łom kuriera", "icon": "weapon_0", "w": 1, "h": 2, "req": "any", "fx": [["dmg", 1, 2]], "tags": ["weapon"], "rarity": 0, "pool": false},
	"rura": {"name": "Rura z kolcami", "icon": "weapon_1", "w": 1, "h": 3, "req": "high", "fx": [["dmg", 2, 0], ["bleed", 0, 2]], "tags": ["weapon"], "rarity": 1},
	"siekiera": {"name": "Siekiera strażacka", "icon": "weapon_2", "w": 2, "h": 2, "req": "high", "fx": [["dmg", 3, 1]], "tags": ["weapon"], "rarity": 2},
	"tasak": {"name": "Tasak z resoru", "icon": "weapon_3", "w": 1, "h": 2, "req": "odd", "fx": [["dmg", 1, 1], ["bleed", 0, 4]], "tags": ["weapon"], "rarity": 1},
	"proca": {"name": "Proca", "icon": "slingshot", "w": 1, "h": 1, "req": "low", "fx": [["dmg", 0, 7]], "uses": 2, "tags": ["weapon"], "rarity": 0},
	"rewolwer": {"name": "Rewolwer", "icon": "revolver", "w": 2, "h": 1, "req": "six", "fx": [["dmg", 0, 24]], "per_fight": 2, "tags": ["weapon"], "rarity": 2, "locked": true},
	"drut": {"name": "Drut kolczasty", "icon": "wire", "w": 2, "h": 1, "req": "even", "fx": [["bleed", 1, 1]], "tags": ["weapon"], "rarity": 1},
	"flara": {"name": "Flara", "icon": "flare", "w": 1, "h": 1, "req": "any", "fx": [["aoe", 1, 5]], "per_fight": 1, "tags": ["tool"], "rarity": 1, "locked": true},
	"koktajl": {"name": "Koktajl", "icon": "@bomb", "w": 1, "h": 1, "req": "any", "fx": [["aoe", 2, 10]], "consume": true, "tags": ["tool"], "rarity": 1},
	# obrona
	"kurtka": {"name": "Kurtka kuriera", "icon": "jacket_0", "w": 2, "h": 2, "req": "any", "fx": [["block", 1, 1]], "tags": ["armor"], "rarity": 0, "pool": false},
	"tarcza": {"name": "Tarcza z blachy", "icon": "@guard", "w": 1, "h": 2, "req": "any", "fx": [["block", 1, 3]], "tags": ["armor"], "rarity": 0},
	"opony": {"name": "Kamizelka z opon", "icon": "jacket_1", "w": 2, "h": 2, "req": "low", "fx": [["block", 0, 9], ["thorns", 0, 4]], "tags": ["armor"], "rarity": 1},
	"plaszcz": {"name": "Płaszcz tramwajarza", "icon": "jacket_2", "w": 2, "h": 2, "req": "even", "fx": [["block", 1, 4], ["heal", 0, 3]], "tags": ["armor"], "rarity": 1},
	"pancerz": {"name": "Pancerz z blachy", "icon": "jacket_3", "w": 2, "h": 2, "req": "high", "fx": [["block", 2, 4]], "tags": ["armor"], "rarity": 2},
	# buty i narzędzia: zmieniają kości
	"glany": {"name": "Stare glany", "icon": "boots_0", "w": 1, "h": 1, "req": "low", "fx": [["plus", 0, 3]], "tags": ["tool"], "rarity": 0},
	"drwala": {"name": "Buty drwala", "icon": "boots_1", "w": 2, "h": 1, "req": "high", "fx": [["split", 0, 0]], "tags": ["tool"], "rarity": 1},
	"kalosze": {"name": "Kalosze z kevlarem", "icon": "boots_2", "w": 2, "h": 1, "req": "odd", "fx": [["block", 1, 0], ["reroll", 0, 1]], "tags": ["armor"], "rarity": 1},
	"trapery": {"name": "Trapery zwiadowcy", "icon": "boots_3", "w": 2, "h": 1, "req": "any", "fx": [["flip", 0, 0]], "tags": ["tool"], "rarity": 1},
	"latarka": {"name": "Latarka", "icon": "flashlight", "w": 1, "h": 1, "req": "any", "fx": [["plus", 0, 1]], "uses": 2, "tags": ["tool"], "rarity": 0},
	"termos": {"name": "Termos z kawą", "icon": "thermos", "w": 1, "h": 1, "req": "low", "fx": [["newdie", 1, 2]], "per_fight": 2, "tags": ["tool"], "rarity": 1},
	"bandaz": {"name": "Bandaże", "icon": "@bandage", "w": 1, "h": 1, "req": "any", "fx": [["heal", 1, 2]], "per_fight": 2, "tags": ["tool"], "rarity": 0},
	"gwizdek": {"name": "Gwizdek", "icon": "@whistle", "w": 1, "h": 1, "req": "any", "fx": [["dogdie", 1, 0]], "per_fight": 3, "tags": ["tool"], "rarity": 2, "locked": true},
	"rekawica": {"name": "Żelazna rękawica", "icon": "@fist", "w": 1, "h": 1, "req": "low", "fx": [["dmg", 1, 3], ["block", 1, 1]], "tags": ["weapon"], "rarity": 1},
	# stałe
	"oselka": {"name": "Osełka", "icon": "whetstone", "w": 1, "h": 1, "req": "", "passive": {"adj_weapon": 3}, "text": "Sąsiednia broń: +3", "rarity": 1},
	"pieczec": {"name": "Pieczęć poczty", "icon": "charm_0", "w": 1, "h": 1, "req": "", "passive": {"adj_all": 2}, "text": "Wszystko obok: +2", "rarity": 2},
	"kiel": {"name": "Kieł sfory", "icon": "charm_1", "w": 1, "h": 1, "req": "", "passive": {"dog": 3}, "text": "Burek: +3", "rarity": 1},
	"nakretka": {"name": "Nakrętka na sznurku", "icon": "charm_2", "w": 1, "h": 1, "req": "", "passive": {"reroll": 1}, "text": "+1 przerzut na turę", "rarity": 1},
	"zdjecie": {"name": "Zdjęcie bez twarzy", "icon": "charm_3", "w": 1, "h": 1, "req": "", "passive": {"six_aoe": 6}, "text": "Każda użyta 6: 6 obrażeń wszystkim", "rarity": 2, "locked": true},
	"konserwa": {"name": "Konserwa", "icon": "can", "w": 1, "h": 1, "req": "", "passive": {"after_heal": 5}, "text": "Po walce: +5 zdrowia", "rarity": 0},
	# ładunki
	"paczka": {"name": "Tykająca paczka", "icon": "package", "w": 1, "h": 1, "req": "six", "fx": [["aoe", 0, 30], ["heal", 0, 99]], "text": "Złam pieczęć: 30 obrażeń wszystkim i pełne zdrowie. Raz na zawsze.", "rarity": 2, "pool": false, "cargo": true},
	"leki": {"name": "Skrzynka leków", "icon": "medicine", "w": 2, "h": 2, "req": "", "text": "Ładunek. Kruchy: strata 12+ zdrowia w turze niszczy część.", "rarity": 0, "pool": false, "cargo": true},
	"listy": {"name": "Plik listów", "icon": "letters", "w": 2, "h": 1, "req": "", "text": "Ładunek. Mały i lekki.", "rarity": 0, "pool": false, "cargo": true},
	"czarna": {"name": "Czarna skrzynia", "icon": "crate", "w": 3, "h": 2, "req": "", "text": "Ładunek. Gorący: wrogowie mają o 15% więcej zdrowia.", "rarity": 0, "pool": false, "cargo": true},
}

const PRICES := [22, 36, 55]

## Zlecenia do wyboru na poczcie.
const CONTRACTS := {
	"leki": {"name": "Leki dla Młynów", "item": "leki", "pay": 45, "text": "Kruche. Uważaj na mocne ciosy."},
	"listy": {"name": "Listy zza rzeki", "item": "listy", "pay": 22, "text": "Zajmują mało miejsca."},
	"czarna": {"name": "Czarna skrzynia", "item": "czarna", "pay": 80, "text": "Wielka i pożądana. Wrogowie silniejsi."},
}

const TALISMANS := {
	"stempel": {"name": "Stempel mentorki", "text": "+1 kość w każdej turze", "icon": "items/charm_0", "rarity": 2},
	"obroza": {"name": "Psia obroża", "text": "Burek ma 2 kości", "icon": "skills/bite", "rarity": 2},
	"zebatka": {"name": "Zardzewiała zębatka", "text": "Każda użyta parzysta kość: +3 osłony", "icon": "items/charm_2"},
	"wstazka": {"name": "Czerwona wstążka", "text": "Każde krwawienie +2", "icon": "skills/bandage"},
	"mapa": {"name": "Mapa tuneli", "text": "+1 przerzut na turę", "icon": "items/letters"},
	"mleko": {"name": "Puszka mleka", "text": "+18 maks. zdrowia, obóz leczy 60%", "icon": "items/can"},
	"licznik": {"name": "Licznik Geigera", "text": "Pierwsza broń w turze: +5", "icon": "items/flashlight"},
	"olow": {"name": "Ołowiana kość", "text": "Nigdy nie wyrzucasz jedynek", "icon": "skills/fist"},
	"szew": {"name": "Podwójny szew", "text": "Połowa osłony zostaje na następną turę", "icon": "items/jacket_0"},
	"zeton": {"name": "Szczęśliwy żeton", "text": "Para w rzucie daje dodatkową kość", "icon": "ui/coin"},
	"kaptur": {"name": "Kaptur cienia", "text": "Na początku walki 10 osłony i +1 przerzut", "icon": "skills/shadow"},
}

## Ruchy wrogów powtarzają się w stałym cyklu, więc można się ich nauczyć.
const ENEMIES := {
	"rat": {"name": "Szczur", "art": "rat", "hp": 23, "tall": 190, "moves": [
		{"t": "atk", "n": 7}, {"t": "bleed", "n": 3}, {"t": "atk", "n": 9}, {"t": "lock", "n": 4}]},
	"dog": {"name": "Zdziczały pies", "art": "dog", "hp": 40, "tall": 220, "moves": [
		{"t": "atk", "n": 6, "x": 3}, {"t": "dog", "n": 9}, {"t": "atk", "n": 17}]},
	"looter": {"name": "Szabrownik", "art": "looter", "hp": 54, "tall": 330, "moves": [
		{"t": "atk", "n": 15}, {"t": "steal", "n": 11}, {"t": "atk", "n": 9, "block": 7}]},
	"sniper": {"name": "Kuszniczka", "art": "sniper", "hp": 43, "tall": 330, "moves": [
		{"t": "charge"}, {"t": "heavy", "n": 30}, {"t": "dog", "n": 11}]},
	"chief": {"name": "Herszt", "art": "looter", "hp": 89, "tall": 370, "tint": [1.25, 0.8, 0.7], "moves": [
		{"t": "buff", "n": 3}, {"t": "atk", "n": 17}, {"t": "lock", "n": 11}, {"t": "atk", "n": 11, "x": 2}]},
	"brute": {"name": "Król Złomu", "art": "brute", "hp": 148, "tall": 400, "tint": [1.35, 1.3, 1.25], "moves": [
		{"t": "block", "n": 12}, {"t": "atk", "n": 20}, {"t": "charge"}, {"t": "heavy", "n": 41}, {"t": "lock", "n": 9}]},
	"diver": {"name": "Nurek z Metra", "art": "diver", "hp": 182, "tall": 430, "tint": [1.2, 1.2, 1.15], "moves": [
		{"t": "atk", "n": 17}, {"t": "lock", "n": 7, "k": 2}, {"t": "summon", "n": 0}, {"t": "atk", "n": 11, "block": 10}, {"t": "charge"}, {"t": "heavy", "n": 39}]},
	"toll": {"name": "Poborca", "art": "boss", "hp": 230, "tall": 430, "moves": [
		{"t": "steal", "n": 19}, {"t": "atk", "n": 20}, {"t": "buff", "n": 2, "block": 12}, {"t": "atk", "n": 13, "x": 2}, {"t": "charge"}, {"t": "heavy", "n": 44}, {"t": "lock", "n": 11, "k": 2}]},
}

const DISTRICTS := [
	{"name": "Martwe Śródmieście", "art": ["city", "depot", "yard"], "hp": 1.0, "dmg": 1.0,
		"intro": "Pierwsza dzielnica. Na złomowisku rządzi ktoś, kto każe nazywać się Królem.",
		"fights": [["rat", "rat"], ["dog"], ["looter"], ["dog", "rat"], ["looter", "rat"]],
		"elites": [["chief"], ["looter", "dog"]], "boss": ["brute"]},
	{"name": "Zalane Metro", "art": ["tunnel", "tunnel", "forest"], "hp": 1.25, "dmg": 1.15,
		"intro": "Tunele. Woda po kolana i coś, co oddycha przez rurę.",
		"fights": [["sniper", "rat"], ["rat", "rat", "rat"], ["dog", "dog"], ["looter", "rat"], ["sniper", "dog"]],
		"elites": [["chief", "rat"], ["sniper", "looter"]], "boss": ["diver"]},
	{"name": "Droga na Młyny", "art": ["forest", "bridge", "bridge"], "hp": 1.5, "dmg": 1.3,
		"intro": "Ostatni odcinek. Na moście czeka Poborca.",
		"fights": [["looter", "sniper"], ["dog", "dog", "rat"], ["chief"], ["sniper", "sniper"], ["looter", "looter"]],
		"elites": [["chief", "sniper"], ["brute"]], "boss": ["toll"]},
]

## Zdarzenia. Opcja: "do" to lista skutków, "need" to koszt wymagany.
const EVENTS := {
	"ranny": {"art": "depot", "text": "Pod zawaloną belką leży stary szabrownik. Obok jego torba.", "options": [
		{"label": "Wyciągnij go (-8 zdrowia)", "do": [["hp", -8], ["talisman"]], "after": "Daje Ci coś, co trzymał na czarną godzinę."},
		{"label": "Zabierz torbę (+30 żetonów)", "do": [["tokens", 30], ["ticks", 2]], "after": "Jego krzyk niesie się daleko. Paczka tyka szybciej."}]},
	"studnia": {"art": "forest", "text": "Studnia w martwym lesie. Woda jest czarna, ale zimna.", "options": [
		{"label": "Napij się (+25 zdrowia, lub -10)", "do": [["gamble_hp", 25, -10]], "after": ""},
		{"label": "Napełnij bukłak (+8 zdrowia)", "do": [["hp", 8]], "after": "Ostrożność też gasi pragnienie."}]},
	"radio": {"art": "city", "text": "W kiosku trzeszczy radio. Kobiecy głos czyta liczby. Brzmi jak Twoja mentorka.", "options": [
		{"label": "Słuchaj do końca", "do": [["upgrade"], ["ticks", 1]], "after": "Liczby to instrukcja. Ulepszasz sprzęt tak, jak uczyła."},
		{"label": "Weź baterie (+18 żetonów)", "do": [["tokens", 18]], "after": "Głos cichnie w pół słowa."}]},
	"rodzina": {"art": "mill", "text": "Rodzina przy drodze. Dziecko ma gorączkę. Patrzą na Twój plecak.", "options": [
		{"label": "Oddaj część ładunku", "need": "cargo", "do": [["cargo", -1], ["maxhp", 12]], "after": "Matka szyje Ci podszewkę w kurtce. Czujesz się silniejszy."},
		{"label": "Daj im jedzenie (-10 zdrowia)", "do": [["hp", -10], ["tokens", 25]], "after": "Głodny, ale z zapłatą w kieszeni."},
		{"label": "Idź dalej", "do": [], "after": "Czujesz ich wzrok na plecach."}]},
	"handlarz": {"art": "bridge", "text": "Jednooki handlarz rozkłada koc. „Jedna rzecz. Płacisz krwią albo żetonami.”", "options": [
		{"label": "Zapłać krwią (-14 zdrowia)", "do": [["hp", -14], ["item", 2]], "after": "Owija Ci rękę brudną szmatą i podaje towar."},
		{"label": "Zapłać 30 żetonów", "need": 30, "do": [["tokens", -30], ["item", 2]], "after": "„Interes to interes.”"},
		{"label": "Odmów", "do": [], "after": "Zwija koc bez słowa."}]},
	"skrytka": {"art": "tunnel", "text": "Za obluzowaną cegłą jest skrytka kurierska. Ktoś zostawił na niej potykacz.", "options": [
		{"label": "Otwórz (łup, ale -9 zdrowia)", "do": [["hp", -9], ["item", 2], ["tokens", 15]], "after": "Sprężyna tnie Ci dłoń. Warto było."},
		{"label": "Zostaw", "do": [], "after": "Nie dziś."}]},
	"pies": {"art": "forest", "text": "Burek warczy i ciągnie Cię w bok. Coś wywęszył.", "options": [
		{"label": "Idź za nim", "do": [["fight_elite"]], "after": ""},
		{"label": "Zawołaj go (+6 zdrowia)", "do": [["hp", 6]], "after": "Siadacie na chwilę. Burek udaje, że nie jest obrażony."}]},
	"warsztat": {"art": "depot", "text": "Sprawny warsztat w wagonie tramwaju. Narzędzia jeszcze leżą.", "options": [
		{"label": "Ulepsz sprzęt", "do": [["upgrade"]], "after": "Metal znów trzyma krawędź."},
		{"label": "Rozbierz na części (+28 żetonów)", "do": [["tokens", 28]], "after": "Złom zawsze się sprzeda."}]},
	"kapliczka": {"art": "city", "text": "Kapliczka z listami, których nikt nie doręczył.", "options": [
		{"label": "Weź jeden list", "do": [["letter_tokens"]], "after": "W środku kilka żetonów i prośba: „Pamiętaj o nas”."},
		{"label": "Zostaw modlitwę (-12 żetonów)", "need": 12, "do": [["tokens", -12], ["hp", 22]], "after": "Dziwny spokój. Rany mniej bolą."}]},
	"posterunek": {"art": "bridge", "text": "Posterunek ludzi Poborcy. Jeden śpi przy skrzynce.", "options": [
		{"label": "Zakradnij się", "do": [["gamble_item"]], "after": ""},
		{"label": "Obejdź bokiem (-6 zdrowia)", "do": [["hp", -6]], "after": "Pokrzywy po pas."}]},
	"mgla": {"art": "forest", "text": "Mgła gęstnieje. W środku słyszysz własne kroki, tylko o pół sekundy za wcześnie.", "options": [
		{"label": "Idź w głąb", "do": [["talisman"], ["hp", -16]], "after": "Wracasz z czymś, czego nie pamiętasz, że brałeś."},
		{"label": "Zawróć", "do": [], "after": "Mgła wzdycha."}]},
	"naprawa": {"art": "mill", "text": "Cieśla oferuje nowe okucia do Twojej skrzyni z ładunkiem.", "options": [
		{"label": "Napraw ładunek (-20 żetonów)", "need": 20, "do": [["tokens", -20], ["cargo", 1]], "after": "Trzyma jak nowe."},
		{"label": "Zostań na zupie (+14 zdrowia)", "do": [["hp", 14]], "after": "Gorące. Pierwsze od dawna."}]},
}

## Listy mentorki: odsłaniają się z kolejnymi kursami.
const LETTERS := [
	"Jeśli to czytasz, paczka jest już Twoja. Nie otwieraj jej. Nie dlatego, że nie wolno. Dlatego, że jeszcze nie wiesz, o co ją zapytać.",
	"Król Złomu był kiedyś listonoszem. Przestał doręczać w dniu, w którym przeczytał cudzy list.",
	"W metrze nie ma powietrza od dwudziestu lat. Cokolwiek tam chodzi w hełmie, nie oddycha.",
	"Poborca pobiera opłatę nie dla siebie. Zapytaj, kto liczy jego żetony.",
	"Paczka tyka, bo czeka. Cisza zaczęła się, gdy ktoś przestał czekać na odpowiedź.",
	"Doręczyłeś. Adresatem byłeś Ty. Otwórz oczy, kurierze: Młyny to dopiero pierwszy przystanek.",
]

## Ulepszenia na poczcie, kupowane za znaczki zdobyte w kursach.
const UNLOCKS := {
	"hp": {"name": "Grubsza skóra", "text": "+12 maks. zdrowia na start", "cost": 25},
	"tokens": {"name": "Zaskórniaki", "text": "Start z 35 żetonami", "cost": 20},
	"rewolwer": {"name": "Rewolwer Hieronima", "text": "Rewolwer może wypaść jako łup", "cost": 30},
	"flara": {"name": "Skrzynka flar", "text": "Flara może wypaść jako łup", "cost": 25},
	"gwizdek": {"name": "Tresura", "text": "Gwizdek może wypaść jako łup", "cost": 35},
	"zdjecie": {"name": "Stare zdjęcie", "text": "Zdjęcie bez twarzy może wypaść", "cost": 45},
}


static func icon_path(name_: String) -> String:
	if name_.begins_with("@"):
		return "res://art/skills/%s.png" % name_.substr(1)
	return "res://art/items/%s.png" % name_
