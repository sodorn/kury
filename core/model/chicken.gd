class_name Chicken
extends RefCounted
## Pojedyncza kura. Czyste dane, bez wezlow.

var breed_id: String = ""
## Kogut. Nie znosi jaj, ale bez koguta tej samej rasy zadna kura tej rasy
## nie zniesie jajka. Da sie go sprzedac tak samo jak kure.
var is_rooster: bool = false
## Sekundy, ktore uplynely od ostatnio zniesionego jaja.
var since_last_egg: float = 0.0
## Czy kura jest chora. Chora nie znosi jaj i po kilku minutach pada.
var sick: bool = false
## Sekundy od zachorowania. Liczone tylko gdy `sick`.
var sick_seconds: float = 0.0
## Szczepienie chroni do konca zycia, ale tylko kury zyjace w chwili
## szczepienia — mlode wyklute pozniej trzeba zaszczepic osobno.
var vaccinated: bool = false
## 15.2.1 (OD2, wlasciciel 17.12): skad odpornosc - "szczep" (szczepienie),
## "ozdrow" (przezyla zaraze), "natura" (odparla zaraze cecha odpornosci),
## "" = nie wiadomo (ptaki sprzed 15.2.1) albo brak odpornosci.
var immune_by: String = ""
## 15.0.0 (KW1): numer ptaka na fermie (FarmState.next_bird_id), 0 = jeszcze
## nienadany. Para rozplodowa i karta ptaka wskazuja ptaka po numerze.
var id: int = 0
## 15.0.0: cechy [sila, uroda, odpornosc], poziomy 1-10 (BirdTraits).
var traits: Array = [1, 1, 1]
## 15.0.0: wiek doroslego ptaka i dlugosc zycia - czas natury, grupa
## "starzenie". life 0 = jeszcze nie wylosowane.
var age: float = 0.0
var life: float = 0.0
## 15.0.0: ulubiony - nie sprzedaje sie przy sprzedazy "najslabszych".
var fav: bool = false


static func create(breed_id: String, since_last_egg: float = 0.0) -> Chicken:
	var hen := Chicken.new()
	hen.breed_id = breed_id
	hen.since_last_egg = since_last_egg
	hen.traits = BirdTraits.roll_start()
	hen.life = BirdTraits.roll_life()
	return hen


## Kogut danej rasy.
static func create_rooster(breed_id: String) -> Chicken:
	var bird := Chicken.create(breed_id)
	bird.is_rooster = true
	return bird


## Postep do nastepnego jaja, 0.0 - 1.0 (do paska w UI).
func progress() -> float:
	if sick or is_rooster:
		return 0.0
	var seconds := float(GameData.breed(breed_id).get("egg_seconds", 0))
	if seconds <= 0.0:
		return 0.0
	return clampf(since_last_egg / seconds, 0.0, 1.0)


## Ile sekund zostalo choremu zwierzeciu do padniecia.
func seconds_to_death() -> float:
	if not sick:
		return 0.0
	# 13.7.0: czas natury -> sekundy zegara przy obecnym tempie choroby.
	var total := float(GameData.balance().get("disease", {}).get("death_seconds", 14400.0))
	return Czas.to_real("choroba", maxf(0.0, total - sick_seconds))


func to_dict() -> Dictionary:
	return {
		"breed": breed_id,
		"egg": since_last_egg,
		"sick": sick,
		"sick_s": sick_seconds,
		"vax": vaccinated,
		"ib": immune_by,
		"rooster": is_rooster,
		"id": id,
		"t": traits,
		"age": age,
		"life": life,
		"fav": fav,
	}


static func from_dict(data: Dictionary) -> Chicken:
	var hen := Chicken.create(String(data.get("breed", "")), float(data.get("egg", 0.0)))
	# Zapisy starsze niz wersja 5 nie znaly kogutow — tam kazdy ptak jest kura.
	hen.is_rooster = bool(data.get("rooster", false))
	hen.sick = bool(data.get("sick", false))
	hen.sick_seconds = float(data.get("sick_s", 0.0))
	hen.vaccinated = bool(data.get("vax", false))
	hen.immune_by = String(data.get("ib", "")) if hen.vaccinated else ""
	# 15.0.0: zapisy v13 nie znaly cech ani wieku - losowe cechy 1-3 i losowy
	# wiek 0-50% zycia, zeby stare stada nie padly wszystkie naraz.
	hen.id = maxi(0, int(data.get("id", 0)))
	hen.traits = BirdTraits.sanitize(data.get("t", null))
	hen.fav = bool(data.get("fav", false))
	var life := float(data.get("life", 0.0))
	hen.life = life if life > 0.0 else BirdTraits.roll_life()
	if data.has("age"):
		hen.age = maxf(0.0, float(data.get("age", 0.0)))
	else:
		hen.age = randf() * 0.5 * hen.life
	return hen


## 15.0.0: ile zostalo zycia (sekundy ZEGARA przy obecnym tempie).
func life_left() -> float:
	if life <= 0.0:
		return 0.0
	return Czas.to_real("starzenie", maxf(0.0, life - age))
