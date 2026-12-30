extends Node
## BZ1: test kont z atrapa serwera (tests/konta_mock.py). Uruchamia
## tools/test_konta.sh. Sprawdza: zasady nazwy i hasla, zalozenie konta,
## zajeta nazwa, logowanie, zle haslo, przepustka w naglowku Cloud,
## przypisanie fermy (zly PIN, ok, juz twoja), lista ferm, odswiezenie,
## wylogowanie (naglowek wraca do klucza publicznego).

var ok := 0
var bad := 0


func _check(cond: bool, what: String) -> void:
	if cond:
		ok += 1
	else:
		bad += 1
		print("BLAD: ", what)


func _wait_result() -> Array:
	var r: Array = await Konta.result
	return r


func _ready() -> void:
	var port := OS.get_environment("KONTA_PORT")
	Cloud.use_test_server("http://127.0.0.1:" + port)
	Cloud._config["enabled"] = true
	Cloud._config["api_key"] = "klucz-publiczny"
	Konta.log_out()
	Konta.set_test_mode(true)
	_check(Konta.enabled(), "konta wlaczone w trybie testowym")
	_check(Konta.login_problem("ab") == "KONTO_LOGIN_LENGTH", "nazwa za krotka")
	_check(Konta.login_problem("Ala Kot") == "KONTO_LOGIN_CHARS", "spacja w nazwie")
	_check(Konta.login_problem("ala_kot1") == "", "dobra nazwa")
	_check(Konta.password_problem("Abc1") == "KONTO_PASS_SHORT", "haslo za krotkie")
	_check(Konta.password_problem("abcdefg1") == "KONTO_PASS_UPPER", "haslo bez duzej")
	_check(Konta.password_problem("Abcdefgh") == "KONTO_PASS_DIGIT", "haslo bez cyfry")
	_check(Konta.password_problem("Abcdefg1") == "", "dobre haslo")
	_check(Konta.password_problem("Źdźbło123") == "", "duza polska litera liczy sie")
	Konta.register("tester", "slabe")
	var r := await _wait_result()
	_check(not r[1] and r[2] == "KONTO_PASS_SHORT", "slabe haslo odrzucone bez serwera %s" % str(r))
	Konta.register("Tester", "Mocne123")
	r = await _wait_result()
	_check(r[1] and Konta.logged_in() and Konta.login_name() == "tester", "konto zalozone %s" % str(r))
	var head := "\n".join(Cloud._headers())
	_check(head.contains("Authorization: Bearer a") and head.contains("apikey: klucz-publiczny"),
			"Cloud pisze z przepustka konta")
	Konta.log_out()
	_check("\n".join(Cloud._headers()).contains("Authorization: Bearer klucz-publiczny"), "po wylogowaniu klucz publiczny")
	Konta.register("tester", "Mocne123")
	r = await _wait_result()
	_check(not r[1] and r[2] == "KONTO_LOGIN_TAKEN", "nazwa zajeta %s" % str(r))
	Konta.log_in("tester", "Zle12345")
	r = await _wait_result()
	_check(not r[1] and r[2] == "KONTO_BAD_LOGIN", "zle haslo %s" % str(r))
	Konta.log_in("tester", "Mocne123")
	r = await _wait_result()
	_check(r[1] and Konta.logged_in(), "logowanie %s" % str(r))
	Konta.claim("111111", "1234")
	r = await _wait_result()
	_check(not r[1] and r[2] == "KONTO_CLAIM_ZLY_PIN", "zly PIN %s" % str(r))
	Konta.claim("999999", "0000")
	r = await _wait_result()
	_check(not r[1] and r[2] == "KONTO_CLAIM_BRAK_FERMY", "brak fermy %s" % str(r))
	Konta.claim("111111", "0000")
	r = await _wait_result()
	_check(r[1] and r[2] == "KONTO_CLAIM_OK", "przypisanie %s" % str(r))
	Konta.claim("111111", "0000")
	r = await _wait_result()
	_check(r[1] and r[2] == "KONTO_CLAIM_ALREADY", "juz twoja %s" % str(r))
	Konta.list_farms()
	var farms: Array = await Konta.farms_listed
	_check(farms == ["111111"], "lista ferm %s" % str(farms))
	# Przepustka wygasla -> claim sam odswieza i ponawia.
	Konta.session["expires_at"] = 0.0
	var old_token := String(Konta.session["access_token"])
	Konta.list_farms()
	farms = await Konta.farms_listed
	_check(farms == ["111111"] and String(Konta.session["access_token"]) != old_token, "odswiezenie przepustki")
	# 15.3.9: na urzadzeniu nazwa + przepustka odnawiajaca, bez hasla i bez
	# automatycznego logowania po starcie.
	var saved := Konta._load_session()
	_check(String(saved.get("login", "")) == "tester" and saved.has("refresh_token")
			and not saved.has("access_token") and not FileAccess.get_file_as_string(Konta.SESSION_PATH).contains("Mocne123"),
			"zapamietane: nazwa + przepustka, bez hasla")
	Konta.session = {}
	_check(not Konta.logged_in() and Konta.has_saved("tester"), "po starcie niezalogowany, logowanie zapamietane")
	await get_tree().process_frame
	Konta.log_in_saved()
	r = await _wait_result()
	_check(r[1] and Konta.logged_in() and Konta.login_name() == "tester", "Zaloguj z zapamietana przepustka %s" % str(r))
	Konta.log_out()
	_check(not Konta.has_saved("tester") and Konta.saved_login() == "tester", "wylogowanie kasuje przepustke, nazwa zostaje")
	Konta.remember = false
	Konta.log_in("tester", "Mocne123")
	r = await _wait_result()
	_check(r[1] and not Konta._load_session().has("refresh_token"), "bez Zapamietaj - przepustka nie zostaje na urzadzeniu")
	Konta.remember = true
	# Ferma cudzego konta: dostep tylko dla wlasciciela.
	_check(Game.farm_access_ok("") and Game.farm_access_ok(Konta.user_id())
			and not Game.farm_access_ok("inne-konto"), "ferma konta - tylko dla wlasciciela")
	Konta.log_out()
	Konta.set_test_mode(false)
	print("TESTY KONT: %d OK, %d BLEDOW" % [ok, bad])
	get_tree().quit(1 if bad > 0 else 0)
