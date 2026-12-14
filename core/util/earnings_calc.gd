class_name EarningsCalc
extends RefCounted
## 15.0.4 (KL1, wlasciciel 14.12): kalkulator zarobku dla admina - szacunek
## na godzine ZEGARA dla trzech wzorcowych ferm przy podanych ustawieniach
## tempa ({"tempo_gry", "tempo": {grupa: mnoznik}}). Liczone wzorem (bez
## symulacji, od razu): jaja na sprzedaz od wszystkich kur poza kura z pary,
## piskleta od kury z pary (najwyzej tyle, ile przerobi inkubator) sprzedane
## jako dorosle ptaki, minus pasza (cena worka). Bez lisa, zarazy, starosci
## i limitu skupu - to porownanie ustawien, nie prognoza.

## [nazwa, poziom inkubatora, [[rasa, kury, koguty], ...]]
const FARMS := [
	["KL1_FARM_SMALL", 1, [["leghorn", 20, 1]]],
	["KL1_FARM_MEDIUM", 4, [["marans", 20, 1], ["araukana", 20, 1], ["brahma", 20, 1]]],
	["KL1_FARM_BIG", 8, [["czubatka", 40, 1], ["feniks", 40, 1], ["sultanka", 40, 1],
			["onagadori", 40, 1], ["dongtao", 40, 1]]],
]


static func _f(settings: Dictionary, group: String) -> float:
	return float(settings.get("tempo_gry", 1.0)) * float((settings.get("tempo", {}) as Dictionary).get(group, 1.0))


## Wynik dla jednej fermy: {"eggs", "chicks", "feed", "net"} w zl na godzine zegara.
static func farm(settings: Dictionary, index: int) -> Dictionary:
	var spec: Array = FARMS[index]
	var f_eggs := _f(settings, "jaja")
	var f_inc := _f(settings, "inkubacja")
	var f_feed := _f(settings, "pasza")
	var eco: Dictionary = GameData.balance().get("economy", {})
	var probe := FarmState.new()
	probe.incubator_level = int(spec[1])
	var slots := float(probe.incubator_slots())
	var eggs := 0.0
	var fert_per_h := {}
	var birds := 0
	for row: Array in spec[2]:
		var breed: Dictionary = GameData.breed(String(row[0]))
		var egg_s := float(breed.get("egg_seconds", 0.0))
		birds += int(row[1]) + int(row[2])
		if egg_s <= 0.0:
			continue
		var per_hen_h := 3600.0 * f_eggs / egg_s
		eggs += maxf(0.0, float(row[1]) - 1.0) * per_hen_h * float(breed.get("egg_value", 0.0))
		fert_per_h[String(row[0])] = per_hen_h
	# Inkubator dzielony po rowno miedzy rasy.
	var chicks := 0.0
	var share := slots / maxf(1.0, float(fert_per_h.size()))
	for breed_id: String in fert_per_h:
		var inc_s := float(GameData.breed(breed_id).get("incubate_seconds", 0.0)) / maxf(0.000001, f_inc)
		var cap := share * 3600.0 / maxf(1.0, inc_s)
		chicks += minf(float(fert_per_h[breed_id]), cap) * FarmState.hen_sell_price(breed_id)
	var kg_h := birds * float(eco.get("feed_per_hen_day", 0.12)) * f_feed / 24.0
	var feed := kg_h * float(probe.feed_pack(0).get("per_kg", 2.0))
	return {"eggs": eggs, "chicks": chicks, "feed": feed, "net": eggs + chicks - feed}


static func all(settings: Dictionary) -> Array:
	var out := []
	for i in FARMS.size():
		out.append(farm(settings, i))
	return out
