class_name GameClock
extends RefCounted
## 15.3.0 (CZ1, wlasciciel 20.12): zegar gry odporny na przestawianie zegara
## w telefonie. Godzine bierzemy z SERWERA (naglowek Date kazdej odpowiedzi
## Supabase), a dalej liczymy stoperem silnika (Time.get_ticks_msec), ktorego
## gracz nie przestawi. Dopoki serwer nie odpowie - zegar urzadzenia (jak
## przed 15.3.0), ale nadrabianie nieobecnosci czeka na serwer (Game).

## Roznica telefon - serwer, od ktorej zapisujemy podejrzenie (sekundy).
const SKEW_ALERT := 300.0

static var synced := false
## Ile razy zegar ustawil sie od serwera (Game pomija skok przy PIERWSZYM).
static var epoch := 0
## Wymagaj serwera do nadrabiania nieobecnosci (testy bez serwera: false).
static var require_server := OS.get_environment("KURY_BEZ_SERWERA") != "1"
## Przed serwerem: zegar urzadzenia odczytany RAZ przy starcie + stoper -
## przestawienie zegara w trakcie gry nic nie zmienia.
static var _base_server := Time.get_unix_time_from_system()
static var _base_ticks := Time.get_ticks_msec()
## Ostatnio zmierzona roznica: zegar urzadzenia - zegar serwera (sekundy).
static var skew := 0.0


## Teraz (unix, sekundy): od serwera (gdy znany) albo od startu gry, dalej
## stoperem - nigdy wprost z biezacego zegara urzadzenia.
static func now() -> float:
	return _base_server + float(Time.get_ticks_msec() - _base_ticks) / 1000.0


## Godzina z serwera. Naglowek Date ma dokladnosc 1 s, wiec poprawiamy tylko
## wieksze roznice (inaczej zegar skakalby tam i z powrotem).
static func sync(server_unix: float) -> void:
	if server_unix <= 0.0:
		return
	skew = Time.get_unix_time_from_system() - server_unix
	if not synced or absf(now() - server_unix) > 1.5:
		_base_server = server_unix
		_base_ticks = Time.get_ticks_msec()
		synced = true
		epoch += 1


## Z naglowkow odpowiedzi HTTP (Date: Sun, 20 Dec 2026 13:53:04 GMT).
static func sync_from_headers(headers: PackedStringArray) -> void:
	for h: String in headers:
		if h.to_lower().begins_with("date:"):
			sync(parse_http_date(h.substr(5).strip_edges()))
			return


const _MONTHS := ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]


## RFC 1123 -> unix (0 = nie da sie odczytac).
static func parse_http_date(text: String) -> float:
	var parts := text.replace(",", " ").split(" ", false)
	if parts.size() < 5:
		return 0.0
	var month := _MONTHS.find(parts[2].to_lower().left(3)) + 1
	var hms := parts[4].split(":")
	if month <= 0 or hms.size() != 3 or not parts[1].is_valid_int() or not parts[3].is_valid_int():
		return 0.0
	var dt := {"year": int(parts[3]), "month": month, "day": int(parts[1]),
			"hour": int(hms[0]), "minute": int(hms[1]), "second": int(hms[2])}
	return float(Time.get_unix_time_from_datetime_dict(dt))


## Tylko dla testow.
static func reset_for_test() -> void:
	synced = false
	skew = 0.0
	epoch = 0
	_base_server = Time.get_unix_time_from_system()
	_base_ticks = Time.get_ticks_msec()
