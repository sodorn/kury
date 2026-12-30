extends Node
## BZ1 (właściciel 29.12): konta graczy - nazwa + hasło, własne (moduł kont
## Supabase w tym samym projekcie co fermy; bez Google itp.).
##
## 15.3.6 (właściciel 30.12, 00:12): konta dla WSZYSTKICH graczy - okno
## konta zasłania grę, dopóki gracz się nie zaloguje. Starą fermę przypisuje
## się kodem + PIN-em, nowa ferma przypisuje się sama. Baza:
## docs/sql/15.4_konta_pilot.sql + docs/sql/15.4_konta_wszyscy.sql.
## (15.3.5 był pilot - tylko z linkiem ?konta=1 i fermą 111111.)
##
## Po zalogowaniu gra wysyła do bazy przepustkę konta (access token) zamiast
## klucza publicznego - Cloud._headers(). Fermę z właścicielem zmienia tylko
## jej właściciel (strażnik w bazie).

signal changed
## Wynik akcji: action = "rejestracja" / "logowanie" / "przypisanie" / "fermy",
## ok, msg = klucz tekstu do pokazania (pusty przy sukcesie bez komunikatu).
signal result(action: String, ok: bool, msg: String)
signal farms_listed(codes: Array)

const SESSION_PATH := "user://konto.json"
const FLAG_KEY := "kury_konta"
const LOGIN_MIN := 3
const LOGIN_MAX := 20
const PASSWORD_MIN := 8
## Odświeżamy przepustkę, gdy do jej końca zostało mniej niż tyle sekund.
const REFRESH_BEFORE := 300.0

## Sesja w pamieci (15.3.9: tylko po kliknieciu "Zaloguj" w tej grze).
var session: Dictionary = {}
## 15.3.9 (wlasciciel 30.12): zapamietane na urzadzeniu - nazwa gracza i,
## przy "Zapamietaj mnie", przepustka odnawiajaca (refresh token). HASLA NIE
## zapisujemy nigdzie - zamiast niego gra trzyma przepustke, ktora serwer
## moze uniewaznic (wylogowanie, zmiana hasla).
var saved: Dictionary = {}
var remember := true
var _claim_code := ""
## 15.3.7: ostatni blad serwera kont (kod + tekst) - pokazywany w oknie.
var last_error := ""
var _test_mode := false
var _refreshing := false
var _timer: Timer


func _ready() -> void:
	_test_mode = _read_test_flag()
	# 15.3.9: po starcie gry NIKT nie jest zalogowany - gracz klika "Zaloguj"
	# (z zapamietana przepustka albo innym kontem).
	saved = _load_session()
	_timer = Timer.new()
	_timer.wait_time = 60.0
	_timer.autostart = true
	_timer.timeout.connect(_maybe_refresh)
	add_child(_timer)
	Cloud.farm_created.connect(_on_farm_created)


## Nowa ferma (pierwszy zapis na serwerze) - od razu na konto (bez PIN-u).
func _on_farm_created(code: String) -> void:
	if enabled() and logged_in() and code.length() == Cloud.CODE_LENGTH:
		claim(code, "")


## Czy konta są włączone (15.3.6: dla wszystkich; w testach tylko po
## set_test_mode, żeby testy nie łączyły się z serwerem kont).
func enabled() -> bool:
	if (OS.has_environment("KURY_BEZ_SERWERA") or Cloud.is_test_server()) and not _test_mode:
		return false
	return Cloud.is_enabled()


## Tylko dla testów.
func set_test_mode(on: bool) -> void:
	_test_mode = on
	changed.emit()


func logged_in() -> bool:
	return not String(session.get("access_token", "")).is_empty() \
			and not String(session.get("refresh_token", "")).is_empty()


func login_name() -> String:
	return String(session.get("login", ""))


func user_id() -> String:
	return String(session.get("user_id", "")) if logged_in() else ""


## 15.3.9: zapamietana nazwa gracza (do wpisania w okno logowania).
func saved_login() -> String:
	return String(saved.get("login", ""))


## Czy dla tej nazwy jest zapamietane logowanie (bez wpisywania hasla).
func has_saved(login: String) -> bool:
	return not String(saved.get("refresh_token", "")).is_empty() \
			and login.strip_edges().to_lower() == saved_login()


## Przepustka do nagłówka Authorization - pusta, gdy brak ważnej.
func access_token() -> String:
	if not enabled() or not logged_in():
		return ""
	if float(session.get("expires_at", 0.0)) <= _now():
		return ""
	return String(session.get("access_token", ""))


## Wynik zawsze z opoznieniem o klatke - kto wola akcje, zdazy czekac.
func _res(action: String, ok: bool, msg: String) -> void:
	result.emit.call_deferred(action, ok, msg)


# --- zasady --------------------------------------------------------------------

## Pusty tekst = nazwa dobra; inaczej klucz komunikatu.
static func login_problem(login: String) -> String:
	var l := login.strip_edges().to_lower()
	if l.length() < LOGIN_MIN or l.length() > LOGIN_MAX:
		return "KONTO_LOGIN_LENGTH"
	for c in l:
		if not ((c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "_"):
			return "KONTO_LOGIN_CHARS"
	return ""


## Hasło: co najmniej 8 znaków, duża litera i cyfra (właściciel 29.12).
static func password_problem(password: String) -> String:
	if password.length() < PASSWORD_MIN:
		return "KONTO_PASS_SHORT"
	var upper := false
	var digit := false
	for c in password:
		if c >= "0" and c <= "9":
			digit = true
		elif c != c.to_lower() and c == c.to_upper():
			upper = true
	if not upper:
		return "KONTO_PASS_UPPER"
	if not digit:
		return "KONTO_PASS_DIGIT"
	return ""


## Adres techniczny konta (nic na niego nie jest wysyłane).
func _email(login: String) -> String:
	var domain := String(Cloud._config.get("konta_domena", "gracze.kury-gra.pl"))
	return "%s@%s" % [login.strip_edges().to_lower(), domain]


# --- akcje -------------------------------------------------------------------------

func register(login: String, password: String) -> void:
	var problem := login_problem(login)
	if problem.is_empty():
		problem = password_problem(password)
	if not problem.is_empty():
		_res("rejestracja", false, problem)
		return
	_auth("rejestracja", "/auth/v1/signup", {"email": _email(login), "password": password},
			login.strip_edges().to_lower())


func log_in(login: String, password: String) -> void:
	if login_problem(login) != "" or password.is_empty():
		_res("logowanie", false, "KONTO_BAD_LOGIN")
		return
	_auth("logowanie", "/auth/v1/token?grant_type=password",
			{"email": _email(login), "password": password}, login.strip_edges().to_lower())


## 15.3.9: logowanie zapamietana przepustka (pole hasla puste).
func log_in_saved() -> void:
	var token := String(saved.get("refresh_token", ""))
	if token.is_empty():
		_res("logowanie", false, "KONTO_BAD_LOGIN")
		return
	_refreshing = false
	_refresh_with(token, saved_login(), func(ok: bool) -> void:
		if ok:
			_res("logowanie", true, "")
		else:
			saved.erase("refresh_token")
			_write_saved()
			_res("logowanie", false, "KONTO_SAVED_EXPIRED"))


## Wylogowanie: sesja i zapamietana przepustka znikaja, nazwa zostaje.
func log_out() -> void:
	session = {}
	saved.erase("refresh_token")
	_write_saved()
	changed.emit()


## Przypisanie fermy do konta (serwer sprawdza PIN).
func claim(code: String, pin: String) -> void:
	_claim_code = code.strip_edges()
	_rpc("przypisanie", "claim_farm", {"p_code": code.strip_edges(), "p_pin": pin.strip_edges()})


func list_farms() -> void:
	_rpc("fermy", "my_farms", {})


# --- HTTP ----------------------------------------------------------------------------

func _auth(action: String, path: String, body: Dictionary, login: String) -> void:
	if not Cloud.is_enabled():
		_res(action, false, "HINT_CLOUD_OFF")
		return
	_request(path, body, [], func(status: int, data: Variant) -> void:
		if status >= 200 and status < 300 and data is Dictionary \
				and String((data as Dictionary).get("access_token", "")) != "":
			_take_session(data as Dictionary, login)
			_res(action, true, "")
			return
		if status >= 200 and status < 300:
			# Konto założone, ale baza czeka na potwierdzenie maila
			# (w Supabase musi być wyłączone - BEZPIECZENSTWO.md, zadanie D).
			_res(action, false, "KONTO_CONFIRM_ON")
			return
		_res(action, false, _error_key(action, status, data)))


func _rpc(action: String, fn: String, body: Dictionary) -> void:
	if not logged_in():
		_res(action, false, "KONTO_NOT_LOGGED")
		return
	var token := access_token()
	if token.is_empty():
		# Przepustka wygasła - najpierw odśwież, potem ponów.
		_refresh(func(ok: bool) -> void:
			if ok:
				_rpc(action, fn, body)
			else:
				_res(action, false, "KONTO_NOT_LOGGED"))
		return
	_request("/rest/v1/rpc/" + fn, body, ["Authorization: Bearer " + token], func(status: int, data: Variant) -> void:
		if status < 200 or status >= 300:
			_res(action, false, "KONTO_SERVER")
			return
		if action == "fermy":
			var codes: Array = []
			if data is Array:
				for v: Variant in data:
					codes.append(str(v.get("my_farms", v)) if v is Dictionary else str(v))
			farms_listed.emit.call_deferred(codes)
			_res(action, true, "")
			return
		var answer := str(data)
		if answer in ["ok", "juz_twoja"] and _claim_code == Cloud.player_id:
			# 15.3.9: biezaca ferma nalezy teraz do tego konta.
			Game.farm_owner = user_id()
		if answer == "ok":
			_res(action, true, "KONTO_CLAIM_OK")
		elif answer == "juz_twoja":
			_res(action, true, "KONTO_CLAIM_ALREADY")
		else:
			_res(action, false, "KONTO_CLAIM_" + answer.to_upper()))


func _refresh(done: Callable = Callable()) -> void:
	if _refreshing or not logged_in():
		if done.is_valid():
			done.call(false)
		return
	var after := func(ok: bool) -> void:
		if done.is_valid():
			done.call(ok)
	_refresh_with(String(session.get("refresh_token", "")), login_name(), after, true)


func _refresh_with(token: String, login: String, done: Callable, live := false) -> void:
	_refreshing = true
	_request("/auth/v1/token?grant_type=refresh_token", {"refresh_token": token}, [],
			func(status: int, data: Variant) -> void:
				_refreshing = false
				var ok := status >= 200 and status < 300 and data is Dictionary \
						and String((data as Dictionary).get("access_token", "")) != ""
				if ok:
					_take_session(data as Dictionary, login)
				elif live and status >= 400 and status < 500:
					# Przepustka unieważniona (np. hasło zmienione przez admina).
					log_out()
				done.call(ok))


func _maybe_refresh() -> void:
	if enabled() and logged_in() and float(session.get("expires_at", 0.0)) - _now() < REFRESH_BEFORE:
		_refresh()


func _request(path: String, body: Dictionary, extra: Array, done: Callable) -> void:
	var cfg: Dictionary = Cloud._config
	var key := String(cfg.get("api_key", ""))
	var headers := ["apikey: " + key, "Content-Type: application/json"]
	var has_auth := false
	for h: Variant in extra:
		has_auth = has_auth or str(h).begins_with("Authorization:")
	if not has_auth:
		headers.append("Authorization: Bearer " + key)
	headers.append_array(extra)
	var http := HTTPRequest.new()
	http.timeout = float(cfg.get("timeout_seconds", 8))
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(
			func(res: int, status: int, _head: PackedStringArray, raw: PackedByteArray) -> void:
				http.queue_free()
				if res != HTTPRequest.RESULT_SUCCESS:
					done.call(0, null)
					return
				done.call(status, JSON.parse_string(raw.get_string_from_utf8())))
	var url := String(cfg.get("url", "")).rstrip("/") + path
	if http.request(url, PackedStringArray(headers), HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		http.queue_free()
		done.call(0, null)


func _error_key(action: String, status: int, data: Variant) -> String:
	if status == 0:
		return "HINT_SERVER_DOWN"
	var text := ""
	if data is Dictionary:
		var d := data as Dictionary
		text = (str(d.get("error_code", "")) + " " + str(d.get("msg", d.get("error_description", d.get("message", ""))))).to_lower()
	# 15.3.7: szczegol bledu z serwera trafia do okna (diagnoza zgloszen).
	last_error = "%d %s" % [status, text.strip_edges()]
	if action == "rejestracja" and (text.contains("already") or text.contains("exists")):
		return "KONTO_LOGIN_TAKEN"
	if text.contains("not_confirmed") or text.contains("not confirmed"):
		return "KONTO_NOT_CONFIRMED"
	if action == "logowanie" and text.contains("invalid"):
		return "KONTO_BAD_LOGIN"
	if status == 429 or text.contains("rate"):
		return "KONTO_RATE"
	return "KONTO_SERVER"


func _take_session(data: Dictionary, login: String) -> void:
	var user: Dictionary = data.get("user", {}) if data.get("user", {}) is Dictionary else {}
	session = {
		"login": login,
		"user_id": String(user.get("id", session.get("user_id", ""))),
		"access_token": String(data.get("access_token", "")),
		"refresh_token": String(data.get("refresh_token", "")),
		"expires_at": _now() + float(data.get("expires_in", 3600)),
	}
	# 15.3.9: na urzadzeniu nazwa (+ przepustka odnawiajaca przy "Zapamietaj").
	saved = {"login": login}
	if remember:
		saved["refresh_token"] = session["refresh_token"]
	_write_saved()
	changed.emit()


# --- pamięć ----------------------------------------------------------------------------

## Zegar urządzenia (nie GameClock) - porównujemy z ważnością przepustki,
## którą liczymy też od zegara urządzenia.
func _now() -> float:
	return Time.get_unix_time_from_system()


## Plik: {"login", "refresh_token"?} (starszy plik z pelna sesja tez dziala -
## bierzemy z niego tylko nazwe i przepustke odnawiajaca).
func _load_session() -> Dictionary:
	if not FileAccess.file_exists(SESSION_PATH):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SESSION_PATH))
	if not data is Dictionary:
		return {}
	var out := {"login": String((data as Dictionary).get("login", ""))}
	var token := String((data as Dictionary).get("refresh_token", ""))
	if not token.is_empty():
		out["refresh_token"] = token
	return out


func _write_saved() -> void:
	var file := FileAccess.open(SESSION_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(saved))
		file.close()


## ?konta=1 włącza tryb testowy kont (zapamiętany w przeglądarce, bo
## aktualizacja gry przeładowuje stronę bez parametrów); ?konta=0 wyłącza.
func _read_test_flag() -> bool:
	if not OS.has_feature("web"):
		return false
	var query: Variant = JavaScriptBridge.eval("location.search", true)
	var q := str(query) if query != null else ""
	if q.contains("konta=1"):
		JavaScriptBridge.eval("try{localStorage.setItem('%s','1')}catch(e){}" % FLAG_KEY, true)
		return true
	if q.contains("konta=0"):
		JavaScriptBridge.eval("try{localStorage.removeItem('%s')}catch(e){}" % FLAG_KEY, true)
		return false
	var stored: Variant = JavaScriptBridge.eval("(function(){try{return localStorage.getItem('%s')}catch(e){return null}})()" % FLAG_KEY, true)
	return str(stored) == "1"
