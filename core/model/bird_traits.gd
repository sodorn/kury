class_name BirdTraits
extends RefCounted
## 15.0.0 (KW1, wlasciciel 13.12): cechy ptaka - [sila, uroda, odpornosc],
## poziomy 1-20 (15.3.1 KR4; wczesniej 1-10). Liczby z balance.json "traits". Czyste funkcje, bez stanu.

const STRENGTH := 0
const BEAUTY := 1
const RESISTANCE := 2
const COUNT := 3


static func cfg() -> Dictionary:
	return GameData.balance().get("traits", {})


static func level_min() -> int:
	return int(cfg().get("level_min", 1))


static func level_max() -> int:
	return int(cfg().get("level_max", 10))


## Kupiony ptak albo ptak ze starego zapisu: kazda cecha losowo start_min..start_max.
static func roll_start() -> Array:
	var low := int(cfg().get("start_min", 1))
	var high := maxi(low, int(cfg().get("start_max", 3)))
	return [randi_range(low, high), randi_range(low, high), randi_range(low, high)]


## 15.2.2 (wlasciciel 17.12) + 15.3.0 (wlasciciel 21.12): pisklę z pary -
## kazda cecha osobno, losowana przy WYKLUCIU od pary wybranej w tej chwili.
## Rowno prawdopodobna liczba calkowita z przedzialu:
##   od: srednia rodzicow - 1 (w gore do calej),
##   do: srednia + 1 (w dol do calej), ALE najwyzej slabszy rodzic + 1 -
##       skok tylko o jeden poziom: zeby dostac 6, OBOJE rodzice musza miec 5+.
##   4 + 4 -> 3, 4, 5 (po 1/3);  4 + 3 -> 3, 4 (po 1/2);
##   5 + 3 -> 3, 4 (po 1/2);     6 + 4 -> 4, 5 (po 1/2).
## Wynik w granicach level_min..level_max.
static func inherit(father: Array, mother: Array) -> Array:
	var out := []
	for i in COUNT:
		var a := int(father[i]) if i < father.size() else 1
		var b := int(mother[i]) if i < mother.size() else 1
		out.append(roll_child(a, b))
	return out


## Mozliwe wyniki jednej cechy dla rodzicow a i b (bez wag).
static func outcomes(a: int, b: int) -> Array:
	var hi := mini(floori((a + b) / 2.0 + 1.0), mini(a, b) + 1)
	var lo := mini(ceili((a + b) / 2.0 - 1.0), hi)
	var out := []
	for v in range(lo, hi + 1):
		out.append(clampi(v, level_min(), level_max()))
	return out


## 15.3.1 (KR4, wlasciciel 22.12): szansa na poziom WYZSZY niz slabszy
## rodzic (m + 1) maleje rowno: 1+1 -> up_chance_max (1/3), 19+19 ->
## up_chance_min (2%). Nizszy (m - 1): down_chance (1/3), gdy mozliwy.
## Reszta - taki sam jak slabszy rodzic.
static func up_chance(weaker: int) -> float:
	var top := maxi(2, level_max() - 1)
	var hi := float(cfg().get("up_chance_max", 1.0 / 3.0))
	var lo := float(cfg().get("up_chance_min", 0.02))
	var t := clampf(float(weaker - 1) / float(top - 1), 0.0, 1.0)
	return hi + (lo - hi) * t


## {poziom: szansa} dla jednej cechy pisklecia.
static func weights(a: int, b: int) -> Dictionary:
	var m := mini(a, b)
	var opts := outcomes(a, b)
	var up := opts.has(m + 1) and m + 1 <= level_max()
	var down := opts.has(m - 1) and m - 1 >= level_min()
	var w := {}
	var p_up := up_chance(m) if up else 0.0
	var p_down := float(cfg().get("down_chance", 1.0 / 3.0)) if down else 0.0
	if up:
		w[m + 1] = p_up
	if down:
		w[m - 1] = p_down
	w[clampi(m, level_min(), level_max())] = maxf(0.0, 1.0 - p_up - p_down)
	return w


static func roll_child(a: int, b: int) -> int:
	var w := weights(a, b)
	var r := randf()
	var acc := 0.0
	var keys := w.keys()
	keys.sort()
	for k: Variant in keys:
		acc += float(w[k])
		if r < acc:
			return int(k)
	return int(keys[keys.size() - 1])


## Poprawia cechy z zapisu (zla dlugosc, poziomy poza 1-10). Pusta = losowe.
static func sanitize(value: Variant) -> Array:
	if not (value is Array) or (value as Array).size() < COUNT:
		return roll_start()
	var out := []
	for i in COUNT:
		out.append(clampi(int((value as Array)[i]), level_min(), level_max()))
	return out


## Szansa, ze ptak NIE zlapie zarazy (odpornosc 1 = 0%).
static func resist_chance(traits: Array) -> float:
	# 15.3.1 (KR4): do resist_high_from (10) jak dotad, dalej resist_per_level_high
	# na poziom (20 = 90%).
	var level := int(traits[RESISTANCE]) if traits.size() > RESISTANCE else 1
	var knee := int(cfg().get("resist_high_from", 10))
	var per := float(cfg().get("resist_per_level", 0.05))
	var chance := float(mini(level, knee) - 1) * per \
			+ float(maxi(0, level - knee)) * float(cfg().get("resist_per_level_high", 0.045))
	return clampf(chance, 0.0, float(cfg().get("resist_max", 0.9)))


static func total(traits: Array) -> int:
	var sum := 0
	for v: Variant in traits:
		sum += int(v)
	return sum


## 15.0.5 (ZY1): najkrotsze zycie = 70% najdluzszego, w pelnych dniach.
static func min_days(max_days: int) -> int:
	return maxi(1, int(round(max_days * 0.7)))


## Losowa dlugosc zycia doroslego ptaka (czas natury, grupa "starzenie").
## 15.0.5 (ZY1): admin moze ustawic najdluzsze zycie w dniach (Czas.bird_life_days).
static func roll_life() -> float:
	var birds: Dictionary = GameData.balance().get("birds", {})
	var low := float(birds.get("life_seconds_min", 0.0))
	var high := maxf(low, float(birds.get("life_seconds_max", low)))
	var base_days := float(birds.get("life_days_max", 30))
	if Czas.bird_life_days > 0 and base_days > 0.0 and high > 0.0:
		var per_day := high / base_days
		high = per_day * Czas.bird_life_days
		low = per_day * min_days(Czas.bird_life_days)
	if high <= 0.0:
		return 0.0
	return clampf(randfn((low + high) / 2.0, maxf(1.0, (high - low) / 4.0)), low, high)
