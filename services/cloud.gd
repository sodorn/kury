extends Node
## Autoload "Cloud": zapis stanu gry po stronie serwera.
##
## Gra dziala tak samo bez serwera — wtedy zapisuje sie tylko lokalnie.
## Po wlaczeniu w data/backend.json serwer staje sie zrodlem prawdy, a zapis
## lokalny zostaje kopia na czas braku sieci.
##
## Gracza rozpoznajemy po kodzie farmy: losowym identyfikatorze zapisanym
## przy pierwszym uruchomieniu. Bez logowania i bez hasla — kto ma kod,
## ten ma farme, dlatego kod pokazujemy graczowi i pozwalamy go przepisac
## na innym urzadzeniu.
##
## Protokol jest zgodny z REST-em Supabase, ale to zwykly HTTP, wiec pod ten
## sam adres mozna podstawic dowolny wlasny serwer (tak tez jest testowany).

## `for_player` mowi, ktorego kodu farmy dotyczy odpowiedz. Bez tego nie da
## sie odroznic spoznionej odpowiedzi na startowe pobranie od tej, na ktora
## gracz czeka po wpisaniu kodu.
signal pulled(payload: Dictionary, ok: bool, for_player: String)
signal pushed(ok: bool)
signal status_changed(online: bool)
## Lista ferm z serwera do panelu osiagniec (12.30). Wiersze:
## {"player_id": String, "updated_at": int, "unlocked": Array}.
signal farms_listed(rows: Array, ok: bool)
## Pelny zapis cudzej fermy do podgladu statystyk (12.31). Nie rusza
## sygnalu `pulled`, bo ten przestawia gre na wczytana farme.
signal farm_fetched(code: String, payload: Dictionary, updated_at: int, ok: bool)
## 15.3.0 (AD4): admin zmienil cos w cudzej fermie (np. nazwe).
signal farm_patched(code: String, ok: bool)
## 13.0.6: admin wyslal rozkaz na inna ferme (wynik zapisu).
## kind: "lis" albo "zaraza" (13.0.7).
signal order_sent(kind: String, code: String, ok: bool)
## Na serwerze czeka rozkaz dla tej fermy (czas UNIX wyslania).
signal order_found(kind: String, sent_at: float, payload: Dictionary)
## 14.1.0: przelew / pasza od innego gracza - kazdy w osobnym wierszu
## "<rodzaj>_<odbiorca>_<nadawca>_<czas>", zeby dwa przelewy nie nadpisaly sie.
signal transfer_sent(kind: String, code: String, ok: bool)
signal transfers_found(rows: Array)

## Rodzaje rozkazow = przedrostki wierszy w tabeli zapisow ("lis_666478").
## 13.6.0: "naprawa" (admin przywraca utracony stan fermy) i "prezent"
## (pieniadze od innej fermy). "Rzuc urok" uzywa rozkazu "zaraza".
## 14.5.0 (UR1): "urodziny" - admin wlacza event urodzinowy na fermie.
## 14.7.0 (PZ1): "pozar" - admin podpala budynek na fermie (dane: budynek).
const ORDER_KINDS := ["lis", "zaraza", "naprawa", "prezent", "urodziny", "koniec_urodzin", "pozar", "swieta"]
## 14.1.0: przesylki od graczy (osobny wiersz na kazda).
## 14.3.0 (WD1): "wiadomosc" - wiadomosc od admina do jednej fermy.
const TRANSFER_KINDS := ["przelew", "pasza", "wiadomosc"]
## 15.3.0 (ZG1): zgloszenia bledow / pomyslow od graczy:
## wiersz "zgloszenie_<kod>_<czas>" (nie ferma, nie rozkaz).
const REPORT_KIND := "zgloszenie"
signal report_sent(ok: bool)
signal reports_fetched(rows: Array, ok: bool)

const PLAYER_ID_PATH := "user://player_id.txt"
## Kody ferm, na ktorych grano na tym urzadzeniu (12.30, wlasciciel 26.11:
## "zeby nie musiec zapisywac kodow"). Dopisywane przy kazdej zmianie kodu.
const MY_FARMS_PATH := "user://my_farms.json"
const CONFIG_PATH := "res://data/backend.json"

## 15.3.9: wlasciciel (konto) fermy z ostatniego pobrania; "" = bez konta.
var pulled_owner := ""
var player_id: String = ""
var online := false

var _config: Dictionary = {}
var _push_http: HTTPRequest
var _busy_push := false
## 13.6.0 (wlasciciel 29.11, ferma 784697 cofnela sie po aktualizacji):
## ZAPIS WARUNKOWY. `base_updated_at` to stempel wiersza na serwerze, z ktorego
## wyrosl nasz stan (-1 = nie wiemy / wiersza nie ma). Zapis nadpisuje wiersz
## TYLKO, gdy na serwerze dalej lezy ten stempel - inaczej inne urzadzenie
## (albo stara karta) zapisalo cos nowszego i nie wolno tego zamazac.
var base_updated_at := -1
## Stempel wiersza z ostatniego pobrania (`pulled`).
var pulled_updated_at := 0
var _push_stamp := 0
## 13.7.0: wiersz z globalnymi ustawieniami gry (tempo czasu od admina).
const SETTINGS_ID := "ustawienia_gry"
signal settings_fetched(payload: Dictionary, ok: bool)
signal settings_saved(ok: bool)
## 15.1.0 (KW1): wiersz "konkursy" - lista konkursow pieknosci (ogloszenia
## admina, wyniki z workflow konkurs-wyniki.yml).
signal contests_fetched(payload: Dictionary, ok: bool)
signal contests_saved(ok: bool)
## 15.2.1 (KW2): zgloszenia do konkursu (z zapisow ferm) - gra sama liczy wyniki.
signal contest_entries_fetched(contest_id: String, entries: Array, ok: bool)
const CONTESTS_ID := "konkursy"
## Serwer odrzucil zapis, bo ktos zapisal te ferme w miedzyczasie.
## `was_insert` = probowalismy zalozyc wiersz, a on juz byl.
signal push_conflict(was_insert: bool)
const BASE_PATH := "user://cloud_base.cfg"
var _push_was_insert := false
## Kod farmy, o ktory pytamy w trwajacym zapytaniu.
var _pulling_for := ""
## Numer biezacego pobrania i wezly zapytan czekajace na sprzatniecie.
var _pull_token := 0
var _pull_nodes: Array[HTTPRequest] = []
## Slad po ostatniej rozmowie z serwerem, do diagnostyki w panelu Kurnika.
## Bez tego "brak polaczenia" nie mowilo nic o tym, CO poszlo nie tak:
## inaczej leczy sie brak tabeli, inaczej brak uprawnien, a inaczej siec.
var last_action := ""
var last_http_code := 0
var last_result := -1
var last_rows := -1


## Martwy adres dla testow: port 9 (discard) na wlasnej maszynie - polaczenie
## odbija sie natychmiast, a gra dalej "ma serwer", wiec testy sprawdzaja te
## same sciezki kodu co u gracza.
const TEST_SERVER := "http://127.0.0.1:9"


func _ready() -> void:
	_config = _load_config()
	# Testy nie moga dotykac prawdziwej bazy. 24.11 wyszlo, ze testy na
	# GitHubie zakladaly smieciowe farmy (399975, 439267) i nadpisywaly
	# farme 327733, ktorej kod jest wpisany w test. Workflow ustawia te
	# zmienna; testy dodatkowo wolaja use_test_server() na samym starcie.
	if not OS.get_environment("KURY_BEZ_SERWERA").is_empty():
		use_test_server()
	player_id = _load_or_create_player_id()
	_remember_farm(player_id)
	_push_http = HTTPRequest.new()
	_push_http.timeout = float(_config.get("timeout_seconds", 8))
	_push_http.accept_gzip = false
	add_child(_push_http)
	_push_http.request_completed.connect(_on_push_done)


## Przestawia gre na martwy adres. Nic, co zrobia testy, nie wyjdzie poza
## ten komputer. `url` pozwala wskazac lokalny udawany serwer
## (tools/mock_backend.py).
func use_test_server(url: String = TEST_SERVER) -> void:
	_config["url"] = url


func is_test_server() -> bool:
	return String(_config.get("url", "")).begins_with("http://127.0.0.1") \
			or String(_config.get("url", "")).begins_with("http://localhost")


## Czy zapis na serwerze jest w ogole skonfigurowany.
func is_enabled() -> bool:
	return bool(_config.get("enabled", false)) \
			and String(_config.get("url", "")) != "" \
			and String(_config.get("api_key", "")) != ""


## Kod farmy to szesc cyfr — tyle, zeby dalo sie go zapamietac i przepisac
## z telefonu bez bledow. Zakres zaczyna sie od 100000, bo kod z zerem
## na poczatku ludzie gubia przy przepisywaniu.
const CODE_LENGTH := 6
const CODE_MIN := 100000
const CODE_MAX := 999999

## Kody sprzed wersji 8.1 mialy postac XXXX-XXXX-XXXX z tego alfabetu.
## Nadal je przyjmujemy przy wpisywaniu, zeby nikt nie stracil farmy
## zalozonej na starej wersji gry.
const LEGACY_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const LEGACY_LENGTH := 12


## Sprowadza kod wpisany przez gracza do postaci, pod ktora lezy na serwerze,
## albo zwraca pusty napis, gdy to nie jest poprawny kod. Spacje, myslniki
## i wielkosc liter nie maja znaczenia — przepisywanie z drugiego telefonu
## i tak jest zmudne.
static func normalize_code(raw: String) -> String:
	var upper := raw.to_upper()
	var digits := ""
	var legacy := ""
	var has_letter := false
	for character in upper:
		if character >= "0" and character <= "9":
			digits += character
		elif character >= "A" and character <= "Z":
			has_letter = true
		if LEGACY_ALPHABET.contains(character):
			legacy += character

	if not has_letter:
		return digits if digits.length() == CODE_LENGTH else ""

	# Stary kod literowo-cyfrowy.
	if legacy.length() != LEGACY_LENGTH:
		return ""
	return "%s-%s-%s" % [legacy.substr(0, 4), legacy.substr(4, 4), legacy.substr(8, 4)]


## Czy kod jest w nowym, szesciocyfrowym formacie.
static func is_short_code(code: String) -> bool:
	return code.length() == CODE_LENGTH and code.is_valid_int()


## Przestawia gre na inna farme (kod przepisany z drugiego urzadzenia).
func set_player_id(new_id: String) -> void:
	var trimmed := new_id.strip_edges()
	if trimmed.is_empty():
		return
	if trimmed != player_id:
		base_updated_at = -1
		pulled_updated_at = 0
	player_id = trimmed
	_store_player_id(player_id)


## BZ1: pierwszy zapis nowej fermy sie udal (Konta przypisuje ja do konta).
signal farm_created(code: String)


## Wysyla stan na serwer. Wynik przychodzi sygnalem `pushed`.
func push(payload: Dictionary) -> void:
	if not is_enabled() or _busy_push:
		return
	_busy_push = true
	_push_stamp = maxi(int(GameClock.now()), base_updated_at + 1)
	var err: int
	_push_was_insert = base_updated_at < 0
	if _push_was_insert:
		# Wiersza jeszcze nie ma: wstawiamy, ale NIGDY nie nadpisujemy
		# istniejacego (ignore-duplicates) - pusta odpowiedz = juz byl.
		var body := [{"player_id": player_id, "payload": payload, "updated_at": _push_stamp}]
		var url := "%s/rest/v1/%s?on_conflict=player_id" % [_base_url(), _table()]
		err = _push_http.request(url, _headers(["Prefer: resolution=ignore-duplicates,return=representation"]),
				HTTPClient.METHOD_POST, JSON.stringify(body))
	else:
		# Aktualizacja tylko wtedy, gdy na serwerze lezy wiersz, z ktorego
		# wyszlismy (updated_at = base). Pusta odpowiedz = konflikt.
		var url := "%s/rest/v1/%s?player_id=eq.%s&updated_at=eq.%d" % [_base_url(), _table(),
				player_id.uri_encode(), base_updated_at]
		err = _push_http.request(url, _headers(["Prefer: return=representation"]),
				HTTPClient.METHOD_PATCH, JSON.stringify({"payload": payload, "updated_at": _push_stamp}))
	if err != OK:
		_busy_push = false
		_set_online(false)
		pushed.emit(false)


## Pobiera stan z serwera. Wynik przychodzi sygnalem `pulled`.
## Pobiera farme spod KONKRETNEGO kodu, nie zmieniajac tozsamosci urzadzenia.
##
## To jest wazne: wczesniej przepisanie cudzego kodu od razu przestawialo
## `player_id`, jeszcze zanim serwer odpowiedzial. Gdy pobranie sie nie
## udalo, urzadzenie zostawalo z nowym kodem i najblizszy autozapis wrzucal
## lokalna (czesto pusta) farme pod ten kod — kasujac prawdziwa. Wlasciciel
## stracil tak dwie farmy. Tozsamosc zmienia sie teraz DOPIERO po udanym
## pobraniu, w `Game._on_cloud_pulled`.
func pull_for(code: String) -> void:
	_pull(code.strip_edges())


func pull() -> void:
	_pull(player_id)


func _pull(who: String) -> void:
	if not is_enabled() or who.is_empty():
		pulled.emit({}, false, who)
		return
	_pulling_for = who
	var url := "%s/rest/v1/%s?player_id=eq.%s&select=payload,updated_at,owner" % [
			_base_url(), _table(), who.uri_encode()]
	# Kazde pobranie dostaje WLASNY wezel zapytania. Wczesniej byl jeden wezel
	# wielokrotnego uzytku, a drugie wolanie zaczynalo sie od `cancel_request()`.
	# W eksporcie na przegladarke to sie mscilo: przerwanie trwajacego XHR
	# potrafilo wrocic jako niepowodzenie JUZ ROZPOCZETEGO nowego zapytania,
	# czyli gra pokazywala "serwer nie odpowiada", mimo ze ten sam adres
	# otwarty recznie w tej samej przegladarce zwracal dane. Zapis dzialal, bo
	# szedl innym wezlem — stad mylacy obraz "czasem dziala, czasem nie".
	_pull_token += 1
	var token := _pull_token
	for old_node in _pull_nodes:
		if is_instance_valid(old_node):
			old_node.queue_free()
	_pull_nodes.clear()
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	# Rozpakowywanie gzipa zostawiamy przegladarce. Godot robil to sam i
	# przewracal sie z RESULT_BODY_DECOMPRESS_FAILED (kod 8) — odpowiedz
	# serwera przychodzila cala, a gra i tak mowila "serwer nie odpowiada".
	# Z tym wylaczonym dostajemy cialo takie, jakie przyslal serwer,
	# a gdyby mimo wszystko bylo spakowane, radzi sobie `_body_text()`.
	http.accept_gzip = false
	add_child(http)
	_pull_nodes.append(http)
	# Odpowiedz spoznionego zapytania nie moze podmienic wyniku biezacego.
	http.request_completed.connect(
			func(result: int, code: int, head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(head)  # 15.3.0 (CZ1)
				if token != _pull_token:
					return
				_on_pull_done(result, code, head, body)
				http.queue_free())
	var err := http.request(url, _headers(), HTTPClient.METHOD_GET)
	if err != OK:
		last_action = "odczyt"
		last_result = -1
		last_http_code = 0
		last_rows = -1
		_set_online(false)
		pulled.emit({}, false, _pulling_for)


func _on_push_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	GameClock.sync_from_headers(_headers)  # 15.3.0 (CZ1)
	_busy_push = false
	last_action = "zapis"
	last_http_code = code
	last_result = result
	last_rows = -1
	var ok := result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
	_set_online(ok)
	if not ok:
		pushed.emit(false)
		return
	var json := JSON.new()
	var rows := 0
	if json.parse(_body_text(body)) == OK and typeof(json.data) == TYPE_ARRAY:
		rows = (json.data as Array).size()
	last_rows = rows
	if rows == 0:
		# Ktos zapisal te ferme po nas (inne urzadzenie, stara karta).
		pushed.emit(false)
		push_conflict.emit(_push_was_insert)
		return
	set_base(_push_stamp)
	pushed.emit(true)
	# BZ1 (konta): nowa ferma zalozona na serwerze - konto ja przejmie.
	if _push_was_insert:
		farm_created.emit(player_id)


## Ustawia stempel bazowy i zapamietuje go na dysku razem z kodem farmy,
## zeby po ponownym uruchomieniu wiedziec, czy serwer zmienil sie bez nas.
func set_base(stamp: int) -> void:
	base_updated_at = stamp
	var cfg := ConfigFile.new()
	cfg.load(BASE_PATH)
	cfg.set_value("base", player_id, stamp)
	cfg.save(BASE_PATH)


## Stempel bazowy zapamietany przy ostatnim zapisie/pobraniu tej farmy
## (-1 = brak, np. pierwsze uruchomienie wersji 13.6.0).
func stored_base(code: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(BASE_PATH) != OK:
		return -1
	return int(cfg.get_value("base", code, -1))


func _on_pull_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	GameClock.sync_from_headers(_headers)  # 15.3.0 (CZ1)
	last_action = "odczyt"
	last_http_code = code
	last_result = result
	last_rows = -1
	if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
		_set_online(false)
		pulled.emit({}, false, _pulling_for)
		return
	_set_online(true)
	var json := JSON.new()
	if json.parse(_body_text(body)) != OK or typeof(json.data) != TYPE_ARRAY:
		pulled.emit({}, false, _pulling_for)
		return
	var rows: Array = json.data
	last_rows = rows.size()
	if rows.is_empty():
		# Serwer odpowiedzial, ale tej farmy jeszcze na nim nie ma.
		pulled_updated_at = -1
		pulled_owner = ""
		pulled.emit({}, true, _pulling_for)
		return
	var row: Dictionary = rows[0]
	var payload: Variant = row.get("payload", {})
	pulled_updated_at = int(row.get("updated_at", 0))
	# 15.3.9: konto wlasciciela fermy (null = ferma bez konta).
	var owner_v: Variant = row.get("owner", null)
	pulled_owner = "" if owner_v == null else str(owner_v)
	pulled.emit(payload if typeof(payload) == TYPE_DICTIONARY else {}, true, _pulling_for)


## Tekst odpowiedzi serwera. Zwykle to czysty JSON, bo przegladarka sama
## rozpakowuje to, co przyszlo spakowane. Jesli jednak trafi do nas gzip
## (pierwsze dwa bajty 0x1f 0x8b), rozpakowujemy go tutaj — lepiej, zeby
## gra poradzila sobie sama, niz zeby znowu klamala o braku polaczenia.
func _body_text(body: PackedByteArray) -> String:
	if body.size() >= 2 and body[0] == 0x1f and body[1] == 0x8b:
		var raw := body.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		if not raw.is_empty():
			return raw.get_string_from_utf8()
	return body.get_string_from_utf8()


func _set_online(value: bool) -> void:
	if value != online:
		online = value
		status_changed.emit(online)


func _base_url() -> String:
	return String(_config.get("url", "")).rstrip("/")


func _table() -> String:
	return String(_config.get("table", "saves"))


func _headers(extra: Array = []) -> PackedStringArray:
	var key := String(_config.get("api_key", ""))
	# BZ1 (konta, pilot): zalogowany gracz pisze z przepustka swojego konta -
	# baza wpuszcza go do ferm, ktorych jest wlascicielem.
	var bearer := key
	var konta := get_node_or_null("/root/Konta")
	if konta != null and konta.has_method("access_token"):
		var token: String = konta.access_token()
		if not token.is_empty():
			bearer = token
	var list := [
		"apikey: " + key,
		"Authorization: Bearer " + bearer,
		"Content-Type: application/json",
	]
	list.append_array(extra)
	return PackedStringArray(list)


func _load_config() -> Dictionary:
	if not FileAccess.file_exists(CONFIG_PATH):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(CONFIG_PATH)) != OK:
		push_error("Cloud: nieczytelny plik %s" % CONFIG_PATH)
		return {}
	return json.data if typeof(json.data) == TYPE_DICTIONARY else {}


## Kod farmy: szesc cyfr, latwe do zapamietania i przepisania.
##
## Urzadzenie, ktore ma jeszcze stary kod literowo-cyfrowy, dostaje nowy.
## Nic przez to nie traci: lokalny zapis zostaje nietkniety i przy najblizszym
## zapisie trafia na serwer juz pod nowym kodem. Stary kod nadal mozna wpisac
## recznie, gdyby cos pod nim zostalo.
func _load_or_create_player_id() -> String:
	if FileAccess.file_exists(PLAYER_ID_PATH):
		var saved := FileAccess.get_file_as_string(PLAYER_ID_PATH).strip_edges()
		if is_short_code(saved):
			return saved
	var generated := str(randi_range(CODE_MIN, CODE_MAX))
	_store_player_id(generated)
	return generated


## Losuje nowy kod farmy. Uzywane, gdy gracz zaklada gospodarstwo od zera.
## 14.0 (NF1): czy ferma o tym kodzie juz jest na serwerze. Wynik:
## sygnal code_checked(code, exists, ok) - ok = false, gdy serwer nie odpowiedzial.
signal code_checked(code: String, exists: bool, ok: bool)


func check_code(code: String) -> void:
	if not is_enabled():
		code_checked.emit(code, false, false)
		return
	var url := "%s/rest/v1/%s?player_id=eq.%s&select=player_id&limit=1" % [
			_base_url(), _table(), code.uri_encode()]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var ok := result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300
				var rows: Variant = JSON.parse_string(_body_text(body)) if ok else null
				if ok and rows is Array:
					code_checked.emit(code, not (rows as Array).is_empty(), true)
				else:
					code_checked.emit(code, false, false))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		code_checked.emit(code, false, false)


## 14.2.0 (NZ1): czy INNA ferma ma juz te nazwe (bez wzgledu na wielkosc
## liter). `taken` = zajeta, `ok` = serwer odpowiedzial.
signal name_checked(name: String, taken: bool, ok: bool)


func check_name(name: String) -> void:
	if not is_enabled():
		name_checked.emit(name, false, false)
		return
	# ilike bez symboli wieloznacznych: * % _ \ poprzedzamy ukosnikiem.
	var pattern := name
	for ch: String in ["\\", "*", "%", "_"]:
		pattern = pattern.replace(ch, "\\" + ch)
	var url := "%s/rest/v1/%s?select=player_id&payload->>farm_name=ilike.%s&player_id=neq.%s&limit=5" % [
			_base_url(), _table(), pattern.uri_encode(), player_id.uri_encode()]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var ok := result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300
				var rows: Variant = JSON.parse_string(_body_text(body)) if ok else null
				if ok and rows is Array:
					name_checked.emit(name, not (rows as Array).is_empty(), true)
				else:
					name_checked.emit(name, false, false))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		name_checked.emit(name, false, false)


## 14.2.0 (PN1): PIN fermy w osobnym wierszu "pin_<kod>" {hash, salt}.
## `exists` = jest wiersz z niepustym skrotem; `ok` = serwer odpowiedzial.
signal pin_fetched(code: String, pin: Dictionary, ok: bool)


func fetch_pin(code: String) -> void:
	if not is_enabled():
		pin_fetched.emit(code, {}, false)
		return
	var url := "%s/rest/v1/%s?player_id=eq.%s&select=payload" % [_base_url(), _table(),
			("pin_" + code).uri_encode()]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var ok := result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300
				var rows: Variant = JSON.parse_string(_body_text(body)) if ok else null
				if not ok or not rows is Array:
					pin_fetched.emit(code, {}, false)
					return
				var pin := {}
				if not (rows as Array).is_empty() and (rows as Array)[0] is Dictionary:
					var payload: Variant = ((rows as Array)[0] as Dictionary).get("payload", {})
					if payload is Dictionary:
						pin = payload
				pin_fetched.emit(code, pin, true))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		pin_fetched.emit(code, {}, false)


## 14.0 (NF1): nowa ferma pod wybranym (wolnym) kodem.
func use_new_player_id(code: String) -> void:
	player_id = code
	base_updated_at = -1
	pulled_updated_at = 0
	_store_player_id(player_id)


func new_player_id() -> String:
	player_id = str(randi_range(CODE_MIN, CODE_MAX))
	base_updated_at = -1
	pulled_updated_at = 0
	_store_player_id(player_id)
	return player_id


func _store_player_id(code: String) -> void:
	var file := FileAccess.open(PLAYER_ID_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(code)
		file.close()
	_remember_farm(code)


## Kody ferm, na ktorych grano na tym urzadzeniu, od najnowszej.
func my_farms() -> Array[String]:
	var out: Array[String] = []
	if FileAccess.file_exists(MY_FARMS_PATH):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(MY_FARMS_PATH)) == OK \
				and typeof(json.data) == TYPE_ARRAY:
			for code: Variant in json.data:
				var text := str(code).strip_edges()
				if not text.is_empty() and not out.has(text):
					out.append(text)
	if not player_id.is_empty() and not out.has(player_id):
		out.push_front(player_id)
	return out


func _remember_farm(code: String) -> void:
	var trimmed := code.strip_edges()
	if trimmed.is_empty():
		return
	var list := my_farms()
	list.erase(trimmed)
	list.push_front(trimmed)
	var file := FileAccess.open(MY_FARMS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(list))
		file.close()


## 13.0.6 (wlasciciel 29.11): admin wywoluje lisa na INNEJ fermie. Rozkaz to
## osobny wiersz "lis_<kod>" w tej samej tabeli - zapis cudzej fermy zostaje
## nietkniety (inaczej jej autozapis by go nadpisal albo odwrotnie).
func send_order(kind: String, code: String, extra: Dictionary = {}) -> void:
	if not is_enabled():
		order_sent.emit(kind, code, false)
		return
	var now := GameClock.now()
	var order := {"fox_at": now, "by": player_id}
	order.merge(extra, true)
	# 15.2.0 (G4): rozkaz = OSOBNY wiersz (jak przelew) - dwa uroki wyslane,
	# zanim gracz wejdzie, juz sie nie nadpisuja. "pin" to nie rozkaz, tylko
	# stan fermy - zostaje jednym wierszem.
	var row_id := kind + "_" + code
	if kind in ORDER_KINDS:
		row_id = "%s_%s_%s_%d%03d" % [kind, code, player_id, int(now), randi() % 1000]
	var body := [{
		"player_id": row_id,
		"payload": order,
		"updated_at": int(now),
	}]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, _body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				order_sent.emit(kind, code, result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300))
	var url := "%s/rest/v1/%s?on_conflict=player_id" % [_base_url(), _table()]
	if http.request(url, _headers(["Prefer: resolution=merge-duplicates,return=minimal"]),
			HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		http.queue_free()
		order_sent.emit(kind, code, false)


## 14.1.0: przelew pieniedzy albo paszy od gracza do gracza. Kazda
## przesylka to NOWY wiersz (nic nie nadpisuje), odbiorca zbiera je
## wszystkie (check_transfers) i pamieta identyfikatory zrobionych.
func send_transfer(kind: String, code: String, payload: Dictionary) -> void:
	if not is_enabled():
		transfer_sent.emit(kind, code, false)
		return
	var now := GameClock.now()
	var order := {"fox_at": now, "by": player_id}
	order.merge(payload, true)
	var row_id := "%s_%s_%s_%d%03d" % [kind, code, player_id, int(now), randi() % 1000]
	var body := [{"player_id": row_id, "payload": order, "updated_at": int(now)}]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, _body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				transfer_sent.emit(kind, code, result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300))
	var url := "%s/rest/v1/%s" % [_base_url(), _table()]
	if http.request(url, _headers(["Prefer: return=minimal"]),
			HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		http.queue_free()
		transfer_sent.emit(kind, code, false)


## Wszystkie przesylki do tej fermy z ostatnich 7 dni (przelew_<kod>_*,
## pasza_<kod>_*). Wynik: [{id, kind, payload}].
func check_transfers() -> void:
	if not is_enabled() or player_id.is_empty():
		return
	var since := int(GameClock.now()) - 7 * 86400
	var ors := []
	for kind: String in TRANSFER_KINDS:
		ors.append("player_id.like.%s_%s_*" % [kind, player_id])
	var url := "%s/rest/v1/%s?select=player_id,payload&updated_at=gte.%d&or=(%s)&limit=200" % [
			_base_url(), _table(), since, ",".join(ors)]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var json := JSON.new()
				if result != HTTPRequest.RESULT_SUCCESS or status < 200 or status >= 300 \
						or json.parse(_body_text(body)) != OK or typeof(json.data) != TYPE_ARRAY:
					return
				var rows: Array = []
				for raw: Variant in json.data:
					if typeof(raw) != TYPE_DICTIONARY or typeof(raw.get("payload")) != TYPE_DICTIONARY:
						continue
					var row_id := str(raw.get("player_id", ""))
					rows.append({"id": row_id, "kind": row_id.get_slice("_", 0), "payload": raw["payload"]})
				if not rows.is_empty():
					transfers_found.emit(rows))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()


## 15.3.0 (ZG1): zgloszenie bledu / pomyslu - nowy wiersz (nic nie nadpisuje).
func send_report(payload: Dictionary) -> void:
	if not is_enabled():
		report_sent.emit(false)
		return
	var now := GameClock.now()
	var row_id := "%s_%s_%d%03d" % [REPORT_KIND, player_id, int(now), randi() % 1000]
	_post_row(row_id, payload, int(now), func(ok: bool) -> void: report_sent.emit(ok))


## Admin: zgloszenia, najnowsze najpierw. Wynik: [{id, payload, updated_at}].
func fetch_reports() -> void:
	if not is_enabled():
		reports_fetched.emit([], false)
		return
	var url := "%s/rest/v1/%s?select=player_id,payload,updated_at&player_id=like.%s_*&order=updated_at.desc&limit=300" % [
			_base_url(), _table(), REPORT_KIND]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)
				http.queue_free()
				var json := JSON.new()
				if result != HTTPRequest.RESULT_SUCCESS or status < 200 or status >= 300 \
						or json.parse(_body_text(body)) != OK or typeof(json.data) != TYPE_ARRAY:
					reports_fetched.emit([], false)
					return
				var rows: Array = []
				for raw: Variant in json.data:
					if typeof(raw) == TYPE_DICTIONARY and typeof(raw.get("payload")) == TYPE_DICTIONARY:
						rows.append({"id": str(raw.get("player_id", "")), "payload": raw["payload"],
								"updated_at": int(raw.get("updated_at", 0))})
				reports_fetched.emit(rows, true))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		reports_fetched.emit([], false)


## Admin: "Przeczytane" - zapis tego samego wiersza z flaga.
func mark_report_read(row_id: String, payload: Dictionary, updated_at: int) -> void:
	if not is_enabled():
		return
	var p := payload.duplicate(true)
	p["przeczytane"] = true
	_post_row(row_id, p, updated_at, func(_ok: bool) -> void: pass, true)


func _post_row(row_id: String, payload: Dictionary, stamp: int, done: Callable, upsert := false) -> void:
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, _body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)
				http.queue_free()
				done.call(result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300))
	var body := [{"player_id": row_id, "payload": payload, "updated_at": stamp}]
	var url := "%s/rest/v1/%s" % [_base_url(), _table()]
	var prefer := "Prefer: return=minimal"
	if upsert:
		url += "?on_conflict=player_id"
		prefer = "Prefer: resolution=merge-duplicates,return=minimal"
	if http.request(url, _headers([prefer]), HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		http.queue_free()
		done.call(false)


## 14.1.1: kopia wszystkich ferm na serwerze (funkcja public.snapshot_ferm
## przez RPC). Wymaga jednorazowego SQL (PODRECZNIK_ADMINA.md, rozdzial 6).
signal snapshot_done(ok: bool, info: String)


func run_snapshot() -> void:
	if not is_enabled():
		snapshot_done.emit(false, "serwer wylaczony")
		return
	var http := HTTPRequest.new()
	http.timeout = 30.0
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var ok := result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300
				snapshot_done.emit(ok, _body_text(body).left(120) if ok else "HTTP %d %s" % [status, _body_text(body).left(120)]))
	var url := "%s/rest/v1/rpc/snapshot_ferm" % _base_url()
	if http.request(url, _headers(), HTTPClient.METHOD_POST, "{}") != OK:
		http.queue_free()
		snapshot_done.emit(false, "nie wyslano zapytania")


## Sprawdza rozkazy dla tej fermy - WSZYSTKIE rodzaje jednym zapytaniem.
## 15.2.0 (G4): kazdy rozkaz to osobny wiersz "<rodzaj>_<kod>_<nadawca>_<czas>";
## stary wiersz "<rodzaj>_<kod>" (sprzed 15.2.0) tez pasuje do wzorca.
## Wyniki ida po kolei od najstarszego - kazdy dochodzi.
func check_orders() -> void:
	if not is_enabled() or player_id.is_empty():
		return
	var ors := []
	for kind: String in ORDER_KINDS:
		ors.append("player_id.like.%s_%s*" % [kind, player_id])
	# Starsze niz 7 dni i tak juz nie dzialaja (Game.ORDER_VALID_DAYS).
	var since := int(GameClock.now()) - 7 * 86400
	var url := "%s/rest/v1/%s?select=player_id,payload&updated_at=gte.%d&or=(%s)&order=updated_at.asc&limit=200" % [
			_base_url(), _table(), since, ",".join(ors)]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var json := JSON.new()
				if result != HTTPRequest.RESULT_SUCCESS or status < 200 or status >= 300 \
						or json.parse(_body_text(body)) != OK or typeof(json.data) != TYPE_ARRAY:
					return
				for order: Dictionary in orders_from_rows(json.data as Array, player_id):
					order_found.emit(String(order["kind"]), float(order["sent_at"]), order["payload"]))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()


## Wiersze z serwera -> rozkazy tej fermy, od najstarszego. Osobno, zeby
## dalo sie to sprawdzic testem bez serwera.
static func orders_from_rows(rows: Array, code: String) -> Array:
	var out: Array = []
	for raw: Variant in rows:
		if typeof(raw) != TYPE_DICTIONARY or typeof(raw.get("payload")) != TYPE_DICTIONARY:
			continue
		var row_id := str(raw.get("player_id", ""))
		var kind := ""
		for k: String in ORDER_KINDS:
			var prefix := k + "_" + code
			if row_id == prefix or row_id.begins_with(prefix + "_"):
				kind = k
				break
		if kind.is_empty():
			continue
		var payload: Dictionary = raw["payload"]
		out.append({"kind": kind, "sent_at": float(payload.get("fox_at", 0.0)), "payload": payload})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["sent_at"]) < float(b["sent_at"]))
	return out


## 13.7.0: globalne ustawienia gry (historia tempa). Brak wiersza = ok
## z pustym slownikiem (obowiazuje tempo z data/czas.json).
func fetch_settings() -> void:
	if not is_enabled():
		settings_fetched.emit({}, false)
		return
	var url := "%s/rest/v1/%s?player_id=eq.%s&select=payload" % [_base_url(), _table(), SETTINGS_ID]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var json := JSON.new()
				if result != HTTPRequest.RESULT_SUCCESS or status < 200 or status >= 300 \
						or json.parse(_body_text(body)) != OK or typeof(json.data) != TYPE_ARRAY:
					settings_fetched.emit({}, false)
					return
				var rows: Array = json.data
				if rows.is_empty() or typeof(rows[0]) != TYPE_DICTIONARY \
						or typeof((rows[0] as Dictionary).get("payload")) != TYPE_DICTIONARY:
					settings_fetched.emit({}, true)
					return
				settings_fetched.emit((rows[0] as Dictionary)["payload"], true))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		settings_fetched.emit({}, false)


## 15.1.0 (KW1): lista konkursow (wiersz "konkursy"). Brak wiersza = pusto.
func fetch_contests() -> void:
	if not is_enabled():
		contests_fetched.emit({}, false)
		return
	var url := "%s/rest/v1/%s?player_id=eq.%s&select=payload" % [_base_url(), _table(), CONTESTS_ID]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var json := JSON.new()
				if result != HTTPRequest.RESULT_SUCCESS or status < 200 or status >= 300 \
						or json.parse(_body_text(body)) != OK or typeof(json.data) != TYPE_ARRAY:
					contests_fetched.emit({}, false)
					return
				var rows: Array = json.data
				if rows.is_empty() or typeof(rows[0]) != TYPE_DICTIONARY \
						or typeof((rows[0] as Dictionary).get("payload")) != TYPE_DICTIONARY:
					contests_fetched.emit({}, true)
					return
				contests_fetched.emit((rows[0] as Dictionary)["payload"], true))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		contests_fetched.emit({}, false)


## 15.2.1 (KW2): zgloszenia do konkursu `cid` - te same pola co skrypt
## tools/konkurs_wyniki.py: [{"p": kod, "f": nazwa fermy, "bird": {...}}].
func fetch_contest_entries(cid: String) -> void:
	if not is_enabled():
		contest_entries_fetched.emit(cid, [], false)
		return
	var url := "%s/rest/v1/%s?select=player_id,name:payload->>farm_name,entry:payload->contest_entry&payload->contest_entry->>c=eq.%s" % [
			_base_url(), _table(), cid.uri_encode()]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var json := JSON.new()
				if result != HTTPRequest.RESULT_SUCCESS or status < 200 or status >= 300 \
						or json.parse(_body_text(body)) != OK or typeof(json.data) != TYPE_ARRAY:
					contest_entries_fetched.emit(cid, [], false)
					return
				contest_entries_fetched.emit(cid, entries_from_rows(cid, json.data as Array), true))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		contest_entries_fetched.emit(cid, [], false)


static func entries_from_rows(cid: String, rows: Array) -> Array:
	var out: Array = []
	for r: Variant in rows:
		if not (r is Dictionary):
			continue
		var entry: Variant = (r as Dictionary).get("entry")
		if entry is Dictionary and String((entry as Dictionary).get("c", "")) == cid \
				and (entry as Dictionary).get("bird") is Dictionary:
			var name: Variant = (r as Dictionary).get("name")
			out.append({"p": String((r as Dictionary).get("player_id", "")),
					"f": String(name) if name != null else "", "bird": entry["bird"]})
	return out


func save_contests(payload: Dictionary) -> void:
	if not is_enabled():
		contests_saved.emit(false)
		return
	var body := [{"player_id": CONTESTS_ID, "payload": payload,
			"updated_at": int(GameClock.now())}]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, _body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				contests_saved.emit(result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300))
	var url := "%s/rest/v1/%s?on_conflict=player_id" % [_base_url(), _table()]
	if http.request(url, _headers(["Prefer: resolution=merge-duplicates,return=minimal"]),
			HTTPClient.METHOD_POST, JSON.stringify(body, "", true, true)) != OK:
		http.queue_free()
		contests_saved.emit(false)


## 13.8.1: powod ostatniej nieudanej wysylki ustawien (do komunikatu).
var last_settings_error := ""


## 13.7.0: admin zapisuje globalne ustawienia (cala gra).
func save_settings(payload: Dictionary) -> void:
	if not is_enabled():
		last_settings_error = "serwer wylaczony"
		settings_saved.emit(false)
		return
	var body := [{"player_id": SETTINGS_ID, "payload": payload,
			"updated_at": int(GameClock.now())}]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var ok := result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300
				last_settings_error = "" if ok else ("HTTP %d %s" % [status, _body_text(body).left(120)]
						if result == HTTPRequest.RESULT_SUCCESS else "brak polaczenia (%d)" % result)
				settings_saved.emit(ok))
	var url := "%s/rest/v1/%s?on_conflict=player_id" % [_base_url(), _table()]
	if http.request(url, _headers(["Prefer: resolution=merge-duplicates,return=minimal"]),
			HTTPClient.METHOD_POST, JSON.stringify(body, "", true, true)) != OK:
		http.queue_free()
		last_settings_error = "nie wyslano zapytania"
		settings_saved.emit(false)


## Pobiera caly zapis jednej fermy tylko do podgladu.
func fetch_farm(code: String) -> void:
	if not is_enabled() or code.is_empty():
		farm_fetched.emit(code, {}, 0, false)
		return
	var url := "%s/rest/v1/%s?player_id=eq.%s&select=payload,updated_at" % [
			_base_url(), _table(), code.uri_encode()]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var json := JSON.new()
				if result != HTTPRequest.RESULT_SUCCESS or status < 200 or status >= 300 \
						or json.parse(_body_text(body)) != OK or typeof(json.data) != TYPE_ARRAY \
						or (json.data as Array).is_empty():
					farm_fetched.emit(code, {}, 0, false)
					return
				var row: Variant = (json.data as Array)[0]
				var payload: Variant = row.get("payload", {}) if typeof(row) == TYPE_DICTIONARY else {}
				farm_fetched.emit(code, payload if typeof(payload) == TYPE_DICTIONARY else {},
						int(row.get("updated_at", 0)) if typeof(row) == TYPE_DICTIONARY else 0, true))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		farm_fetched.emit(code, {}, 0, false)


## 15.3.0 (AD4): zapis cudzej fermy przez admina - TYLKO jesli wiersz sie nie
## zmienil od pobrania (updated_at = base). Gra gracza przy nastepnym zapisie
## zobaczy nowszy wiersz i go pobierze (jak przy przywracaniu).
func patch_farm(code: String, payload: Dictionary, base: int) -> void:
	if not is_enabled():
		farm_patched.emit(code, false)
		return
	var url := "%s/rest/v1/%s?player_id=eq.%s&updated_at=eq.%d" % [_base_url(), _table(), code.uri_encode(), base]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, status: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				var json := JSON.new()
				var ok := result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300 \
						and json.parse(_body_text(body)) == OK and json.data is Array and not (json.data as Array).is_empty()
				farm_patched.emit(code, ok))
	var stamp := maxi(int(GameClock.now()), base + 1)
	if http.request(url, _headers(["Prefer: return=representation"]), HTTPClient.METHOD_PATCH,
			JSON.stringify({"payload": payload, "updated_at": stamp})) != OK:
		http.queue_free()
		farm_patched.emit(code, false)


## Pobiera liste WSZYSTKICH ferm z serwera: kod, czas ostatniego zapisu
## i zdobyte karty ras. Bez reszty zapisu - caly payload kazdej fermy to za
## duzo danych. Tylko do podgladu: nic tu nie zmienia tozsamosci urzadzenia.
func list_farms() -> void:
	if not is_enabled():
		farms_listed.emit([], false)
		return
	# Wiersze rozkazow lisa (lis_...) to nie fermy - nie pokazujemy ich.
	var skip := "&player_id=neq.%s&player_id=neq.%s" % [SETTINGS_ID, CONTESTS_ID]
	for kind: String in ORDER_KINDS + TRANSFER_KINDS + ["pin", REPORT_KIND]:
		skip += "&player_id=not.like.%s_*" % kind
	var url := "%s/rest/v1/%s?select=player_id,updated_at,name:payload->farm_name,unlocked:payload->unlocked,chickens:payload->chickens,zegar:payload->zegar,medale:payload->medals%s&order=updated_at.desc&limit=500" % [
			_base_url(), _table(), skip]
	var http := HTTPRequest.new()
	http.timeout = float(_config.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(result: int, code: int, _head: PackedStringArray, body: PackedByteArray) -> void:
				GameClock.sync_from_headers(_head)  # 15.3.0 (CZ1)
				http.queue_free()
				if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
					farms_listed.emit([], false)
					return
				var json := JSON.new()
				if json.parse(_body_text(body)) != OK or typeof(json.data) != TYPE_ARRAY:
					farms_listed.emit([], false)
					return
				var rows: Array = []
				for raw: Variant in json.data:
					if typeof(raw) != TYPE_DICTIONARY:
						continue
					# Zdobyte karty = lista "unlocked" plus rasy obecne w stadzie
					# (startowe leghorny nie trafialy na liste - poprawka 12.31).
					var owned: Array = []
					var unlocked: Variant = raw.get("unlocked", [])
					if typeof(unlocked) == TYPE_ARRAY:
						for breed_id: Variant in unlocked:
							if not owned.has(str(breed_id)):
								owned.append(str(breed_id))
					var flock: Variant = raw.get("chickens", [])
					if typeof(flock) == TYPE_ARRAY:
						for hen: Variant in flock:
							if typeof(hen) == TYPE_DICTIONARY:
								var breed_id := str(hen.get("breed", ""))
								if not breed_id.is_empty() and not owned.has(breed_id):
									owned.append(breed_id)
					rows.append({
						"player_id": str(raw.get("player_id", "")),
						"updated_at": int(raw.get("updated_at", 0)),
						"name": String(raw.get("name", "")) if typeof(raw.get("name")) == TYPE_STRING else "",
						"unlocked": owned,
						# 15.3.0 (CZ1): ile razy wykryto przestawiony zegar.
						"clock": (raw.get("zegar") as Array).size() if raw.get("zegar") is Array else 0,
						# 15.3.0 (wlasciciel 22.12): medale innych ferm - [zlote, srebrne, brazowe].
						"medals": medal_counts(raw.get("medale")),
					})
				farms_listed.emit(rows, true))
	if http.request(url, _headers(), HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		farms_listed.emit([], false)


## [zlote, srebrne, brazowe] z listy medali fermy (FarmState.medals).
static func medal_counts(list: Variant) -> Array:
	var out := [0, 0, 0]
	if list is Array:
		for m: Variant in list:
			if m is Dictionary:
				var place := int((m as Dictionary).get("m", 0))
				if place >= 1 and place <= 3:
					out[place - 1] += 1
	return out


## Jednozdaniowa diagnoza ostatniej rozmowy z serwerem. Kody HTTP tlumaczymy
## na to, co trzeba z nimi zrobic — sam numer nikomu nic nie mowi.
func describe_last() -> String:
	if last_action.is_empty():
		return tr("DIAG_NONE")
	if last_result != HTTPRequest.RESULT_SUCCESS:
		return tr("DIAG_NO_ANSWER") % [last_action, _result_name(last_result), last_result]
	match last_http_code:
		401, 403:
			return tr("DIAG_FORBIDDEN") % [last_action, last_http_code]
		404:
			return tr("DIAG_NO_TABLE") % last_http_code
		409:
			return tr("DIAG_CONFLICT")
	if last_http_code < 200 or last_http_code >= 300:
		return tr("DIAG_HTTP") % [last_action, last_http_code]
	if last_action == "zapis":
		return tr("DIAG_SAVE_OK")
	if last_rows == 0:
		return tr("DIAG_EMPTY")
	return tr("DIAG_READ_OK") % maxi(last_rows, 0)


## Nazwa powodu, dla ktorego zapytanie w ogole nie doszlo do skutku. Sam numer
## nic nie mowi, a roznica miedzy "nie rozwiazalem nazwy", "nie polaczylem sie"
## i "minal czas" decyduje o tym, gdzie szukac bledu.
func _result_name(code: int) -> String:
	match code:
		HTTPRequest.RESULT_CANT_CONNECT:
			return tr("DIAG_R_CONNECT")
		HTTPRequest.RESULT_CANT_RESOLVE:
			return tr("DIAG_R_RESOLVE")
		HTTPRequest.RESULT_CONNECTION_ERROR:
			return tr("DIAG_R_CONNECTION")
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return tr("DIAG_R_TLS")
		HTTPRequest.RESULT_NO_RESPONSE:
			return tr("DIAG_R_SILENCE")
		HTTPRequest.RESULT_TIMEOUT:
			return tr("DIAG_R_TIMEOUT")
		HTTPRequest.RESULT_REQUEST_FAILED:
			return tr("DIAG_R_REFUSED")
		HTTPRequest.RESULT_BODY_DECOMPRESS_FAILED:
			return tr("DIAG_R_UNPACK")
		HTTPRequest.RESULT_CHUNKED_BODY_SIZE_MISMATCH:
			return tr("DIAG_R_TRUNCATED")
		HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
			return tr("DIAG_R_TOO_BIG")
		HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED:
			return tr("DIAG_R_REDIRECTS")
	return tr("DIAG_R_OTHER")
