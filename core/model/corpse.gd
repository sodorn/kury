class_name Corpse
extends RefCounted
## Padla kura lezaca na wybiegu. Po `corpse_seconds` rozklada sie i znika.
##
## Pozycja siedzi w stanie, a nie w scenie, zeby po wylaczeniu i wlaczeniu
## gry zwloki lezaly tam, gdzie gracz je zostawil.

var breed_id: String = ""
var elapsed: float = 0.0
## Miejsce na wybiegu, w pikselach swiata.
var x: float = 0.0
var y: float = 0.0
## Z czego kura padla: "hunger", "disease" albo "fox".
var cause: String = "hunger"
## 14.2.0 (ZW1): wiek zwlok w CZASIE NATURY (grupa "zwloki"). Zwloki od
## lisa i zarazy leza, az ktos je pochowa; po disease.corpse_plague_seconds
## wywoluja zaraze (raz - `plague_done`). `warned` - ostrzezenie juz poszlo.
var plague_age: float = 0.0
var plague_done: bool = false
var warned: bool = false


## Czy te zwloki roznosza zaraze (lis, zaraza). Zwloki z glodu nie.
func spreads_plague() -> bool:
	return cause == "fox" or cause == "disease"


static func create(breed_id: String, position: Vector2, cause: String = "hunger") -> Corpse:
	var corpse := Corpse.new()
	corpse.breed_id = breed_id
	corpse.x = position.x
	corpse.y = position.y
	corpse.cause = cause
	return corpse


func total_seconds() -> float:
	# 14.2.0 (ZW1): zwloki od lisa i zarazy nie znikaja same.
	if spreads_plague():
		return INF
	return float(GameData.balance().get("hunger", {}).get("corpse_seconds", 90.0))


## 0.0 swiezo padla, 1.0 rozlozona do konca.
func progress() -> float:
	var total := total_seconds()
	if total <= 0.0:
		return 1.0
	if is_inf(total):
		return 0.0
	return clampf(elapsed / total, 0.0, 1.0)


func position() -> Vector2:
	return Vector2(x, y)


func to_dict() -> Dictionary:
	return {"breed": breed_id, "elapsed": elapsed, "x": x, "y": y, "cause": cause,
			"plague_age": plague_age, "plague_done": plague_done, "warned": warned}


static func from_dict(data: Dictionary) -> Corpse:
	var corpse := Corpse.new()
	corpse.breed_id = String(data.get("breed", ""))
	corpse.elapsed = float(data.get("elapsed", 0.0))
	corpse.x = float(data.get("x", 0.0))
	corpse.y = float(data.get("y", 0.0))
	corpse.cause = String(data.get("cause", "hunger"))
	corpse.plague_age = maxf(0.0, float(data.get("plague_age", 0.0)))
	corpse.plague_done = bool(data.get("plague_done", false))
	corpse.warned = bool(data.get("warned", false))
	return corpse
