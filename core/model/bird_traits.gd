class_name BirdTraits
extends RefCounted
## 15.0.0 (KW1, wlasciciel 13.12): cechy ptaka - [sila, uroda, odpornosc],
## poziomy 1-10. Liczby z balance.json "traits". Czyste funkcje, bez stanu.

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


## Pisklę z pary: kazda cecha osobno - zaokraglona srednia rodzicow i rzut
## -1 / 0 / +1. Wysokie poziomy rosna trudniej (plus_high).
static func inherit(father: Array, mother: Array) -> Array:
	var c := cfg()
	var minus := float(c.get("chance_minus", 0.2))
	var plus := float(c.get("chance_plus", 0.2))
	var high: Array = c.get("plus_high", [])
	var out := []
	for i in COUNT:
		var a := int(father[i]) if i < father.size() else 1
		var b := int(mother[i]) if i < mother.size() else 1
		var base := int(round((a + b) / 2.0))
		var p_plus := plus
		var hi_index := base + 1 - 8
		if hi_index >= 0 and hi_index < high.size():
			p_plus = float(high[hi_index])
		var roll := randf()
		if roll < minus:
			base -= 1
		elif roll < minus + p_plus:
			base += 1
		out.append(clampi(base, level_min(), level_max()))
	return out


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
	var level := int(traits[RESISTANCE]) if traits.size() > RESISTANCE else 1
	return clampf(float(level - 1) * float(cfg().get("resist_per_level", 0.05)), 0.0, 0.95)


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
