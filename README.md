# Ostatni kurier

Mroczny roguelite RPG 2D na Androida (Godot 4.4). Postapokaliptyczny kurier, pies Burek i tykająca paczka.

## Jak się gra
- Kurs to trzy dzielnice po rozgałęzionej mapie: walki, elity, zdarzenia, obozy, handlarze, bossowie.
- Walka na kościach: wkładasz kości w przedmioty w plecaku, Burek ma własną kość.
- Plecak w kratkę: rzeczy zajmują miejsce i wzmacniają sąsiadów, ładunek też.
- Po kursie zostają znaczki (ulepszenia) i listy mentorki.

## Dla programisty
- `scripts/data.gd` zawartość, `run.gd` stan kursu, `fight.gd` walka, `main.gd` i `fight_view.gd` ekrany.
- Testy: `godot --headless -s tests/game_test.gd`
- Balans: `godot --headless -s tests/balance.gd -- 300`

Grafiki wygenerowano AI (Figma), dźwięki zsyntetyzowano w kodzie. Czcionka: DejaVu Serif Bold (licencja DejaVu).
