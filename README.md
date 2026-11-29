# Symulator Hodowli Kurczaków (Chicken Farm Simulator)

Gra 2D w przeglądarce (Godot 4.7.2). Grasz tu: https://sodorn.github.io/kury/

## Mapa repozytorium

| plik / katalog | co to jest |
|---|---|
| `PODRECZNIK_GRACZA.txt` | podręcznik dla gracza (generowany z danych gry) |
| `PODRECZNIK_ADMINA.md` | dla właściciela: ferma admina, Actions, wersje, serwer, kopie |
| `DOKUMENTACJA_TECHNICZNA.md` | dla programisty: budowa gry, mechaniki, każda liczba (generowana) |
| `ZADANIA.md` | kolejka zadań |
| `POMYSLY.md` | pomysły bez decyzji |
| `PROJECT_STATE.md` | stan projektu i zasady pracy (krótko) |
| `release_notes/` | co nowego w każdej wersji |
| `data/` | wszystkie liczby i teksty: balance.json, rozbudowy.json, czas.json, breeds.json, strings.csv |
| `core/` | logika bez grafiki (symulacja, zapis, model) |
| `services/` | autoloady: Game, Cloud, Events, Updater |
| `scenes/` | ferma i interfejs |
| `assets/` | grafiki SVG, czcionki |
| `tests/` | testy logiki i test dymny |
| `tools/` | generatory dokumentów i grafik, build, przywracanie fermy |
| `docs/supabase.sql` | definicja tabeli i polityk w bazie |
| `.github/workflows/` | automaty (wdrożenie, kopie, rozkazy, przywracanie) |

## Uruchomienie na PC

1. Godot 4.7.2 (standard) → **Import** → `project.godot` → **F5**.
2. Mysz działa w grze tak jak palec na telefonie.

## Testy

```
godot --headless --path . res://tests/tests.tscn        # logika i dane
godot --path . res://tests/smoke_ui.tscn -- <katalog>   # klikanie + zrzuty
```
