class_name ContestRules
extends RefCounted
## 15.1.0 (KW1, wlasciciel 13-16.12): zasady konkursu pieknosci - czyste
## funkcje. Konkurs: {"id", "kat": "kury"|"koguty", "rasa", "start", "koniec",
## "status": "ogloszony"|"odwolany"|"rozstrzygniety", "wyniki": [{"p": kod
## fermy, "f": nazwa, "id": nr ptaka, "u": uroda, "m": miejsce}]}.

const CAT_HENS := "kury"
const CAT_ROOSTERS := "koguty"


static func cfg() -> Dictionary:
	return GameData.balance().get("contest", {})


## Ile trwaja zgloszenia (sekundy prawdziwego czasu).
static func duration() -> float:
	return float(cfg().get("hours", 10)) * 3600.0


static func is_rooster_cat(contest: Dictionary) -> bool:
	return String(contest.get("kat", "")) == CAT_ROOSTERS


## Cena ptaka (zakup) - kura albo kogut tej rasy.
static func bird_price(breed_id: String, rooster: bool) -> float:
	var price := float(GameData.breed(breed_id).get("price", 0))
	if rooster:
		price *= float(GameData.balance().get("economy", {}).get("rooster_price_multiplier", 2.5))
	return price


## Wpisowe: cena ptaka zaokraglona W GORE do pierwszej cyfry
## (2351 -> 3000, 35 -> 40, 88 -> 90, 10000 -> 10000).
static func round_up_first_digit(value: float) -> float:
	if value <= 0.0:
		return 0.0
	var mag := pow(10.0, floor(log(value) / log(10.0) + 1e-9))
	return ceil(value / mag - 1e-9) * mag


static func fee(contest: Dictionary) -> float:
	return round_up_first_digit(bird_price(String(contest.get("rasa", "")), is_rooster_cat(contest)))


## Nagroda za miejsce 1-3 (0 = brak): mnoznik ceny ptaka.
static func prize(contest: Dictionary, place: int) -> float:
	if place < 1 or place > 3:
		return 0.0
	var key := "prize_mult_rooster" if is_rooster_cat(contest) else "prize_mult_hen"
	var mult: Array = cfg().get(key, [0, 0, 0])
	return bird_price(String(contest.get("rasa", "")), is_rooster_cat(contest)) * float(mult[place - 1])


static func is_open(contest: Dictionary, now: float) -> bool:
	return String(contest.get("status", "")) == "ogloszony" \
			and now >= float(contest.get("start", 0)) and now < float(contest.get("koniec", 0))


## Czy ptak moze startowac w tym konkursie.
static func eligible(contest: Dictionary, bird: Chicken) -> bool:
	return bird.breed_id == String(contest.get("rasa", "")) \
			and bird.is_rooster == is_rooster_cat(contest) and not bird.sick
