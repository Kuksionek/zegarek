## Cała zawartość gry: przedmioty, talizmany, wrogowie, ładunki, zdarzenia i listy.
class_name Data
extends RefCounted

## Wymagana kość.
const REQ_TEXT := {"any": "dowolna", "low": "1-3", "high": "4-6", "even": "parzysta", "odd": "nieparz.", "six": "tylko 6", "": "stały"}

## Miejsca na ekwipunek (w kolejności na ekranie).
const SLOTS := {
	"hat": "Czapka", "jacket": "Bluza", "pants": "Spodnie", "boots": "Buty",
	"weapon": "Broń", "amulet": "Amulet", "gadget": "Gadżet",
	"collar": "Obroża", "vest": "Kamizelka", "package": "Paczka",
}

## Kolory ramek według rzadkości.
const RARITY_NAMES := ["zwykła", "dobra", "rzadka"]

## fx: [działanie, mnożnik kości, dodatek]. passive: działa, gdy przedmiot jest założony.
## uses: ile razy na turę. per_fight: limit na walkę.
const ITEMS := {
	# broń
	"lom": {"name": "Łom kuriera", "slot": "weapon", "icon": "weapon_0", "req": "any", "fx": [["dmg", 1, 3]], "uses": 2, "tags": ["weapon"], "rarity": 0, "pool": false},
	"tasak": {"name": "Tasak z resoru", "slot": "weapon", "icon": "weapon_3", "req": "odd", "fx": [["dmg", 2, 2], ["bleed", 0, 4]], "uses": 2, "tags": ["weapon"], "rarity": 1},
	"rura": {"name": "Rura z kolcami", "slot": "weapon", "icon": "weapon_1", "req": "high", "fx": [["dmg", 2, 2], ["bleed", 0, 2]], "uses": 2, "tags": ["weapon"], "rarity": 1},
	"drut": {"name": "Drut kolczasty", "slot": "weapon", "icon": "wire", "req": "even", "fx": [["dmg", 1, 2], ["bleed", 1, 1]], "uses": 2, "tags": ["weapon"], "rarity": 1},
	"rekawica": {"name": "Żelazna rękawica", "slot": "weapon", "icon": "@fist", "req": "low", "fx": [["dmg", 2, 4], ["block", 1, 1]], "uses": 2, "tags": ["weapon"], "rarity": 1},
	"siekiera": {"name": "Siekiera strażacka", "slot": "weapon", "icon": "weapon_2", "req": "high", "fx": [["dmg", 3, 2]], "uses": 2, "tags": ["weapon"], "rarity": 2},
	"rewolwer": {"name": "Rewolwer", "slot": "weapon", "icon": "revolver", "req": "any", "fx": [["dmg", 2, 8]], "uses": 2, "tags": ["weapon"], "rarity": 2},
	# bluzy
	"kurtka": {"name": "Kurtka kuriera", "slot": "jacket", "icon": "jacket_0", "req": "any", "fx": [["block", 1, 2]], "rarity": 0, "pool": false},
	"opony": {"name": "Bluza z opon", "slot": "jacket", "icon": "jacket_1", "req": "low", "fx": [["block", 0, 10], ["thorns", 0, 4]], "passive": {"hp": 6}, "rarity": 1},
	"plaszcz": {"name": "Płaszcz tramwajarza", "slot": "jacket", "icon": "jacket_2", "req": "even", "fx": [["block", 1, 5], ["heal", 0, 3]], "passive": {"hp": 4}, "rarity": 1},
	"pancerz": {"name": "Pancerz z blachy", "slot": "jacket", "icon": "jacket_3", "req": "high", "fx": [["block", 2, 5]], "passive": {"hp": 10}, "rarity": 2},
	# czapki
	"czapka": {"name": "Wełniana czapka", "slot": "hat", "icon": "hat_0", "req": "", "passive": {"hp": 4}, "rarity": 0},
	"kask": {"name": "Kask górnika", "slot": "hat", "icon": "hat_1", "req": "", "passive": {"hp": 8, "turn_block": 2}, "rarity": 1},
	"maska": {"name": "Maska gazowa", "slot": "hat", "icon": "hat_2", "req": "", "passive": {"hp": 6, "bleed_resist": 3}, "rarity": 1},
	"pilotka": {"name": "Pilotka z goglami", "slot": "hat", "icon": "hat_3", "req": "", "passive": {"hp": 6, "reroll": 1}, "rarity": 2},
	# spodnie
	"bojowki": {"name": "Łatane bojówki", "slot": "pants", "icon": "pants_0", "req": "", "passive": {"hp": 6}, "rarity": 0},
	"skorzane": {"name": "Skórzane spodnie", "slot": "pants", "icon": "pants_1", "req": "", "passive": {"hp": 8, "thorns": 3}, "rarity": 1},
	"watowane": {"name": "Watowane portki", "slot": "pants", "icon": "pants_2", "req": "", "passive": {"hp": 16}, "rarity": 1},
	"ochraniacze": {"name": "Spodnie z blachami", "slot": "pants", "icon": "pants_3", "req": "", "passive": {"hp": 10, "turn_block": 4}, "rarity": 2},
	# buty: zmieniają kości
	"glany": {"name": "Stare glany", "slot": "boots", "icon": "boots_0", "req": "low", "fx": [["plus", 0, 3]], "rarity": 0},
	"drwala": {"name": "Buty drwala", "slot": "boots", "icon": "boots_1", "req": "high", "fx": [["split", 0, 0]], "passive": {"hp": 4}, "rarity": 1},
	"kalosze": {"name": "Kalosze z kevlarem", "slot": "boots", "icon": "boots_2", "req": "odd", "fx": [["block", 1, 1], ["reroll", 0, 1]], "passive": {"hp": 4}, "rarity": 1},
	"trapery": {"name": "Trapery zwiadowcy", "slot": "boots", "icon": "boots_3", "req": "any", "fx": [["flip", 0, 0]], "passive": {"hp": 6}, "rarity": 2},
	# gadżety
	"proca": {"name": "Proca", "slot": "gadget", "icon": "slingshot", "req": "low", "fx": [["dmg", 0, 7]], "uses": 2, "rarity": 0},
	"bandaz": {"name": "Bandaże", "slot": "gadget", "icon": "@bandage", "req": "any", "fx": [["heal", 1, 2]], "per_fight": 3, "rarity": 0},
	"tarcza": {"name": "Tarcza z blachy", "slot": "gadget", "icon": "@guard", "req": "any", "fx": [["block", 1, 3]], "rarity": 0},
	"latarka": {"name": "Latarka", "slot": "gadget", "icon": "flashlight", "req": "any", "fx": [["plus", 0, 1]], "uses": 2, "rarity": 0},
	"termos": {"name": "Termos z kawą", "slot": "gadget", "icon": "thermos", "req": "low", "fx": [["newdie", 1, 2]], "per_fight": 3, "rarity": 1},
	"koktajl": {"name": "Koktajl", "slot": "gadget", "icon": "@bomb", "req": "any", "fx": [["aoe", 2, 10]], "per_fight": 1, "rarity": 1},
	"flara": {"name": "Flara", "slot": "gadget", "icon": "flare", "req": "any", "fx": [["aoe", 1, 6]], "per_fight": 2, "rarity": 1},
	"gwizdek": {"name": "Gwizdek", "slot": "gadget", "icon": "@whistle", "req": "any", "fx": [["dogdie", 1, 0]], "per_fight": 3, "rarity": 2},
	# amulety
	"konserwa": {"name": "Konserwa", "slot": "amulet", "icon": "can", "req": "", "passive": {"after_heal": 5}, "rarity": 0},
	"nakretka": {"name": "Nakrętka na sznurku", "slot": "amulet", "icon": "charm_2", "req": "", "passive": {"reroll": 1}, "rarity": 1},
	"oselka": {"name": "Osełka", "slot": "amulet", "icon": "whetstone", "req": "", "passive": {"weapon": 4}, "rarity": 1},
	"kiel": {"name": "Kieł sfory", "slot": "amulet", "icon": "charm_1", "req": "", "passive": {"dog": 4}, "rarity": 1},
	"pieczec": {"name": "Pieczęć poczty", "slot": "amulet", "icon": "charm_0", "req": "", "passive": {"all": 3}, "rarity": 2},
	"zdjecie": {"name": "Zdjęcie bez twarzy", "slot": "amulet", "icon": "charm_3", "req": "", "passive": {"six_aoe": 8}, "rarity": 2},
	# Burek: obroże
	"obroza_skora": {"name": "Skórzana obroża", "slot": "collar", "icon": "collar_0", "req": "", "passive": {"dog": 1}, "rarity": 0},
	"kolce": {"name": "Obroża z kolcami", "slot": "collar", "icon": "collar_1", "req": "", "passive": {"dog": 4}, "rarity": 1},
	"chusta": {"name": "Żółta chusta", "slot": "collar", "icon": "collar_2", "req": "", "passive": {"dog": 2, "after_heal": 4}, "rarity": 1},
	"lancuch": {"name": "Łańcuch z kością", "slot": "collar", "icon": "collar_3", "req": "", "passive": {"dog": 7}, "rarity": 2},
	# Burek: kamizelki
	"szelki": {"name": "Stare szelki", "slot": "vest", "icon": "vest_0", "req": "", "passive": {"hp": 3}, "rarity": 0},
	"opony_psa": {"name": "Pies w oponach", "slot": "vest", "icon": "vest_1", "req": "", "passive": {"turn_block": 3}, "rarity": 1},
	"sakwy": {"name": "Sakwy kurierskie", "slot": "vest", "icon": "vest_2", "req": "", "passive": {"reroll": 1, "hp": 3}, "rarity": 1},
	"blachy_psa": {"name": "Blaszany pancerz", "slot": "vest", "icon": "vest_3", "req": "", "passive": {"dog_safe": 1, "turn_block": 3}, "rarity": 2},
	# ładunki
	"paczka": {"name": "Tykająca paczka", "slot": "package", "icon": "package", "req": "six", "fx": [["aoe", 0, 30], ["heal", 0, 99]], "text": "Złam pieczęć: 30 obrażeń wszystkim i pełne zdrowie. Raz na zawsze.", "rarity": 2, "pool": false, "cargo": true},
	"leki": {"name": "Skrzynka leków", "icon": "medicine", "rarity": 0, "pool": false, "cargo": true},
	"listy": {"name": "Plik listów", "icon": "letters", "rarity": 0, "pool": false, "cargo": true},
	"czarna": {"name": "Czarna skrzynia", "icon": "crate", "rarity": 0, "pool": false, "cargo": true},
}

const PRICES := [22, 36, 55]

## Zlecenia do wyboru na poczcie.
const CONTRACTS := {
	"leki": {"name": "Leki dla Młynów", "item": "leki", "pay": 45, "text": "Kruche. Stracisz 12+ zdrowia w turze, stłuczesz część."},
	"listy": {"name": "Listy zza rzeki", "item": "listy", "pay": 22, "text": "Zwykłe zlecenie, bez niespodzianek."},
	"czarna": {"name": "Czarna skrzynia", "item": "czarna", "pay": 80, "text": "Wielka i pożądana. Wrogowie mają 15% więcej zdrowia."},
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
	"rat": {"name": "Szczur", "art": "rat", "hp": 30, "tall": 190, "moves": [
		{"t": "atk", "n": 8}, {"t": "bleed", "n": 3}, {"t": "atk", "n": 11}, {"t": "lock", "n": 5}]},
	"dog": {"name": "Zdziczały pies", "art": "dog", "hp": 52, "tall": 220, "moves": [
		{"t": "atk", "n": 7, "x": 3}, {"t": "dog", "n": 11}, {"t": "atk", "n": 20}]},
	"looter": {"name": "Szabrownik", "art": "looter", "hp": 70, "tall": 330, "moves": [
		{"t": "atk", "n": 18}, {"t": "steal", "n": 13}, {"t": "atk", "n": 11, "block": 7}]},
	"sniper": {"name": "Kuszniczka", "art": "sniper", "hp": 56, "tall": 330, "moves": [
		{"t": "charge"}, {"t": "heavy", "n": 36}, {"t": "dog", "n": 13}]},
	"chief": {"name": "Herszt", "art": "looter", "hp": 116, "tall": 370, "tint": [1.25, 0.8, 0.7], "moves": [
		{"t": "buff", "n": 3}, {"t": "atk", "n": 20}, {"t": "lock", "n": 13}, {"t": "atk", "n": 13, "x": 2}]},
	"brute": {"name": "Król Złomu", "art": "brute", "hp": 192, "tall": 400, "tint": [1.35, 1.3, 1.25], "moves": [
		{"t": "block", "n": 12}, {"t": "atk", "n": 24}, {"t": "charge"}, {"t": "heavy", "n": 49}, {"t": "lock", "n": 11}]},
	"diver": {"name": "Nurek z Metra", "art": "diver", "hp": 237, "tall": 430, "tint": [1.2, 1.2, 1.15], "moves": [
		{"t": "atk", "n": 20}, {"t": "lock", "n": 8, "k": 2}, {"t": "summon", "n": 0}, {"t": "atk", "n": 13, "block": 10}, {"t": "charge"}, {"t": "heavy", "n": 46}]},
	"toll": {"name": "Poborca", "art": "boss", "hp": 299, "tall": 430, "moves": [
		{"t": "steal", "n": 23}, {"t": "atk", "n": 24}, {"t": "buff", "n": 2, "block": 12}, {"t": "atk", "n": 15, "x": 2}, {"t": "charge"}, {"t": "heavy", "n": 52}, {"t": "lock", "n": 13, "k": 2}]},
}

const DISTRICTS := [
	{"name": "Martwe Śródmieście", "art": ["city", "depot", "yard"], "hp": 1.0, "dmg": 1.0,
		"intro": "Pierwsza dzielnica. Na złomowisku rządzi ktoś, kto każe nazywać się Królem.",
		"fights": [["rat", "rat"], ["dog"], ["looter"], ["dog", "rat"], ["looter", "rat"]],
		"elites": [["chief"], ["looter", "dog"]], "boss": ["brute"]},
	{"name": "Zalane Metro", "art": ["tunnel", "tunnel", "forest"], "hp": 1.3, "dmg": 1.2,
		"intro": "Tunele. Woda po kolana i coś, co oddycha przez rurę.",
		"fights": [["sniper", "rat"], ["rat", "rat", "rat"], ["dog", "dog"], ["looter", "rat"], ["sniper", "dog"]],
		"elites": [["chief", "rat"], ["sniper", "looter"]], "boss": ["diver"]},
	{"name": "Droga na Młyny", "art": ["forest", "bridge", "bridge"], "hp": 1.7, "dmg": 1.5,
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
	"rodzina": {"art": "mill", "text": "Rodzina przy drodze. Dziecko ma gorączkę. Patrzą na Twoją torbę.", "options": [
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
## Rzadkości przedmiotów: nazwa, kolor, mnożnik działania.
const TIERS := [
	{"name": "Pospolity", "color": Color("8a8a78"), "mult": 1.0},
	{"name": "Zwykły", "color": Color("b9b29a"), "mult": 1.15},
	{"name": "Rzadki", "color": Color("6f9a4c"), "mult": 1.32},
	{"name": "Epicki", "color": Color("8b6fa8"), "mult": 1.52},
	{"name": "Legendarny", "color": Color("e0a23c"), "mult": 1.75},
	{"name": "Mityczny", "color": Color("c4503c"), "mult": 2.0},
	{"name": "Starożytny", "color": Color("4f9a94"), "mult": 2.3},
	{"name": "Przeklęty", "color": Color("8c2f45"), "mult": 2.65},
	{"name": "Widmowy", "color": Color("a9c8cc"), "mult": 3.05},
	{"name": "Niebiański", "color": Color("f0dc8c"), "mult": 3.5},
	{"name": "Kurierski", "color": Color("fff4d8"), "mult": 4.0},
]

## Losowe premie: nazwa w statystykach i wartość dla Pospolitego.
const AFFIXES := {"hp": 5.0, "turn_block": 0.8, "thorns": 1.0, "dog": 1.0, "after_heal": 1.5, "weapon": 0.8, "bleed_resist": 0.8}

## Umiejętności: po awansie wybierasz jedną z trzech.
const SKILLS := {
	"skora": {"name": "Twarda skóra", "text": "+8 maks. zdrowia", "passive": {"hp": 8}, "max": 20, "icon": "guard"},
	"reka": {"name": "Ciężka ręka", "text": "Broń mocniejsza o 1", "passive": {"weapon": 1}, "max": 15, "icon": "strike"},
	"unik": {"name": "Unik", "text": "+1 osłony co turę", "passive": {"turn_block": 1}, "max": 15, "icon": "shadow"},
	"tresura": {"name": "Tresura", "text": "Burek mocniejszy o 2", "passive": {"dog": 2}, "max": 12, "icon": "bite"},
	"kolce": {"name": "Zadziorność", "text": "Oddajesz 1 obrażenie więcej", "passive": {"thorns": 1}, "max": 10, "icon": "fist"},
	"zaradny": {"name": "Zaradność", "text": "+3 zdrowia po każdej walce", "passive": {"after_heal": 3}, "max": 10, "icon": "bandage"},
	"instynkt": {"name": "Instynkt", "text": "Każda użyta 6 rani wszystkich o 3 więcej", "passive": {"six_aoe": 3}, "max": 8, "icon": "bomb"},
	"szczescie": {"name": "Nos do łupów", "text": "Częściej lepsze rzeczy", "passive": {"luck": 1}, "max": 8, "icon": "whistle"},
	"refleks": {"name": "Refleks", "text": "+1 przerzut na turę", "passive": {"reroll": 1}, "max": 2, "icon": "smash"},
}

## Budynki na poczcie, kupowane za znaczki.
const BUILDINGS := {
	"warsztat": {"name": "Warsztat", "text": "Sprzęt można ulepszać o 5 poziomów wyżej", "max": 5, "cost": 60},
	"kuznia": {"name": "Kuźnia", "text": "Łączy rzeczy w 2 rzadkości wyższe", "max": 4, "cost": 90},
	"buda": {"name": "Buda Burka", "text": "Burek mocniejszy o 2", "max": 10, "cost": 50},
	"lazaret": {"name": "Lazaret", "text": "+10 maks. zdrowia", "max": 15, "cost": 45},
	"magazyn": {"name": "Magazyn", "text": "+30 miejsc na sprzęt", "max": 4, "cost": 50},
	"zwiad": {"name": "Zwiadowcy", "text": "Częściej lepsze rzeczy", "max": 5, "cost": 100},
}

const MAX_ZONE := 40

## Listy mentorki: jeden za każdą pierwszą wygraną w nowej strefie.
const LETTERS := [
	"Jeśli to czytasz, paczka jest już Twoja. Nie otwieraj jej. Nie dlatego, że nie wolno. Dlatego, że jeszcze nie wiesz, o co ją zapytać.",
	"Doszedłeś do Młynów i wróciłeś. Adres na paczce się zmienił. To normalne. Będzie się zmieniał.",
	"Król Złomu był kiedyś listonoszem. Przestał doręczać w dniu, w którym przeczytał cudzy list.",
	"Burek nie jest Twoim psem. Sam Cię wybrał. Zapytaj kiedyś, kogo wybrał przed Tobą.",
	"W metrze nie ma powietrza od dwudziestu lat. Cokolwiek tam chodzi w hełmie, nie oddycha.",
	"Nurek szuka torby, którą zgubił w dniu Ciszy. Nie pomagaj mu jej znaleźć.",
	"Poborca pobiera opłatę nie dla siebie. Zapytaj, kto liczy jego żetony.",
	"Liczby w radiu to nie szyfr. To godziny. Ktoś czyta, o której kto przestał czekać.",
	"Hieronim wie więcej, niż mówi. Kiedy pyta o drogę, sprawdza, czy to nadal Ty.",
	"Byłam w strefie dziesiątej. Mgła ma tam zapach mokrego papieru.",
	"Paczka tyka, bo czeka. Cisza zaczęła się, gdy ktoś przestał czekać na odpowiedź.",
	"Znalazłam swój własny stempel na liście sprzed Ciszy. Nie pamiętam, żebym go wysyłała.",
	"Królów Złomu było już czterech. Każdy nosił tę samą torbę.",
	"Jeśli usłyszysz za sobą kroki o pół sekundy za wcześnie, zwolnij. To Twoje.",
	"Sprzęt, który znajdujesz, ktoś zostawił dla kuriera. Dla konkretnego. Dla Ciebie.",
	"Za Młynami jest druga poczta. Wygląda jak nasza. Nie wchodź bez zaproszenia.",
	"Nie ufaj listom bez daty. Ten ją ma. Spójrz na dół i policz lata.",
	"Poborca kiedyś zapłacił za mnie. Wciąż mu jestem winna.",
	"Strefa dwudziesta. Ptaki siedzą na drutach i żaden nie śpiewa.",
	"Burek pamięta zapach nadawcy. Gdy go poczuje, przestanie warczeć.",
	"Cisza nie jest brakiem dźwięku. Jest brakiem odpowiedzi.",
	"Otworzyłam raz paczkę. Dlatego teraz Ty ją niesiesz.",
	"Adresatem nie jest człowiek. Jest nim chwila, w której wszystko stanęło.",
	"Jeżeli doszedłeś aż tutaj, umiesz już więcej niż ja. Nie zatrzymuj się.",
	"Trzydzieści stref. Zostało dziesięć listów. Potem przestanę pisać, bo dogonisz mnie.",
	"Widzę Twoje światło z drugiej strony rzeki.",
	"Tu nikt się nie starzeje. To nie jest dobra wiadomość.",
	"Zabierz Burka. Nie pozwól mu zostać, choćby chciał.",
	"Twoja kurtka była moja. Łaty też.",
	"Każde doręczenie cofa Ciszę o jeden oddech.",
	"Słyszysz? Ktoś w radiu powiedział Twoje imię normalnym głosem.",
	"Nie bój się mocniejszych. Oni też się boją, że to już koniec.",
	"Przygotuj odpowiedź. Krótką. Będziesz miał jeden oddech.",
	"Paczka przestała tykać u mnie dwa razy. Za trzecim nie ruszy.",
	"Młyny się kręcą. Pierwszy raz od sześćdziesięciu lat.",
	"Czekam przy drzwiach bez klamki.",
	"Zostały cztery strefy. Zjedz coś ciepłego.",
	"Jeśli zawrócisz, nie będę miała żalu.",
	"Nie zawrócisz. Znam Cię. Sama Cię uczyłam.",
	"Doręczone. Odpowiedź brzmiała: jestem. Cisza się skończyła. Teraz trzeba powiedzieć to wszystkim, a to już zupełnie nowy kurs.",
]

static func icon_path(name_: String) -> String:
	if name_.begins_with("@"):
		return "res://art/skills/%s.png" % name_.substr(1)
	return "res://art/items/%s.png" % name_
