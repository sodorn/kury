class_name Daylight
extends RefCounted
## 13.0 (wlasciciel 26.11): NOC wedlug polskiego czasu astronomicznego.
## Slonce ponizej -0,833 stopnia nad horyzontem w srodku Polski (okolice
## Warszawy) = noc. Kury w nocy siedza zamkniete w kurniku: nie chodza po
## wybiegu i NIE JEDZA (zero paszy, glod tez stoi), ale dalej znosza jaja,
## a inkubator dziala. Wzor: przyblizenie NOAA/Almanachu, blad rzedu minut.

const LAT := 52.23
const LON := 21.01

## Do testow: -1 = wedlug slonca, 0 = zawsze dzien, 1 = zawsze noc.
static var force := -1
## 14.2.0 (A12b): dzien / noc wymuszone przez admina na WSZYSTKICH fermach
## (wiersz ustawien, klucz "dzien_noc"): -1 = normalnie, 0 = dzien, 1 = noc.
## Lokalne `force` (przyciski admina na jego fermie, testy) ma pierwszenstwo.
static var global_force := -1


## Wysokosc slonca w stopniach w chwili `unix` (sekundy UTC).
static func sun_altitude(unix: float) -> float:
	var d := unix / 86400.0 + 2440587.5 - 2451545.0
	var g := deg_to_rad(fposmod(357.529 + 0.98560028 * d, 360.0))
	var q := fposmod(280.459 + 0.98564736 * d, 360.0)
	var l := deg_to_rad(q + 1.915 * sin(g) + 0.020 * sin(2.0 * g))
	var e := deg_to_rad(23.439 - 0.00000036 * d)
	var ra := atan2(cos(e) * sin(l), cos(l))
	var dec := asin(sin(e) * sin(l))
	var gmst := fposmod(18.697374558 + 24.06570982441908 * d, 24.0) * 15.0
	var h := deg_to_rad(gmst + LON) - ra
	var lat := deg_to_rad(LAT)
	return rad_to_deg(asin(sin(lat) * sin(dec) + cos(lat) * cos(dec) * cos(h)))


## 13.8.0 (B2c): opcja "Stale godziny dnia i nocy" - dzien od `day_start` do
## `day_end` czasu polskiego (CET/CEST), zamiast wedlug slonca. Ustawia
## Game.apply_day_hours() z FarmState.
static var fixed_hours := false
static var day_start := 7
static var day_end := 20


static func configure(fixed: bool, start_hour: int, end_hour: int) -> void:
	fixed_hours = fixed
	day_start = clampi(start_hour, 0, 23)
	day_end = clampi(end_hour, day_start + 1, 24)


## Godzina (z ulamkiem) czasu polskiego: CET, a od ostatniej niedzieli marca
## do ostatniej niedzieli pazdziernika (1:00 UTC) CEST.
static func polish_hour(unix: float) -> float:
	var offset := 3600.0
	var dt := Time.get_datetime_dict_from_unix_time(int(unix))
	var year := int(dt["year"])
	if unix >= _last_sunday_utc(year, 3) and unix < _last_sunday_utc(year, 10):
		offset = 7200.0
	return fposmod((unix + offset) / 3600.0, 24.0)


## 15.1.0: przesuniecie czasu polskiego wzgledem UTC (3600 albo 7200 s).
static func polish_offset(unix: float) -> float:
	var year := int(Time.get_datetime_dict_from_unix_time(int(unix))["year"])
	if unix >= _last_sunday_utc(year, 3) and unix < _last_sunday_utc(year, 10):
		return 7200.0
	return 3600.0


## 15.1.0: unix dla doby polskiej `day` (polish_day) i godziny `hour`.
static func polish_unix(day: int, hour: int) -> float:
	var local := float(day) * 86400.0 + hour * 3600.0
	return local - polish_offset(local - 3600.0)


## 15.0.4 (SK1): numer doby czasu polskiego (zmienia sie o polnocy).
static func polish_day(unix: float) -> int:
	var offset := 3600.0
	var year := int(Time.get_datetime_dict_from_unix_time(int(unix))["year"])
	if unix >= _last_sunday_utc(year, 3) and unix < _last_sunday_utc(year, 10):
		offset = 7200.0
	return int(floor((unix + offset) / 86400.0))


static func _last_sunday_utc(year: int, month: int) -> float:
	var last_day := 31  # marzec i pazdziernik maja po 31 dni
	var unix := Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": last_day,
			"hour": 1, "minute": 0, "second": 0})
	var weekday := int(Time.get_datetime_dict_from_unix_time(unix)["weekday"])  # 0 = niedziela
	return float(unix - weekday * 86400)


static func is_night(unix: float) -> bool:
	if force >= 0:
		return force == 1
	if global_force >= 0:
		return global_force == 1
	if fixed_hours:
		var hour := polish_hour(unix)
		return hour < day_start or hour >= day_end
	return sun_altitude(unix) < -0.833


## 13.0.6: ile sekund ZEGARA od teraz minie, zanim uplynie `day_seconds`
## sekund DNIA (noce sie nie licza - kury spia i nie jedza). Krok 10 min,
## najwyzej 60 dni do przodu.
static func clock_for_day_seconds(day_seconds: float) -> float:
	var t := Time.get_unix_time_from_system()
	var start := t
	var left := day_seconds
	var step := 600.0
	while left > 0.0 and t - start < 60.0 * 86400.0:
		if not is_night(t):
			if left <= step:
				return t - start + left
			left -= step
		t += step
	return t - start


## 13.1.0: najblizsza chwila dnia od `unix` (wschod slonca), krok 5 min,
## najwyzej 36 h do przodu. W dzien zwraca `unix`.
static func next_day(unix: float) -> float:
	var t := unix
	while is_night(t) and t - unix < 36.0 * 3600.0:
		t += 300.0
	return t


## Klucz nocy: kolejny numer "doby od poludnia do poludnia" czasu polskiego.
## Cala noc (wieczor i ranek) ma ten sam klucz.
static func night_key(unix: float) -> int:
	return int(floor((unix + 3600.0 - 43200.0) / 86400.0))


static func is_night_now() -> bool:
	return is_night(Time.get_unix_time_from_system())
