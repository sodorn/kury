extends Node
## Autoload "Game": wlasciciel stanu gry i jedyne miejsce, ktore go zmienia.
## UI czyta Game.state, wywoluje te metody i slucha sygnalow z Events.

## Co ile sekund zapisywac stan. Przegladarka nie zawsze zdazy zglosic
## zamkniecie karty, wiec nie opieramy sie wylacznie na zapisie przy wyjsciu.
const AUTOSAVE_SECONDS := 8.0
## Ile czekamy na odpowiedz serwera przy starcie, zanim ruszymy z lokalnym zapisem.
const CLOUD_WAIT_SECONDS := 6.0
## Najdluzszy odstep miedzy klatkami, ktory jeszcze uznajemy za normalna gre.
## Wiekszy oznacza, ze petla stanela (uspiony laptop, zawieszona karta) —
## wtedy nie ufamy roznicy zegara i bierzemy delte klatki, a reszte nadrobi
## zapis przy nastepnym wczytaniu.
const MAX_LIVE_STEP := 30.0

var state: FarmState

var _reported_no_feed := false
var _shown_feed := -1
var _autosave_left := AUTOSAVE_SECONDS
var _started := false
## GAME OVER zgloszone dla obecnej fermy (raz, do restartu).
var _game_over_sent := false
## Test dymny wylacza GAME OVER poza wlasnym testem: grzebie w stanie gry
## (np. stado bez koguta i bez grosza) i pelnoekranowa plansza zaslonilaby
## reszte sprawdzen.
var game_over_enabled := true
## Zegar scienny z poprzedniej klatki.
var _last_tick := 0.0
## 15.3.0 (CZ1): zegar odporny na przestawianie (GameClock).
## Ostatnio widziana epoka zegara - przy PIERWSZYM ustawieniu od serwera skok
## czasu (zegar telefonu -> serwer) nie jest nadrabiany jako granie.
var _clock_epoch := 0
## Czas zapisu wczytanej fermy (-1 = nowa ferma) i sekundy rozliczone od
## wczytania (gra + czas w tle) - z nich liczymy nadrabianie po odpowiedzi serwera.
var _load_saved_at := -1.0
var _accounted := 0.0
## Wczytana ferma czeka na godzine z serwera, zanim nadrobi nieobecnosc.
var _awaiting_clock := false
## Czas uzbierany, gdy okno bylo nieaktywne. Rozliczany po powrocie.
var _away_seconds := 0.0
## Gracz przepisal kod farmy z innego urzadzenia. Wtedy zapis z serwera
## wygrywa niezaleznie od tego, co lezy lokalnie — inaczej swiezy zapis
## nowego telefonu przykrylby farme, po ktora gracz wlasnie siegnal.
var _force_pull := false
## Na tym urzadzeniu nie bylo jeszcze zadnego zapisu. Ekran powitalny
## sprawdza to przy starcie i pyta: nowa farma czy wczytanie po kodzie.
var is_new_player := false
## Kod, po ktory wlasnie siegnelismy. Odpowiedzi serwera na starsze
## zapytania moga przyjsc pozniej, wiec sprawdzamy, ze dotycza tego kodu.
var _restore_code := ""
## 13.6.0: zapis na serwer dopiero po pierwszym udanym pobraniu - inaczej
## stara karta/telefon zdazy wyslac swoj stan, zanim zobaczy nowszy.
var _cloud_synced := false
var _pull_retry_left := 0.0
const PULL_RETRY_SECONDS := 30.0
## Ferma zalozona w tej sesji przyciskiem "Nowa farma" - jesli jej
## wylosowany kod okaze sie zajety, losujemy inny zamiast przejmowac cudza.
var _fresh_farm := false
## Pobranie po konflikcie zapisu: stan z serwera wygrywa bezwarunkowo.
var _conflict_pull := false


func _ready() -> void:
	# 13.0.1 (wlasciciel 27.11): kazdy przycisk mruga po nacisnieciu, zeby
	# bylo widac, ze klikniecie przeszlo.
	get_tree().node_added.connect(_on_node_added)
	Cloud.pulled.connect(_on_cloud_pulled)
	Cloud.push_conflict.connect(_on_push_conflict)
	Cloud.settings_fetched.connect(_on_settings_fetched)
	Cloud.pin_fetched.connect(_on_pin_fetched)
	Cloud.settings_saved.connect(_on_settings_saved)
	Cloud.contests_fetched.connect(_on_contests_fetched)
	Cloud.contest_entries_fetched.connect(_on_contest_entries_fetched)
	# 13.7.0: tempo gry z ostatniego pobrania - zanim nadrobimy nieobecnosc.
	Czas.load_cache()
	apply_day_hours()
	_load_admin_draft()
	Cloud.order_found.connect(_on_order)
	Cloud.order_sent.connect(_on_order_sent)
	Cloud.transfer_sent.connect(_on_transfer_sent)
	Cloud.transfers_found.connect(_on_transfers)
	Cloud.snapshot_done.connect(_on_snapshot_done)
	load_or_start()


func _notification(what: int) -> void:
	# Telefon usypiajacy aplikacje, zamykana karta, zamykane okno.
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST,
			NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_EXIT_TREE]:
		save()
	# Przejscie na inna karte albo inne okno to w przegladarce ostatni pewny
	# moment, w ktorym gra jeszcze dziala. Potem Chrome potrafi zamrozic
	# strone i nie zglosic juz niczego. Zapisujemy wiec od razu, zeby na
	# serwerze zawsze lezal stan z chwili odejscia od gry.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		save()


func _process(delta: float) -> void:
	if state == null:
		return
	apply_day_hours()
	_paruvex_loading_tick(delta)

	# Symulacje prowadzi zegar scienny, a nie delta klatki. Przegladarka
	# zwalnia petle gry w karcie w tle, a telefon potrafi zamrozic strone
	# calkiem. Zmierzone w Chrome: po stu sekundach w tle gra naliczala sobie
	# 21% tego czasu.
	var now := GameClock.now()
	if GameClock.epoch != _clock_epoch:
		_on_clock_sync(_clock_epoch == 0, now, delta)
	var elapsed := now - _last_tick
	_last_tick = now
	# Cofniety zegar systemowy albo pierwsza klatka: bierzemy delte.
	if elapsed <= 0.0:
		elapsed = maxf(delta, 0.0)
	_accounted += elapsed
	# 15.3.0 (CZ1): serwer odpowiada, a godziny nie widac (naglowek Date
	# niedostepny) - po minucie wracamy do zegara urzadzenia, zeby uczciwy
	# gracz nie stracil nadrabiania. Zostaje slad w Cloud.last_action.
	if _awaiting_clock and _accounted > 60.0 and Cloud.online and not GameClock.synced:
		Cloud.last_action = "brak godziny serwera"
		GameClock.sync(Time.get_unix_time_from_system())
	if _pending_gap > 0.0:
		_pending_gap_wait -= elapsed
		if _pending_gap_wait <= 0.0:
			_flush_pending_gap()
	# 14.1.1: admin zatrzymal gre - czas stoi, nic sie nie dzieje (tylko
	# pytamy serwer, kiedy wznowienie, i zapisujemy).
	if Czas.frozen_now():
		_away_seconds = 0.0
		_check_settings(elapsed)
		_autosave_left -= elapsed
		if _autosave_left <= 0.0:
			_autosave_left = AUTOSAVE_SECONDS
			_autosave()
		return
	apply_gap(elapsed)
	_check_settings(elapsed)
	_check_paruvex(true)
	_check_fox_order(elapsed)
	_check_curse_end()
	check_special_order()

	var feed_now := int(floor(state.feed))
	if feed_now != _shown_feed:
		_shown_feed = feed_now
		Events.resources_changed.emit()

	_check_unlocks()
	_check_win()
	check_subsidy()
	_check_game_over()

	# Odliczanie do autozapisu idzie ZEGAREM SCIENNYM, nie delta klatki.
	# W karcie w tle przegladarka zwalnia petle gry kilkukrotnie, wiec przy
	# delcie "co osiem sekund" robilo sie co kilka minut.
	_autosave_left -= elapsed
	if _autosave_left <= 0.0:
		_autosave_left = AUTOSAVE_SECONDS
		_autosave()
	# Serwer nie odpowiedzial przy starcie: ponawiamy pobranie, bo bez
	# niego nic nie wysylamy (patrz `may_push_to_cloud`).
	if Cloud.is_enabled() and not _cloud_synced and not _force_pull and not is_new_player \
			and not farm_locked:
		_pull_retry_left -= elapsed
		if _pull_retry_left <= 0.0:
			_pull_retry_left = PULL_RETRY_SECONDS
			Cloud.pull()


## Rozlicza czas, ktory uplynal od poprzedniej klatki. Wydzielone z `_process`,
## zeby dalo sie to przetestowac bez uruchamiania calej gry.
##
## Trzy przypadki:
##  - okno nieaktywne: czas zbiera sie w `_away_seconds` i czeka na powrot.
##    Rozliczanie go co klatke gubiloby odstepy ponizej sekundy, a komunikat
##    powitalny lecialby w kolko do pustego ekranu;
##  - dziura dluzsza niz `MAX_LIVE_STEP`: petla gry stanela (zminimalizowana
##    przegladarka na telefonie zamraza strone calkiem). Taki czas rozliczamy
##    jak offline. Wczesniej byl po prostu wyrzucany, przez co po powrocie do
##    gry nic sie nie dzialo, a jaja ladowaly na wybiegu zamiast w magazynie;
##  - zwykla klatka: normalny krok symulacji.
##
## `focused` wstrzykuje sie w testach; w grze bierze sie z okna.
## Zwraca true, gdy czas poszedl sciezka offline.
func apply_gap(elapsed: float, focused: bool = DisplayServer.window_is_focused()) -> bool:
	if not focused:
		_away_seconds += elapsed
		return false
	var pending := _away_seconds + elapsed
	_away_seconds = 0.0
	if pending > MAX_LIVE_STEP:
		_apply_elapsed(pending)
		return true
	# 13.7.0: symulacja dostaje sekundy ZEGARA; tempo kazdej grupy (Czas)
	# przelicza sama.
	_report(Simulation.advance(state, pending))
	return false


## Zglasza do UI, co przyniosl ostatni krok symulacji.
func _report(result: Dictionary) -> void:
	_journal_result(result, GameClock.now())
	# Ostrzezenie o braku paszy pokazujemy raz, przy przejsciu w glod,
	# a nie co klatke.
	var hungry := bool(result["out_of_feed"]) and not state.chickens.is_empty()
	if hungry and not _reported_no_feed:
		# Pusty magazyn zatrzymuje cale gospodarstwo: stado przestaje niesc,
		# inkubator i odchow staja, a po chwili zaczynaja padac kury. Na tyle
		# powazne, zeby przerwac gre okienkiem, a nie znikajacym paskiem.
		Events.alert.emit(tr("ALERT_NO_FEED_TITLE"), tr("ALERT_NO_FEED_BODY"))
	_reported_no_feed = hungry

	var laid := int(result["eggs_laid"])
	if laid > 0:
		Events.eggs_laid.emit(laid)
		Events.resources_changed.emit()
	if int(result["hatched"]) > 0 or int(result["grown_up"]) > 0:
		Events.resources_changed.emit()

	# Choroba (12.20): okienko tylko przy WYBUCHU ogniska. Kolejne zarazenia
	# co minute widac na wybiegu (zielona poswiata), wiec okienko co minute
	# byloby tylko zawalidroga.
	# 14.2.0 (ZW1): ostrzezenie przed zaraza od zwlok i sama zaraza od zwlok.
	if int(result.get("corpse_warning", 0)) > 0:
		Events.notice.emit(tr("HINT_CORPSE_WARNING") % NumberFormat.duration(Czas.to_real("zwloki",
				float(GameData.balance().get("disease", {}).get("corpse_warn_seconds", 0.0)))))
	if int(result.get("corpse_plague", 0)) > 0:
		Events.alert.emit(tr("ALERT_CORPSE_PLAGUE_TITLE"), tr("ALERT_CORPSE_PLAGUE_BODY") % _breed_name(
				String(result.get("outbreak_breed", state.outbreak_breed))))
	elif int(result.get("outbreak", 0)) > 0:
		Events.alert.emit(tr("ALERT_SICK_TITLE"), tr("ALERT_SICK_BODY") % _breed_name(
				String(result.get("outbreak_breed", state.outbreak_breed))))
		Events.resources_changed.emit()
	# 13.1.0: zaraza zmutowala i przeskoczyla na inna rase.
	if result.has("outbreak_jump"):
		var stage := int(result.get("outbreak_jump_stage", 1))
		Events.alert.emit(tr("ALERT_MUTATION_TITLE"), tr("ALERT_MUTATION_BODY_%d" % clampi(stage, 1, 2))
				% _breed_name(String(result["outbreak_jump"])))
		Events.resources_changed.emit()
	if int(result.get("dog_died", 0)) > 0:
		Events.alert.emit(tr("ALERT_DOG_DIED_TITLE"), tr("ALERT_DOG_DIED_BODY") % _dog_name(
				int(result["dog_died"])))
	if int(result.get("outbreak_over", 0)) > 0:
		Events.notice.emit(tr("HINT_OUTBREAK_OVER") % [int(result.get("outbreak_dead", 0)),
				int(result.get("outbreak_saved", 0))])
		Events.resources_changed.emit()
	if int(result.get("fox_massacre", 0)) > 0:
		Events.notice.emit(tr("HINT_FOX_MASSACRE"))
	var died_disease := int(result["died_disease"])
	if died_disease > 0:
		Events.notice.emit(tr("HINT_DIED_DISEASE") % died_disease)
		Events.resources_changed.emit()
	var died_hunger := int(result["died_hunger"])
	if died_hunger > 0:
		Events.notice.emit(tr("HINT_DIED_HUNGER") % died_hunger)
		Events.resources_changed.emit()
	# 15.0.0 (KW1): smierc ze starosci - dymek i odswiezenie (zwloki na wybiegu).
	var died_old := int(result.get("died_old", 0))
	if died_old > 0:
		Events.notice.emit(tr("HINT_DIED_OLD") % died_old)
		Events.resources_changed.emit()
	for id in result.get("built", []):
		_announce_built(String(id))
		Events.resources_changed.emit()
	_fire_results(result)
	_magic_results(result)
	if int(result.get("fox_lurking", 0)) > 0:
		Events.notice.emit(tr("HINT_FOX_LURKING"))
		Events.fox_lurking.emit(state.fox_lurk_left)
	# Zawrocony lis tez zasluguje na slowo — inaczej gracz nie widzi,
	# za co zaplacil za plot.
	if int(result["fox_blocked"]) > 0:
		# 14.2.0 (LS1): w nocy kury sa w kurniku - to kurnik zatrzymal lisa
		# (szansa wg poziomu kurnika), w dzien plot. Podajemy szanse.
		if int(result.get("fox_blocked_night", 0)) > 0:
			Events.notice.emit(tr("HINT_FOX_BLOCKED_NIGHT") % roundi(state.night_coop_block() * 100.0))
		else:
			Events.notice.emit(tr("HINT_FOX_BLOCKED") % roundi(state.fox_block_chance() * 100.0))
		Events.fox_repelled.emit()
	var arrived := int(result["fox_arrived"])
	if arrived > 0:
		# 15.3.0 (LJ1): liczymy ofiary wizyty w grze - na koniec wpis w dzienniku.
		_live_fox = true
		_live_fox_taken = 0
		_live_fox_massacre = state.fox_massacre
		Events.fox_arrived.emit(state.fox_kill_left, state.fox_visit_left)
		# Gracz ma wiedziec, ze pies pracuje — inaczej 200 zl wyglada
		# jak wyrzucone w bloto.
		Events.notice.emit(tr("HINT_FOX_HERE_DOG") if state.dog_level > 0 else tr("HINT_FOX_HERE"))
	var fox := int(result["fox_took"])
	if _live_fox:
		_live_fox_taken += fox
	if fox > 0:
		Events.fox_visited.emit(fox)
		Events.fox_victims.emit(result.get("fox_victims", []))
		Events.notice.emit(tr("HINT_FOX") % fox)
		Events.resources_changed.emit()
	_report_fox_end(result)


func _check_unlocks() -> void:
	pass


func _check_win() -> void:
	var reason := Simulation.check_win(state)
	if reason.is_empty():
		return
	Events.game_won.emit(reason)
	save()


## Bankructwo: brak pary do rozrodu i brak pieniedzy, zeby ja odtworzyc.
## Zgloszone raz; plansza GAME OVER ma tylko przycisk "od nowa".
## 13.8.1: godziny dnia sa GLOBALNE (Czas.hours, ustawia admin i wysyla na
## wszystkie fermy). Pola FarmState.fixed_hours / day_*_hour z 13.8.0 zostaja
## w zapisie, ale nic juz z nich nie czyta.
func apply_day_hours() -> void:
	var h := Czas.hours
	Daylight.configure(bool(h["stale"]), int(h["od"]), int(h["do"]))


## 14.2.0 (GO1, wlasciciel 1.12): doplaty z ARiMR (przelacznik admina,
## domyslnie wlaczone). Raz na dobe kalendarzowa 10 zl za kazda dorosla kure;
## ferma z 0 kur (bez pisklat i jaj w inkubatorze) - raz na dobe POMOC
## INTERWENCYJNA 100 zl x poziom kurnika. Zwraca true, gdy cos wyplacono.
func check_subsidy(now: float = -1.0) -> bool:
	if state == null or not _started or not Czas.switch_on("doplaty"):
		return false
	if now < 0.0:
		now = GameClock.now()
	var today := FarmState.day_index(now)
	var cfg: Dictionary = GameData.balance().get("subsidy", {})
	var paid := false
	if subsidy_needed(state):
		# 14.2.4 (wlasciciel 1.12): pomoc JEDNORAZOWA - drugi raz dopiero,
		# gdy ferma znow miala kure i znow ja stracila.
		if not state.rescue_used:
			state.rescue_used = true
			state.subsidy_day = today
			var rescue := float(cfg.get("rescue_per_coop_level", 100)) * (state.coop_level + 1)
			state.money += rescue
			Events.alert.emit(tr("ALERT_SUBSIDY_TITLE"), tr("ALERT_SUBSIDY_BODY") % NumberFormat.money(rescue))
			journal(tr("JOURNAL_RESCUE") % NumberFormat.money(rescue))
			paid = true
	else:
		if state.laying_hen_count() > 0:
			state.rescue_used = false
		if state.daily_subsidy_day == today:
			return false
		state.daily_subsidy_day = today
		var hens := state.laying_hen_count()
		var amount := float(cfg.get("per_hen", 10)) * hens
		if amount > 0.0:
			state.money += amount
			Events.notice.emit(tr("HINT_DAILY_SUBSIDY") % [NumberFormat.money(amount), hens])
			journal(tr("HINT_DAILY_SUBSIDY") % [NumberFormat.money(amount), hens], -1.0, false)
			paid = true
	if paid:
		Events.resources_changed.emit()
		save()
	return paid


## Ferma z 0 kur - bez pisklat i jaj w inkubatorze (z nich jeszcze cos bedzie).
static func subsidy_needed(farm: FarmState) -> bool:
	if not farm.chicks.is_empty() or not farm.incubating.is_empty():
		return false
	for bird: Chicken in farm.chickens:
		if not bird.is_rooster and not bird.sick:
			return false
	return true


func _check_game_over() -> void:
	if _game_over_sent or not game_over_enabled or not _started or state == null:
		return
	# 14.2.0 (GO1): przy wlaczonych doplatach ARiMR przegrac sie nie da.
	if Czas.switch_on("doplaty"):
		return
	if not Simulation.check_bankrupt(state):
		return
	_game_over_sent = true
	Events.game_over.emit()


## Nowa ferma po bankructwie POD TYM SAMYM KODEM: wlasciciel zna swoj kod
## na pamiec, wiec zmiana kodu przy przegranej tylko by przeszkadzala.
func restart_after_game_over() -> void:
	SaveGame.clear()
	new_game()
	state.intro_seen = true
	state.tutorial_seen = true
	save()


## Wczytuje stan: najpierw lokalnie, potem (jesli wlaczony) z serwera.
func load_or_start() -> void:
	var loaded := SaveGame.load_state()
	if loaded.is_empty():
		# Nikt jeszcze nie gral na tym urzadzeniu. Ekran powitalny zapyta,
		# czy zakladamy nowa farme, czy wracamy do istniejacej po kodzie.
		is_new_player = true
		new_game()
	else:
		_apply_loaded(loaded)
	_started = true
	_cloud_synced = false
	Cloud.base_updated_at = Cloud.stored_base(Cloud.player_id)
	if Cloud.is_enabled() and not is_new_player:
		_pull_retry_left = PULL_RETRY_SECONDS
		Cloud.pull()


## Ekran powitalny pokazuje sie przy KAZDYM uruchomieniu gry. Wlasciciel
## poprosil o to wprost: przy testowaniu chce miec kod farmy pod reka bez
## szukania go w Kurniku. Dla gracza z farma pierwszym przyciskiem jest
## "Graj dalej", wiec jedno dotkniecie wraca do gry.
func should_show_intro() -> bool:
	# Wyjatek: strona przeladowala sie SAMA, bo przyszla nowa wersja gry.
	# Stan zostal zapisany sekunde wczesniej, wiec pytanie o kod tylko
	# wyrzucaloby gracza z gry w srodku zabawy.
	if Updater.just_updated:
		return false
	# 14.9.0 (LG1, wlasciciel 13.12): ekran z kodem tylko dla urzadzenia bez
	# zapisu (nowe urzadzenie / wyczyszczone dane) albo gdy admin wlaczy
	# wymog kodu w balansie. Zwykle przeladowanie strony - od razu gra.
	return is_new_player or must_enter_code()


## Zamyka sprawe ekranu powitalnego, zeby wiecej nie wyskakiwal.
func mark_intro_seen() -> void:
	is_new_player = false
	if state != null and not state.intro_seen:
		state.intro_seen = true
		save()


## Wstrzymuje gospodarstwo na czas ekranu powitalnego — inaczej kury
## zaczynaly by jesc i znosic, zanim gracz w ogole zobaczy wybieg.
func pause_simulation(paused: bool) -> void:
	set_process(not paused)
	if not paused:
		# Zegar scienny stal w miejscu, wiec zaczynamy liczyc od teraz.
		_last_tick = GameClock.now()
		_away_seconds = 0.0


## Serwer odpowiedzial. Jesli ma nowszy zapis niz lokalny, bierzemy jego.
func _on_cloud_pulled(payload: Dictionary, ok: bool, for_player: String) -> void:
	# Odpowiedz na startowe pobranie moze przyjsc juz po tym, jak gracz
	# wpisal kod. Taka spozniona odpowiedz nie moze ani skasowac oczekiwania
	# na wlasciwa farme, ani podmienic stanu gry.
	if _force_pull and for_player != _restore_code:
		return
	var forced := _force_pull
	_force_pull = false
	_restore_code = ""
	# 13.0: ferma admina 000000 do testow - gdy jej jeszcze nie ma na
	# serwerze, zakladamy ja pod tym kodem zamiast zglaszac "nie ma farmy".
	if forced and ok and payload.is_empty() and for_player == ADMIN_CODE:
		SaveGame.clear()
		Cloud.set_player_id(ADMIN_CODE)
		_owned_code = ADMIN_CODE
		_cloud_synced = true
		new_game()
		state.intro_seen = true
		save()
		Events.resources_changed.emit()
		Events.farm_loaded.emit()
		Events.notice.emit(tr("HINT_ADMIN_FARM"))
		return
	var conflict := _conflict_pull
	if ok and payload.is_empty() and not forced and for_player == Cloud.player_id:
		# Serwer odpowiedzial: tej farmy u niego nie ma. Mozna ja zalozyc.
		_cloud_synced = true
		_conflict_pull = false
		Cloud.base_updated_at = -1
	if not ok or payload.is_empty():
		if forced:
			# Rozrozniamy dwa zupelnie rozne klopoty: serwer nie odpowiada
			# (brak sieci, brak tabeli, zly klucz) kontra serwer odpowiedzial,
			# ale farmy o takim kodzie u niego nie ma.
			Events.notice.emit(tr("HINT_CODE_NOT_FOUND") if ok else tr("HINT_SERVER_DOWN"))
		return
	var remote := SaveGame.from_dict(payload)
	if remote.is_empty():
		if forced:
			Events.notice.emit(tr("HINT_SAVE_BROKEN"))
		return
	# 15.3.9 (wlasciciel 30.12): ferma przypisana do konta NIE otwiera sie
	# samym kodem - tylko po zalogowaniu na konto wlasciciela.
	if not farm_access_ok(Cloud.pulled_owner):
		if forced:
			Events.notice.emit(tr("KONTO_FARM_LOCKED") % for_player)
			# 15.3.10: od razu okno logowania na konto.
			KontoPanel.open(get_tree().root)
			return
		if for_player == Cloud.player_id:
			farm_locked = true
			farm_owner = Cloud.pulled_owner
			KontoPanel.open(get_tree().root)
		return
	# 14.2.0 (PN1): ferma z PIN-em - najpierw PIN (chyba ze to urzadzenie
	# go juz zna). Ferma czeka w `_pin_wait`.
	# 14.2.3: PIN takze dla fermy admina (wlasciciel 1.12).
	if forced and not _pin_passed.has(for_player) \
			and Cloud.is_enabled() and (not Cloud.is_test_server() or pin_check_in_tests):
		_pin_wait = {"code": for_player, "payload": payload, "stamp": Cloud.pulled_updated_at}
		Cloud.fetch_pin(for_player)
		return
	_pin_passed.erase(for_player)
	# Serwer oddal farme — dopiero teraz urzadzenie przyjmuje jej kod.
	if forced:
		Cloud.set_player_id(for_player)
		_owned_code = for_player
	elif for_player != Cloud.player_id:
		return
	_conflict_pull = false
	var remote_stamp := Cloud.pulled_updated_at
	# 13.6.0 - kto ma racje, lokalny stan czy serwer? Rozstrzyga stempel
	# wiersza na serwerze, a NIE zegar urzadzenia: stara karta zapisuje sie
	# ze swiezym czasem i wygladala na nowsza (tak cofnela sie ferma 784697).
	# Serwer ma dalej ten sam stempel, od ktorego wyszlismy -> nikt inny nic
	# nie zapisal, lokalny stan jest nowszy albo rowny. Kazdy inny przypadek
	# (inny stempel, brak wiedzy, konflikt zapisu) -> wygrywa serwer.
	var keep_local := not forced and not conflict \
			and Cloud.base_updated_at >= 0 and remote_stamp == Cloud.base_updated_at
	_cloud_synced = true
	farm_owner = Cloud.pulled_owner
	farm_locked = false
	Cloud.set_base(remote_stamp)
	if keep_local:
		return
	_apply_loaded(remote)
	save()
	if forced:
		journal(tr("JOURNAL_LOADED"))
		Events.farm_loaded.emit()
		Events.notice.emit(tr("HINT_CODE_RESTORED"))
	elif conflict:
		Events.notice.emit(tr("HINT_CLOUD_CONFLICT"))
	else:
		Events.notice.emit(tr("HINT_CLOUD_LOADED"))


## Serwer odrzucil zapis: ktos (inne urzadzenie, druga karta, stara wersja
## gry) zapisal te ferme po nas. Nie nadpisujemy - pobieramy jego stan.
func _on_push_conflict(was_insert: bool) -> void:
	if was_insert and _fresh_farm:
		# Wylosowany kod nowej fermy jest juz zajety przez kogos innego.
		Cloud.new_player_id()
		_owned_code = Cloud.player_id
		return
	_cloud_synced = false
	_conflict_pull = true
	_pull_retry_left = PULL_RETRY_SECONDS
	Cloud.pull()


## 15.3.0 (IN1): "Kurnik: 174 ptaki + 91 piskląt + 5 jaj = 270 z 270 miejsc".
func coop_line_text() -> String:
	var used := state.coop_occupied() + state.coop_reserved()
	return tr("PANEL_COOP_LINE") % [
			NumberFormat.count(state.coop_occupied(), "ptak", "ptaki", "ptaków"),
			NumberFormat.count(state.chicks.size(), "pisklę", "pisklęta", "piskląt"),
			NumberFormat.count(state.incubating.size(), "jajo", "jaja", "jaj"),
			used, state.coop_capacity()]


# --- 15.3.0 (ZM1): zamowienia specjalne ------------------------------------

const TRAIT_KEYS := ["strength", "beauty", "resistance"]


func _order_cfg() -> Dictionary:
	return GameData.balance().get("zamowienia", {})


## Sredni poziom budynkow (kurnik, magazyn, inkubator, plot; liczone od 1).
func order_avg_level() -> float:
	return float(state.coop_level + state.storage_level + state.incubator_level + state.guard_level + 4) / 4.0


## Najwieksze zamowienie przy obecnych budynkach (N); prawdziwe N jest
## mniejsze, gdy gracz nie ma tylu ptakow (15.3.1, ZM2).
func order_size() -> int:
	var cfg := _order_cfg()
	return int(round(float(cfg.get("n_base", 2.0)) + float(cfg.get("n_per_level", 1.5)) * order_avg_level()))


## Raz na dobe (polska) losuje zamowienie na losowa godzine 8-20; wazne 24 h.
## Wywolywane co klatke i w testach z podanym czasem.
func check_special_order(now: float = -1.0) -> void:
	if state == null or not bool(_order_cfg().get("on", true)):
		return
	if now < 0.0:
		now = GameClock.now()
	_fix_old_order()
	var o := state.order
	# 15.3.4 (ZM3, wlasciciel 29.12): zamowienie wazne do konca SWOJEJ polskiej
	# doby; o polnocy przepada, a nowe jest od razu (przy wejsciu / w grze).
	var status := String(o.get("status", ""))
	if (status == "open" or status == "") and not o.is_empty() and now >= order_end(o):
		if status == "open":
			journal(tr("JOURNAL_ORDER_LOST") % order_text(o), order_end(o))
		o["status"] = "lost"
		Events.resources_changed.emit()
	var today := Daylight.polish_day(now)
	if int(o.get("day", -1)) != today:
		state.order = _roll_order(today, now)
		o = state.order
	# 15.3.4: zamowienie wylosowane przed 15.3.4 na pozniejsza godzine - od razu.
	if String(o.get("status", "")) == "" and not o.is_empty():
		o["at"] = minf(float(o.get("at", now)), now)
		o["status"] = "open"
		journal(tr("JOURNAL_ORDER_NEW") % [order_text(o), NumberFormat.money(float(o["price"]) * int(o["n"]))], float(o["at"]))
		Events.notice.emit(tr("HINT_ORDER_NEW"))
		Events.resources_changed.emit()


## 15.3.4 (ZM3): koniec waznosci zamowienia - polnoc konczaca jego dobe.
func order_end(o: Dictionary) -> float:
	return Daylight.polish_unix(int(o.get("day", Daylight.polish_day(GameClock.now()))) + 1, 0)


## 15.3.1 (ZM2, wlasciciel 22.12): zamowienie liczone z TEGO, co gracz ma.
## Ile sekund prawdziwego czasu trwa wyklucie + odchow pisklecia tej rasy.
func order_breed_seconds(breed_id: String) -> float:
	var b := GameData.breed(breed_id)
	return Czas.to_real("inkubacja", float(b.get("incubate_seconds", 180.0))) / maxf(0.001, state.incubation_speed()) \
			+ Czas.to_real("dorastanie", float(b.get("grow_seconds", 240.0)))


## Ile ptakow tej rasy i plci gracz zdazy wyhodowac w czasie zamowienia
## (ostroznie: z jaj zaplodnionych, ktore juz ma, polowa to dana plec)
## i na jakim najnizszym poziomie cechy `idx` (slabszy rodzic - 1).
func order_production(breed_id: String, idx: int) -> Array:
	var pair := state.pair_birds(breed_id)
	if pair.size() != 2:
		return [0, 0]
	# 15.3.4 (ZM3): czas do konca doby (zamowienie wazne do polnocy).
	var now := GameClock.now()
	var window := maxf(0.0, Daylight.polish_unix(Daylight.polish_day(now) + 1, 0) - now)
	if order_breed_seconds(breed_id) > window * float(_order_cfg().get("breed_time_share", 0.6)):
		return [0, 0]
	var eggs := mini(mini(state.fert_count(breed_id), incubator_slots()), maxi(0, state.coop_free()))
	var weaker := mini(int((pair[0] as Chicken).traits[idx]), int((pair[1] as Chicken).traits[idx]))
	return [eggs / 2, maxi(1, weaker - 1)]


## Mozliwe zamowienia: [{breed, rooster, trait, n, min}] - kazde da sie
## zrealizowac ptakami, ktore gracz ma, plus tymi, ktore zdazy wyhodowac.
func order_options() -> Array:
	var cfg := _order_cfg()
	var n_max := order_size()
	var groups := {}
	for b: Chicken in state.chickens:
		if not breed_allowed(b.breed_id):
			continue
		var key := "%s|%d" % [b.breed_id, int(b.is_rooster)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(b)
	var out: Array = []
	for key: String in groups:
		var breed := key.get_slice("|", 0)
		var rooster := key.get_slice("|", 1) == "1"
		for idx in 3:
			var levels: Array = []
			for b: Chicken in groups[key]:
				if not b.sick and not b.fav and not state.in_pair(b):
					levels.append(int(b.traits[idx]))
			var prod: Array = order_production(breed, idx)
			var made := int(prod[0])
			var total := levels.size() + made
			levels.sort()
			levels.reverse()
			# Dwie propozycje na ceche: najwiecej ptakow (z cecha co najmniej
			# min_level) i najmniej ptakow (n_min) z najwyzsza cecha.
			var seen := {}
			for n: int in [mini(n_max, total), int(cfg.get("n_min", 2))]:
				while n >= int(cfg.get("n_min", 2)):
					var need := _order_need(levels, prod, n)
					if need >= int(cfg.get("min_level", 2)):
						break
					n -= 1
				if n < int(cfg.get("n_min", 2)) or seen.has(n):
					continue
				seen[n] = true
				out.append({"breed": breed, "rooster": rooster, "trait": idx, "n": n,
						"min": mini(_order_need(levels, prod, n), int(cfg.get("min_max", 20)))})
	return out


## Cecha zamowienia na n ptakow: poziom n-tego najlepszego ptaka; gdy
## brakuje, dochodza wyhodowane (slabszy rodzic - 1). 0 = nie da sie.
func _order_need(levels: Array, prod: Array, n: int) -> int:
	if n <= levels.size():
		return int(levels[n - 1])
	if n > levels.size() + int(prod[0]):
		return 0
	return int(prod[1]) if levels.is_empty() else mini(int(levels[levels.size() - 1]), int(prod[1]))


func _roll_order(day: int, now: float = -1.0) -> Dictionary:
	var options := order_options()
	if options.is_empty():
		return {"day": day, "status": "none", "v": 2}
	var cfg := _order_cfg()
	var pick: Dictionary = options[randi() % options.size()]
	var o := pick.duplicate()
	o["day"] = day
	# 15.3.4 (ZM3): od razu (od poczatku doby albo od wejscia gracza).
	o["at"] = maxf(Daylight.polish_unix(day, 0), now if now >= 0.0 else GameClock.now())
	o["price"] = float(GameData.breed(String(pick["breed"])).get("price", 0)) * float(cfg.get("price_factor", 3.0))
	o["status"] = ""
	o["v"] = 2
	return o


## 15.3.1 (ZM2): zamowienie sprzed poprawki (bez "v") - przeliczone na nowo
## (otwarte zostaje otwarte, z ta sama godzina konca).
func _fix_old_order() -> void:
	var o := state.order
	if o.is_empty() or int(o.get("v", 1)) >= 2:
		return
	var status := String(o.get("status", ""))
	if status != "open" and status != "":
		o["v"] = 2
		return
	var fresh := _roll_order(int(o.get("day", Daylight.polish_day(GameClock.now()))))
	if status == "open" and String(fresh.get("status", "")) == "":
		fresh["at"] = float(o.get("at", GameClock.now()))
		fresh["status"] = "open"
		journal(tr("JOURNAL_ORDER_FIXED") % order_text(fresh))
	elif status == "open":
		journal(tr("JOURNAL_ORDER_CANCELLED"))
	state.order = fresh


## "5 kogutów Leghorn z siłą co najmniej 3"
func order_text(o: Dictionary) -> String:
	var n := int(o.get("n", 0))
	var who := NumberFormat.count(n, "kogut", "koguty", "kogutów") if bool(o.get("rooster", false)) \
			else NumberFormat.count(n, "kura", "kury", "kur")
	return tr("ORDER_TEXT") % [who, tr(String(GameData.breed(String(o.get("breed", ""))).get("name", ""))),
			tr("ORDER_TRAIT_" + String(TRAIT_KEYS[int(o.get("trait", 0))]).to_upper()), int(o.get("min", 0))]


## Ptaki, ktore pasuja do zamowienia (zdrowe, nie ulubione, nie z pary),
## od najslabszych (najnizsza suma cech) - te oddajemy.
func order_matching(o: Dictionary = {}) -> Array:
	if o.is_empty():
		o = state.order
	var out: Array = []
	if o.is_empty() or not o.has("breed"):
		return out
	var idx := int(o.get("trait", 0))
	for b: Chicken in state.chickens:
		if b.breed_id != String(o["breed"]) or b.is_rooster != bool(o.get("rooster", false)):
			continue
		if b.sick or b.fav or state.in_pair(b) or int(b.traits[idx]) < int(o.get("min", 0)):
			continue
		out.append(b)
	out.sort_custom(func(a: Chicken, b: Chicken) -> bool:
		var sa := int(a.traits[0]) + int(a.traits[1]) + int(a.traits[2])
		var sb := int(b.traits[0]) + int(b.traits[1]) + int(b.traits[2])
		return sa < sb if sa != sb else a.id < b.id)
	return out


func order_open() -> bool:
	return state != null and String(state.order.get("status", "")) == "open"


func fulfil_order() -> bool:
	if not order_open():
		return false
	var o := state.order
	var birds := order_matching(o)
	var n := int(o.get("n", 0))
	if birds.size() < n:
		return false
	var pay := float(o.get("price", 0.0)) * n
	for i in n:
		var b: Chicken = birds[i]
		state.clear_pair_member(b)
		state.chickens.erase(b)
		Events.hen_removed.emit(b.breed_id)
	state.money += pay
	o["status"] = "done"
	journal(tr("JOURNAL_ORDER_DONE") % [order_text(o), NumberFormat.money(pay)])
	Events.resources_changed.emit()
	save()
	return true


# --- 15.3.0 (ZG1): zgloszenia bledow i pomyslow ---------------------------

const REPORT_MAX_CHARS := 1000
const REPORTS_PER_DAY := 5
signal report_result(ok: bool, text: String)
## Admin: ostatnio pobrane zgloszenia (najnowsze najpierw).
var reports: Array = []
var reports_loaded := false
var _report_text := ""


func reports_left_today() -> int:
	if state == null:
		return 0
	var today := Daylight.polish_day(GameClock.now())
	var used := 0
	for t: Variant in state.report_log:
		if Daylight.polish_day(float(t)) == today:
			used += 1
	return maxi(0, REPORTS_PER_DAY - used)


## Wysyla zgloszenie. Zwraca "" gdy poszlo do serwera, inaczej powod.
func send_report(text: String) -> String:
	var clean := text.strip_edges().left(REPORT_MAX_CHARS)
	if clean.is_empty():
		return tr("REPORT_EMPTY")
	if reports_left_today() <= 0:
		return tr("REPORT_LIMIT") % REPORTS_PER_DAY
	if not Cloud.is_enabled():
		return tr("REPORT_OFFLINE")
	_report_text = clean
	if not Cloud.report_sent.is_connected(_on_report_sent):
		Cloud.report_sent.connect(_on_report_sent)
	Cloud.send_report({
		"tekst": clean,
		"kod": Cloud.player_id,
		"nazwa": state.farm_name,
		"czas": GameClock.now(),
		"zegar_serwera": GameClock.synced,
		"wersja": GameData.VERSION,
	})
	return ""


func _on_report_sent(ok: bool) -> void:
	if ok:
		state.report_log.append(GameClock.now())
		state.report_log = state.report_log.slice(-10)
		journal(tr("JOURNAL_REPORT_SENT"))
		save()
	report_result.emit(ok, tr("REPORT_THANKS") if ok else tr("REPORT_FAILED"))


func refresh_reports() -> void:
	if not Cloud.reports_fetched.is_connected(_on_reports_fetched):
		Cloud.reports_fetched.connect(_on_reports_fetched)
	Cloud.fetch_reports()


func _on_reports_fetched(rows: Array, ok: bool) -> void:
	if ok:
		reports = rows
		reports_loaded = true
	Events.resources_changed.emit()


func reports_unread() -> int:
	var n := 0
	for r: Dictionary in reports:
		if not bool((r["payload"] as Dictionary).get("przeczytane", false)):
			n += 1
	return n


func admin_mark_report_read(index: int) -> void:
	if not is_admin() or index < 0 or index >= reports.size():
		return
	var r: Dictionary = reports[index]
	(r["payload"] as Dictionary)["przeczytane"] = true
	Cloud.mark_report_read(String(r["id"]), r["payload"], int(r["updated_at"]))
	Events.resources_changed.emit()


# --- ferma admina (13.0) -------------------------------------------------

## Kod fermy do testow (wlasciciel 26.11). Ma dodatkowe przyciski: poziom
## budynku w gore/dol za darmo, +1000 zl, lis, smierc psa, zaraza.
const ADMIN_CODE := "000000"


func is_admin() -> bool:
	return Cloud.player_id == ADMIN_CODE


func admin_add_money(amount: float = 1000.0) -> void:
	if not is_admin():
		return
	state.money += amount
	Events.resources_changed.emit()
	save()


## Poziom budynku od razu i za darmo; `delta` +1 albo -1. Przerywa budowe.
func admin_change_level(building_id: String, delta: int) -> bool:
	if not is_admin():
		return false
	var level := state.building_level(building_id)
	# upgrade_entry, nie next_building_upgrade: inkubator ma poziomy gdzie
	# indziej (balance.incubator) i jego przyciski admina nic nie robily.
	var top := level + 1 if not state.upgrade_entry(building_id).is_empty() else level
	var target := clampi(level + delta, 0, top)
	if target == level:
		return false
	state.construction.erase(building_id)
	state.set_building_level(building_id, target)
	Events.resources_changed.emit()
	save()
	return true


## Lis od razu wychodzi z krzakow (a dalej jak zwykle: plot, pies, palec).
func admin_call_fox() -> void:
	if not is_admin():
		return
	if state.fox_visit_left > 0.0 or state.fox_lurk_left > 0.0:
		Events.notice.emit(tr("HINT_ADMIN_FOX_BUSY"))
		return
	_summon_fox()


## 13.0.6 (wlasciciel 29.11): admin wysyla lisa na inna ferme po numerze.
func admin_fox_elsewhere(code: String) -> void:
	_admin_order("lis", code)


## 13.0.7 (wlasciciel 29.11): admin wywoluje zaraze na innej fermie.
func admin_plague_elsewhere(code: String) -> void:
	_admin_order("zaraza", code)


## 14.5.0 (UR1): event urodzinowy na innej fermie (imie - na baner, moze byc puste).
func admin_birthday_elsewhere(code: String, name: String = "") -> void:
	if not is_admin():
		return
	code = code.strip_edges()
	if code == Cloud.player_id:
		birthday_set(true, name)
		return
	if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int():
		Events.notice.emit(tr("HINT_ADMIN_FOX_BAD_CODE"))
		return
	Cloud.send_order("urodziny", code, {"admin": true, "imie": name.strip_edges().left(30)})


## 14.6.0 (UR2): koniec urodzin na innej fermie (kury z prezentu zostaja).
func admin_birthday_end_elsewhere(code: String) -> void:
	if not is_admin():
		return
	code = code.strip_edges()
	if code == Cloud.player_id:
		birthday_set(false)
		return
	if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int():
		Events.notice.emit(tr("HINT_ADMIN_FOX_BAD_CODE"))
		return
	Cloud.send_order("koniec_urodzin", code, {"admin": true})


## 14.6.0 (EV1): "Wylacz wszystkie eventy" - na wszystkich fermach wylacza
## eventy wlaczone przed kliknieciem (teraz: urodziny). Takze na fermach,
## na ktorych nikt nie gra - przy najblizszym wejsciu (bez limitu wieku).
func admin_all_events_off() -> void:
	if not is_admin():
		return
	birthday_set(false)
	xmas_set(false)
	admin_global_action("koniec_eventow")


func _admin_order(kind: String, code: String) -> void:
	if not is_admin():
		return
	code = code.strip_edges()
	if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int():
		Events.notice.emit(tr("HINT_ADMIN_FOX_BAD_CODE"))
		return
	if code == Cloud.player_id:
		if kind == "lis":
			admin_call_fox()
		else:
			admin_outbreak()
		return
	# 14.4.0: znacznik admina - adresat wie, ze akcja dziala ponad regulami.
	Cloud.send_order(kind, code, {"admin": true})


func _on_order_sent(kind: String, code: String, ok: bool) -> void:
	# 14.1.0: nieudana klatwa gracza - zwrot pieniedzy i limitu dnia.
	if kind == "zaraza" and code == _pending_curse:
		_pending_curse = ""
		if not ok and state != null:
			state.money += curse_cost()
			state.curse_day = -1
			Events.resources_changed.emit()
			save()
	# 14.4.0 (LK1): zapis PIN-u to tez "rozkaz" - ma wlasne komunikaty
	# (HINT_PIN_SET / HINT_PIN_REMOVED), wiec tu nie mowimy nic (wczesniej
	# wypadal domyslny tekst o lisie).
	if kind not in ["lis", "zaraza", "prezent", "naprawa", "urodziny", "koniec_urodzin", "pozar", "swieta"]:
		if not ok:
			Events.notice.emit(tr("HINT_PIN_SAVE_FAILED") % code)
		return
	# 15.3.2 (KK1): gracz widzi nazwe fermy, admin - kod.
	var who := code if is_admin() else String(_curse_names.get(code, tr("CONTEST_FARM_NO_NAME")))
	_curse_names.erase(code)
	if not ok:
		Events.notice.emit(tr("HINT_ADMIN_FOX_SEND_FAIL") % who)
		return
	var key := "HINT_ADMIN_FOX_SENT"
	match kind:
		"zaraza":
			key = "HINT_ADMIN_CURSE_SENT" if _curse_codes.has(code) else "HINT_ADMIN_PLAGUE_SENT"
			_curse_codes.erase(code)
		"prezent":
			key = "HINT_ADMIN_GIFT_SENT"
		"naprawa":
			key = "HINT_ADMIN_REPAIR_SENT"
		"urodziny":
			key = "HINT_ADMIN_BIRTHDAY_SENT"
		"koniec_urodzin":
			key = "HINT_ADMIN_BIRTHDAY_END_SENT"
		"pozar":
			key = "HINT_ADMIN_FIRE_SENT"
		"swieta":
			key = "HINT_ADMIN_XMAS_SENT"
	Events.notice.emit(tr(key) % who)


## Czy po starcie przyszly juz ustawienia z serwera (tempo, godziny).
var _settings_fetched_once := false
## Kiedy ta sesja admina ostatnio wyslala ustawienia - starsze odpowiedzi
## serwera (zapytanie wyslane przed zapisem) nie cofaja zmiany.
var _settings_sent_at := 0.0


## 13.7.0 / 13.8.1: przyszly globalne ustawienia gry - historia tempa
## i godziny dnia. Dzialaja od razu na tej fermie.
func _on_settings_fetched(payload: Dictionary, ok: bool) -> void:
	var first := not _settings_fetched_once
	_settings_fetched_once = true
	if ok and float(payload.get("wyslano", 0.0)) + 1.0 >= _settings_sent_at:
		var changed := false
		var hist: Variant = payload.get("historia", [])
		var entries: Array = hist if typeof(hist) == TYPE_ARRAY else []
		if JSON.stringify(entries) != JSON.stringify(Czas.history()):
			Czas.set_history(entries)
			changed = true
		var hours := Czas.normalize_hours(payload.get("godziny", {}))
		if hours != Czas.hours:
			Czas.set_hours(hours)
			changed = true
		# 14.1.1: globalna pauza / blokada logowania / wylaczenie gry.
		var was_frozen := Czas.frozen_now()
		var pauses := Czas.normalize_pauses(payload.get("pauzy", []))
		var paused := bool(payload.get("pauza", false))
		var blocked := bool(payload.get("blokada", false))
		var off := bool(payload.get("wylaczona", false))
		if JSON.stringify(pauses) != JSON.stringify(Czas.pauses) or blocked != Czas.blocked \
				or off != Czas.shut_down or paused != Czas.paused_flag:
			Czas.set_pause_state(pauses, paused, blocked, off)
			changed = true
			# Gra staje (albo jest wylaczana) - zapis od razu, zeby byl swiezy.
			if Czas.frozen_now() and not was_frozen and state != null:
				save()
		# 14.9.0 (AD2): blokada wejscia bez zatrzymania czasu.
		var entry := bool(payload.get("blokada_wejscia", false))
		if entry != Czas.entry_blocked:
			Czas.entry_blocked = entry
			changed = true
			if entry and state != null:
				save()
		# 15.0.5 (ZY1): dlugosc zycia nowych ptakow.
		var life_days := maxi(0, int(payload.get("zycie_dni", 0)))
		if life_days != Czas.bird_life_days:
			Czas.bird_life_days = life_days
			changed = true
		# 15.2.0 (BN1): banner admina.
		var banner := String(payload.get("banner", "")).strip_edges().left(Czas.BANNER_MAX)
		if banner != Czas.banner_text:
			Czas.banner_text = banner
			Czas.set_switches(Czas.switches)   # zapis w pamieci urzadzenia
			changed = true
		# 14.2.0 (KL1, GO1): przelaczniki calej gry.
		var sw := Czas.normalize_switches(payload.get("przelaczniki", {}))
		if sw != Czas.switches:
			Czas.set_switches(sw)
			changed = true
		# 14.2.0 (A12b): dzien / noc i akcje admina na wszystkich fermach.
		var dn := clampi(int(payload.get("dzien_noc", -1)), -1, 1)
		var acts: Variant = payload.get("akcje", {})
		var acts_d: Dictionary = (acts as Dictionary).duplicate() if acts is Dictionary else {}
		if dn != Czas.global_day_night or acts_d != Czas.global_actions:
			Czas.global_day_night = dn
			Daylight.global_force = dn
			Czas.global_actions = acts_d
			Czas.set_switches(Czas.switches)
			changed = true
		_run_global_actions()
		if changed:
			apply_day_hours()
			Events.resources_changed.emit()
	# Ferma po przerwie czeka na ustawienia, zanim nadrobi nieobecnosc
	# (inaczej liczylaby ja starym tempem z pamieci urzadzenia).
	if first:
		_flush_pending_gap()


## 13.8.1 (wlasciciel 30.11): admin zmienia ustawienia LOKALNIE (szkic:
## tempo i godziny dnia), a dopiero przycisk "Wyslij na wszystkie fermy"
## (admin_publish) wysyla je wszystkim i wymusza przyjecie.
const ADMIN_DRAFT_PATH := "user://ustawienia_admina_szkic.json"
var admin_draft := {}


func admin_set_tempo(settings: Dictionary) -> void:
	if not is_admin():
		return
	var entry := Czas.normalize(settings)
	entry.erase("od")
	admin_draft["tempo"] = entry
	_save_admin_draft()
	Events.notice.emit(tr("HINT_DRAFT_SAVED"))


func admin_reset_tempo() -> void:
	admin_set_tempo(Czas.file_settings())


func admin_set_hours(fixed: bool, start_hour: int, end_hour: int) -> void:
	if not is_admin():
		return
	admin_draft["godziny"] = Czas.normalize_hours({"stale": fixed, "od": start_hour, "do": end_hour})
	_save_admin_draft()


## Tempo i godziny, jakie admin widzi w okienkach: ze szkicu albo obecne.
func admin_draft_tempo() -> Dictionary:
	return admin_draft.get("tempo", Czas.current())


func admin_draft_hours() -> Dictionary:
	return admin_draft.get("godziny", Czas.hours)


func admin_has_draft() -> bool:
	return not admin_draft.is_empty()


## "Wyslij na wszystkie fermy": nowy wpis historii tempa (od teraz) i godziny
## dnia trafiaja do wiersza "ustawienia_gry". Kazda ferma pyta o niego co
## SETTINGS_POLL_SECONDS i przy starcie (przed nadrobieniem nieobecnosci).
func admin_publish() -> void:
	if not is_admin():
		return
	var now := GameClock.now()
	var hist := Czas.history()
	if admin_draft.has("tempo"):
		var current := Czas.current()
		var wanted: Dictionary = admin_draft["tempo"]
		if float(wanted["tempo_gry"]) != float(current["tempo_gry"]) \
				or JSON.stringify(wanted["tempo"]) != JSON.stringify(current["tempo"]):
			hist = Czas.history_with(wanted, now)
	var hours: Dictionary = admin_draft.get("godziny", Czas.hours)
	Czas.set_history(hist)
	Czas.set_hours(hours)
	apply_day_hours()
	_settings_sent_at = now
	_publishing_draft = true
	Events.resources_changed.emit()
	Cloud.save_settings(_settings_payload(now))


## 14.1.1: caly wiersz "ustawienia_gry" - tempo, godziny i stan pauzy.
func _settings_payload(now: float) -> Dictionary:
	return {"historia": Czas.history(), "godziny": Czas.hours, "wyslano": now,
			"pauzy": Czas.pauses, "pauza": Czas.paused_flag, "blokada": Czas.blocked,
			"wylaczona": Czas.shut_down, "przelaczniki": Czas.switches,
			"akcje": Czas.global_actions, "dzien_noc": Czas.global_day_night,
			"blokada_wejscia": Czas.entry_blocked, "zycie_dni": Czas.bird_life_days,
			"banner": Czas.banner_text}


# --- 15.1.0 (KW1, wlasciciel 13-16.12): konkurs pieknosci ----------------

## Lista konkursow z serwera (wiersz "konkursy").
var contests: Array = []


## 15.2.1 (KW2): zmiany listy konkursow czekajace na SWIEZA liste z serwera
## (ogloszenie, odwolanie, wyniki) - zeby stara kopia w grze nie nadpisala
## wynikow zapisanych w miedzyczasie przez baze albo automat.
var _contest_ops: Array[Callable] = []
## Konkursy, dla ktorych ta gra juz pyta o zgloszenia (id -> czas).
var _contest_settling: Dictionary = {}


func _on_contests_fetched(payload: Dictionary, ok: bool) -> void:
	if ok:
		var list: Variant = payload.get("lista", [])
		contests = (list as Array).duplicate(true) if list is Array else []
	elif _contest_ops.is_empty():
		return
	# Bez serwera (blad sieci) zmiany ida na liste z gry - jak przed 15.2.1.
	if not _contest_ops.is_empty():
		var ops := _contest_ops.duplicate()
		_contest_ops.clear()
		var any := false
		for op: Callable in ops:
			any = bool(op.call()) or any
		if any:
			_save_contests()
	process_contests()
	_settle_due_contests()


## Zmiana listy konkursow: najpierw swieza lista z serwera, potem `op`
## (zwraca true, gdy cos zmienila), potem zapis.
func _modify_contests(op: Callable) -> void:
	_contest_ops.append(op)
	Cloud.fetch_contests()


## 15.2.1 (KW2): po terminie gra SAMA liczy wyniki (automat GitHuba gubi
## zaplanowane uruchomienia). Ranking jak w bazie i skrypcie - kilka gier
## naraz policzy to samo.
func _settle_due_contests() -> void:
	if state == null or not Cloud.is_enabled():
		return
	var now := GameClock.now()
	for c: Variant in contests:
		if not (c is Dictionary) or not ContestRules.due(c, now):
			continue
		var cid := String((c as Dictionary).get("id", ""))
		if now - float(_contest_settling.get(cid, 0.0)) < 60.0:
			continue
		_contest_settling[cid] = now
		Cloud.fetch_contest_entries(cid)


func _on_contest_entries_fetched(cid: String, entries: Array, ok: bool) -> void:
	if not ok:
		return
	var results := ContestRules.rank(cid, entries)
	_modify_contests(func() -> bool: return contest_set_results(cid, results))


## Wpisuje wyniki, jesli konkurs nadal czeka (nikt go jeszcze nie rozstrzygnal).
func contest_set_results(cid: String, results: Array) -> bool:
	var c := contest_by_id(cid)
	if c.is_empty() or not ContestRules.due(c, GameClock.now(), 0.0):
		return false
	c["wyniki"] = results
	c["status"] = "rozstrzygniety"
	c["rozstrzygnieto"] = GameClock.now()
	journal_admin_contest(cid, results.size())
	return true


func journal_admin_contest(cid: String, n: int) -> void:
	if is_admin():
		journal(tr("JOURNAL_CONTEST_SETTLED") % [cid, n])


func contest_by_id(contest_id: String) -> Dictionary:
	for c: Variant in contests:
		if c is Dictionary and String((c as Dictionary).get("id", "")) == contest_id:
			return c
	return {}


## Najblizszy ogloszony konkurs (trwajacy albo przyszly) albo {}.
func next_contest() -> Dictionary:
	var now := GameClock.now()
	var best := {}
	for c: Variant in contests:
		if not (c is Dictionary) or String((c as Dictionary).get("status", "")) != "ogloszony":
			continue
		if float((c as Dictionary).get("koniec", 0)) <= now:
			continue
		if best.is_empty() or float((c as Dictionary).get("start", 0)) < float(best.get("start", 0)):
			best = c
	return best


## Konkurs, ktory teraz widac w banerze: moje zgloszenie (czeka na wyniki)
## albo najblizszy ogloszony.
func banner_contest() -> Dictionary:
	if state != null and not state.contest_entry.is_empty():
		var mine := contest_by_id(String(state.contest_entry.get("c", "")))
		if not mine.is_empty():
			return mine
	return next_contest()


func contest_title(c: Dictionary) -> String:
	var breed := tr(String(GameData.breed(String(c.get("rasa", ""))).get("name", "")))
	return tr("CONTEST_TITLE_ROOSTERS" if ContestRules.is_rooster_cat(c) else "CONTEST_TITLE_HENS") % breed


## "sroda 17.12, 10:00-20:00" (czas polski).
func contest_when(c: Dictionary) -> String:
	var start := float(c.get("start", 0))
	var end := float(c.get("koniec", 0))
	return tr("CONTEST_WHEN") % [_pl_day(start), _pl_time(start), _pl_time(end)]


func _pl_local(unix: float) -> Dictionary:
	var shift := Daylight.polish_hour(unix) * 3600.0 - fposmod(unix, 86400.0)
	shift = fposmod(shift + 43200.0, 86400.0) - 43200.0
	return Time.get_datetime_dict_from_unix_time(int(unix + shift))


func _pl_time(unix: float) -> String:
	var d := _pl_local(unix)
	return "%02d:%02d" % [int(d["hour"]), int(d["minute"])]


func _pl_day(unix: float) -> String:
	var d := _pl_local(unix)
	return "%s %02d.%02d" % [tr("WEEKDAY_%d" % int(d["weekday"])), int(d["day"]), int(d["month"])]


## Ogloszenie / odwolanie / wyniki - kazde raz na ferme (contest_seen).
func process_contests() -> void:
	if state == null:
		return
	var now := GameClock.now()
	var changed := false
	for item: Variant in contests:
		if not (item is Dictionary):
			continue
		var c: Dictionary = item
		var cid := String(c.get("id", ""))
		if cid.is_empty():
			continue
		var seen := String(state.contest_seen.get(cid, ""))
		var status := String(c.get("status", ""))
		var mine := String(state.contest_entry.get("c", "")) == cid
		if status == "ogloszony":
			if seen.is_empty():
				state.contest_seen[cid] = "ogloszony"
				changed = true
				if float(c.get("koniec", 0)) > now and not is_new_player:
					var text := tr("CONTEST_ANNOUNCE_BODY") % [contest_title(c), contest_when(c),
							NumberFormat.money(ContestRules.fee(c)), NumberFormat.money(ContestRules.prize(c, 1)),
							NumberFormat.money(ContestRules.prize(c, 2)), NumberFormat.money(ContestRules.prize(c, 3))]
					Events.alert.emit(tr("CONTEST_ANNOUNCE_TITLE"), text)
					journal(tr("CONTEST_ANNOUNCE_TITLE") + ": " + text)
		elif status == "odwolany":
			if mine:
				_contest_return_bird()
				var fee := float(state.contest_entry.get("fee", 0.0))
				state.money += fee
				state.contest_entry = {}
			if seen == "ogloszony" or mine:
				var text := tr("CONTEST_CANCEL_BODY") % contest_title(c)
				if mine:
					text += "\n" + tr("CONTEST_CANCEL_REFUND")
				Events.alert.emit(tr("CONTEST_CANCEL_TITLE"), text)
				journal(tr("CONTEST_CANCEL_TITLE") + ": " + text)
			if seen != "odwolany":
				state.contest_seen[cid] = "odwolany"
				changed = true
		elif status == "rozstrzygniety":
			if mine:
				_contest_apply_results(c)
				changed = true
			elif seen != "wyniki":
				if seen == "ogloszony":
					journal(tr("CONTEST_RESULTS_JOURNAL") % [contest_title(c), _podium_text(c)])
				state.contest_seen[cid] = "wyniki"
				changed = true
	if changed:
		Events.resources_changed.emit()
		save()


## 15.3.0 (KW3, wlasciciel 21.12): w wynikach tylko NAZWY ferm. Starsze
## wyniki (serwer wpisywal kod, gdy ferma nie miala nazwy) -> "ferma bez nazwy".
static func contest_farm_name(r: Dictionary) -> String:
	var f := FarmState.clean_farm_name(String(r.get("f", "")))
	if f.is_empty() or f == String(r.get("p", "")) or (f.length() == 6 and f.is_valid_int()):
		return TranslationServer.translate("CONTEST_FARM_NO_NAME")
	return f


func _podium_text(c: Dictionary) -> String:
	var lines: PackedStringArray = []
	for r: Variant in c.get("wyniki", []):
		if r is Dictionary and int((r as Dictionary).get("m", 0)) in [1, 2, 3]:
			lines.append(tr("CONTEST_PODIUM_LINE") % [int(r["m"]), contest_farm_name(r),
					int((r as Dictionary).get("id", 0)), int((r as Dictionary).get("u", 0))])
	return "\n".join(lines) if not lines.is_empty() else tr("CONTEST_NO_ENTRIES")


## Ptak wraca z konkursu do stada (ten sam numer, cechy, wiek).
func _contest_return_bird() -> Chicken:
	var data: Variant = state.contest_entry.get("bird", {})
	if not (data is Dictionary) or (data as Dictionary).is_empty():
		return null
	var bird := Chicken.from_dict(data)
	if bird.breed_id.is_empty():
		return null
	state.chickens.append(bird)
	state.contest_entry.erase("bird")
	return bird


func _contest_apply_results(c: Dictionary) -> void:
	var cid := String(c.get("id", ""))
	var place := 0
	for r: Variant in c.get("wyniki", []):
		if r is Dictionary and String((r as Dictionary).get("p", "")) == Cloud.player_id:
			place = int((r as Dictionary).get("m", 0))
	var bird := _contest_return_bird()
	var prize := ContestRules.prize(c, place)
	var text := ""
	if place >= 1 and place <= 3:
		state.money += prize
		state.medals.append({"t": float(c.get("koniec", GameClock.now())),
				"kat": String(c.get("kat", "")), "rasa": String(c.get("rasa", "")),
				"id": bird.id if bird != null else 0, "m": place, "zl": prize})
		text = tr("CONTEST_WIN_BODY") % [tr("CONTEST_MEDAL_%d" % place), contest_title(c), NumberFormat.money(prize)]
	elif place > 0:
		text = tr("CONTEST_PLACE_BODY") % [place, contest_title(c)]
	else:
		text = tr("CONTEST_NO_PLACE_BODY") % contest_title(c)
	text += "\n\n" + _podium_text(c)
	state.contest_entry = {}
	state.contest_seen[cid] = "wyniki"
	Events.alert.emit(tr("CONTEST_RESULTS_TITLE"), text)
	journal(tr("CONTEST_RESULTS_TITLE") + ": " + text)


## Zgloszenie ptaka: wpisowe, ptak wyjezdza z fermy do wynikow.
func contest_enter(contest_id: String, bird_id: int) -> bool:
	var c := contest_by_id(contest_id)
	var bird := state.bird_by_id(bird_id) if state != null else null
	if c.is_empty() or bird == null or not state.contest_entry.is_empty():
		return false
	if not ContestRules.is_open(c, GameClock.now()) or not ContestRules.eligible(c, bird):
		return false
	var fee := ContestRules.fee(c)
	if state.money < fee:
		Events.notice.emit(tr("CONTEST_NO_MONEY") % NumberFormat.money(fee))
		return false
	state.money -= fee
	state.contest_entry = {"c": contest_id, "bird": bird.to_dict(), "fee": fee}
	state.chickens.erase(bird)
	state.contest_seen[contest_id] = "ogloszony"
	journal(tr("CONTEST_ENTERED") % ["%s #%d" % [tr("FLOCK_ROOSTER") if bird.is_rooster else tr("FLOCK_HEN"), bird.id],
			contest_title(c), NumberFormat.money(fee)])
	Events.hen_removed.emit(bird.breed_id)
	Events.resources_changed.emit()
	save()
	return true


## Ptaki gracza, ktore moga startowac (rasa, plec, zdrowe), najladniejsze na gorze.
func contest_candidates(c: Dictionary) -> Array[Chicken]:
	var out: Array[Chicken] = []
	if state == null:
		return out
	state.ensure_bird_ids()
	for b: Chicken in state.chickens:
		if ContestRules.eligible(c, b):
			out.append(b)
	var keys := FlockPanel.sort_keys("beauty")
	out.sort_custom(func(a: Chicken, b: Chicken) -> bool: return FlockPanel.bird_before(a, b, keys, false))
	return out


## Admin: ogloszenie konkursu (od razu na serwer).
func admin_announce_contest(start: float, cat: String, breed_id: String) -> void:
	if not is_admin():
		return
	var c := {"id": "k%d%s" % [int(start), cat.left(1)], "kat": cat, "rasa": breed_id,
			"start": start, "koniec": start + ContestRules.duration(), "status": "ogloszony",
			"ogloszono": GameClock.now(), "wyniki": []}
	_modify_contests(func() -> bool:
		if not contest_by_id(String(c["id"])).is_empty():
			return false
		contests.append(c)
		return true)


## Admin: odwoluje WSZYSTKIE zaplanowane (ogloszone, bez wynikow) konkursy.
func admin_cancel_contests() -> int:
	if not is_admin():
		return 0
	var n := 0
	for c: Variant in contests:
		if c is Dictionary and String((c as Dictionary).get("status", "")) == "ogloszony":
			n += 1
	# 15.2.1 (KW2): odwolujemy na SWIEZEJ liscie (bez konkursow juz rozstrzygnietych).
	_modify_contests(func() -> bool:
		var any := false
		for c: Variant in contests:
			if c is Dictionary and String((c as Dictionary).get("status", "")) == "ogloszony":
				(c as Dictionary)["status"] = "odwolany"
				any = true
		return any)
	return n


func _save_contests() -> void:
	# Trzymamy ostatnie 40 konkursow.
	while contests.size() > 40:
		contests.pop_front()
	Cloud.save_contests({"lista": contests, "zapisano": GameClock.now()})


## 15.0.5 (ZY1, wlasciciel 14.12): najdluzsze zycie ptaka w dniach zegara
## (ustawione przez admina albo z czas.json) i najkrotsze = 70%, w pelnych dniach.
func bird_life_max_days() -> int:
	if Czas.bird_life_days > 0:
		return Czas.bird_life_days
	return int(GameData.balance().get("birds", {}).get("life_days_max", 30))


func bird_life_min_days() -> int:
	return BirdTraits.min_days(bird_life_max_days())


## Ustawia od razu na wszystkich fermach (dotyczy tylko NOWYCH ptakow).
func admin_set_life_days(days: int) -> void:
	if not is_admin():
		return
	Czas.bird_life_days = clampi(days, 2, 365)
	var now := GameClock.now()
	_settings_sent_at = now
	_publishing_draft = false
	Cloud.save_settings(_settings_payload(now))
	Events.resources_changed.emit()


## 14.1.1 (wlasciciel 1.12): przyciski admina dzialajace OD RAZU na wszystkie
## fermy. "pauza" - czas stoi; "blokada" - logowanie zablokowane i czas
## stoi; "wylaczenie" - kopia zapasowa, potem gra wylaczona i czas stoi.
## Czas stoi, dopoki choc jedno z trzech jest wlaczone.
## 14.2.0 (A12b): akcje admina na WSZYSTKICH fermach - lis / zaraza (kazda
## ferma raz; po 6 h przepada) i dzien / noc / auto dla wszystkich.
func admin_global_action(kind: String) -> void:
	if not is_admin():
		return
	var now := GameClock.now()
	Czas.global_actions[kind] = now
	Czas.set_switches(Czas.switches)
	_publish_quick(now)


func admin_global_day_night(mode: int) -> void:
	if not is_admin():
		return
	Czas.global_day_night = clampi(mode, -1, 1)
	Daylight.global_force = Czas.global_day_night
	Czas.set_switches(Czas.switches)
	_publish_quick(GameClock.now())
	Events.resources_changed.emit()


func _publish_quick(now: float) -> void:
	_settings_sent_at = now
	_publishing_draft = false
	Cloud.save_settings(_settings_payload(now))


## Ferma wykonuje swieze akcje admina "na wszystkie fermy" (raz kazda).
func _run_global_actions() -> void:
	if state == null or is_admin():
		return
	var now := GameClock.now()
	for kind: String in ["lis", "zaraza"]:
		var at := float(Czas.global_actions.get(kind, 0.0))
		var done := float(state.global_done.get(kind, 0.0))
		if at <= done + 1.0:
			continue
		state.global_done[kind] = at
		if now - at > 6.0 * 3600.0:
			continue
		if kind == "lis" and state.fox_visit_left <= 0.0 and state.fox_lurk_left <= 0.0:
			_summon_fox()
		elif kind == "zaraza" and not state.outbreak_on and not state.chickens.is_empty():
			_summon_outbreak(true)
	# 14.6.0 (EV1): wylacz wszystkie eventy wlaczone przed kliknieciem admina.
	var ev_at := float(Czas.global_actions.get("koniec_eventow", 0.0))
	if ev_at > float(state.global_done.get("koniec_eventow", 0.0)) + 1.0:
		state.global_done["koniec_eventow"] = ev_at
		if state.birthday_on and state.birthday_since < ev_at:
			birthday_set(false)
		if state.xmas_on and state.xmas_since < ev_at:
			xmas_set(false)
	# 14.8.0 (SW1): swieta na wszystkich fermach - kazda raz, do 7 dni.
	var x_at := float(Czas.global_actions.get("swieta", 0.0))
	if x_at > float(state.global_done.get("swieta", 0.0)) + 1.0:
		state.global_done["swieta"] = x_at
		var ended := float(state.global_done.get("koniec_eventow", 0.0))
		if now - x_at <= XMAS_GLOBAL_KEEP and x_at > ended:
			xmas_set(true)
	# 14.3.0 (WD1): wiadomosc admina do wszystkich ferm - kazda ferma raz.
	var msg: Variant = Czas.global_actions.get("wiadomosc", {})
	if msg is Dictionary:
		var m_at := float((msg as Dictionary).get("at", 0.0))
		var m_text := str((msg as Dictionary).get("text", "")).strip_edges()
		if m_at > float(state.global_done.get("wiadomosc", 0.0)) + 1.0:
			state.global_done["wiadomosc"] = m_at
			if not m_text.is_empty() and now - m_at <= MESSAGE_KEEP_SECONDS:
				_show_admin_message(m_text, m_at)


## 14.5.0 (UR1, wlasciciel 3.12): event urodzinowy. Admin wlacza go na
## fermie (lokalnie albo rozkazem "urodziny" na inna ferme). Na wybiegu
## dekoracje i paczka; po dotknieciu paczki wyskakuje BIRTHDAY_HENS kur i
## BIRTHDAY_ROOSTERS kogut nowej rasy BIRTHDAY_BREED - za darmo, ponad
## limit kurnika i bez wymogu poziomu kurnika. Raz na event.
const BIRTHDAY_BREED := "sebright"
const BIRTHDAY_HENS := 35
const BIRTHDAY_ROOSTERS := 1


## 14.6.0 (UR2): ponowne wlaczenie NIE daje drugiej paczki - chyba ze
## reset_gift (tylko "Urodziny tutaj" admina, do podgladu na wlasnej fermie).
func birthday_set(on: bool, name: String = "", reset_gift: bool = false) -> void:
	if state == null:
		return
	var was_on := state.birthday_on
	state.birthday_on = on
	if on:
		if reset_gift:
			state.birthday_opened = false
		state.birthday_name = name.strip_edges().left(30)
		state.birthday_since = GameClock.now()
		if not was_on:
			journal(tr("JOURNAL_BIRTHDAY_ON") if not state.birthday_opened else tr("JOURNAL_BIRTHDAY_ON_AGAIN"))
	elif was_on:
		journal(tr("JOURNAL_BIRTHDAY_OFF"), -1.0, false)
	save()
	Events.birthday_changed.emit()


## Otwiera paczke. Zwraca liczbe ptakow (0 = nic, juz otwarta albo brak eventu).
func birthday_open() -> int:
	if state == null or not state.birthday_on or state.birthday_opened:
		return 0
	state.birthday_opened = true
	for i in BIRTHDAY_HENS:
		state.chickens.append(Chicken.create(BIRTHDAY_BREED))
	for i in BIRTHDAY_ROOSTERS:
		state.chickens.append(Chicken.create_rooster(BIRTHDAY_BREED))
	var first := not state.has_ever_owned(BIRTHDAY_BREED)
	state.mark_owned(BIRTHDAY_BREED)
	var count := BIRTHDAY_HENS + BIRTHDAY_ROOSTERS
	journal(tr("JOURNAL_BIRTHDAY_GIFT") % [BIRTHDAY_HENS, BIRTHDAY_ROOSTERS,
			tr(String(GameData.breed(BIRTHDAY_BREED).get("name", "")))])
	save()
	Events.birthday_gift_opened.emit(count)
	Events.birthday_changed.emit()
	Events.resources_changed.emit()
	# Karta nowej rasy dopiero po wybuchu paczki - zeby bylo widac kury.
	if first:
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			Events.breed_unlocked.emit(BIRTHDAY_BREED))
	return count


## Czy rasa jest w sklepie / albumie. Rasa z eventu ("event" w breeds.json)
## pokazuje sie dopiero po evencie na tej fermie, gdy gracz ja ma, albo gdy
## admin wlaczy ja wszystkim (przelacznik "rasa_<event>").
func breed_listed(breed_id: String) -> bool:
	var event := str(GameData.breed(breed_id).get("event", ""))
	if event.is_empty():
		return true
	if Czas.switch_on("rasa_" + event):
		return true
	return state != null and (state.birthday_on or state.birthday_opened
			or state.has_ever_owned(breed_id))


func listed_breeds() -> Array:
	return GameData.breeds().filter(func(b: Dictionary) -> bool:
		return breed_listed(String(b.get("id", ""))))


# --- swieta (14.8.0, SW1) ---------------------------------------------------
## Wlasciciel 10.12: paczke przywozi Mikolaj saniami z 6 reniferami; po
## dotknieciu wybucha i wypadaja tajemnicze swiecace jaja. 14.8.3 (SW2):
## 3 jaja - smok czerwono-zloty, jednorozec rozowy i bialy.
const XMAS_GIFT := ["smok", "jednorozec_rozowy", "jednorozec_bialy"]
## Akcja "Swieta wszedzie" dziala na fermach, ktore wejda do 7 dni.
const XMAS_GLOBAL_KEEP := 7.0 * 24.0 * 3600.0


## Jak urodziny: ponowne wlaczenie nie daje drugiej paczki, chyba ze
## reset_gift ("Swieta tutaj" admina, do podgladu).
func xmas_set(on: bool, reset_gift: bool = false) -> void:
	if state == null:
		return
	var was_on := state.xmas_on
	state.xmas_on = on
	if on:
		if reset_gift:
			state.xmas_opened = false
		state.xmas_since = GameClock.now()
		if not was_on:
			journal(tr("JOURNAL_XMAS_ON") if not state.xmas_opened else tr("JOURNAL_XMAS_ON_AGAIN"))
	elif was_on:
		# 14.8.3 (SW2): koniec swiat - stworzenia odbiegaja, jaja znikaja.
		var gone := state.creatures.size()
		state.creatures.clear()
		state.magic_ground.clear()
		state.magic_eggs.clear()
		state.magic_incubating.clear()
		journal(tr("JOURNAL_XMAS_OFF") if gone == 0 else tr("JOURNAL_XMAS_OFF_CREATURES"), -1.0, false)
	save()
	Events.xmas_changed.emit()


## Otwiera paczke z sani. Zwraca liczbe jaj (0 = nic).
func xmas_open() -> int:
	if state == null or not state.xmas_on or state.xmas_opened:
		return 0
	state.xmas_opened = true
	var gift: Array = XMAS_GIFT.duplicate()
	gift.shuffle()
	# 14.8.1: jaja spadaja na wybieg (jako gwiazdy) - gracz je zbiera.
	var used := {}
	for item: Array in state.magic_ground:
		used[int(item[1])] = true
	var spot := 0
	for kind: Variant in gift:
		while used.has(spot):
			spot += 1
		state.magic_ground.append([String(kind), spot])
		used[spot] = true
	journal(tr("JOURNAL_XMAS_GIFT") % gift.size())
	save()
	Events.xmas_gift_opened.emit(gift.size())
	Events.xmas_changed.emit()
	Events.resources_changed.emit()
	return gift.size()


## 14.8.1: zbiera jajo lezace na wybiegu (miejsce `spot`). Zwraca rodzaj
## albo "" (nic tam nie lezy).
func magic_collect(spot: int) -> String:
	if state == null:
		return ""
	for i in state.magic_ground.size():
		var item: Array = state.magic_ground[i]
		if int(item[1]) == spot:
			state.magic_ground.remove_at(i)
			state.magic_eggs.append(String(item[0]))
			save()
			Events.xmas_changed.emit()
			Events.resources_changed.emit()
			return String(item[0])
	return ""


## Wklada wszystkie tajemnicze jaja do inkubatora (bez zajmowania miejsc
## na zwykle jaja). Zwraca ile weszlo.
func magic_incubate() -> int:
	if state == null or state.magic_eggs.is_empty():
		return 0
	if state.building_broken("incubator"):
		Events.notice.emit(tr("HINT_MAGIC_INCUBATOR_BROKEN"))
		return 0
	var secs := float(GameData.balance().get("magic", {}).get("hatch_seconds", 420.0))
	var n := state.magic_eggs.size()
	for kind: Variant in state.magic_eggs:
		state.magic_incubating.append([String(kind), secs])
	state.magic_eggs.clear()
	Events.notice.emit(tr("HINT_MAGIC_IN") % NumberFormat.duration(Czas.to_real("inkubacja", secs)))
	journal(tr("JOURNAL_MAGIC_IN") % n)
	save()
	Events.xmas_changed.emit()
	Events.resources_changed.emit()
	return n


## Ile zostalo (ZEGAR) do wyklucia najblizszego tajemniczego jaja.
func magic_left() -> float:
	var best := INF
	for item: Array in state.magic_incubating:
		best = minf(best, float(item[1]))
	return 0.0 if best == INF else Czas.to_real("inkubacja", best)


## 14.8.3 (SW2): "Odeslij" w sklepie (jak pies do schroniska).
func creature_send_away(kind: String) -> bool:
	if state == null or kind not in state.creatures:
		return false
	state.creatures.erase(kind)
	journal(tr("JOURNAL_CREATURE_SENT") % creature_name(kind))
	save()
	Events.xmas_changed.emit()
	Events.resources_changed.emit()
	return true


func creature_portrait(kind: String) -> Texture2D:
	var path := "res://assets/sprites/animals/magic_%s.webp" % kind
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func creature_name(kind: String) -> String:
	return tr("CREATURE_" + kind.to_upper())


func _magic_results(result: Dictionary) -> void:
	var hatched: Array = result.get("magic_hatched", [])
	for kind: Variant in hatched:
		Events.alert.emit(tr("ALERT_MAGIC_TITLE"), tr("ALERT_MAGIC_BODY") % creature_name(String(kind)))
		Events.magic_hatched.emit(String(kind))
	if not hatched.is_empty():
		Events.xmas_changed.emit()
		save()


func admin_xmas_here() -> void:
	if not is_admin() or state == null:
		return
	xmas_set(not state.xmas_on, true)
	Events.notice.emit(tr("HINT_XMAS_ON" if state.xmas_on else "HINT_XMAS_OFF"))


func admin_xmas_elsewhere(code: String) -> void:
	if not is_admin():
		return
	code = code.strip_edges()
	if code == Cloud.player_id:
		xmas_set(true)
		return
	if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int():
		Events.notice.emit(tr("HINT_ADMIN_FOX_BAD_CODE"))
		return
	Cloud.send_order("swieta", code, {"admin": true})


## "Swieta wszedzie": kazda ferma raz (wejscie do 7 dni); admin od razu u siebie.
func admin_xmas_all() -> void:
	if not is_admin():
		return
	xmas_set(true)
	admin_global_action("swieta")


# --- pozar budynku (14.7.0, PZ1) ------------------------------------------


## Nazwa budynku w zdaniu ("Kurnik").
func fire_building_name(building_id: String) -> String:
	return tr("BUILDING_%s_NAME" % building_id.to_upper())


## Pozar budynku na TEJ fermie (rozkaz admina albo test lokalny). Straty
## w chwili pozaru: kurnik w nocy - wszystkie kury, magazyn - pasza i jaja,
## inkubator - jaja i pisklęta. Komunikaty NIE mowia, kto podpalil.
func start_fire(building_id: String) -> bool:
	if state == null or building_id not in FarmState.FIRE_BUILDINGS:
		return false
	var cfg: Dictionary = GameData.balance().get("fire", {})
	var burn := maxf(1.0, float(cfg.get("burn_seconds", 3600.0)))
	state.fires[building_id] = [burn, -1.0, 0.0, 0.0, 0.0]
	# 14.9.0 (OD1): zapamietaj poziom sprzed pozaru (najwyzszy znany).
	state.fire_levels[building_id] = maxi(int(state.fire_levels.get(building_id, 0)),
			state.building_level(building_id))
	# Budowa w toku tez idzie z dymem.
	state.construction.erase(building_id)
	var loss := ""
	match building_id:
		"coop":
			if Daylight.is_night_now() and not state.chickens.is_empty():
				var n := state.chickens.size()
				state.chickens.clear()
				loss = tr("FIRE_LOSS_HENS") % n
			else:
				loss = tr("FIRE_LOSS_DAY")
		"storage":
			var eggs := state.egg_count()
			var feed := state.feed
			state.eggs.clear()
			state.egg_ages.clear()
			state.feed = 0.0
			loss = tr("FIRE_LOSS_STORAGE") % [NumberFormat.weight(feed), eggs]
		"incubator":
			var lost := state.incubating.size() + state.chicks.size() + state.magic_incubating.size()
			state.incubating.clear()
			state.chicks.clear()
			state.magic_incubating.clear()
			loss = tr("FIRE_LOSS_INCUBATOR") % lost
	var name := fire_building_name(building_id)
	journal(tr("JOURNAL_FIRE_START") % [name, loss])
	Events.alert.emit(tr("ALERT_FIRE_TITLE"), tr("ALERT_FIRE_BODY") % [name, loss,
			NumberFormat.duration(Czas.to_real("budowy", burn))])
	Events.resources_changed.emit()
	save()
	return true


## "998" nad plonacym budynkiem: straz jedzie (losowo), potem gasi (losowo).
func call_firefighters(building_id: String) -> bool:
	if state == null or not state.is_burning(building_id) or state.firefighters_called(building_id):
		return false
	var cfg: Dictionary = GameData.balance().get("fire", {})
	var truck := randf_range(float(cfg.get("truck_min", 60.0)), float(cfg.get("truck_max", 300.0)))
	var water := randf_range(float(cfg.get("extinguish_min", 60.0)), float(cfg.get("extinguish_max", 300.0)))
	var f: Array = state.fires[building_id]
	f[1] = truck
	f[2] = water
	# Pelne czasy (do rysowania wozu i gaszenia).
	while f.size() < 5:
		f.append(0.0)
	f[3] = truck
	f[4] = water
	var eta := NumberFormat.duration(Czas.to_real("budowy", truck))
	Events.notice.emit(tr("HINT_FIRE_CALLED") % eta)
	journal(tr("JOURNAL_FIRE_CALLED") % fire_building_name(building_id))
	Events.resources_changed.emit()
	save()
	return true


## 14.9.0 (OD1): admin - odbudowa po pozarze (wolontariusze) tutaj.
func admin_rebuild_here() -> void:
	if not is_admin() or state == null:
		return
	if not _has_fire_damage():
		Events.notice.emit(tr("HINT_REBUILD_NOTHING"))
		return
	apply_repair({"odbudowa": true})


func admin_rebuild_elsewhere(code: String) -> void:
	if not is_admin():
		return
	code = code.strip_edges()
	if code == Cloud.player_id:
		admin_rebuild_here()
		return
	if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int():
		Events.notice.emit(tr("HINT_ADMIN_FOX_BAD_CODE"))
		return
	Cloud.send_order("naprawa", code, {"admin": true, "odbudowa": true})


func _has_fire_damage() -> bool:
	for id: String in FarmState.FIRE_BUILDINGS:
		if state.fires.has(id) or state.ruins.has(id) \
				or int(state.fire_levels.get(id, -1)) > state.building_level(id):
			return true
	return false


## Admin: pozar na fermie `code` (wlasna = od razu, inna = rozkaz "pozar").
func admin_fire(code: String, building_id: String) -> void:
	if not is_admin() or building_id not in FarmState.FIRE_BUILDINGS:
		return
	code = code.strip_edges()
	if code == Cloud.player_id or code.is_empty():
		start_fire(building_id)
		return
	if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int():
		Events.notice.emit(tr("HINT_ADMIN_FOX_BAD_CODE"))
		return
	Cloud.send_order("pozar", code, {"admin": true, "budynek": building_id})


## Stan pozarow w zdaniach (znaczek "Pożar!", panel budynku).
func fire_status_line(building_id: String) -> String:
	var t: Array = state.fire_times(building_id)
	match state.fire_phase(building_id):
		"burning":
			return tr("FIRE_STATUS_BURNING") % NumberFormat.duration(float(t[0]))
		"truck":
			return tr("FIRE_STATUS_TRUCK") % NumberFormat.duration(float(t[1]))
		"water":
			return tr("FIRE_STATUS_WATER") % NumberFormat.duration(float(t[2]))
	return ""


func fire_status_text() -> String:
	var lines: Array[String] = []
	for id: String in state.fires:
		lines.append("%s: %s" % [fire_building_name(id), fire_status_line(id)])
	return "\n".join(lines)


## Wyniki symulacji: ugaszony / spalony / odbudowany - dymek i okienko.
func _fire_results(result: Dictionary) -> void:
	for id: Variant in result.get("fire_out", []):
		Events.alert.emit(tr("ALERT_FIRE_OUT_TITLE"), tr("LOG_FIRE_OUT") % fire_building_name(String(id)))
	for id: Variant in result.get("fire_burned", []):
		Events.alert.emit(tr("ALERT_FIRE_BURNED_TITLE"), tr("LOG_FIRE_BURNED") % fire_building_name(String(id)))
	for id: Variant in result.get("rebuilt", []):
		Events.notice.emit(tr("LOG_REBUILT") % fire_building_name(String(id)))
	if not (result.get("fire_out", []) as Array).is_empty() \
			or not (result.get("fire_burned", []) as Array).is_empty() \
			or not (result.get("rebuilt", []) as Array).is_empty():
		Events.resources_changed.emit()
		save()


func admin_birthday_here() -> void:
	if not is_admin() or state == null:
		return
	birthday_set(not state.birthday_on, "", true)
	Events.notice.emit(tr("HINT_BIRTHDAY_ON" if state.birthday_on else "HINT_BIRTHDAY_OFF"))


## 14.4.0 (JZ1, wlasciciel 2.12): reczne zbieranie jajek (kazde osobno)?
## Wybor gracza wygrywa; "domyslne" = przelacznik admina "jajka_reczne".
func egg_manual() -> bool:
	# 14.9.0 (JZ2, wlasciciel 13.12): zbieranie pojedynczo usuniete.
	if true:
		return false
	var mode := state.egg_mode if state != null else ""
	if mode == "single":
		return true
	if mode == "easy":
		return false
	return Czas.switch_on("jajka_reczne")


## Opcje gracza: Domyslne -> Pojedyncze -> Ulatwione -> Domyslne...
func cycle_egg_mode() -> void:
	if state == null:
		return
	var order := ["", "single", "easy"]
	state.egg_mode = order[(order.find(state.egg_mode) + 1) % order.size()]
	save()
	Events.resources_changed.emit()


## 14.3.0 (WD1, wlasciciel 2.12): wiadomosc od admina - na jedna ferme
## (osobny wiersz jak przelew, nic nie ginie) albo na wszystkie (wiersz
## ustawien, kazda ferma pokazuje ja raz; starsza niz tydzien przepada).
const MESSAGE_MAX := 400
const MESSAGE_KEEP_SECONDS := 7.0 * 86400.0


func admin_message(code: String, text: String) -> void:
	if not is_admin():
		return
	text = text.strip_edges().left(MESSAGE_MAX)
	code = code.strip_edges()
	if text.is_empty():
		Events.notice.emit(tr("HINT_MESSAGE_EMPTY"))
		return
	if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int():
		Events.notice.emit(tr("HINT_ADMIN_FOX_BAD_CODE"))
		return
	Cloud.send_transfer("wiadomosc", code, {"text": text, "from_name": tr("TRANSFER_ADMIN_TITLE")})
	journal(tr("JOURNAL_MESSAGE_SENT") % [code, text])


func admin_message_all(text: String) -> void:
	if not is_admin():
		return
	text = text.strip_edges().left(MESSAGE_MAX)
	if text.is_empty():
		Events.notice.emit(tr("HINT_MESSAGE_EMPTY"))
		return
	var now := GameClock.now()
	Czas.global_actions["wiadomosc"] = {"at": now, "text": text}
	Czas.set_switches(Czas.switches)
	_publish_quick(now)
	journal(tr("JOURNAL_MESSAGE_SENT_ALL") % text)
	Events.notice.emit(tr("HINT_SWITCH_SAVED"))


func _show_admin_message(text: String, when: float = -1.0) -> void:
	Events.alert.emit(tr("ALERT_ADMIN_MESSAGE_TITLE"), text)
	journal(tr("JOURNAL_MESSAGE_IN") % text, when)
	save()


## 14.2.0 (KL1, GO1): przelacznik calej gry - OD RAZU na wszystkie fermy
## (jak pauza). `key`: "klatwy", "klatwa_przebija", "doplaty".
func admin_set_switch(key: String, on: bool) -> void:
	if not is_admin() or not Czas.SWITCH_DEFAULTS.has(key):
		return
	var sw := Czas.switches.duplicate()
	sw[key] = on
	Czas.set_switches(sw)
	var now := GameClock.now()
	_settings_sent_at = now
	_publishing_draft = false
	Cloud.save_settings(_settings_payload(now))
	Events.resources_changed.emit()


## 15.2.0 (BN1, wlasciciel 17.12): banner u gory ekranu wszystkich graczy.
## Pusty tekst = wylaczenie. Dziala OD RAZU (jak przelaczniki).
func admin_set_banner(text: String) -> void:
	if not is_admin():
		return
	text = text.strip_edges().replace("\n", " ").left(Czas.BANNER_MAX)
	Czas.banner_text = text
	Czas.set_switches(Czas.switches)
	var now := GameClock.now()
	_settings_sent_at = now
	_publishing_draft = false
	Cloud.save_settings(_settings_payload(now))
	journal(tr("JOURNAL_BANNER_ON") % text if not text.is_empty() else tr("JOURNAL_BANNER_OFF"))
	Events.notice.emit(tr("HINT_SWITCH_SAVED"))
	Events.resources_changed.emit()


func admin_global_state() -> Dictionary:
	return {"pauza": Czas.paused_flag, "blokada": Czas.blocked, "wylaczenie": Czas.shut_down,
			"wejscie": Czas.entry_blocked}


func admin_set_global(what: String, on: bool) -> void:
	if not is_admin():
		return
	var now := GameClock.now()
	# 14.9.0 (AD2): blokada wejscia - bez pauz, czas leci.
	if what == "wejscie":
		Czas.entry_blocked = on
		_settings_sent_at = now
		_publishing_draft = false
		Cloud.save_settings(_settings_payload(now))
		Events.resources_changed.emit()
		return
	var st := admin_global_state()
	st[what] = on
	var freeze := bool(st["pauza"]) or bool(st["blokada"]) or bool(st["wylaczenie"])
	var pauses := Czas.pauses.duplicate(true)
	var open := not pauses.is_empty() and float((pauses[-1] as Array)[1]) == 0.0
	if freeze and not open:
		pauses.append([now, 0.0])
	elif not freeze and open:
		(pauses[-1] as Array)[1] = now
	Czas.set_pause_state(pauses, bool(st["pauza"]), bool(st["blokada"]), bool(st["wylaczenie"]))
	_settings_sent_at = now
	_publishing_draft = false
	save()
	Cloud.save_settings(_settings_payload(now))
	Events.resources_changed.emit()
	# Wylaczenie: kopia wszystkich ferm po 20 s - zeby gry, ktore wlasnie
	# zobaczyly pauze, zdazyly wyslac swiezy zapis.
	if what == "wylaczenie" and on:
		Events.notice.emit(tr("HINT_SHUTDOWN_BACKUP_SOON"))
		get_tree().create_timer(20.0).timeout.connect(func() -> void: Cloud.run_snapshot())


func _on_snapshot_done(ok: bool, info: String) -> void:
	Events.alert.emit(tr("ALERT_BACKUP_TITLE"),
			tr("ALERT_BACKUP_OK") % info if ok else tr("ALERT_BACKUP_FAIL") % info)


## 14.2.0: szkic (tempo, godziny) czyscimy tylko po "Wyslij na wszystkie
## fermy" - przelacznik albo pauza wysylaja wiersz bez szkicu.
var _publishing_draft := false


func _on_settings_saved(ok: bool) -> void:
	if ok and _publishing_draft:
		admin_draft.clear()
		_save_admin_draft()
	var was_publish := _publishing_draft
	_publishing_draft = false
	if was_publish or not ok:
		Events.notice.emit(tr("HINT_TEMPO_SAVED") if ok else tr("HINT_TEMPO_SAVE_FAIL") % Cloud.last_settings_error)
	else:
		Events.notice.emit(tr("HINT_SWITCH_SAVED"))


func _save_admin_draft() -> void:
	if admin_draft.is_empty():
		if FileAccess.file_exists(ADMIN_DRAFT_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ADMIN_DRAFT_PATH))
		return
	var file := FileAccess.open(ADMIN_DRAFT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(admin_draft))
		file.close()


func _load_admin_draft() -> void:
	admin_draft = {}
	if not FileAccess.file_exists(ADMIN_DRAFT_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ADMIN_DRAFT_PATH))
	if typeof(data) == TYPE_DICTIONARY:
		admin_draft = data


## 13.7.0 (wlasciciel 29.11): suwak czy zwykly przycisk - osobno dla kazdego
## rodzaju akcji i osobno dla kazdej fermy. Wartosc = domyslnie suwak?
const BUTTON_KINDS := {
	"kupno_ptakow": true,
	"sprzedaz_ptakow": false,
	"rozbudowy": true,
	"pies_plot": true,
	"pasza": false,
	"duza_pasza": true,
	"sprzedaz_jaj": false,
	"sprzedaz_stada": true,
	"szczepienie": false,
}


func use_slider(kind: String) -> bool:
	if state == null:
		return bool(BUTTON_KINDS.get(kind, false))
	return bool(state.button_modes.get(kind, BUTTON_KINDS.get(kind, false)))


func set_slider(kind: String, slider: bool) -> void:
	if state == null or not BUTTON_KINDS.has(kind):
		return
	if slider == bool(BUTTON_KINDS[kind]):
		state.button_modes.erase(kind)
	else:
		state.button_modes[kind] = slider
	save()


## 15.3.0 (AD4, wlasciciel 20.12): admin nadaje / zmienia nazwe dowolnej fermy
## (Inna ferma -> Nazwij ferme). Admin moze zawsze - bez sprawdzania
## unikalnosci. Pobiera wiersz, wpisuje nazwe i wpis do dziennika fermy,
## zapisuje warunkowo (gdy gracz zapisal w miedzyczasie - prosba o ponowienie).
var _rename_pending := {}


func admin_rename_farm(code: String, raw: String) -> void:
	if not is_admin():
		return
	var clean := FarmState.clean_farm_name(raw)
	if clean.is_empty():
		return
	if code == Cloud.player_id:
		set_farm_name(clean)
		return
	_rename_pending = {"code": code, "name": clean}
	if not Cloud.farm_fetched.is_connected(_on_rename_fetched):
		Cloud.farm_fetched.connect(_on_rename_fetched)
		Cloud.farm_patched.connect(_on_rename_patched)
	Cloud.fetch_farm(code)


func _on_rename_fetched(code: String, payload: Dictionary, updated_at: int, ok: bool) -> void:
	if _rename_pending.is_empty() or code != String(_rename_pending["code"]):
		return
	if not ok or payload.is_empty():
		_rename_pending = {}
		Events.notice.emit(tr("HINT_ADMIN_RENAME_FAIL"))
		return
	var name := String(_rename_pending["name"])
	payload["farm_name"] = name
	var j: Variant = payload.get("journal", [])
	var journal_list: Array = j if j is Array else []
	journal_list.append([GameClock.now(), tr("JOURNAL_ADMIN_RENAMED") % name, 1])
	payload["journal"] = journal_list
	Cloud.patch_farm(code, payload, updated_at)


func _on_rename_patched(code: String, ok: bool) -> void:
	if _rename_pending.is_empty() or code != String(_rename_pending["code"]):
		return
	var name := String(_rename_pending["name"])
	_rename_pending = {}
	Events.notice.emit(tr("HINT_ADMIN_RENAMED") % [code, name] if ok else tr("HINT_ADMIN_RENAME_FAIL"))
	if ok:
		journal(tr("JOURNAL_ADMIN_RENAMED_OTHER") % [code, name])


## 13.6.0 (wlasciciel 29.11): nazwa fermy z Opcji.
func set_farm_name(raw: String) -> void:
	if state == null:
		return
	state.farm_name = FarmState.clean_farm_name(raw)
	Events.resources_changed.emit()
	save()


## 14.2.0 (NZ1, wlasciciel 1.12): nazwa fermy musi byc unikalna. Serwer
## sprawdza, czy inna ferma juz jej nie ma; dopiero wtedy ja nadajemy.
## `done` dostaje true, gdy nazwa nadana. Bez serwera (gra lokalna) - od razu.
func request_farm_name(raw: String, done: Callable) -> void:
	var clean := FarmState.clean_farm_name(raw)
	# Serwer testowy (testy) nie odpowiada - tam nadajemy od razu.
	if clean.is_empty() or not Cloud.is_enabled() or Cloud.is_test_server() \
			or clean.to_lower() == state.farm_name.to_lower():
		set_farm_name(clean)
		done.call(true)
		return
	Cloud.name_checked.connect(func(name: String, taken: bool, ok: bool) -> void:
		if name != clean:
			return
		if not ok:
			Events.notice.emit(tr("HINT_NAME_CHECK_FAILED"))
			done.call(false)
		elif taken:
			Events.notice.emit(tr("HINT_NAME_TAKEN") % clean)
			done.call(false)
		else:
			set_farm_name(clean)
			done.call(true), CONNECT_ONE_SHOT)
	Cloud.check_name(clean)


## Nazwa do pokazania innym graczom: pusta -> "Ferma Bez Nazwy".
func farm_label(name: String) -> String:
	var clean := FarmState.clean_farm_name(name)
	return clean if not clean.is_empty() else tr("FARM_NO_NAME")


## 13.6.0 (wlasciciel 29.11): inni gracze widza tylko NAZWE fermy (bez
## nazwy: "Ferma Bez Nazwy"). Kod widzi admin i wlasciciel tej fermy.
func farm_title(code: String, name: String, own: bool) -> String:
	var label := "„%s”" % farm_label(name)
	if is_admin() or own:
		return "%s · %s" % [label, code]
	return label


var _curse_codes: Array[String] = []


## 13.6.0: "Rzuc urok" - zaraza na wskazanej fermie, normalna mechanika
## choroby. Na razie tylko admin (docelowo gracze - ZADANIA).
func admin_curse(code: String) -> void:
	if not is_admin():
		return
	if code != Cloud.player_id:
		_curse_codes.append(code)
	# 14.2.0 (KL1): urok admina = klatwa, ktora dziala zawsze i przebija
	# szczepienie (niezaleznie od przelacznikow graczy).
	if code == Cloud.player_id or code.strip_edges().length() != Cloud.CODE_LENGTH:
		_admin_order("zaraza", code)
		return
	Cloud.send_order("zaraza", code.strip_edges(), {"curse": true, "admin": true,
			"from_name": tr("CURSE_ADMIN_NAME")})


## 13.6.0: prezent pieniezny od fermy admina dla innej fermy.
## 14.2.0 (PT1): admin moze wpisac tytul przelewu (pusty = "od admina gry").
func admin_gift(code: String, amount: int, title: String = "") -> void:
	if not is_admin():
		return
	if amount <= 0:
		Events.notice.emit(tr("HINT_GIFT_BAD_AMOUNT"))
		return
	code = code.strip_edges()
	if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int() or code == Cloud.player_id:
		Events.notice.emit(tr("HINT_ADMIN_FOX_BAD_CODE"))
		return
	# 14.1.0: przelew jak u graczy (osobny wiersz - nic nie ginie).
	title = title.strip_edges()
	send_transfer("przelew", code, float(amount), title if not title.is_empty() else tr("TRANSFER_ADMIN_TITLE"))


## 14.1.0 (wlasciciel 1.12): "Wyslij przelew" / "Wyslij pasze" dla KAZDEGO
## gracza. Odejmujemy od razu; gdy wysylka sie nie uda - zwracamy.
const TITLE_MAX := 40
var _pending_sends: Array = []


func transfer_block_reason(kind: String, code: String, amount: float) -> String:
	code = code.strip_edges()
	if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int():
		return tr("HINT_SEND_BAD_CODE")
	if code == Cloud.player_id:
		return tr("HINT_SEND_SELF")
	if amount <= 0.0:
		return tr("HINT_GIFT_BAD_AMOUNT")
	if kind == "przelew" and amount > state.money and not is_admin():
		return tr("HINT_SEND_NO_MONEY")
	if kind == "pasza" and amount > state.feed:
		return tr("HINT_SEND_NO_FEED")
	if not Cloud.is_enabled():
		return tr("HINT_SEND_OFFLINE")
	return ""


## 15.3.2 (KK1): `shown` - jak pokazac adresata w komunikatach (nazwa fermy;
## kod tylko, gdy gracz sam go wpisal albo dla admina).
func send_transfer(kind: String, code: String, amount: float, title: String, shown: String = "") -> bool:
	code = code.strip_edges()
	amount = floorf(amount)
	var reason := transfer_block_reason(kind, code, amount)
	if not reason.is_empty():
		Events.notice.emit(reason)
		return false
	if kind == "przelew":
		if not is_admin():
			state.money -= amount
	else:
		state.feed -= amount
	if shown.is_empty() or is_admin():
		shown = code if is_admin() else tr("CONTEST_FARM_NO_NAME")
	_pending_sends.append({"kind": kind, "code": code, "amount": amount, "shown": shown})
	Events.resources_changed.emit()
	save()
	Cloud.send_transfer(kind, code, {"amount": amount, "title": title.strip_edges().left(TITLE_MAX),
			"from_name": state.farm_name})
	journal(tr("JOURNAL_TRANSFER_OUT") % [NumberFormat.money(amount) if kind == "przelew"
			else NumberFormat.weight(amount), shown])
	return true


func _on_transfer_sent(kind: String, code: String, ok: bool) -> void:
	var sent: Dictionary = {}
	for i in _pending_sends.size():
		var item: Dictionary = _pending_sends[i]
		if item["kind"] == kind and item["code"] == code:
			sent = item
			_pending_sends.remove_at(i)
			break
	if kind == "wiadomosc":
		Events.notice.emit(tr("HINT_MESSAGE_SENT" if ok else "HINT_SEND_FAILED") % code)
		return
	# 15.3.4 (PZ2): zwrot paszy ze spalonego magazynu - po bledzie wiersz
	# zostanie odczytany jeszcze raz (sprobujemy oddac ponownie).
	if sent.has("zwrot_id"):
		if not ok and state != null:
			state.transfers_done.erase(String(sent["zwrot_id"]))
			save()
		return
	var shown := String(sent.get("shown", code if is_admin() else tr("CONTEST_FARM_NO_NAME")))
	if ok:
		Events.notice.emit(tr("HINT_SENT_MONEY" if kind == "przelew" else "HINT_SENT_FEED") % shown)
		return
	# Nie poszlo - oddajemy.
	if not sent.is_empty() and state != null:
		if kind == "przelew":
			if not is_admin():
				state.money += float(sent["amount"])
		else:
			state.feed += float(sent["amount"])
		Events.resources_changed.emit()
		save()
	Events.notice.emit(tr("HINT_SEND_FAILED") % shown)


## Przesylki od graczy: kazda tylko raz (identyfikator wiersza).
func _on_transfers(rows: Array) -> void:
	if state == null:
		return
	var money := 0.0
	var feed := 0.0
	var lines: Array[String] = []
	for row: Dictionary in rows:
		var id := str(row.get("id", ""))
		if id.is_empty() or state.transfers_done.has(id):
			continue
		state.transfers_done.append(id)
		var payload: Dictionary = row.get("payload", {})
		if str(row.get("kind", "")) == "wiadomosc":
			var m_text := str(payload.get("text", "")).strip_edges().left(MESSAGE_MAX)
			if not m_text.is_empty():
				_show_admin_message(m_text)
			continue
		var amount := maxf(0.0, floorf(float(payload.get("amount", 0))))
		if amount <= 0.0:
			continue
		var who := farm_label(str(payload.get("from_name", "")))
		var title := str(payload.get("title", "")).strip_edges().left(TITLE_MAX)
		var what := ""
		if str(row.get("kind", "")) == "pasza":
			what = tr("TRANSFER_FEED_LINE") % NumberFormat.grouped(int(amount))
			# 15.3.4 (PZ2, wlasciciel 29.12): spalony magazyn nie przyjmie
			# paszy - wraca do nadawcy (zwrot zwrotu nie odsylamy: przepada).
			if state.building_broken("storage"):
				var back_to := str(payload.get("by", ""))
				if not bool(payload.get("zwrot", false)) and back_to.length() == Cloud.CODE_LENGTH:
					_pending_sends.append({"kind": "pasza", "code": back_to, "amount": amount,
							"shown": who, "zwrot_id": id})
					Cloud.send_transfer("pasza", back_to, {"amount": amount, "title": "",
							"from_name": state.farm_name, "zwrot": true})
					journal(tr("JOURNAL_FEED_RETURNED") % [what, who])
				else:
					journal(tr("JOURNAL_FEED_LOST_BURNT") % [what, who])
				continue
			if bool(payload.get("zwrot", false)):
				feed += amount
				lines.append(tr("TRANSFER_FEED_BACK") % [what, who])
				journal(tr("JOURNAL_FEED_BACK") % [what, who])
				continue
			feed += amount
		else:
			money += amount
			what = NumberFormat.money(amount)
		lines.append(tr("TRANSFER_LINE") % [what, who] + ("" if title.is_empty() else "\n" + tr("TRANSFER_TITLE_LINE") % title))
		journal(tr("JOURNAL_TRANSFER_IN") % [what, who] + ("" if title.is_empty() else " – " + title))
	while state.transfers_done.size() > 300:
		state.transfers_done.remove_at(0)
	if lines.is_empty():
		return
	state.money += money
	state.feed += feed
	Events.alert.emit(tr("ALERT_TRANSFER_TITLE"), "\n\n".join(lines))
	Events.resources_changed.emit()
	save()


## 14.1.0 (wlasciciel 1.12): klatwa (zaraza) na inna ferme - kosztuje
## curse.cost zl, raz na dobe kalendarzowa. Zwykla mechanika choroby
## (szczepione nie choruja).
func curse_cost() -> float:
	return float(GameData.balance().get("curse", {}).get("cost", 200))


func curse_block_reason(code: String = "") -> String:
	# 14.2.0 (KL1): admin moze wylaczyc klatwy w calej grze.
	if not Czas.switch_on("klatwy"):
		return tr("HINT_CURSES_OFF")
	if state.curse_day == FarmState.day_index(GameClock.now()):
		return tr("HINT_CURSE_TODAY")
	if state.money < curse_cost():
		return tr("HINT_CURSE_NO_MONEY") % NumberFormat.money(curse_cost())
	if not Cloud.is_enabled():
		return tr("HINT_SEND_OFFLINE")
	if not code.is_empty():
		code = code.strip_edges()
		if code.length() != Cloud.CODE_LENGTH or not code.is_valid_int():
			return tr("HINT_SEND_BAD_CODE")
		if code == Cloud.player_id:
			return tr("HINT_SEND_SELF")
	return ""


var _pending_curse := ""
## 15.3.2 (KK1): jak pokazac ferme, na ktora gracz rzucil klatwe (nazwa, nie kod).
var _curse_names := {}


func cast_curse(code: String, shown: String = "") -> bool:
	code = code.strip_edges()
	var reason := curse_block_reason(code)
	if not reason.is_empty():
		Events.notice.emit(reason)
		return false
	state.money -= curse_cost()
	state.curse_day = FarmState.day_index(GameClock.now())
	_pending_curse = code
	_curse_codes.append(code)
	if not shown.is_empty():
		_curse_names[code] = shown
	Events.resources_changed.emit()
	save()
	Cloud.send_order("zaraza", code, {"curse": true, "from_name": state.farm_name})
	journal(tr("JOURNAL_CURSE_SENT"))
	return true


## Co minute (i po starcie) gra pyta serwer, czy admin nie wyslal lisa.
var _fox_order_wait := 5.0


## 13.8.1: ustawienia globalne (tempo, godziny) - co SETTINGS_POLL_SECONDS.
const SETTINGS_POLL_SECONDS := 15.0
var _settings_wait := 0.0


func _check_settings(elapsed: float) -> void:
	# Pierwsze pytanie idzie juz przy wczytaniu fermy (_apply_loaded).
	_settings_wait -= elapsed
	if _settings_wait > 0.0:
		return
	_settings_wait = SETTINGS_POLL_SECONDS
	Cloud.fetch_settings()
	# 15.1.0 (KW1): konkursy pieknosci - razem z ustawieniami.
	Cloud.fetch_contests()


func _check_fox_order(elapsed: float) -> void:
	_fox_order_wait -= elapsed
	if _fox_order_wait > 0.0:
		return
	_fox_order_wait = 60.0
	if not is_admin():
		# 15.2.0 (G4): jedno zapytanie o wszystkie rozkazy (kolejka).
		Cloud.check_orders()
	# 14.1.0: przelewy i pasza od innych graczy - takze dla admina.
	Cloud.check_transfers()


func _on_order(kind: String, sent_at: float, payload: Dictionary = {}) -> void:
	match kind:
		"zaraza":
			_on_plague_order(sent_at, payload)
		"lis":
			_on_fox_order(sent_at)
		"prezent":
			if _take_order(kind, sent_at):
				apply_gift(payload)
		"naprawa":
			if _take_order(kind, sent_at):
				apply_repair(payload)
		"urodziny":
			if _take_order(kind, sent_at):
				birthday_set(true, str(payload.get("imie", "")))
		"koniec_urodzin":
			if _take_order(kind, sent_at):
				birthday_set(false)
		"pozar":
			if _take_order(kind, sent_at):
				start_fire(str(payload.get("budynek", "")))
		"swieta":
			if _take_order(kind, sent_at):
				xmas_set(true)


## Prezent i naprawa waza 7 dni, kazdy dziala raz (state.orders_done).
const ORDER_VALID_DAYS := 7.0


## 13.8.1 (wlasciciel 30.11): "Naprawa fermy" wyskakiwala w kolko. Przyczyna:
## czas rozkazu (np. 1796...023,987654) zapisuje sie w JSON z mniejsza
## dokladnoscia (...023,98765), wiec po wczytaniu zapisu rozkaz wygladal na
## nowszy niz wykonany i dzialal JESZCZE RAZ. Teraz rozkaz jest nowy tylko,
## gdy jest pozniejszy o wiecej niz sekunde - kazdy dziala dokladnie raz.
static func order_is_new(sent_at: float, done_at: float) -> bool:
	return sent_at > done_at + 1.0


func _take_order(kind: String, sent_at: float) -> bool:
	if state == null or not order_is_new(sent_at, float(state.orders_done.get(kind, 0.0))):
		return false
	state.orders_done[kind] = sent_at
	if GameClock.now() - sent_at > ORDER_VALID_DAYS * 86400.0:
		save()
		return false
	return true


## Pieniadze od innej fermy + okienko z nazwa nadawcy.
func apply_gift(payload: Dictionary) -> void:
	var amount := maxf(0.0, float(payload.get("amount", 0)))
	if amount <= 0.0:
		return
	state.money += amount
	Events.alert.emit(tr("ALERT_GIFT_TITLE"),
			tr("ALERT_GIFT_BODY") % [NumberFormat.money(amount),
			farm_label(str(payload.get("from_name", "")))])
	Events.resources_changed.emit()
	save()


## 13.6.0 (wlasciciel 29.11, ferma 784697): admin przywraca utracony stan.
## Poziomy tylko w gore (nigdy nie cofa), kury DOKLADA (hens: {rasa: ile}),
## pieniadze dodaje (money).
func apply_repair(payload: Dictionary) -> void:
	for pair: Array in [["coop", "coop_level"], ["incubator", "incubator_level"],
			["storage", "storage_level"], ["guard", "guard_level"]]:
		if payload.has(pair[1]):
			var want := int(payload[pair[1]])
			if want > state.building_level(pair[0]):
				state.construction.erase(pair[0])
				state.set_building_level(pair[0], want)
	var added := 0
	var hens: Variant = payload.get("hens", {})
	if typeof(hens) == TYPE_DICTIONARY:
		for breed_id: Variant in hens:
			if GameData.breed(str(breed_id)).is_empty():
				continue
			for i in clampi(int(hens[breed_id]), 0, 100):
				state.chickens.append(Chicken.create(str(breed_id)))
				added += 1
			if not state.unlocked_breeds.has(str(breed_id)):
				state.unlocked_breeds.append(str(breed_id))
	var money := maxf(0.0, float(payload.get("money", 0)))
	state.money += money
	# 14.8.7 (wlasciciel 11.12): "odbudowa": true - gasi pozary i odbudowuje
	# budynki po pozarze (poziomy z danych, tylko w gore); gracz dostaje
	# informacje, ze odbudowali je wolontariusze.
	if bool(payload.get("odbudowa", false)):
		var fixed: Array[String] = []
		for id: String in FarmState.FIRE_BUILDINGS:
			var remembered := int(state.fire_levels.get(id, -1))
			var below := remembered > state.building_level(id)
			if state.fires.has(id) or state.ruins.has(id) or below:
				state.fires.erase(id)
				state.ruins.erase(id)
				state.construction.erase(id)
				# 14.9.0 (OD1): do poziomu sprzed pozaru.
				if below:
					state.set_building_level(id, remembered)
				fixed.append(fire_building_name(id))
			state.fire_levels.erase(id)
		if not fixed.is_empty():
			var text := tr("JOURNAL_VOLUNTEERS_REBUILT") % ", ".join(fixed)
			journal(text)
			Events.alert.emit(tr("ALERT_VOLUNTEERS_TITLE"), text)
			Events.resources_changed.emit()
			save()
			return
		# Sama odbudowa, a nie bylo czego odbudowac - bez okienka.
		if added == 0 and money <= 0.0:
			save()
			return
	Events.alert.emit(tr("ALERT_REPAIR_TITLE"), tr("ALERT_REPAIR_BODY") % added)
	Events.resources_changed.emit()
	save()


func _on_fox_order(sent_at: float) -> void:
	if state == null or not order_is_new(sent_at, state.fox_order_done):
		return
	state.fox_order_done = sent_at
	# Rozkaz starszy niz 6 h przepada - lis nie wyskakuje po tygodniu.
	if GameClock.now() - sent_at > 6.0 * 3600.0:
		return
	if state.fox_visit_left > 0.0 or state.fox_lurk_left > 0.0:
		return
	_summon_fox()


## 14.7.0 (KL2): zaraza z klatwy sie skonczyla (wygasla, kury padly albo
## przezyly) - znaczek znika, wpis w dzienniku.
func _check_curse_end() -> void:
	if state == null or state.cursed_by.is_empty() or state.outbreak_on:
		return
	journal(tr("JOURNAL_CURSE_ENDED") % state.cursed_by)
	state.cursed_by = ""
	Events.resources_changed.emit()
	save()


func _on_plague_order(sent_at: float, payload: Dictionary = {}) -> void:
	if state == null or not order_is_new(sent_at, state.plague_order_done):
		return
	# 15.2.0 (G4): drugi urok w czasie trwajacej zarazy CZEKA (nie przepada),
	# az ta sie skonczy - kazdy zaplacony urok dochodzi (w 6 h od wyslania).
	if state.outbreak_on and GameClock.now() - sent_at <= 6.0 * 3600.0:
		return
	state.plague_order_done = sent_at
	if GameClock.now() - sent_at > 6.0 * 3600.0:
		return
	var from_name := str(payload.get("from_name", ""))
	var cursed := bool(payload.get("curse", false))
	var by_admin := bool(payload.get("admin", false))
	# 14.2.0 (KL1): klatwy wylaczone przez admina - klatwa gracza nie dziala
	# (urok admina dziala zawsze).
	if cursed and not by_admin and not Czas.switch_on("klatwy"):
		return
	if state.outbreak_on or state.chickens.is_empty():
		return
	# Klatwa to magia - przebija szczepienie, gdy admin tak ustawil
	# (domyslnie tak); urok admina przebija zawsze.
	# 14.4.0 (regula wlasciciela 2.12): wszystko od admina przebija szczepienie.
	_summon_outbreak(by_admin or (cursed and Czas.switch_on("klatwa_przebija")))
	# 14.1.0: klatwa od innego gracza - mowimy od kogo.
	# 14.7.0 (KL2): okienko (czeka na gracza, takze po wejsciu), wazny wpis w
	# dzienniku i znaczek klatwy do konca zarazy.
	if cursed:
		var who := farm_label(from_name)
		if state.outbreak_on:
			state.cursed_by = who
			Events.alert.emit(tr("ALERT_CURSED_TITLE"), tr("ALERT_CURSED_BODY") % who)
			journal(tr("HINT_CURSED_BY") % who)
			save()
			Events.resources_changed.emit()
		else:
			Events.alert.emit(tr("ALERT_CURSE_FAILED_TITLE"), tr("ALERT_CURSE_FAILED_BODY") % who)
			journal(tr("JOURNAL_CURSE_FAILED") % who)


## Lis od razu siada w krzakach (dalej wszystko jak przy zwyklej wizycie).
func _summon_fox() -> void:
	# 14.4.0 (regula wlasciciela 2.12): akcja admina dziala zawsze - ponad
	# przerwa po ataku, plotem i kurnikiem.
	state.fox_forced = true
	state.fox_rest_left = 0.0
	state.fox_lurk_left = maxf(1.0, state.fox_lurk_seconds())
	# 13.0.1: bez sygnalu lis nie pokazywal sie w krzakach - wyskakiwal
	# dopiero po kilkunastu sekundach, prosto na wybieg.
	Events.fox_lurking.emit(state.fox_lurk_left)
	Events.resources_changed.emit()


func admin_kill_dog() -> void:
	if not is_admin():
		return
	if state.dog_level <= 0:
		Events.notice.emit(tr("HINT_ADMIN_NO_DOG"))
		return
	state.dog_age = state.dog_life
	_report(Simulation.advance(state, 1.0))
	Events.resources_changed.emit()


func admin_outbreak() -> void:
	if not is_admin():
		return
	if state.outbreak_on:
		Events.notice.emit(tr("HINT_ADMIN_OUTBREAK_BUSY"))
		return
	# 14.4.0: akcja admina dziala zawsze - przebija szczepienie.
	_summon_outbreak(true)


func _summon_outbreak(pierce: bool = false) -> void:
	# Pelny zestaw licznikow jak w Simulation.advance - zaraza od razu kogos
	# zaraza i liczy straty.
	var out := {"died_disease": 0, "died_hunger": 0, "fox_took": 0, "got_sick": 0, "log": []}
	Simulation._start_outbreak(state, out, 1 << 30, pierce)
	if int(out.get("outbreak", 0)) > 0:
		Events.alert.emit(tr("ALERT_SICK_TITLE"), tr("ALERT_SICK_BODY") % _breed_name(state.outbreak_breed))
	Events.resources_changed.emit()


## Zaklada nowa farme: swiezy kod i stan poczatkowy. Wywolywane z ekranu
## powitalnego po wybraniu "Nowa farma".
func start_new_farm() -> void:
	is_new_player = false
	SaveGame.clear()
	Cloud.new_player_id()
	_cloud_synced = true
	_fresh_farm = true
	new_game()
	state.intro_seen = true
	save()


## 14.0 (NF1, wlasciciel 30.11): "Nowa ferma" z Opcji. Pusty kod = losowy.
## Wlasny kod: 6 cyfr, wolny na serwerze (sprawdzamy), nie admina i nie
## obecny. Wynik: Events.notice + sygnal new_farm_result(ok, text).
## Obecna ferma zostaje na serwerze pod starym kodem.
signal new_farm_result(ok: bool, text: String)
## 15.3.1 (DR1): 111111 - ferma testowa (bota).
const RESERVED_CODES := ["000000", "111111"]
var _new_farm_code := ""


func request_new_farm(raw_code: String) -> void:
	var wanted := raw_code.strip_edges()
	if wanted.is_empty():
		save()
		start_new_farm()
		_new_farm_done(true, tr("NEWFARM_DONE") % Cloud.player_id)
		return
	var code := Cloud.normalize_code(wanted)
	if code.is_empty() or code.length() != 6 or not code.is_valid_int():
		_new_farm_done(false, tr("NEWFARM_BAD_CODE"))
		return
	if code in RESERVED_CODES or code == Cloud.player_id:
		_new_farm_done(false, tr("NEWFARM_TAKEN") % code)
		return
	if not Cloud.is_enabled():
		_create_farm_with(code)
		return
	_new_farm_code = code
	if not Cloud.code_checked.is_connected(_on_code_checked):
		Cloud.code_checked.connect(_on_code_checked)
	Cloud.check_code(code)


func _on_code_checked(code: String, exists: bool, ok: bool) -> void:
	if code != _new_farm_code:
		return
	_new_farm_code = ""
	if not ok:
		_new_farm_done(false, tr("NEWFARM_CHECK_FAIL"))
	elif exists:
		_new_farm_done(false, tr("NEWFARM_TAKEN") % code)
	else:
		_create_farm_with(code)


func _create_farm_with(code: String) -> void:
	save()
	is_new_player = false
	SaveGame.clear()
	Cloud.use_new_player_id(code)
	_owned_code = code
	_cloud_synced = true
	_fresh_farm = true
	new_game()
	state.intro_seen = true
	save()
	_new_farm_done(true, tr("NEWFARM_DONE") % code)


func _new_farm_done(ok: bool, text: String) -> void:
	Events.notice.emit(text)
	Events.resources_changed.emit()
	new_farm_result.emit(ok, text)


## BZ1 (konta): ferma z listy konta - bez pytania o PIN (konto juz ja ma).
func open_my_farm(code: String) -> bool:
	_pin_passed[code] = true
	return restore_from_code(code)


## Przejmuje farme spod kodu przepisanego z innego urzadzenia.
## Zwraca false, gdy kod jest niepoprawny albo serwer jest wylaczony.
func restore_from_code(raw_code: String) -> bool:
	if not Cloud.is_enabled():
		Events.notice.emit(tr("HINT_CLOUD_OFF"))
		return false
	var code := Cloud.normalize_code(raw_code)
	if code.is_empty():
		Events.notice.emit(tr("HINT_CODE_BAD"))
		return false
	# Kod rowny obecnemu NIE jest powodem do odmowy. Po nieudanej probie
	# wczytania gra zostaje juz z tym kodem (ustawiamy go ponizej, zanim
	# serwer odpowie), wiec druga proba trafiala na "nie ma czego
	# wczytywac" i nie robila nic. Gracz nie mial jak sprobowac ponownie
	# po chwilowym braku sieci. Teraz pobieramy zawsze, tylko uprzedzamy,
	# ze to ten sam kod.
	if code == Cloud.player_id and not farm_locked:
		Events.notice.emit(tr("HINT_CODE_SAME"))
	_force_pull = true
	_restore_code = code
	# Tozsamosci urzadzenia NIE zmieniamy tutaj. Dopiero gdy serwer odda
	# farme, przejmujemy jej kod — patrz `_on_cloud_pulled`. Wczesniej kod
	# szedl od razu i nieudane pobranie zostawialo urzadzenie z cudzym
	# kodem; najblizszy autozapis wrzucal pod niego lokalna, pusta farme
	# i kasowal prawdziwa. Wlasciciel stracil tak dwie.
	Cloud.pull_for(code)
	Events.resources_changed.emit()
	return true


## Furtka dla testow: wczytuje gotowy slownik tak samo jak zwykle wczytanie
## zapisu, zeby dalo sie sprawdzic zachowanie po roznej dlugosci przerwy.
func apply_loaded_for_test(loaded: Dictionary) -> void:
	is_new_player = false
	_apply_loaded(loaded)


func _apply_loaded(loaded: Dictionary) -> void:
	state = loaded["state"]
	_reported_no_feed = false
	_shown_feed = -1
	_away_seconds = 0.0
	_last_tick = GameClock.now()
	_load_saved_at = float(loaded.get("saved_at", 0.0))
	_accounted = 0.0
	_awaiting_clock = false
	# Zapis z dysku nalezy do tego urzadzenia, wiec wolno pod ten kod pisac.
	if _owned_code.is_empty():
		_owned_code = Cloud.player_id
	_last_gap = maxf(0.0, float(loaded["elapsed"]))
	apply_day_hours()
	# 13.8.1: przerwe nadrabiamy tempem i godzinami z SERWERA - najpierw
	# pytamy o ustawienia (najdluzej SETTINGS_WAIT_SECONDS), potem liczymy.
	_gap_start = GameClock.now() - _last_gap
	# 15.3.0 (CZ1): bez godziny z serwera NIE nadrabiamy (zegar telefonu mogl
	# byc przestawiony) - czekamy na pierwsza odpowiedz serwera.
	if GameClock.require_server and Cloud.is_enabled() and not GameClock.synced:
		_awaiting_clock = true
		_pending_gap = 0.0
	elif Cloud.is_enabled() and not _settings_fetched_once and _last_gap > SETTINGS_WAIT_MIN_GAP:
		_pending_gap = _last_gap
		_pending_gap_wait = SETTINGS_WAIT_SECONDS
		Cloud.fetch_settings()
	else:
		_pending_gap = 0.0
		_apply_elapsed(_unpaused(_last_gap))
	Events.resources_changed.emit()


const SETTINGS_WAIT_SECONDS := 6.0
const SETTINGS_WAIT_MIN_GAP := 60.0
var _pending_gap := 0.0
var _pending_gap_wait := 0.0


## Poczatek przerwy (unix), zeby odjac od niej globalne pauzy admina.
var _gap_start := 0.0


## 14.1.1: przerwa bez czasu, w ktorym admin zatrzymal gre.
func _unpaused(gap: float) -> float:
	return maxf(0.0, gap - Czas.pause_overlap(_gap_start, _gap_start + gap))


## Nadrabia odlozona przerwe (po przyjsciu ustawien albo po czasie).
func _flush_pending_gap() -> void:
	if _pending_gap <= 0.0 or state == null:
		return
	var gap := _pending_gap
	_pending_gap = 0.0
	_apply_elapsed(_unpaused(gap))
	Events.resources_changed.emit()


## Ile sekund realnych minelo od ostatniego zapisu do wlaczenia gry. Na tej
## podstawie ekran powitalny decyduje, czy wymagac wpisania kodu.
var _last_gap := 0.0
## Kod, do ktorego ta sesja ma prawo pisac. Ustawiamy go w trzech miejscach:
## przy zalozeniu nowej farmy, przy wczytaniu wlasnego zapisu z dysku i po
## UDANYM pobraniu farmy z serwera. Push do innego kodu jest odrzucany.
##
## To jest siatka bezpieczenstwa po bledzie, ktory skasowal wlascicielowi
## dwie farmy: gra przestawiala tozsamosc urzadzenia przed odpowiedzia
## serwera i autozapis wrzucal pusta farme pod cudzy kod.
var _owned_code := ""


## Czy po tej przerwie gracz musi wpisac kod, zamiast klikac "Graj dalej".
## Wlasciciel poprosil o to wprost: chce testowac wczytywanie i przeskakiwac
## miedzy farmami bez czyszczenia ciasteczek. Zero w balansie wylacza wymog.
func must_enter_code() -> bool:
	if is_new_player or not Cloud.is_enabled():
		return false
	var session: Dictionary = GameData.balance().get("session", {})
	if not bool(session.get("require_code", false)):
		return false
	# Zero znaczy ZAWSZE. Liczba wieksza od zera — dopiero po takiej przerwie.
	var minutes := float(session.get("require_code_after_minutes", 0.0))
	return minutes <= 0.0 or _last_gap >= minutes * 60.0


## Ostrzezenie o braku koguta pokazujemy najwyzej ROOSTER_HINTS razy na rase.
## Wlasciciel slusznie zglosil, ze przy kazdym zakupie to juz tylko
## przeszkadza — raz zrozumiana zasada nie wymaga powtarzania w kolko.
const ROOSTER_HINTS := 3
## 14.9.0 (KG1, wlasciciel 13.12): najwyzej 5 razy W OGOLE na ferme (dla
## wszystkich ras razem), potem okienko juz nie wyskakuje.
const ROOSTER_HINTS_TOTAL := 5


## 15.0.0 (KW1): kury znosza takze bez koguta (jaja na sprzedaz). Okienko
## mowi teraz o PARZE ROZPLODOWEJ: gdy rasa ma kure i koguta, a para nie jest
## wybrana - bez niej nie ma jaj do inkubatora. Te same limity (KG1).
func _warn_no_pair(breed_id: String) -> void:
	if state == null or not state.pair_birds(breed_id).is_empty():
		return
	if not state.has_rooster(breed_id) or state.hens_of_breed(breed_id, false, false) <= 0:
		return
	# Dymek, nie okienko - nie zaslania gry przy kazdym zakupie (KG1: limity).
	var shown := int(state.rooster_hints.get(breed_id, 0))
	var total := 0
	for k: Variant in state.rooster_hints:
		total += int(state.rooster_hints[k])
	if shown >= ROOSTER_HINTS or total >= ROOSTER_HINTS_TOTAL:
		return
	state.rooster_hints[breed_id] = shown + 1
	Events.notice.emit(tr("HINT_NO_PAIR") % tr(String(GameData.breed(breed_id).get("name", ""))))


func _warn_no_rooster(breed_id: String, breed_name: String) -> void:
	var shown := int(state.rooster_hints.get(breed_id, 0))
	if shown >= ROOSTER_HINTS:
		return
	var total := 0
	for k: Variant in state.rooster_hints:
		total += int(state.rooster_hints[k])
	if total >= ROOSTER_HINTS_TOTAL:
		return
	state.rooster_hints[breed_id] = shown + 1
	Events.alert.emit(tr("ALERT_NO_ROOSTER_TITLE"),
			tr("ALERT_NO_ROOSTER_BODY") % tr(breed_name))


## 15.3.0 (CZ1): zegar gry wlasnie ustawil sie od serwera.
func _on_clock_sync(first: bool, now: float, delta: float) -> void:
	_clock_epoch = GameClock.epoch
	if first:
		# Skok zegar telefonu -> serwer to nie jest czas gry.
		_last_tick = now - maxf(delta, 0.0)
	if state == null:
		return
	# Podejrzenie: zegar telefonu daleko od serwera (najwyzej wpis na godzine).
	if absf(GameClock.skew) > GameClock.SKEW_ALERT:
		var last: float = float((state.clock_flags.back() as Array)[0]) if not state.clock_flags.is_empty() else 0.0
		if now - last > 3600.0:
			state.clock_flags.append([now, roundf(GameClock.skew)])
			if state.clock_flags.size() > 30:
				state.clock_flags = state.clock_flags.slice(-30)
	if not _awaiting_clock:
		return
	_awaiting_clock = false
	# Nadrabiamy prawdziwa nieobecnosc: czas serwera - czas zapisu - to, co juz
	# rozliczone od wczytania. Zapis "z przyszlosci" (dawny przestawiony zegar)
	# daje zero.
	var gap := now - _load_saved_at - _accounted
	if gap <= 1.0:
		return
	_last_gap = gap
	_gap_start = now - gap
	if not _settings_fetched_once and gap > SETTINGS_WAIT_MIN_GAP:
		_pending_gap = gap
		_pending_gap_wait = SETTINGS_WAIT_SECONDS
		Cloud.fetch_settings()
	else:
		_apply_elapsed(_unpaused(gap))
		Events.resources_changed.emit()


func new_game() -> void:
	_game_over_sent = false
	_last_gap = 0.0
	_reported_no_feed = false
	_shown_feed = -1
	_away_seconds = 0.0
	_last_tick = GameClock.now()
	_load_saved_at = -1.0
	_accounted = 0.0
	_awaiting_clock = false
	state = FarmState.from_start_config(GameData.balance().get("start", {}))
	# 15.3.0 (OC1): nowa ferma - 3 dni ochrony (czas serwera).
	state.created_at = GameClock.now()
	journal(tr("JOURNAL_PROTECT_START") % int(GameData.balance().get("start", {}).get("protect_days", 3)))
	# 13.8.0 (B3): nowa ferma - samouczek pokaze sie sam.
	state.tutorial_seen = false
	# 15.0.0: nowa ferma nie dostaje okienka CO NOWEGO (zasady zna z samouczka).
	state.news_seen = NewsPanel.news_version()
	apply_day_hours()
	_owned_code = Cloud.player_id
	Events.resources_changed.emit()


## 15.3.8 (wydajnosc, wlasciciel 30.12): autozapis na telefonie co 8 s, ale
## wysylka na serwer co AUTOPUSH_SECONDS (cala ferma to do 250 KB - co 8 s
## to ok. 2 MB na minute i przyciecia). Akcje gracza (save()) wysylaja od razu.
const AUTOPUSH_SECONDS := 30.0
var _autopush_left := AUTOPUSH_SECONDS


func _autosave() -> void:
	_autopush_left -= AUTOSAVE_SECONDS
	if _autopush_left <= 0.0:
		_autopush_left = AUTOPUSH_SECONDS
		save()
	else:
		save(false)


func save(push := true) -> void:
	if state == null:
		return
	# `_away_seconds` to czas uzbierany przy nieaktywnym oknie, jeszcze
	# nierozliczony. Musi pojechac razem z zapisem, inaczej kolejny
	# autozapis skasuje go na zawsze — tak przepadla wlascicielowi cala noc.
	# 15.3.0 (CZ1): przed godzina z serwera czas zapisu = czas wczytanego zapisu
	# + to, co rozegrane od wczytania (nie zegar telefonu). Odlozone
	# nadrabianie tez jest "niezaplacone" - przepadloby przy zamknieciu.
	var stamp := _load_saved_at + _accounted - _away_seconds if _awaiting_clock else -1.0
	var unpaid := _away_seconds + _pending_gap
	SaveGame.save_state(state, SaveGame.PATH, unpaid, stamp)
	if push and Cloud.is_enabled() and may_push_to_cloud():
		_autopush_left = AUTOPUSH_SECONDS
		Cloud.push(SaveGame.to_dict(state, unpaid, stamp))


## Czy wolno wyslac biezacy stan na serwer. Trzy bezpieczniki, kazdy po
## przejsciach:
##
## 1. Czekamy na farme spod przepisanego kodu — nic nie wysylamy, bo
##    wysylka trafilaby w miejsce farmy, po ktora gracz wlasnie siegnal.
## 2. Kod, pod ktorym jestesmy, nie nalezy do tej sesji. Tak wlasnie
##    ginely farmy wlasciciela: tozsamosc urzadzenia zmieniala sie przed
##    odpowiedzia serwera i autozapis nadpisywal cudzy zapis.
## 3. Stan jest pusty. Pusta farma nie jest warta wyslania NIGDY — a gdyby
##    cos znowu przestawilo kod, to wlasnie pustka skasowalaby komus stado.
##    Lepiej nie zapisac nic, niz zapisac nic NA CZYMS.
## 4. Gracz nie potwierdzil jeszcze, ze chce TE farme. Po wyczyszczeniu
##    ciasteczek gra zaklada swieza farme, zanim pokaze ekran powitalny.
##    Taka farma nie moze trafic na serwer, dopoki gracz nie wybierze
##    "Nowa farma" albo nie przepisze kodu — inaczej samo otwarcie gry
##    po czyszczeniu ciasteczek zasmieca baze startowymi farmami
##    (w tabeli lezy ich kilka: 131090, 187265, 367990 — wszystkie
##    4 kury i 150 zl, nikt nimi nigdy nie gral).
## 15.3.9: konto wlasciciela biezacej fermy (z serwera; puste = ferma bez
## konta) i blokada - ferma czyjegos konta, a gracz nie jest na nie zalogowany.
var farm_owner := ""
var farm_locked := false


## Czy wolno grac ferma o tym wlascicielu (puste = bez konta = wolno).
func farm_access_ok(owner: String) -> bool:
	if owner.is_empty() or not Konta.enabled():
		return true
	return owner == Konta.user_id()


## 15.3.9: wylogowanie (Opcje / okno konta). Najpierw zapis (jeszcze z
## przepustka konta), potem ferma konta zostaje zablokowana i wraca okno
## logowania; ferma bez konta gra dalej.
func log_out_player() -> void:
	save()
	Konta.log_out()
	if not farm_owner.is_empty():
		farm_locked = true
	KontoPanel.open(get_tree().root)


func may_push_to_cloud() -> bool:
	if _force_pull or farm_locked:
		return false
	# 5. (13.6.0) Jeszcze nie wiemy, co lezy na serwerze.
	if not _cloud_synced:
		return false
	if _owned_code.is_empty() or _owned_code != Cloud.player_id:
		return false
	if state != null and not state.intro_seen:
		return false
	return not is_farm_empty()


## Farma bez jednej kury, bez jaj i bez niczego w inkubatorze. Taki stan
## powstaje tylko po wczytaniu pustki albo po calkowitej klesce.
func is_farm_empty() -> bool:
	return state != null \
			and state.chickens.is_empty() \
			and state.corpses.is_empty() \
			and state.incubating.is_empty() \
			and state.chicks.is_empty() \
			and state.egg_count() == 0


## Kasuje zapis i zaczyna od zera.
func reset() -> void:
	SaveGame.clear()
	new_game()
	save()


## Dolicza produkcje z czasu, ktorego petla gry nie policzyla: gra byla
## zamknieta albo karta wisiala w tle.
func _apply_elapsed(elapsed: float) -> void:
	var offline: Dictionary = GameData.balance().get("offline", {})
	var max_hours := float(offline.get("max_hours", 72.0))
	var real_seconds := clampf(elapsed, 0.0, max_hours * 3600.0)
	# Czas poza gra liczy sie dokladnie tak samo jak w grze (13.7.0: sekundy
	# zegara, tempo z Czas - takze zmiany tempa w trakcie nieobecnosci).
	var seconds := real_seconds
	if seconds < 1.0:
		return
	var flock_before := state.hen_count()
	var result := Simulation.advance(state, seconds, true)
	_journal_result(result, GameClock.now() - seconds)
	# 14.2.0 (A13): Janusz przyjechal, gdy gracza nie bylo - zwloki zabrane.
	_check_paruvex(false)
	_check_unlocks()
	_check_win()
	_check_game_over()
	for id in result.get("built", []):
		_announce_built(String(id))
	_fire_results(result)
	_magic_results(result)
	# Dluga przerwa (np. noc): zamiast dymkow KRONIKA FERMY z godzinami.
	var report_hours := float(offline.get("report_hours", 3.0))
	if real_seconds >= report_hours * 3600.0:
		last_away_report = build_away_report(result, real_seconds, flock_before)
		Events.away_report.emit(last_away_report)
	else:
		var laid := int(result["eggs_laid"])
		if laid > 0:
			Events.notice.emit(tr("HINT_WELCOME_BACK") % laid)
		var lost := int(result["died_hunger"]) + int(result["died_disease"]) + int(result["fox_took"])
		if lost > 0:
			Events.notice.emit(tr("HINT_LOST_WHILE_AWAY") % lost)
	# Lis w tle rozgrywa sie od razu i znika (12.21) - nie czeka na gracza.
	# Zostaje tylko sprzatanie sceny, gdy w trakcie przerwy skonczyla sie
	# wizyta rozpoczeta jeszcze przy graczu.
	_report_fox_end(result)


## Ostatnia kronika fermy (dla panelu, ktory czeka, az zniknie ekran startowy).
var last_away_report: Dictionary = {}


## Sklada kronike fermy z podsumowania nadrabiania. `real_seconds` to dlugosc
## przerwy, `flock_before` - stado przed nia. Wpisy dziennika dostaja godzine
## zegarka ("02:14").
func build_away_report(result: Dictionary, real_seconds: float, flock_before: int) -> Dictionary:
	var now := GameClock.now()
	var start := now - real_seconds
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var log_lines: Array = []
	for entry: Dictionary in result.get("log", []):
		var clock := Time.get_datetime_dict_from_unix_time(int(start + float(entry["t"])) + bias)
		log_lines.append([float(entry["t"]), "%02d:%02d" % [clock["hour"], clock["minute"]],
				_log_text(entry)])
	var fox_in := 0
	var massacre := false
	for entry: Dictionary in result.get("log", []):
		if entry["kind"] == "fox":
			fox_in += 1
			massacre = massacre or bool(entry.get("massacre", false))
	var cocks := 0
	for bird: Chicken in state.chickens:
		if bird.is_rooster:
			cocks += 1
	return {
		"away": real_seconds,
		"eggs_laid": int(result["eggs_laid"]),
		"eggs_lost": int(result.get("eggs_lost", 0)),
		"eggs_spoiled": int(result.get("eggs_spoiled", 0)),
		"hatched": int(result["hatched"]),
		"grown_up": int(result["grown_up"]),
		"fox_blocked": int(result["fox_blocked"]),
		"fox_in": fox_in,
		"fox_took": int(result["fox_took"]),
		"fox_chased": int(result.get("fox_chased", 0)),
		"fox_killed": int(result.get("fox_killed", 0)),
		"fox_massacre": massacre,
		"outbreaks": int(result.get("outbreaks", 0)),
		"got_sick": int(result["got_sick"]),
		"died_disease": int(result["died_disease"]),
		"died_hunger": int(result["died_hunger"]),
		"died_old": int(result.get("died_old", 0)),
		"out_of_feed": bool(result["out_of_feed"]),
		"built": result.get("built", []).duplicate(),
		"flock_before": flock_before,
		"hens": state.chickens.size() - cocks,
		"roosters": cocks,
		"log": log_lines,
	}


func _log_text(entry: Dictionary) -> String:
	match String(entry["kind"]):
		"fox_blocked":
			return tr("LOG_FOX_BLOCKED")
		"fox":
			var text := tr("LOG_FOX_MASSACRE" if bool(entry.get("massacre", false)) else "LOG_FOX") \
					% int(entry.get("taken", 0))
			match String(entry.get("dog", "")):
				"chased":
					text += tr("LOG_FOX_DOG_CHASED")
				"killed":
					text += tr("LOG_FOX_DOG_KILLED")
			return text
		"outbreak":
			return tr("LOG_OUTBREAK") % [_breed_name(String(entry.get("breed", ""))),
					int(entry.get("target", 0))]
		"outbreak_jump":
			return tr("LOG_OUTBREAK_JUMP") % _breed_name(String(entry.get("breed", "")))
		"outbreak_over":
			return tr("LOG_OUTBREAK_OVER") % [int(entry.get("dead", 0)), int(entry.get("saved", 0))]
		"storage_full":
			return tr("LOG_STORAGE_FULL")
		"no_feed":
			return tr("LOG_NO_FEED")
		"built":
			return tr("LOG_BUILT") % building_title(String(entry.get("id", "")))
		"dog_died":
			return tr("LOG_DOG_DIED") % _dog_name(int(entry.get("level", 1)))
		"dog_gone_raid":
			return tr("LOG_DOG_GONE_RAID")
		"protect_end":
			return tr("LOG_PROTECT_END_READY" if bool(entry.get("ready", false)) else "LOG_PROTECT_END")
		"corpse_plague":
			return tr("LOG_CORPSE_PLAGUE")
		"fire_out":
			return tr("LOG_FIRE_OUT") % fire_building_name(String(entry.get("id", "")))
		"fire_burned":
			return tr("LOG_FIRE_BURNED") % fire_building_name(String(entry.get("id", "")))
		"rebuilt":
			return tr("LOG_REBUILT") % fire_building_name(String(entry.get("id", "")))
		"magic_hatched":
			return tr("LOG_MAGIC_HATCHED") % creature_name(String(entry.get("id", "")))
	return String(entry["kind"])


## "Magazyn: mała szopka" - nazwa budynku z nazwa jego poziomu.
func building_title(building_id: String) -> String:
	var cfg: Dictionary = GameData.balance().get("incubator", {}) if building_id == "incubator" \
			else GameData.balance().get("buildings", {}).get(building_id, {})
	var level := state.building_level(building_id)
	var level_name := String(cfg.get("name", ""))
	var ups: Array = cfg.get("upgrades", [])
	if level > 0 and not ups.is_empty():
		level_name = String((ups[mini(level, ups.size()) - 1] as Dictionary).get("name", ""))
	return "%s: %s" % [tr("BUILDING_%s_NAME" % building_id.to_upper()), tr(level_name)]


## Koniec wizyty lisa. WAZNE: scena lisa sama pilnuje tylko wlasnego zegara,
## wiec gdy symulacja skroci wizyte (pies!), trzeba jej o tym powiedziec —
## inaczej zabity albo wygoniony lis dalej siedzi na wybiegu. Na tym samym
## bledzie gra juz raz sie wylozyla przy trzech niesmiertelnych lisach.
## 15.3.0 (LJ1, wlasciciel 17.12): wizyta lisa rozpoczeta w GRZE (nie w tle)
## - ofiary liczone do wpisu w dzienniku na koniec wizyty.
var _live_fox := false
var _live_fox_taken := 0
var _live_fox_massacre := false


func _report_fox_end(result: Dictionary) -> void:
	if _live_fox and (int(result.get("fox_killed", 0)) > 0 or int(result.get("fox_chased", 0)) > 0
			or int(result.get("fox_left", 0)) > 0):
		_live_fox = false
		var dog := "killed" if int(result.get("fox_killed", 0)) > 0 \
				else ("chased" if int(result.get("fox_chased", 0)) > 0 else "")
		journal(_log_text({"kind": "fox", "taken": _live_fox_taken,
				"massacre": _live_fox_massacre, "dog": dog}))
	if int(result.get("dog_deaf", 0)) > 0 and int(result.get("fox_arrived", 0)) > 0:
		Events.notice.emit(tr("HINT_DOG_DEAF"))
	if int(result.get("dog_fled", 0)) > 0:
		Events.notice.emit(tr("HINT_DOG_FLED"))
		Events.dog_fled.emit()
	if int(result.get("fox_bitten", 0)) > 0:
		Events.fox_bitten.emit()
	if int(result.get("fox_killed", 0)) > 0:
		Events.notice.emit(tr("HINT_FOX_KILLED"))
		Events.fox_killed.emit()
	elif int(result.get("fox_chased", 0)) > 0:
		Events.notice.emit(tr("HINT_FOX_CHASED"))
		Events.fox_chased.emit()
	elif int(result.get("fox_left", 0)) > 0:
		Events.fox_left.emit()


# --- jaja ---------------------------------------------------------------


## Zbiera z wybiegu jedno jajko danej rasy. Zwraca false, jesli go tam nie ma.
## 14.9.0 (JZ2): `notify` = false przy zbieraniu partia - jedno
## odswiezenie i jeden dymek na cale dotkniecie (inaczej setki jajek =
## setki odswiezen calego ekranu w jednej klatce i gra sie zawieszala).
func collect_egg_of_breed(breed_id: String, notify: bool = true) -> bool:
	var index := state.eggs_on_ground.find(breed_id)
	if index < 0:
		return false
	# 15.0.0 (KW1): zaplodnione jajo ("z:<rasa>") idzie do osobnej przegrodki.
	if FarmState.is_fert_key(breed_id):
		var breed := FarmState.breed_of_key(breed_id)
		var list: Array = state.fert_ground.get(breed, [])
		# 15.0.5 (JZ4): wspolna pojemnosc magazynu, jak dla zwyklych jaj.
		if state.egg_room() <= 0:
			if notify:
				Events.notice.emit(tr("PANEL_EGGS_FULL") % NumberFormat.grouped(state.egg_capacity()))
			return false
		state.eggs_on_ground.remove_at(index)
		var traits: Array = list.pop_front() if not list.is_empty() else []
		if list.is_empty():
			state.fert_ground.erase(breed)
		state.add_fert(breed, traits)
		if notify:
			Events.resources_changed.emit()
		return true
	if state.egg_room() <= 0:
		if notify:
			Events.notice.emit(tr("PANEL_EGGS_FULL") % NumberFormat.grouped(state.egg_capacity()))
		return false
	state.eggs_on_ground.remove_at(index)
	state.add_egg(breed_id)
	if notify:
		Events.resources_changed.emit()
	return true


## Ile jaj kazdej rasy lezy na wybiegu: {"leghorn": 3}.
func ground_eggs_by_breed() -> Dictionary:
	var counts := {}
	for breed_id: String in state.eggs_on_ground:
		counts[breed_id] = int(counts.get(breed_id, 0)) + 1
	return counts


## Sprzedaje wszystkie zebrane jaja. Zwraca zarobek w zlotowkach.
## Sprzedaje jaja. `count` > 0 = tylko tyle sztuk, najstarsze najpierw
## (przycisk w sklepie sprzedaje partiami - economy.egg_sale_lot). Bez
## argumentu - wszystkie. Zwraca zarobek.
func sell_eggs(count: int = 0) -> float:
	if count <= 0:
		var all_lot := state.eggs.duplicate()
		var earned_all := sale_worth(all_lot)
		if earned_all <= 0.0:
			return 0.0
		_market_take(all_lot)
		state.money += earned_all
		journal_batch("sold_eggs", "", state.egg_count(), earned_all)
		state.eggs.clear()
		state.egg_ages.clear()
		Events.resources_changed.emit()
		return earned_all
	var lot := state.oldest_eggs(count)
	var taken_lot := {}
	for breed_id: String in lot:
		var taken := state.take_eggs(breed_id, int(lot[breed_id]))
		if taken > 0:
			taken_lot[breed_id] = taken
	var earned := sale_worth(taken_lot)
	if earned <= 0.0:
		return 0.0
	_market_take(taken_lot)
	state.money += earned
	journal_batch("sold_eggs", "", count, earned)
	Events.resources_changed.emit()
	return earned


# --- 15.0.4 (SK1, wlasciciel 14.12): ograniczony skup jaj ------------------

func market_on() -> bool:
	return Czas.switch_on("skup_limit")


func market_cfg() -> Dictionary:
	return GameData.balance().get("egg_market", {})


## Dzienny limit jaj po pelnej cenie (rosnie z poziomem magazynu).
func market_limit() -> int:
	var c := market_cfg()
	return int(c.get("limit_base", 300)) + int(c.get("limit_per_level", 500)) * state.storage_level


## Ile jaj skup przyjmie jeszcze dzis po pelnej cenie; -1 = bez limitu.
func market_left() -> int:
	if state == null or not market_on():
		return -1
	var today := Daylight.polish_day(GameClock.now())
	var sold := state.market_sold if state.market_day == today else 0
	return maxi(0, market_limit() - sold)


func market_share() -> float:
	return clampf(float(market_cfg().get("over_price_share", 0.3)), 0.0, 1.0)


## Ile da skup za te jaja (z limitem: najdrozsze najpierw po pelnej cenie,
## reszta po market_share).
func sale_worth(lot: Dictionary) -> float:
	var left := market_left()
	if left < 0:
		return FarmState.eggs_worth(lot)
	var breeds := lot.keys()
	breeds.sort_custom(func(a: String, b: String) -> bool:
		return FarmState.egg_value(a) > FarmState.egg_value(b))
	var total := 0.0
	for breed_id: String in breeds:
		var n := int(lot[breed_id])
		var full := mini(n, left)
		left -= full
		total += FarmState.egg_value(breed_id) * (full + (n - full) * market_share())
	return total


## Zapisuje sprzedane dzis jaja (do limitu).
func _market_take(lot: Dictionary) -> void:
	if not market_on():
		return
	var today := Daylight.polish_day(GameClock.now())
	if state.market_day != today:
		state.market_day = today
		state.market_sold = 0
	var n := 0
	for k: Variant in lot:
		n += int(lot[k])
	state.market_sold += n



## Ile jaj idzie w jednej partii sprzedazy.
func egg_sale_lot() -> int:
	return maxi(1, int(GameData.balance().get("economy", {}).get("egg_sale_lot", 100)))


# --- pasza --------------------------------------------------------------


## Kupuje `packs` workow paszy naraz (wszystkie albo zaden). Zwraca false
## przy braku pieniedzy. Od 12.18 kura je tyle, co prawdziwa nioska na
## jajo, wiec przy wiekszym stadzie jeden worek znika w dwie minuty -
## stad przycisk "kup 10 workow".
## `option` = ktory przycisk paszy (0 worek, 1 big-bag), `packs` = ile sztuk.
func buy_feed(option: int = 0, packs: int = 1) -> bool:
	var pack := state.feed_pack(option)
	packs = maxi(1, packs)
	var price := float(pack["price"]) * packs
	if state.money < price:
		return false
	# 15.3.4 (PZ2): spalony magazyn - paszy nie kupisz do odbudowy.
	if state.building_broken("storage"):
		Events.notice.emit(tr("HINT_FEED_STORAGE_BURNT"))
		return false
	# 14.6.0 (PA1): limit paszy w magazynie - nie da sie gromadzic na miesiace.
	if float(pack["size"]) * packs > state.feed_room() + 0.001:
		Events.notice.emit(tr("HINT_FEED_FULL") % NumberFormat.weight(state.feed_capacity()))
		return false
	state.money -= price
	state.feed += float(pack["size"]) * packs
	journal_batch("feed", "", packs, price, float(pack["size"]) * packs)
	_reported_no_feed = false
	Events.resources_changed.emit()
	return true


# --- handel kurami ------------------------------------------------------


## Kupuje kure podanej rasy. Rasa musi byc odblokowana.
## Kupuje jednego ptaka danej rasy. `rooster` decyduje o plci; cena jest ta sama,
## bo kogut je tyle samo i zajmuje tyle samo miejsca co kura.
## Czy kurnik jest juz dosc duzy na te rase.
func breed_allowed(breed_id: String) -> bool:
	return state.coop_level >= int(GameData.breed(breed_id).get("coop_level", 0))


## Poziom kurnika (liczony od 1, jak w panelu), od ktorego rasa jest dostepna.
func breed_required_level(breed_id: String) -> int:
	return int(GameData.breed(breed_id).get("coop_level", 0)) + 1


func buy_hen(breed_id: String, rooster: bool = false) -> bool:
	var def := GameData.breed(breed_id)
	if def.is_empty() or not state.is_unlocked(breed_id):
		return false
	# Drozsza rasa wymaga wiekszego kurnika: cemani nie wstawisz do szopy
	# na dwadziescia sztuk. Daje to drabince rozbudowy drugi sens poza
	# samym miejscem.
	if not breed_allowed(breed_id):
		Events.notice.emit(tr("HINT_BREED_NEEDS_COOP") % [
				tr(String(def.get("name", ""))), int(def.get("coop_level", 0)) + 1])
		return false
	var price := FarmState.hen_buy_price(breed_id, rooster)
	if state.money < price:
		return false
	if not state.coop_has_room():
		if state.building_broken("coop"):
			Events.notice.emit(tr("HINT_COOP_BROKEN"))
			return false
		Events.notice.emit(tr("HINT_COOP_FULL") % state.coop_capacity())
		return false
	state.money -= price
	var hen := Chicken.create_rooster(breed_id) if rooster else Chicken.create(breed_id)
	state.chickens.append(hen)
	journal_batch("bought_rooster" if rooster else "bought_hen", tr(String(def.get("name", ""))), 1, price)
	Events.hen_added.emit(hen)
	# 15.0.0: bez pary rozplodowej nie ma jaj do inkubatora - powiedz o tym.
	state.ensure_bird_ids()
	_warn_no_pair(breed_id)
	# Pierwsza sztuka danej rasy to wydarzenie: pokazujemy jej historie.
	if not state.has_ever_owned(breed_id):
		state.mark_owned(breed_id)
		Events.breed_unlocked.emit(breed_id)
	Events.resources_changed.emit()
	return true


## Sprzedaje jedna kure danej rasy. **Najpierw idzie chora** — i tak by padla,
## wiec pozbycie sie jej jest pierwszym, co gracz chce zrobic; skup placi za
## nia mniej. Zdrowe sztuki ida dopiero, gdy chorych nie ma.
## Zwraca uzyskana kwote albo 0, gdy nie ma czego sprzedac.
## Sprzedaje jednego ZDROWEGO ptaka. Chorej sztuki skup nie przyjmuje —
## chora idzie tylko do McDonalda (`cull_hen`).
## 13.1.0 (wlasciciel 29.11): sprzedaje 80% kur i 80% kogutow KAZDEJ rasy,
## zostawia co najmniej 3 kury i 1 koguta kazdej rasy. Chore nie ida
## (te sa w McDonaldzie). Zwraca [ile ptakow, ile zl].
## 15.3.0 (SP1, wlasciciel 21.12): `only` - "" kury i koguty, "h" same
## kury, "r" same koguty (dwa osobne przyciski).
func sell_flock_share_plan(only: String = "") -> Dictionary:
	var plan := {}
	for breed_id: String in _breeds_owned():
		for rooster: bool in [false, true]:
			if (only == "h" and rooster) or (only == "r" and not rooster):
				continue
			var total := state.hens_of_breed(breed_id, false, rooster)
			var healthy := sellable_count(breed_id, rooster)
			# 15.3.8 (wlasciciel 30.12): polowa kazdej rasy (w dol), zamiast 80%.
			var n := mini(total / 2, healthy)
			if n > 0:
				plan["%s|%s" % [breed_id, "r" if rooster else "h"]] = n
	return plan


func sell_flock_share_value(only: String = "") -> Array:
	var birds := 0
	var money := 0.0
	var plan := sell_flock_share_plan(only)
	for key: String in plan:
		var parts := key.split("|")
		birds += int(plan[key])
		money += int(plan[key]) * FarmState.hen_sell_price(parts[0], false, parts[1] == "r")
	return [birds, money]


func sell_flock_share(only: String = "") -> Array:
	var plan := sell_flock_share_plan(only)
	var birds := 0
	var money := 0.0
	for key: String in plan:
		var parts := key.split("|")
		for i in int(plan[key]):
			var price := sell_hen(parts[0], parts[1] == "r")
			if price <= 0.0:
				break
			birds += 1
			money += price
	return [birds, money]


## 15.3.8 (wlasciciel 30.12): "Sprzedaj..." - wybrana liczba kur albo kogutow
## jednej rasy (najpierw najslabsze; ulubione, para i chore zostaja).
## Zwraca [sztuk, zl].
func sell_birds(breed_id: String, rooster: bool, count: int) -> Array:
	var n := mini(count, sellable_count(breed_id, rooster))
	var birds := 0
	var money := 0.0
	for i in n:
		var price := sell_hen(breed_id, rooster)
		if price <= 0.0:
			break
		birds += 1
		money += price
	return [birds, money]


func _breeds_owned() -> Array[String]:
	var out: Array[String] = []
	for bird: Chicken in state.chickens:
		if not out.has(bird.breed_id):
			out.append(bird.breed_id)
	return out


func sell_hen(breed_id: String, rooster: bool = false) -> float:
	# 15.0.0 (KW1): najpierw NAJSLABSZY ptak (najmniejsza suma cech); ulubione
	# i para rozplodowa nie ida - te sprzedaje sie tylko z karty w Stadzie.
	var index := _weakest_for_sale(breed_id, rooster)
	if index < 0:
		# 15.0.4 (OS1): zostaly tylko chronione - okienko z wyjasnieniem.
		_explain_protected(_protected_of(breed_id, rooster, false))
		return 0.0
	var price := FarmState.hen_sell_price(breed_id, false, rooster)
	state.chickens.remove_at(index)
	state.money += price
	journal_batch("sold_rooster" if rooster else "sold_hen", tr(String(GameData.breed(breed_id).get("name", ""))), 1, price)
	Events.hen_removed.emit(breed_id)
	Events.resources_changed.emit()
	return price


## 15.0.0: indeks najslabszego zdrowego ptaka do sprzedazy (bez ulubionych
## i pary rozplodowej); -1 gdy nie ma.
func _weakest_for_sale(breed_id: String, rooster: bool) -> int:
	var best := -1
	var best_score := 1 << 30
	for i in state.chickens.size():
		var b: Chicken = state.chickens[i]
		if b.breed_id != breed_id or b.sick or b.is_rooster != rooster or b.fav or state.in_pair(b):
			continue
		var score := BirdTraits.total(b.traits)
		if score < best_score:
			best_score = score
			best = i
	return best


## 15.0.0: ile ptakow rasy i plci mozna sprzedac hurtowo (zdrowe, bez
## ulubionych i pary).
func sellable_count(breed_id: String, rooster: bool) -> int:
	var n := 0
	for b: Chicken in state.chickens:
		if b.breed_id == breed_id and not b.sick and b.is_rooster == rooster and not b.fav \
				and not state.in_pair(b):
			n += 1
	return n


# --- 15.0.0 (KW1): stado - konkretne ptaki, para rozplodowa, ulubione ------

## Ptaki rasy (kury, koguty albo wszystkie) do panelu Stado.
func birds_of(breed_id: String) -> Array[Chicken]:
	var out: Array[Chicken] = []
	if state == null:
		return out
	state.ensure_bird_ids()
	for b: Chicken in state.chickens:
		if b.breed_id == breed_id:
			out.append(b)
	return out


## Sprzedaje KONKRETNEGO ptaka (tez ulubionego i z pary). Chorego - do
## McDonalda. Zwraca kwote.
func sell_bird(bird_id: int) -> float:
	var bird := state.bird_by_id(bird_id)
	if bird == null:
		return 0.0
	# 15.0.4 (OS1): para i ulubione nie ida - najpierw trzeba je odblokowac.
	if not protect_reason(bird).is_empty():
		_explain_protected([bird])
		return 0.0
	var price := mcdonalds_price() if bird.sick else FarmState.hen_sell_price(bird.breed_id, false, bird.is_rooster)
	state.clear_pair_member(bird)
	state.chickens.erase(bird)
	state.money += price
	if bird.sick and state.outbreak_on:
		state.outbreak_dead += 1
	journal_batch("sold_rooster" if bird.is_rooster else "sold_hen",
			tr(String(GameData.breed(bird.breed_id).get("name", ""))), 1, price)
	Events.hen_removed.emit(bird.breed_id)
	Events.resources_changed.emit()
	save()
	return price


func toggle_fav(bird_id: int) -> bool:
	var bird := state.bird_by_id(bird_id)
	if bird == null:
		return false
	bird.fav = not bird.fav
	Events.resources_changed.emit()
	save()
	return bird.fav


## Ustawia ptaka w parze rozplodowej jego rasy albo z niej wyjmuje (drugie
## dotkniecie). Zwraca true, gdy ptak jest teraz w parze.
func toggle_pair(bird_id: int) -> bool:
	var bird := state.bird_by_id(bird_id)
	if bird == null:
		return false
	var now_in := false
	if state.in_pair(bird):
		state.clear_pair_member(bird)
	else:
		# 15.0.3 (wlasciciel 14.12): zajetego miejsca w parze nie nadpisujemy -
		# najpierw trzeba wyjac obecnego koguta / kure.
		var holder := pair_holder(bird)
		if holder != null:
			Events.pair_refused.emit(bird.id, holder.id)
			return false
		state.set_pair_member(bird)
		now_in = true
		if not state.pair_birds(bird.breed_id).is_empty():
			Events.notice.emit(tr("HINT_PAIR_READY") % tr(String(GameData.breed(bird.breed_id).get("name", ""))))
	Events.resources_changed.emit()
	save()
	return now_in


## 15.3.1 (PR2): zamiana w parze - obecny kogut / kura wychodzi, ten wchodzi.
func swap_pair(bird_id: int) -> bool:
	var bird := state.bird_by_id(bird_id)
	if bird == null or state.in_pair(bird):
		return false
	var holder := pair_holder(bird)
	if holder != null:
		state.clear_pair_member(holder)
	return toggle_pair(bird_id)


# --- 15.0.4 (OS1, wlasciciel 14.12): ochrona pary i ulubionych -----------

## "pair", "fav", "both" albo "" (mozna sprzedac).
func protect_reason(bird: Chicken) -> String:
	var p := state != null and state.in_pair(bird)
	if p and bird.fav:
		return "both"
	if p:
		return "pair"
	return "fav" if bird.fav else ""


## Chronione ptaki rasy i plci (zdrowe albo chore).
func _protected_of(breed_id: String, rooster: bool, sick: bool) -> Array:
	var out := []
	for b: Chicken in state.chickens:
		if b.breed_id == breed_id and b.is_rooster == rooster and b.sick == sick \
				and not protect_reason(b).is_empty():
			out.append(b)
	return out


## Jedna linijka wyjasnienia: "kura #67 jest w parze rozplodowej - wyjmij
## ja z pary".
func protected_line(bird: Chicken) -> String:
	var who := "%s #%d" % [tr("FLOCK_ROOSTER_LOW") if bird.is_rooster else tr("FLOCK_HEN_LOW"), bird.id]
	var reason := protect_reason(bird)
	var g := "M" if bird.is_rooster else "F"
	return tr("PROTECT_LINE_" + reason.to_upper() + "_" + g) % who


## Okienko: "Nie sprzedano" + po linijce na ptaka. Puste - nic.
func _explain_protected(birds: Array) -> void:
	if birds.is_empty():
		return
	var lines: PackedStringArray = []
	for b: Chicken in birds.slice(0, 5):
		lines.append(protected_line(b))
	if birds.size() > 5:
		lines.append(tr("PROTECT_MORE") % (birds.size() - 5))
	Events.alert.emit(tr("PROTECT_TITLE"), "\n".join(lines) + "\n\n" + tr("PROTECT_WHERE"))


## 15.0.3: ptak, ktory juz zajmuje w parze miejsce tej samej plci co `bird`
## (inny niz on), albo null.
func pair_holder(bird: Chicken) -> Chicken:
	var slots := pair_slots(bird.breed_id)
	var holder: Chicken = slots[0] if bird.is_rooster else slots[1]
	return holder if holder != null and holder != bird else null


## Para rasy: [kogut albo null, kura albo null] (takze czesciowa).
func pair_slots(breed_id: String) -> Array:
	var ids: Variant = state.breed_pairs.get(breed_id, null) if state != null else null
	if not (ids is Array):
		return [null, null]
	return [state.bird_by_id(int(ids[0])), state.bird_by_id(int(ids[1]))]


## Ubija jednego chorego ptaka danej rasy. Za darmo i bez zaplaty — to wyjscie
## awaryjne dla kogos, kogo nie stac na lek, a chora kura blokuje miejsce
## w kurniku i i tak za chwile padnie.
## Chora sztuka idzie do skupu — tanio, bo chora, ale lepiej to niz nic.
## Wczesniej byl darmowy ubic; wlasciciel wolal, zeby cos z tego bylo.
func mcdonalds_price() -> float:
	return float(GameData.balance().get("disease", {}).get("mcdonalds_price", 5))


func cull_hen(breed_id: String, rooster: bool = false) -> bool:
	# 15.0.4 (OS1): chory ptak z pary / ulubiony tez jest chroniony - moze
	# wyzdrowiec (0-30% szansy). Gracz musi go najpierw odblokowac.
	var index := -1
	for i in state.chickens.size():
		var b: Chicken = state.chickens[i]
		if b.breed_id == breed_id and b.sick and b.is_rooster == rooster and protect_reason(b).is_empty():
			index = i
			break
	if index < 0:
		_explain_protected(_protected_of(breed_id, rooster, true))
		return false
	state.chickens.remove_at(index)
	state.money += mcdonalds_price()
	# Do bilansu ogniska: chora poszla do McDonalda zamiast pasc, ale dla
	# gracza to ta sama strata.
	if state.outbreak_on:
		state.outbreak_dead += 1
	Events.hen_removed.emit(breed_id)
	Events.resources_changed.emit()
	save()
	return true


## Czy w stadzie jest chora sztuka danej rasy i plci. UI pyta o to, zeby
## pokazac przycisk uboju zamiast sprzedazy.
func has_sick(breed_id: String, rooster: bool = false) -> bool:
	return _find_hen(breed_id, true, rooster) >= 0


## Indeks pierwszego ptaka danej rasy, plci i stanu zdrowia; -1, gdy nie ma.
func _find_hen(breed_id: String, sick: bool, rooster: bool = false) -> int:
	for i in state.chickens.size():
		var hen: Chicken = state.chickens[i]
		if hen.breed_id == breed_id and hen.sick == sick and hen.is_rooster == rooster:
			return i
	return -1


# --- weterynaria --------------------------------------------------------


## Cena zaszczepienia calego stada: stala `vaccine_price` (teraz 0) plus
## `vaccine_price_per_hen` za kazdego niezaszczepionego ptaka (wlasciciel:
## "5 zl za sztuke"). Zaszczepionych nie liczymy drugi raz.
func vaccine_price() -> float:
	var disease: Dictionary = GameData.balance().get("disease", {})
	var base := float(disease.get("vaccine_price", 100))
	var per_hen := float(disease.get("vaccine_price_per_hen", 0))
	return base + per_hen * state.unvaccinated_count()


## Szczepi cale ZDROWE stado. Chroni do konca zycia, ale tylko kury, ktore
## zyja teraz — mlode wyklute pozniej trzeba zaszczepic osobno. Od 12.20
## szczepionka nie leczy (wlasciciel 25.11): chore zostaja chore i sie za nie
## nie placi. Leku nie ma wcale.
func buy_vaccine() -> bool:
	if state.unvaccinated_count() == 0:
		return false
	var price := vaccine_price()
	if state.money < price:
		return false
	state.money -= price
	var count := 0
	for hen: Chicken in state.chickens:
		if hen.vaccinated or hen.sick:
			continue
		hen.vaccinated = true
		hen.immune_by = "szczep"
		count += 1
	Events.resources_changed.emit()
	Events.notice.emit(tr("HINT_VACCINATED") % count)
	journal(tr("HINT_VACCINATED") % count, -1.0, false)
	return true


## Przegania lisa, ktory wlasnie jest na wybiegu. Zwraca false, gdy nie ma
## kogo przeganiac — wtedy scena nie ma po co reagowac na dotkniecie.
## Jedno trafienie palcem w lisa. Zwraca true dopiero wtedy, gdy to trafienie
## go przegonilo — wczesniej lis tylko odskakuje w inne miejsce.
func poke_fox() -> bool:
	if state.fox_visit_left <= 0.0:
		return false
	state.fox_taps_left -= 1
	if state.fox_taps_left > 0:
		return false
	# Przegoniony golymi rekami wraca szybciej, chyba ze gospodarstwo ma psa
	# albo plot.
	state.fox_hand_scared = true
	Simulation.fox_leaves(state)
	Events.fox_scared.emit()
	Events.notice.emit(tr("HINT_FOX_SCARED"))
	return true


## Ile jeszcze trafien dzieli gracza od przegonienia lisa.
func fox_taps_left() -> int:
	return maxi(0, state.fox_taps_left)


## 13.0.4 (wlasciciel 27.11): lis wygoniony z krzakow wraca NA PEWNO i duzo
## szybciej - po czas.json lis.powrot_z_krzakow_min..max (czas natury,
## grupa "lis"), bez kostki.
func _fox_comes_back_soon() -> void:
	# 13.8.2 (L2): wraca na pewno tylko RAZ - wygoniony drugi raz z rzedu
	# czeka juz na zwykla kostke.
	if state.fox_comeback_streak >= int(GameData.balance().get("fox", {}).get("max_comebacks", 1)):
		state.fox_roll_timer = 0.0
		return
	state.fox_comeback_left = state.roll_fox_comeback()


## 13.1.1 (wlasciciel 27.11): klik w lisa czajacego sie w krzakach. Trzeba
## trafic tyle razy co na wybiegu (fox.scare_taps), ale lis nie zdazy wtedy
## wejsc i zabic kur. Z owczarkiem wystarczy JEDNO klikniecie - pies rzuca sie
## na lisa jeszcze w krzakach. Zwraca true, gdy lis odszedl.
func poke_lurking_fox() -> bool:
	if state.fox_lurk_left <= 0.0 or state.fox_visit_left > 0.0:
		return false
	# 13.0.2 (ZADANIA A10): od owczarka (poziom 4) wzwyz pies wyrywa sie do krzakow.
	if state.dog_level >= 4 and not Daylight.is_night_now():
		Simulation.fox_leaves(state)
		# 13.8.2 (L2): lis przegnany przez psa NIE wraca na pewno - czeka na
		# zwykla kostke. Dawniej wracal po kilka minut i tak w kolko
		# (symulacja: ok. 10 pojawien na godzine z owczarkiem).
		state.fox_roll_timer = 0.0
		# 13.2.0: bez napisu - pies naprawde biegnie, a lis ucieka.
		Events.fox_dog_rush.emit()
		return true
	if state.fox_lurk_taps <= 0:
		state.fox_lurk_taps = 1
		state.roll_fox_hp()
	state.fox_taps_left -= 1
	if state.fox_taps_left > 0:
		return false
	state.fox_hand_scared = true
	Simulation.fox_leaves(state)
	_fox_comes_back_soon()
	Events.fox_scared.emit()
	Events.notice.emit(tr("HINT_FOX_LURK_SCARED"))
	return true


# --- budynki ------------------------------------------------------------


## Kupuje kolejny poziom budynku ("coop", "storage", "incubator", "guard",
## "dog"). Kurnik, magazyn i inkubator sie BUDUJA (build_minutes w
## balance.json, czas realny) - placisz od razu, nowy poziom wchodzi po
## skonczeniu budowy. Plot i pies sa od razu. W trakcie budowy nie da sie
## zamowic kolejnego poziomu tego samego budynku.
func upgrade_building(building_id: String) -> bool:
	if state.is_building(building_id):
		return false
	if not upgrade_block_reason(building_id).is_empty():
		return false
	var upgrade := state.upgrade_entry(building_id)
	if upgrade.is_empty():
		return false
	var price := float(upgrade.get("price", 0))
	if state.money < price:
		return false
	state.money -= price
	var seconds := state.build_seconds(building_id)
	if seconds > 0.0:
		# 15.0.4 (RB1): trzeci element - zaplacona kwota (zwrot przy przerwaniu).
		state.construction[building_id] = [seconds, seconds, price]
		Events.resources_changed.emit()
		Events.notice.emit(tr("HINT_BUILD_STARTED") % [tr(String(upgrade.get("name", ""))),
				NumberFormat.duration(seconds)])
		journal(tr("JOURNAL_BUILD_STARTED") % [tr(String(upgrade.get("name", ""))), NumberFormat.money(price)], -1.0, false)
		save()
		return true
	# 14.7.0 (PZ1): odbudowa bez czasu budowy - od razu dziala.
	if state.ruins.has(building_id):
		state.ruins.erase(building_id)
		Events.notice.emit(tr("LOG_REBUILT") % fire_building_name(building_id))
		Events.resources_changed.emit()
		save()
		return true
	state.set_building_level(building_id, state.building_level(building_id) + 1)
	Events.resources_changed.emit()
	_announce_built(building_id)
	return true


## 15.0.4 (RB1, wlasciciel 14.12): czy trwajaca rozbudowe mozna przerwac
## (nie odbudowa po pozarze).
func can_cancel_upgrade(building_id: String) -> bool:
	return state != null and state.is_building(building_id) and not state.ruins.has(building_id)


## Ile wroci przy przerwaniu: kwota zaplacona na starcie (starsze rozbudowy -
## obecna cena tego poziomu).
func cancel_upgrade_refund(building_id: String) -> float:
	var job: Variant = state.construction.get(building_id, [])
	if job is Array and (job as Array).size() >= 3:
		return float(job[2])
	return float(state.upgrade_entry(building_id).get("price", 0))


## Przerywa rozbudowe: pelny zwrot, budynek zostaje na obecnym poziomie
## i od razu dziala. Zwraca zwrocona kwote (0 = nie bylo czego przerwac).
func cancel_upgrade(building_id: String) -> float:
	if not can_cancel_upgrade(building_id):
		return 0.0
	var refund := cancel_upgrade_refund(building_id)
	var name := tr(String(state.upgrade_entry(building_id).get("name", "")))
	state.construction.erase(building_id)
	state.money += refund
	journal(tr("JOURNAL_BUILD_CANCELLED") % [name, NumberFormat.money(refund)], -1.0, false)
	Events.notice.emit(tr("HINT_BUILD_CANCELLED") % [name, NumberFormat.money(refund)])
	Events.resources_changed.emit()
	save()
	return refund


## Dlaczego rozbudowy nie wolno zaczac (pusty tekst = wolno). 13.0
## (wlasciciel 26.11): inkubatora nie rozbudowuje sie, gdy cos sie w nim
## wykluwa - najpierw trzeba poczekac na pisklęta.
## 13.8.0 (A6): lopata - chowa wszystkie zwloki z wybiegu naraz.
func bury_corpses() -> int:
	var count := state.corpses.size()
	if count == 0:
		return 0
	state.corpses.clear()
	Events.resources_changed.emit()
	Events.notice.emit(tr("HINT_BURIED") % count)
	return count


func upgrade_block_reason(building_id: String) -> String:
	# 14.7.0 (PZ1): plonacego budynku sie nie rozbudowuje ani nie odbudowuje.
	if state != null and state.is_burning(building_id):
		return tr("PANEL_FIRE_BLOCK")
	# 13.1.0 (wlasciciel 29.11): budowy tylko za dnia (pies to zakup, nie budowa).
	# 14.7.1 (OP2, wlasciciel 10.12): odbudowa UGASZONEGO budynku wyjatkowo
	# takze w nocy (spalony i zwykle rozbudowy - tylko za dnia).
	var night_ok := state != null and state.ruin_of(building_id) == "damaged"
	if building_id != "dog" and not night_ok and Daylight.is_night_now():
		return tr("PANEL_BUILD_NIGHT") % _clock_text(Daylight.next_day(GameClock.now()))
	if building_id == "incubator" and not state.incubating.is_empty():
		return tr("PANEL_INCUBATOR_BUSY")
	# 13.8.0 (M1, wlasciciel 29.11): magazyn NIE musi byc pusty do rozbudowy.
	return ""


## Godzina "HH:MM" czasu lokalnego dla chwili UNIX.
func _clock_text(unix: float) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 60)) * 60
	var dt := Time.get_datetime_dict_from_unix_time(int(unix) + bias)
	return "%d:%02d" % [int(dt["hour"]), int(dt["minute"])]


## 13.1.0: godzina wschodu do napisu nocy ("Kury spia do 7:12").
func sunrise_text() -> String:
	return _clock_text(Daylight.next_day(GameClock.now()))


## Komunikat po skonczonej rozbudowie.
func _announce_built(building_id: String) -> void:
	if building_id == "incubator":
		Events.notice.emit(tr("HINT_INCUBATOR_UPGRADED") % state.incubator_slots())
	else:
		Events.notice.emit(tr("HINT_BUILDING_UPGRADED_%s" % building_id.to_upper()))


# --- inkubator ----------------------------------------------------------


func incubator_slots() -> int:
	return state.incubator_slots()


func eggs_per_chick() -> int:
	return int(GameData.balance().get("incubator", {}).get("eggs_per_chick", 6))


## Czy da sie wstawic jaja danej rasy do inkubatora. Potrzebne sa jaja
## wlasnie tej rasy — z jaj leghorna nie wyklu je sie cemani.
## Wylegu nie wolno zaczynac, gdy pisklę nie bedzie mialo gdzie wyjsc.
## Liczymy razem doroslego ptaka, jajo w inkubatorze i pisklę na odchowie —
## inaczej dalo sie nabic kolejke, ktora stoi i czeka bez slowa wyjasnienia.
## Posiadanie dorosłej sztuki tej rasy NIE jest wymagane: jaja, ktore juz
## leza w magazynie, nalezą do gracza i wolno je wylec nawet po sprzedaniu
## calego stada tej rasy. Wczesniej taka sprzedaz wyszarzala przycisk bez
## zadnego wyjasnienia (zglosili to koledzy Tomka).
func can_incubate(breed_id: String) -> bool:
	# 13.0: w trakcie rozbudowy inkubatora nie wklada sie jaj.
	return not state.is_building("incubator") \
			and state.incubating.size() < incubator_slots() \
			and state.coop_free() > 0 \
			and state.fert_count(breed_id) >= 1 \
			and state.can_breed(breed_id)


## 15.3.0 (KR3): jaja sa, miejsce jest, ale rasa nie ma pary rozplodowej.
func incubation_blocked_by_pair(breed_id: String) -> bool:
	return state.fert_count(breed_id) >= 1 and not state.can_breed(breed_id)


## Czy wyleg blokuje wylacznie brak miejsca w kurniku. UI pyta o to, zeby
## napisac na wyszarzonym przycisku, czego naprawde brakuje.
func incubation_blocked_by_coop(breed_id: String) -> bool:
	return state.coop_free() <= 0 \
			and state.incubating.size() < incubator_slots() \
			and state.fert_count(breed_id) >= 1


func incubate(breed_id: String) -> bool:
	if not can_incubate(breed_id):
		if incubation_blocked_by_pair(breed_id):
			Events.alert.emit(tr("ALERT_NO_PAIR_TITLE"),
					tr("ALERT_NO_PAIR_BODY") % tr(String(GameData.breed(breed_id).get("name", ""))))
		elif incubation_blocked_by_coop(breed_id):
			Events.alert.emit(tr("ALERT_COOP_FULL_TITLE"),
					tr("ALERT_COOP_FULL_BODY") % [state.coop_capacity(),
							state.coop_occupied(), state.coop_reserved()])
		return false
	_incubate_fert(breed_id)
	Events.resources_changed.emit()
	return true


## 15.0.0 (KW1): 1 zaplodnione jajo = 1 pisklę; cechy losuje wyklucie (15.2.2).
func _incubate_fert(breed_id: String) -> void:
	var batch := EggBatch.create(breed_id, 1)
	batch.traits = state.take_fert(breed_id)
	state.incubating.append(batch)


## 14.0 (I1, wlasciciel 30.11): "Wloz po 3 jaja kazdej rasy" - jedno
## piskle z kazdej rasy, ktorej jaja sa w magazynie, dopoki starczy miejsc
## w inkubatorze i kurniku. Zwraca, ile ras wlozono.
func can_incubate_each() -> bool:
	for breed: Dictionary in GameData.breeds():
		if can_incubate(String(breed.get("id", ""))):
			return true
	return false


func incubate_each_breed() -> int:
	var done := 0
	for breed: Dictionary in GameData.breeds():
		var breed_id := String(breed.get("id", ""))
		if not can_incubate(breed_id):
			continue
		_incubate_fert(breed_id)
		done += 1
	if done > 0:
		Events.notice.emit(tr("HINT_INCUBATE_EACH") % [eggs_per_chick(), done])
		Events.resources_changed.emit()
	return done


## Rozbudowuje inkubator o kolejny poziom z balance.json (z czasem budowy).
func upgrade_incubator() -> bool:
	return upgrade_building("incubator")


# --- dziennik fermy (14.2.0, C3) ------------------------------------------

## Dopisuje wpis do dziennika (domyslnie z obecna chwila). Wpisy starsze niz
## tydzien znikaja; ponad limit - najpierw najstarsze DROBNE (14.3.0, DZ1),
## zeby wazne (lis, zaraza...) z ostatnich dni zostaly.
func journal(text: String, when: float = -1.0, important: bool = true) -> void:
	if state == null or text.is_empty():
		return
	var now := GameClock.now()
	if when < 0.0:
		when = now
	var entry := [when, text, 1 if important else 0]
	# Paczki handlu dopisujemy z czasem ich poczatku - wstawiamy po kolei.
	var at := state.journal.size()
	while at > 0 and float((state.journal[at - 1] as Array)[0]) > when:
		at -= 1
	state.journal.insert(at, entry)
	var cutoff := now - FarmState.JOURNAL_DAYS * 86400.0
	while not state.journal.is_empty() and float((state.journal[0] as Array)[0]) < cutoff:
		state.journal.remove_at(0)
	while state.journal.size() > FarmState.JOURNAL_MAX:
		var drop := 0
		for i in state.journal.size():
			var item: Array = state.journal[i]
			if item.size() >= 3 and int(item[2]) == 0:
				drop = i
				break
		state.journal.remove_at(drop)


## 14.3.0 (DZ1, wlasciciel 2.12): handel nie spamuje - kupno / sprzedaz kur,
## jaj i paszy zbieramy przez JOURNAL_BATCH_SECONDS w jeden wpis na rodzaj.
## kind: sold_hen, sold_rooster, bought_hen, bought_rooster, sold_eggs, feed.
func journal_batch(kind: String, item: String, count: int, money: float, amount: float = 0.0) -> void:
	if state == null:
		return
	journal_flush_batches()
	var now := GameClock.now()
	if not state.journal_batch.has(kind):
		state.journal_batch[kind] = {"t": now, "items": {}, "count": 0, "money": 0.0, "amount": 0.0}
	var b: Dictionary = state.journal_batch[kind]
	var items: Dictionary = b.get("items", {})
	if not item.is_empty():
		items[item] = int(items.get(item, 0)) + count
	b["items"] = items
	b["count"] = int(b.get("count", 0)) + count
	b["money"] = float(b.get("money", 0.0)) + money
	b["amount"] = float(b.get("amount", 0.0)) + amount


## Zamyka paczki starsze niz JOURNAL_BATCH_SECONDS (force - wszystkie,
## np. przy otwarciu dziennika).
func journal_flush_batches(force: bool = false) -> void:
	if state == null or state.journal_batch.is_empty():
		return
	var now := GameClock.now()
	for kind: String in state.journal_batch.keys():
		var b: Dictionary = state.journal_batch[kind]
		var t := float(b.get("t", now))
		if not force and now - t < FarmState.JOURNAL_BATCH_SECONDS:
			continue
		state.journal_batch.erase(kind)
		var text := _journal_batch_text(kind, b)
		journal(text, t, false)


func _journal_batch_text(kind: String, b: Dictionary) -> String:
	var count := int(b.get("count", 0))
	var money := NumberFormat.money(float(b.get("money", 0.0)))
	match kind:
		"sold_eggs":
			return tr("JOURNAL_SOLD_EGGS") % [count, money]
		"feed":
			return tr("JOURNAL_FEED") % [NumberFormat.weight(float(b.get("amount", 0.0))), money]
	var parts: Array[String] = []
	var items: Dictionary = b.get("items", {})
	for name: String in items:
		parts.append("%s ×%d" % [name, int(items[name])])
	return tr("JOURNAL_BATCH_" + kind.to_upper()) % [count, money, ", ".join(parts)]


## Zdarzenia z symulacji do dziennika. `start` - chwila (unix) poczatku
## przeliczonego odcinka; wpis "t" w logu to sekundy od tego poczatku.
## 14.3.0 (DZ1): zdarzenia symulacji zapisywane jako drobne.
const JOURNAL_MINOR_LOG := ["built"]


func _journal_result(result: Dictionary, start: float) -> void:
	if state == null:
		return
	journal_flush_batches()
	for entry: Dictionary in result.get("log", []):
		journal(_log_text(entry), start + float(entry.get("t", 0.0)),
				not (String(entry.get("kind", "")) in JOURNAL_MINOR_LOG))
	var end := GameClock.now()
	if int(result.get("died_hunger", 0)) > 0:
		journal(tr("JOURNAL_HUNGER") % int(result["died_hunger"]), end)
	if int(result.get("died_old", 0)) > 0:
		journal(tr("JOURNAL_OLD") % int(result["died_old"]), end)
	# Jaja, wylegi i dorastanie - zbiorczo, jeden wpis na godzine zegara.
	for key: String in ["eggs_laid", "hatched", "grown_up"]:
		var n := int(result.get(key, 0))
		if n > 0:
			state.journal_counts[key] = int(state.journal_counts.get(key, 0)) + n
	var hour := int(end / 3600.0)
	if state.journal_hour < 0:
		state.journal_hour = hour
	if hour != state.journal_hour:
		_journal_flush_counts(float(hour) * 3600.0 - 1.0)
		state.journal_hour = hour


func _journal_flush_counts(when: float) -> void:
	var parts: Array[String] = []
	for key: String in ["eggs_laid", "hatched", "grown_up"]:
		var n := int(state.journal_counts.get(key, 0))
		if n > 0:
			parts.append(tr("JOURNAL_COUNT_" + key.to_upper()) % n)
	state.journal_counts = {}
	if not parts.is_empty():
		journal(tr("JOURNAL_HOUR") % ", ".join(parts), when, false)


# --- PIN fermy (14.2.0, PN1) ---------------------------------------------
## Wersja w grze: zatrzymuje zwyklych graczy (kod fermy + PIN). PIN lezy
## w osobnym wierszu "pin_<kod>" jako skrot sha256(sol + PIN). Urzadzenie,
## na ktorym PIN podano dobrze (albo ustawiono), pamieta go w PIN_PATH.

const PIN_PATH := "user://piny.json"
const PIN_LENGTH := 4
const PIN_MAX_FAILS := 5
const PIN_LOCK_SECONDS := 900.0
var _pin_wait := {}
## Testy: serwer testowy nie odpowiada - PIN sprawdzamy tylko, gdy test chce.
var pin_check_in_tests := false
var _pin_row := {}
var _pin_passed := {}


func is_admin_code(code: String) -> bool:
	return code == ADMIN_CODE


func _pin_store() -> Dictionary:
	if not FileAccess.file_exists(PIN_PATH):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PIN_PATH))
	return data if data is Dictionary else {}


func _pin_save(data: Dictionary) -> void:
	var file := FileAccess.open(PIN_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()


static func pin_hash(salt: String, pin: String) -> String:
	return (salt + ":" + pin).sha256_text()


## Czy ta ferma (wg tego urzadzenia) ma PIN.
func has_pin() -> bool:
	return String((_pin_store().get("known", {}) as Dictionary).get(Cloud.player_id, "")) != ""


## Ustawia (albo zmienia) PIN wlasnej fermy.
func set_pin(pin: String) -> bool:
	if pin.length() != PIN_LENGTH or not pin.is_valid_int():
		Events.notice.emit(tr("HINT_PIN_BAD"))
		return false
	if not Cloud.is_enabled():
		Events.notice.emit(tr("HINT_SEND_OFFLINE"))
		return false
	var salt := "%08x%08x" % [randi(), randi()]
	var hash := pin_hash(salt, pin)
	Cloud.send_order("pin", Cloud.player_id, {"hash": hash, "salt": salt})
	_pin_remember(Cloud.player_id, hash)
	journal(tr("JOURNAL_PIN_SET"))
	Events.notice.emit(tr("HINT_PIN_SET"))
	Events.resources_changed.emit()
	return true


## Usuwa PIN wlasnej fermy.
func remove_pin() -> void:
	if not Cloud.is_enabled():
		Events.notice.emit(tr("HINT_SEND_OFFLINE"))
		return
	Cloud.send_order("pin", Cloud.player_id, {"hash": "", "salt": ""})
	_pin_remember(Cloud.player_id, "")
	journal(tr("JOURNAL_PIN_REMOVED"))
	Events.notice.emit(tr("HINT_PIN_REMOVED"))
	Events.resources_changed.emit()


## Admin: zeruje PIN wskazanej fermy (albo wlasnej).
func admin_reset_pin(code: String) -> void:
	if not is_admin():
		return
	Cloud.send_order("pin", code.strip_edges(), {"hash": "", "salt": "", "reset_by_admin": true})
	Events.notice.emit(tr("HINT_PIN_RESET") % code)


func _pin_remember(code: String, hash: String) -> void:
	var store := _pin_store()
	var known: Dictionary = store.get("known", {})
	if hash.is_empty():
		known.erase(code)
	else:
		known[code] = hash
	store["known"] = known
	_pin_save(store)


## Ile sekund blokady PIN-u zostalo dla kodu (po PIN_MAX_FAILS zlych probach).
func pin_lock_left(code: String) -> float:
	var fails: Dictionary = _pin_store().get("fails", {})
	var entry: Array = fails.get(code, [0, 0.0])
	return maxf(0.0, float(entry[1]) - GameClock.now())


func _on_pin_fetched(code: String, pin: Dictionary, ok: bool) -> void:
	if _pin_wait.is_empty() or String(_pin_wait.get("code", "")) != code:
		return
	if not ok:
		_pin_wait = {}
		Events.notice.emit(tr("HINT_PIN_CHECK_FAILED"))
		return
	var hash := String(pin.get("hash", ""))
	var known := String((_pin_store().get("known", {}) as Dictionary).get(code, ""))
	if hash.is_empty() or hash == known:
		_pin_finish(code)
		return
	_pin_row = pin
	Events.pin_required.emit(code)


## Gracz podal PIN przy wczytywaniu fermy `code`.
func submit_pin(code: String, pin: String) -> bool:
	if _pin_wait.is_empty() or String(_pin_wait.get("code", "")) != code:
		return false
	if pin_lock_left(code) > 0.0:
		Events.notice.emit(tr("HINT_PIN_LOCKED") % NumberFormat.duration(pin_lock_left(code)))
		return false
	var hash := pin_hash(String(_pin_row.get("salt", "")), pin)
	var store := _pin_store()
	var fails: Dictionary = store.get("fails", {})
	if hash != String(_pin_row.get("hash", "")):
		var entry: Array = fails.get(code, [0, 0.0])
		var count := int(entry[0]) + 1
		var until := 0.0
		if count >= PIN_MAX_FAILS:
			until = GameClock.now() + PIN_LOCK_SECONDS
			count = 0
		fails[code] = [count, until]
		store["fails"] = fails
		_pin_save(store)
		Events.notice.emit(tr("HINT_PIN_WRONG") if until <= 0.0
				else tr("HINT_PIN_LOCKED") % NumberFormat.duration(PIN_LOCK_SECONDS))
		return false
	fails.erase(code)
	store["fails"] = fails
	_pin_save(store)
	_pin_remember(code, hash)
	_pin_finish(code)
	return true


## Anulowanie PIN-u - ferma sie nie wczytuje.
func cancel_pin() -> void:
	_pin_wait = {}
	_pin_row = {}


func _pin_finish(code: String) -> void:
	var wait := _pin_wait
	_pin_wait = {}
	_pin_row = {}
	_pin_passed[code] = true
	_force_pull = true
	_restore_code = code
	Cloud.pulled_updated_at = int(wait.get("stamp", Cloud.pulled_updated_at))
	_on_cloud_pulled(wait.get("payload", {}), true, code)


# --- Paruvex (14.2.0, A13) ------------------------------------------------

const PARUVEX_DRIVE_SECONDS := 2.5


## Telefon do Janusza z Paruvex Sp. z o.o.: przyjazd za 10-30 min zegara.
func call_paruvex() -> bool:
	if state == null:
		return false
	if state.paruvex_eta > 0.0:
		Events.notice.emit(tr("HINT_PARUVEX_ON_WAY") % NumberFormat.duration(paruvex_left()))
		return false
	if state.corpses.is_empty():
		Events.notice.emit(tr("HINT_PARUVEX_NOTHING"))
		return false
	var cfg: Dictionary = GameData.balance().get("paruvex", {})
	# 14.2.6: czas dojazdu idzie z tempem (sekundy zegara przy domyslnym tempie).
	var wait := randf_range(float(cfg.get("arrive_min", 600.0)), float(cfg.get("arrive_max", 1800.0))) \
			* Czas.default_factor("zwloki") / maxf(0.000001, Czas.factor("zwloki"))
	state.paruvex_eta = GameClock.now() + wait
	Events.notice.emit(tr("HINT_PARUVEX_CALLED") % NumberFormat.duration(wait))
	journal(tr("JOURNAL_PARUVEX_CALLED"), -1.0, false)
	Events.resources_changed.emit()
	save()
	return true


## Sekundy zegara do przyjazdu (0 = nikt nie jedzie albo juz jest).
func paruvex_left() -> float:
	if state == null or state.paruvex_eta <= 0.0:
		return 0.0
	return maxf(0.0, state.paruvex_eta - GameClock.now())


## Gra na zywo: czas minal - furgonetka wjezdza (animacja), po chwili zabiera
## wszystko, co lezy na wybiegu. Po powrocie do gry - od razu, bez animacji.
func _check_paruvex(live: bool) -> void:
	if state == null or state.paruvex_eta <= 0.0 or GameClock.now() < state.paruvex_eta:
		return
	state.paruvex_eta = 0.0
	if not live or not is_inside_tree():
		paruvex_collect()
		return
	Events.paruvex_arrived.emit()
	# 14.9.0 (PV4, wlasciciel 11.12): auto stoi co najmniej stand_seconds
	# (5 min) i laduje zwloki po jednej - gracz ma je zauwazyc.
	var count := state.corpses.size()
	_pv_left = paruvex_stand_seconds()
	_pv_step = clampf((_pv_left - PARUVEX_DRIVE_SECONDS) * 0.8 / maxf(1.0, float(count)), 1.0, 20.0)
	_pv_next = PARUVEX_DRIVE_SECONDS
	_pv_taken = 0
	_pv_pay = 0.0


var _pv_left := 0.0
var _pv_step := 1.0
var _pv_next := 0.0
var _pv_taken := 0
var _pv_pay := 0.0


## Ile sekund auto Paruvexu stoi na wybiegu (balance.json paruvex.stand_seconds).
func paruvex_stand_seconds() -> float:
	return maxf(PARUVEX_DRIVE_SECONDS + 1.0,
			float(GameData.balance().get("paruvex", {}).get("stand_seconds", 300.0)))


func paruvex_loading() -> bool:
	return _pv_left > 0.0


## Ladowanie po jednej kurze; po czasie postoju - reszta naraz i podsumowanie.
func _paruvex_loading_tick(delta: float) -> void:
	if _pv_left <= 0.0:
		return
	_pv_left -= delta
	_pv_next -= delta
	if _pv_next <= 0.0 and not state.corpses.is_empty():
		_pv_next = _pv_step
		state.corpses.pop_back()
		var price := float(GameData.balance().get("paruvex", {}).get("price_per_corpse", 1.0))
		state.money += price
		_pv_taken += 1
		_pv_pay += price
		Events.resources_changed.emit()
	if _pv_left <= 0.0:
		_pv_left = 0.0
		var rest := paruvex_collect(false)
		var count := _pv_taken + rest
		var pay := _pv_pay + float(GameData.balance().get("paruvex", {}).get("price_per_corpse", 1.0)) * rest
		var text := tr("HINT_PARUVEX_DONE") % [count, NumberFormat.money(pay)] if count > 0 \
				else tr("HINT_PARUVEX_EMPTY")
		Events.notice.emit(text)
		journal(text)
		save()


## Janusz zabiera wszystkie zwloki z wybiegu: za kazda kure price_per_corpse zl.
## `announce` = false: bez dymka i wpisu (podsumowanie robi ladowanie, PV4).
func paruvex_collect(announce: bool = true) -> int:
	if state == null:
		return 0
	var count := state.corpses.size()
	var pay := float(GameData.balance().get("paruvex", {}).get("price_per_corpse", 1.0)) * count
	state.corpses.clear()
	state.money += pay
	if not announce:
		Events.resources_changed.emit()
		return count
	var paruvex_text := tr("HINT_PARUVEX_DONE") % [count, NumberFormat.money(pay)] if count > 0 \
			else tr("HINT_PARUVEX_EMPTY")
	Events.notice.emit(paruvex_text)
	journal(paruvex_text)
	Events.resources_changed.emit()
	save()
	return count


# --- psy w sklepie (14.2.0, PS1) -------------------------------------------

## 14.9.0 (PZ2): ile psu zostalo zycia - sekundy ZEGARA przy obecnym tempie.
func dog_life_left() -> float:
	if state == null or state.dog_level <= 0 or state.dog_life <= 0.0:
		return 0.0
	return Czas.to_real("pies", maxf(0.0, state.dog_life - state.dog_age))


## Wszystkie psy z data/rozbudowy.json (poziom = indeks + 1).
func dog_entries() -> Array:
	return GameData.balance().get("buildings", {}).get("dog", {}).get("upgrades", [])


func dog_entry(level: int) -> Dictionary:
	var ups := dog_entries()
	if level <= 0 or level > ups.size():
		return {}
	return ups[level - 1]


## Od ktorego poziomu kurnika (1-10) pies jest w sklepie.
func dog_coop_from(level: int) -> int:
	return int(dog_entry(level).get("coop_from", 1))


func dog_allowed(level: int) -> bool:
	return state.coop_level + 1 >= dog_coop_from(level)


## Dlaczego nie mozna kupic psa (pusty tekst = mozna).
func dog_block_reason(level: int) -> String:
	if dog_entry(level).is_empty():
		return "?"
	if not dog_allowed(level):
		return tr("PANEL_DOG_LOCKED") % dog_coop_from(level)
	if state.dog_level > 0:
		return tr("PANEL_DOG_HAVE_ONE")
	if state.money < float(dog_entry(level).get("price", 0)):
		return tr("PANEL_DOG_POOR")
	return ""


## Kupno psa wybranego poziomu - bez kupowania slabszych. Tylko gdy nie
## ma sie psa (lepszego bierze sie po oddaniu obecnego do schroniska).
func buy_dog(level: int) -> bool:
	var reason := dog_block_reason(level)
	if not reason.is_empty():
		Events.notice.emit(reason)
		return false
	state.money -= float(dog_entry(level).get("price", 0))
	state.set_building_level("dog", level)
	if not state.dogs_owned.has(level):
		state.dogs_owned.append(level)
	Events.notice.emit(tr("HINT_DOG_BOUGHT") % _dog_name(level))
	journal(tr("HINT_DOG_BOUGHT") % _dog_name(level))
	Events.resources_changed.emit()
	save()
	return true


## 14.2.0 (OS1): statystyki rasy w CZASIE ZEGARA przy obecnym tempie gry
## (panel osiagniec, karta rasy). `short` - jedna linijka na mala karte.
func breed_stats_lines(breed_id: String, short: bool = false) -> PackedStringArray:
	var breed := GameData.breed(breed_id)
	var out: PackedStringArray = []
	if breed.is_empty():
		return out
	var egg := NumberFormat.duration(Czas.to_real("jaja", float(breed.get("egg_seconds", 0))))
	var hatch := NumberFormat.duration(Czas.to_real("inkubacja", float(breed.get("incubate_seconds", 0))))
	var grow := NumberFormat.duration(Czas.to_real("dorastanie", float(breed.get("grow_seconds", 0))))
	if short:
		out.append(tr("BREED_STAT_SHORT") % [egg, hatch, grow])
		return out
	out.append(tr("BREED_STAT_EGG") % [egg, NumberFormat.small_money(FarmState.egg_value(breed_id))])
	out.append(tr("BREED_STAT_HATCH") % hatch)
	out.append(tr("BREED_STAT_GROW") % grow)
	out.append(tr("BREED_STAT_PRICE") % [NumberFormat.money(float(breed.get("price", 0))),
			NumberFormat.money(FarmState.hen_buy_price(breed_id, true))])
	out.append(tr("BREED_STAT_COOP") % breed_required_level(breed_id))
	return out


## Portret psa (14.2.0) - assets/portraits/pies_<poziom>_portret.webp.
func dog_portrait(level: int) -> Texture2D:
	var path := "res://assets/portraits/pies_%d_portret.webp" % level
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Pelny opis psa (sklep, panel osiagniec): co robi, jak dlugo zyje (czas
## ZEGARA przy obecnym tempie), ograniczenia.
func dog_stats_text(level: int) -> String:
	var dog := dog_entry(level)
	if dog.is_empty():
		return ""
	var lines: Array[String] = []
	lines.append(tr("DOG_STAT_ATTACK") % [NumberFormat.amount_only(float(dog.get("interval", 0))),
			roundi(float(dog.get("chance", 0.0)) * 100.0)])
	lines.append(tr("DOG_STAT_DAMAGE") % [int(dog.get("damage_min", 0)), int(dog.get("damage_max", 0))])
	var kill := roundi(float(dog.get("kill_chance", 0.0)) * 100.0)
	lines.append(tr("DOG_STAT_KILL") % kill if kill > 0 else tr("DOG_STAT_NO_KILL"))
	var deaf := roundi(float(dog.get("deaf_chance", 0.0)) * 100.0)
	if deaf > 0:
		lines.append(tr("DOG_STAT_DEAF") % deaf)
	var quit := roundi(float(dog.get("quit_chance", 0.0)) * 100.0)
	if quit > 0:
		lines.append(tr("DOG_STAT_QUIT") % [quit, NumberFormat.amount_only(float(dog.get("quit_after", 0)))])
	lines.append(tr("DOG_STAT_LIFE") % [
		NumberFormat.duration(Czas.to_real("pies", float(dog.get("life_seconds_min", 0)))),
		NumberFormat.duration(Czas.to_real("pies", float(dog.get("life_seconds_max", 0))))])
	lines.append(tr("DOG_STAT_NIGHT"))
	lines.append(tr("DOG_STAT_FROM") % [dog_coop_from(level), NumberFormat.money(float(dog.get("price", 0)))])
	return "\n".join(lines)


## Oddaje psa do schroniska - za darmo, bez zwrotu pieniedzy.
func give_dog_to_shelter() -> bool:
	if state.dog_level <= 0:
		return false
	var name := _dog_name(state.dog_level)
	state.dog_level = 0
	state.dog_age = 0.0
	state.dog_life = 0.0
	Events.notice.emit(tr("HINT_DOG_SHELTER") % name)
	journal(tr("HINT_DOG_SHELTER") % name)
	Events.resources_changed.emit()
	save()
	return true


## Nazwa psa danego poziomu z data/rozbudowy.json.
func _dog_name(level: int) -> String:
	var ups: Array = GameData.balance().get("buildings", {}).get("dog", {}).get("upgrades", [])
	if ups.is_empty() or level <= 0:
		return ""
	return String((ups[mini(level, ups.size()) - 1] as Dictionary).get("name", ""))


## Nazwa rasy po polsku do komunikatow ("Leghorn"); pusty id -> "?".
func _breed_name(breed_id: String) -> String:
	var def := GameData.breed(breed_id)
	return tr(String(def.get("name", ""))) if not def.is_empty() else "?"


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		button.button_down.connect(func() -> void: _flash_button(button))


## Krotki blysk koloru na nacisnietym przycisku.
func _flash_button(button: BaseButton) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree():
		return
	var ci := button as CanvasItem
	ci.self_modulate = Color(1.35, 1.2, 0.6)
	var tween := button.create_tween()
	tween.tween_property(ci, "self_modulate", Color.WHITE, 0.25)
