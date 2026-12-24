# Ostatni kurier

Mroczny roguelite RPG 2D na Androida (Godot 4.4). Postapokaliptyczny kurier, pies Burek i tykająca paczka.

## Jak się gra
- Kurs to trzy dzielnice po rozgałęzionej mapie: walki, elity, zdarzenia, obozy, handlarze, bossowie.
- Walka na kościach: kładziesz kości na tym, co masz założone, Burek ma własną kość.
- Długa gra: 40 stref, 11 rzadkości sprzętu, poziomy i umiejętności, kuźnia, rozbudowa poczty, 40 listów.
- Ekwipunek: czapka, bluza, spodnie, buty, broń, amulet, gadżet oraz obroża i kamizelka Burka, z porównaniem statystyk.
- Po kursie zostają znaczki (ulepszenia) i listy mentorki.

## Dla programisty
- `scripts/data.gd` zawartość, `run.gd` stan kursu, `fight.gd` walka, `main.gd` i `fight_view.gd` ekrany.
- Testy: `godot --headless -s tests/game_test.gd`
- Balans: `godot --headless -s tests/balance.gd -- 300`

Grafiki wygenerowano AI (Figma), dźwięki zsyntetyzowano w kodzie. Czcionka: DejaVu Serif Bold (licencja DejaVu).
