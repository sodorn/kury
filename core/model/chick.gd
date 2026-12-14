class_name Chick
extends RefCounted
## Pisklę rosnace w dorosla kure. Czyste dane, bez wezlow.

var breed_id: String = ""
## Sekundy wzrostu, ktore juz uplynely.
var grown: float = 0.0
## Plec ustalana przy wykluciu. Jak w naturze: z jaj wykluwa sie mniej
## wiecej tyle samo kogutkow co kurek (incubator.rooster_share, 0.5).
## Do 12.17 z inkubatora wychodzily same kury.
var rooster: bool = false
## 13.8.0 (Z3): pisklę zarazone od chorej kury SWOJEJ rasy. Nie rosnie i po
## czasie choroby ZAWSZE pada - bez szansy na wyzdrowienie.
var sick: bool = false
var sick_seconds: float = 0.0
## 15.0.0 (KW1): cechy pisklęcia - z pary rozplodowej (zaplodnione jajo).
var traits: Array = [1, 1, 1]


static func create(breed_id: String, grown: float = 0.0, rooster: bool = false) -> Chick:
	var chick := Chick.new()
	chick.breed_id = breed_id
	chick.grown = grown
	chick.rooster = rooster
	chick.traits = BirdTraits.roll_start()
	return chick


## Losuje plec pisklecia z incubator.rooster_share.
static func roll_rooster() -> bool:
	var share := float(GameData.balance().get("incubator", {}).get("rooster_share", 0.5))
	return randf() < clampf(share, 0.0, 1.0)


## Ile sekund pisklę rosnie do dorosłosci.
func total_seconds() -> float:
	return float(GameData.breed(breed_id).get("grow_seconds", 240.0))


## Postep wzrostu, 0.0 - 1.0.
func progress() -> float:
	var total := total_seconds()
	if total <= 0.0:
		return 1.0
	return clampf(grown / total, 0.0, 1.0)
