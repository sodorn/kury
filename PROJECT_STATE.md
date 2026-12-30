# PROJECT_STATE — Symulator Hodowli Kurczaków

Krótki punkt odniesienia między sesjami (od 13.8.0 ok. 100 wierszy).
Historia: `release_notes/` i git (pełna dawna wersja tego pliku: git,
commit sprzed 13.8.0). Mechaniki i liczby: `DOKUMENTACJA_TECHNICZNA.md`.

## ZASADA PRACY Z GIT (właściciel 29.12, „na zawsze”)

Nigdy nie pracujemy bezpośrednio na main. Każda zmiana / wydanie powstaje na
osobnej gałęzi (np. praca-15.3.5) - o dowolnej porze. Do main (push do main =
budowanie i wdrożenie gry) trafia dopiero przy wdrożeniu, po „zrób deployment”,
gdy nie ma graczy. main = zawsze to, co jest na stronie. Wyjątek tylko dla
plików .md bez wpływu na grę (notatki, zadania) - z [skip ci].

## Stan

- 15.3.11 (30.12, WDROŻONE ok. 17:35, build 105): nowe rysunki wilczura i kangala (PNG od właściciela).
- 15.3.10 (30.12, wdrożone ok. 16:50, build 104): przycisk „Zaloguj się na konto gracza” na ekranie powitalnym; kod fermy konta otwiera okno logowania.
- 15.3.9 (30.12, WDROŻONE ok. 15:30, build 103): okno konta w stylu gry i nad wszystkim; po starcie zawsze logowanie (zapamiętana nazwa + refresh token, bez hasła); ferma konta nie otwiera się samym kodem (Game.farm_locked); Wyloguj w Opcjach; okno Sprzedaj... z zakładkami i polami ilości, zostaje otwarte.

- 15.3.8 (30.12, WDROŻONE ok. 12:15, build 102): wydajność - zapłodnione jaja w magazynie zapisywane jako liczba na rasę (było: lista 60-75 tys. pustych wpisów, 230-295 KB zapisu); wysyłka na serwer z autozapisu co 30 s zamiast co 8 s (akcje gracza dalej od razu). Zapis: VERSION 15 (stary klient nie wczyta nowego formatu i nic nie wyśle - bezpiecznie). Do tego: sprzedaż połowy kur/kogutów każdej rasy (zamiast 80%), okienko „Sprzedaj...” (rasa + ilość), banner 225 znaków.

- 15.3.7 (30.12, rano): poprawka - pola konta na komputerze, „Graj bez konta”, kod błędu logowania.

- 15.3.6 (30.12): konta graczy dla wszystkich (+ rola admina), poziomy 11-12 budynków, inkubator mówi o braku pary, gra do zainstalowania jak aplikacja (PWA bez service workera).

- 15.3.6 (gałąź mg1-poziomy, czeka na merge): poziomy 11-12 kurnika, magazynu i inkubatora.

- 15.3.5 (29.12): pilot kont graczy - tylko link ?konta=1 i ferma 111111; reszta bez zmian.

- 15.3.4 (29.12): kopie naprawdę co godzinę (30 dni), zamówienie do północy, większe kurniki, spalony magazyn bez paszy.

- 15.3.3 (24.12): świąteczne jaja wykluwają się 3 h (było 7 min).

- **PROCES (właściciel 14.12, 11:23):** uwagi i pytania właściciela TYLKO
  opisujemy i dopisujemy do ZADANIA.md. Żadnych zmian w kodzie, commitów
  ani wdrożeń bez wyraźnego polecenia „zrób deployment”. Na pytanie
  odpowiadamy, nie zmieniamy nic sami.
- ZASADA PRZERWY (właściciel 21.12, zawsze): na początku każdego wdrożenia
  zatrzymać czas gry i zablokować wejście graczy; po zmianach odblokować
  i puścić czas (ZADANIA.md, „ZASADA PRZERWY PRZY WDROŻENIU”).
- ZASADA WDROŻEŃ (właściciel 17.12): każde najbliższe wdrożenie zawiera
  WSZYSTKIE otwarte P1 i P2 jako pierwsze (lista w ZADANIA.md).
- Wersja **15.3.2** (23.12.2026): kopie w prywatnym repo kury-backups
  (co godzinę fermy, codziennie cała baza, archiwum starych kopii,
  zgłoszenia graczy); RO1 plik gry ok. 7 MB (bez kopii i zrzutów, portrety
  stratnie); KK1 nazwy ferm zamiast kodów w komunikatach.
- Wersja **15.3.1** (23.12.2026): ZM2 zamówienia dopasowane do gracza;
  KR4 cechy do 20, malejąca szansa na wyższy poziom, odporność 20 = 90%;
  PR2 zamiana w parze (Tak / Anuluj); OS3 lista ferm (bez zakładek, wg
  aktywności); DR1 ferma bota 111111 (PIN 0000) i workflow „Odtworz
  z kopii bazy”. Od 22.12 codzienna zaszyfrowana kopia całej bazy.
- Wersja **15.3.0** (22.12.2026, wdrożenie z przerwą techniczną): CZ1
  GameClock (czas z serwera + stoper, wykrycie przestawionego zegara);
  LJ1 dziennik lisa; OS2; IN1 licznik kurnika z pisklętami i linia
  w inkubatorze; SO2 gwiazdka-filtr ulubionych; SO3 kolejność sortowania;
  PR1 przewijanie Stada palcem; ZG1 zgłoszenia graczy (wiersze
  zgloszenie_*, admin LOKALNIE, workflow → ZGLOSZENIA.md); KR2 dziecko
  ≤ słabszy rodzic + 1; KR3 wylęg tylko z pary; KP1 kupione/startowe 1/1/1;
  LS1 silniejszy lis (płot 0..90, kurnik w nocy 95..5, noc 1/3, łup nocny
  ~30%, psy min. % stada); SP1 80% kur / kogutów osobno; NF1/NF2 nazwa
  obowiązkowa; KW3 nazwy w wynikach; RB2 tabliczka „Płot: budowa”;
  AD4 admin „Nazwij fermę”; LR1 rzeź po śmierci psa; OC1 ochrona nowej
  fermy 3 dni; ZM1 zamówienia specjalne (sklep → Zamówienia); workflow
  „Przerwa techniczna”. Zapis: VERSION 14, nowe klucze z domyślnymi.
- Wersja **15.2.2** (17.12.2026): krzyżowanie wg właściciela - cechy losuje
  WYKLUCIE od pary z tej chwili; wynik równo z [średnia-1, średnia+1]
  (4+4: 3/4/5, 4+3: 3/4); jaja zapłodnione bez cech.
- Wersja **15.2.1** (17.12.2026, wdrożona): KW2 wyniki konkursu
  liczone w grze (ContestRules.rank, Game._settle_due_contests), w bazie
  (docs/sql/15.2.1_kopie_i_konkursy.sql, pg_cron co 5 min - wkleja
  właściciel) i w skrypcie - ten sam ranking; zmiany listy konkursów na
  świeżej liście (Game._modify_contests). AD3 życie ptaków w Tempo gry.
  OD2 Chicken.immune_by („ib”): zaszczepiona / przeżyła / z natury.
- Wersja **15.2.0** (17.12.2026, wdrożona; okienko Co nowego 15.2.0; propozycje/ usunięte): BN1 banner admina
  (Czas.banner_text, klucz ustawień „banner”, AdminBanner w HUD, panel
  admina Globalnie → Wiadomości), G4 kolejka rozkazów (Cloud.check_orders,
  orders_from_rows; urok w trakcie zarazy czeka), JB1 Żuk Paruvex
  (tools/gen_zuk.py → assets/sprites/world/paruvex_zuk.png), BK1 SQL kopii
  co 15 min (PODRECZNIK_ADMINA rozdz. 6 - wkleja właściciel), DOK rozdział 6
  na czas.json. GR2 (pastel grafik): tools/pastel_raster.py + arkusze
  docs/zrzuty/gr2_*.jpg - zaakceptowane, podmienione (tools/gr2_apply.py).
- Wersja **15.1.0** (17.12.2026): wstępny konkurs piękności (KW1). Wiersz
  „konkursy” w tabeli saves (Cloud.fetch/save_contests, lista konkursów),
  ContestRules (wpisowe, nagrody), Game.process_contests (ogłoszenie,
  odwołanie, wyniki raz na fermę - FarmState.contest_seen), zgłoszenie
  FarmState.contest_entry (ptak poza fermą, miejsce w parze czeka),
  FarmState.medals, ContestPanel (baner + okno), admin: Globalnie →
  Konkurs piękności, Osiągnięcia → zakładka Medale. Wyniki: workflow
  konkurs-wyniki.yml + tools/konkurs_wyniki.py (co 10 min, SERVICE_KEY).
  Zmiany samych plików .md wysyłam od razu (nie wdrażają gry).
- Wersja **15.0.5** (16.12.2026): JZ4 jeden limit magazynu dla wszystkich
  jaj (egg_room = pojemność - zwykłe - zapłodnione; limit 60 na rasę
  usunięty), SO1 sortowanie Stada po wszystkich cechach (FlockPanel.sort_keys
  / bird_before; odznaczenie = ulubione na górze), JZ3 znak plemnika na jaju
  zapłodnionym (GroundEgg.SpermMark), ZY1 życie nowych ptaków w dniach
  z panelu admina (Czas.bird_life_days, klucz ustawień „zycie_dni”).
- Wersja **15.0.4** (14.12.2026): OS1 ochrona pary i ulubionych przed
  sprzedażą (także chore; okienko z wyjaśnieniem), RB1 przerwij rozbudowę
  (pełny zwrot, construction[id][2] = zapłacona kwota), SK1 ograniczony skup
  (przełącznik `skup_limit`, balance.json egg_market, FarmState
  market_day/market_sold), KL1 kalkulator zarobku (przełącznik
  `kalkulator`, core/util/earnings_calc.gd, okno tempa).
- Wersja **15.0.3** (14.12.2026): Stado - ptaki w parze na zielonej karcie,
  ulubione z dużą złotą gwiazdką i zawsze na górze listy, zajętego miejsca
  w parze nie da się nadpisać (komunikat: najpierw wyjmij obecnego), przycisk
  Stado na samej górze panelu kurnika, z „Co nowego” i podręcznika usunięta
  zapowiedź konkursów. 15.0.2 (wdrożone 14.12 bez zgody właściciela - błąd):
  jajo sebright 8 zł.
- Wersja **15.0.1** (14.12.2026): okienko CO NOWEGO po wejściu do gry
  (data/nowosci.json, scenes/ui/panels/news_panel.gd) - raz na fermę
  (`news_seen`), zamyka się tylko X-em, potem cały tekst w dzienniku; ten
  sam tekst jako pierwszy rozdział podręcznika gracza. Nowa wersja okienka =
  zmiana "version" w nowosci.json.
- Wersja **15.0.0** (14.12.2026, zapis v14): cechy ptaków (siła, uroda,
  odporność 1-10), numery, wiek i życie 21-30 dni zegara (grupa tempa
  „starzenie”, śmierć ze starości = zwłoki „old”), para rozpłodowa wybierana
  ręcznie (Kurnik → Stado → Para), tylko kura z pary znosi jaja zapłodnione
  („z:<rasa>” na wybiegu, `fert_eggs` w magazynie, nie sprzedają się),
  1 jajo = 1 pisklę (inkubator: miejsca = jaja), dziedziczenie cech,
  odporność w zarazie, ulubione, sprzedaż najsłabszych, panel Stado
  (scenes/ui/panels/flock_panel.gd), BirdTraits (core/model/bird_traits.gd).
  Konkurs (KW1, etap 5) - następne wydanie.
- Wersja **14.9.0** (13.12.2026, zapis v13): zaraza wolniejsza (30 min –
  2 h zegara na kurę, mutacja 1/3), zbieranie jajek bez zawieszania (tryb
  pojedynczy usunięty), kod fermy bez pytania przy każdym wejściu, max 5
  przypomnień o koguće, odbudowa po pożarze przez admina (pamięć poziomu),
  panel admina w zakładkach + blokada wejścia bez zatrzymania czasu, Paruvex
  stoi 5 min i ładuje po jednej, panel psa „zostało ok. X życia”, podręcznik
  gracza w Opcjach (czcionka DejaVu Sans Mono, include_filter w eksporcie).
- Wersja **14.8.7** (11.12.2026): rozkaz „naprawa” z odbudową po pożarze
  (wolontariusze), owczarek zagryza lisa w 75%.
- Wersja **14.8.6** (10.12.2026): choinka świąteczna z obrazka właściciela.
- Wersja **14.8.5** (10.12.2026): Sebright na właściwym miejscu (po
  araukanie, „rzadsza”), sztywne nogi przy chodzie smoka i jednorożców.
- Wersja **14.8.4** (10.12.2026): nowe portrety 5 ras (kura + kogut),
  Sebright 150 zł od kurnika 2, chód smoka i jednorożców, Czerwony Smok.
- Wersja **14.8.3** (10.12.2026): stworzenia świąteczne z obrazków
  właściciela (smok czerwono-złoty, jednorożec różowy i biały), 3 jaja,
  duże rozmiary, karta w sklepie z „Odeślij”, znikanie po końcu świąt.
- Wersja **14.8.2** (10.12.2026): tajemnicze jaja w inkubatorze mają paski
  „Wykluwa się: nieznana kura”.
- Wersja **14.8.1** (10.12.2026): gwiazdy z paczki świątecznej spadają
  i zmieniają się w kolorowe jaja do zebrania; bez wyskakującego inkubatora.
- Wersja **14.8.0** (10.12.2026, zapis v13): event świąteczny - Mikołaj
  z 6 reniferami, paczka z 7 tajemniczymi jajami, smoki i jednorożce.
- Wersja **14.7.1** (10.12.2026, zapis v13): wóz strażacki na środku wybiegu,
  odbudowa ugaszonego budynku 12× szybciej i także w nocy, własne rysunki
  trzech kundli.
- Wersja **14.7.0** (9.12.2026, zapis v13): pożar budynku (event admina, 998,
  straż, odbudowa), informacja o klątwie (okienko, dziennik, znaczek),
  Paruvex 20-60 s, nowe nazwy przycisków admina, pole tekstu w stylu gry.
- Wersja **14.6.0** (9.12.2026, zapis v13): komunikaty na dole w kolejce,
  poprawki Osiągnięć i sklepu, koniec urodzin (fermy / wszystkie), domyślne
  tempo = ustawienia admina, łatwiejszy start, limit paszy w magazynie.
- Wersja **14.5.1** (6.12.2026, hotfix): budowa płotu nie znika przy wczytaniu,
  nazwa „Płot” w kronice.
- Wersja **14.5.0** (3.12.2026, zapis v13): event urodzinowy (dekoracje, paczka z
  35 kurami i kogutem), nowa rasa Sebright złocista, jeden przycisk „Przerwa
  techniczna”.
- Wersja **14.4.1** (3.12.2026, hotfix): okienko tekstu na telefonie nie
  otwiera się w kółko (przelew zawieszał grę).
- Wersja **14.4.0** (2.12.2026, zapis v13): poprawki UI (Opcje, Dziennik, ikony,
  sklep), lis co 24 h i przerwa po ataku, Paruvex 1-5 min, akcje admina ponad
  regułami, zakładki sklepu, tryb zbierania jajek, pola tekstowe na telefonie.
- Wersja **14.3.0** (2.12.2026, zapis v13): pies dobiega do lisa i lis
  przestaje zabijać (przełącznik admina NOWY / STARY tryb), wiadomości admina
  (na fermę i globalnie), dziennik: handel w paczkach co 5 min, ważne / drobne.
- Wersja **14.2.7** (2.12.2026, zapis v13): pies w końcu przegania lisa –
  limit strat na rasę (rozbudowy.json pies.lis_bierze_max_kur / _proc).
- Wersja **14.2.6** (2.12.2026, zapis v13): wszystkie czasy gry z tempem
  („X zegara” = zegar przy domyślnym tempie), nowe psy (kundle słabe),
  ceny i czasy budynków rosnące ok. 2,5× na poziom.
- Wersja **14.2.5** (1.12.2026, zapis v12): życie psa w godzinach zegara
  (rozbudowy.json pies.zyje_min_h / zyje_max_h).
- Wersja **14.2.4** (1.12.2026): pomoc interwencyjna ARiMR jednorazowa.
- Wersja **14.2.3** (1.12.2026): PIN wymagany też dla fermy admina; ekran
  startowy czeka na PIN.
- Wersja **14.2.2** (1.12.2026): klawiatura PIN-u 4 pola (wcześniej nie dało
  się zatwierdzić PIN-u).
- Wersja **14.2.1** (1.12.2026): zasłona przerwy ma „Wejście admina” (tylko
  kod 000000).
- Wersja **14.2.0** (1.12.2026, zapis v11): pasza w kg, X w okienkach,
  panel admina LOKALNIE / INNA FERMA / GLOBALNIE (lista ferm, akcje na
  wszystkie fermy, przełączniki klątw i dopłat), psy w sklepie (kurnik
  1/3/5/7/9, schronisko, portrety), unikalne nazwy, statystyki w osiągnięciach,
  tempo w czasie zegara (domyślne = ×384 i grupy admina z 1.12), budowy
  10 min…24 h, spokój po zarazie 1 doba, dziennik fermy (C3), Paruvex,
  zwłoki → zaraza, PIN fermy, dopłaty ARiMR 10 zł/kura + pomoc
  interwencyjna, krzaki. Szczegóły: release_notes/14.2.0_*.
- Wersja **14.1.2** (1.12.2026): A12 panel admina — złoty heksagram obok
  zębatki, LOKALNIE (zielone) / GLOBALNIE (złote); pasek na dole usunięty,
  przyciski całej gry przeniesione z Opcji do panelu.
- Wersja **14.1.1** (1.12.2026): spokój po zarazie 3–6 dni ZEGARA; admin:
  zatrzymaj grę / zablokuj logowanie / wyłącz grę (Czas.pauses, FrozenOverlay,
  RPC snapshot_ferm). Zapis v10.
- Wersja **14.1.0** (1.12.2026): przelew / pasza / klątwa dla graczy
  (magazyn, SendSheet, osobny wiersz na przesyłkę), nowe portrety brahmy,
  kogutów czubatki, deathlayera i cemani.
- Wersja **14.0.0** (30.11.2026): GR1 nowe miniaturki (PNG 280x260, skala
  w farm_chicken.gd) i portrety kur + kogutów (WebP 720), konwencja nazw
  `<id>_<kura|kogut>_<miniaturka|portret>.<roz>`, pole rooster_portrait
  w breeds.json; PL1 płot 10 poziomów (rozbudowy.json plot 0-9, 10-95%,
  budowa = połowa kurnika, zapis v9: guard 0/1/2/3/4 -> 0/4/6/7/9);
  NF1 „Nowa ferma” w Opcjach (Game.request_new_farm, Cloud.check_code,
  zarezerwowane 000000); T2 tempo w Opcjach (tylko odczyt); I1 „Włóż po
  3 jaja każdej rasy”. Okienka potwierdzeń: DIALOG_YES / DIALOG_CANCEL.
- Wersja **13.8.2** (30.11.2026, hotfix): lis - przegnany owczarkiem nie
  wraca na pewno, wygoniony palcem wraca na pewno raz, kostka nie częściej
  niż co 20 min zegara, powrót nie szybciej niż 2 min (fox.min_*_real_seconds,
  max_comebacks); okienko tempa: grupy ×10 (TempoSheet.GROUP_SCALE).
- Wersja **13.8.1** (30.11.2026): rozkazy (naprawa, prezent, lis,
  zaraza) działają i pokazują komunikat dokładnie raz (Game.order_is_new,
  tolerancja 1 s na zaokrąglenie czasu w JSON); tempo i godziny dnia
  globalne - szkic admina + „Wyślij na wszystkie fermy” (Game.admin_publish),
  ferma pyta co 15 s i przed nadrobieniem przerwy.
- Wersja **13.8.0** (30.11.2026). Gra: https://sodorn.github.io/kury/
  (Godot 4.7.2, eksport Web bez wątków; repo sodorn/kury, gałąź main,
  zbudowana gra na gh-pages).
- 13.8.0: lis w nocy (raz na noc, k6, płot nie działa, pies śpi, kurnik
  10%/poziom do 98%, łup 30-100% Gauss z 5%/5% na krańcach); A9 lis bez
  psa i płotu x2 dłużej; zaraza Z1-Z3 (szczepione nigdy, start od
  dorosłych, pisklęta od chorych kur swojej rasy i zawsze padają);
  M1 magazyn bez opróżniania; A2 dopłata ARiMR; A6 zwłoki dobę zegara +
  łopata, ofiary zarazy zielone bez krwi; A8 magazyn spowalnia psucie do
  x3; T1 tempo +/-1; B2a kod w Opcjach; B2c stałe godziny dnia; B3
  samouczek; L1 pasek życia lisa na ekranie; E1b pies obraca się jak
  karta; D4 workflow „Przywroc ferme” (wymaga sekretu
  SUPABASE_SERVICE_KEY); P1 porządek w dokumentacji.
- 13.7.0: czas natury (data/czas.json, core/util/czas.gd), tempo admina
  (wiersz „ustawienia_gry”), suwak/klik w Opcjach. Zapis v8.
- 13.6.0: zapis warunkowy (Cloud.base_updated_at, PATCH ...&updated_at=eq.),
  rozkazy (lis, zaraza, naprawa, prezent), nazwy ferm.
- Kopie: pg_cron co godzinę do saves_snapshots (7 dni) — włączone przez
  właściciela 29.11; codzienna kopia do kopie/ (publiczne repo!).

## Zasady pracy (właściciel)

- Odpowiedzi po polsku, krótko; pytania NA KOŃCU. Dłuższe opisy do plików.
- Bez ściemy: nie twierdzić, że coś sprawdzone, jeśli nie było.
- Zgodność zapisów (migracje w core/save_game.gd), PROJECT_STATE aktualny.
- Każda wersja: gałąź `vX.Y.Z-...` (tagi są zablokowane), notatka
  `release_notes/<wersja>_<data>_<GG-MM>.md`.
- Notatki wydania (właściciel 13.12): ZWYKŁYM, LUDZKIM JĘZYKIEM, dla
  gracza / właściciela, nie dla programisty. Co się zmieniło i co to
  znaczy w grze: „Przedtem … Teraz …”, krótkie zdania, bez nazw plików,
  kluczy, grup tempa, migracji i skrótów technicznych (te - jeśli trzeba -
  na końcu w osobnej sekcji „Dla admina”). Bez tabel pełnych liczb.
- WERSJE (właściciel 2.12): MAJOR i MINOR tylko po uzgodnieniu z
  właścicielem; Claude sam podnosi wyłącznie PATCH (poprawki). Jeden wieczór
  wdrożeń = jedno wydanie. Każdy update = nowy numer wersji w project.godot
  i core/util/game_data.gd (VERSION) + notatka + gałąź. Od AW1 gałąź
  v<wersja> tworzy automatycznie workflow buduj-i-wdroz po udanym
  wdrożeniu (do tego czasu - ręcznie).
- Każdy niezrealizowany pomysł -> ZADANIA.md (kolejka) albo POMYSLY.md.
- Ferma właściciela: 666478. Admin: 000000. Ferma 130090 to kolega —
  NIE RUSZAĆ. Ferma 784697 (FermaKurzaTwarz) — nie dotykać.
- „Dopisz do zadań” = TYLKO wpis w ZADANIA.md, nic więcej.
- Commit kończy się liniami Co-Authored-By / Claude-Session.
- Wdrażać od razu; sprawdzenie: `git fetch origin +gh-pages:refs/remotes/
  origin/gh-pages` i `git show origin/gh-pages:version.json`.
- Klucza serwisowego Supabase NIGDY nie wklejać na czat (właściciel sam
  dodaje sekrety w GitHubie).
- Listy dla właściciela — jedna pozycja pod drugą.

## Decyzje techniczne (nie zmieniać bez powodu)

- 2D portrait 1080x1920, stretch canvas_items + keep_width; świat 1080x2400.
- Logika w core/ (RefCounted, bez węzłów), sceny czytają Game.state
  i słuchają Events. Dane przez statyczną klasę GameData.
- Wszystkie liczby w data/*.json (balance, rozbudowy, czas, breeds),
  teksty w data/strings.csv (tr()).
- Simulation.advance(state, sekundy ZEGARA) — jedna funkcja dla gry na
  żywo i nadrabiania nieobecności; grupy czasu x Czas.factor.
- Grafika własna SVG (ThorVG: bez filtrów). Kontur #8A6A55. Od 14.0 część
  miniaturek to PNG z Gemini, portrety WebP z ChatGPT.
- Testy jako sceny (nie `-s`). Testy NIGDY na prawdziwą bazę
  (KURY_BEZ_SERWERA=1, Cloud.use_test_server).
- Noc: Daylight (słońce nad Polską albo stałe godziny fermy); „noc” liczy
  się od południa do południa (Daylight.night_key).

## Wskaźniki (14.0.0, 30.11.2026)

- Testy logiki: 0 błędów (ok. 2550-2600 sprawdzeń, liczba się waha -
  część testów losuje), także KURY_BEZ_SERWERA=1.
- Test dymny: OK (xvfb + opengl3).
- Format zapisu: 9 (14.0: migracja płotu). Nowe pola 13.8.0 (subsidy_day, fixed_hours,
  day_start_hour, day_end_hour, tutorial_seen, Chick.sick) — opcjonalne,
  stare zapisy wczytują się bez migracji.

## Pliki

- README.md — mapa repozytorium.
- ZADANIA.md — kolejka; POMYSLY.md — pomysły bez decyzji.
- PODRECZNIK_GRACZA.txt — generuje tools/gen_podrecznik.py.
- DOKUMENTACJA_TECHNICZNA.md — generuje tools/gen_dokumentacja.py.
- PODRECZNIK_ADMINA.md — ferma admina, Actions, wersje, serwer, kopie.
- release_notes/ — co nowego w każdej wersji.

## Komendy

```
G=/home/claude/tools/Godot_v4.7.2-stable_linux.x86_64
$G --headless --path . --import
KURY_BEZ_SERWERA=1 $G --headless --path . res://tests/tests.tscn
KURY_BEZ_SERWERA=1 xvfb-run -a $G --path . --rendering-driver opengl3 res://tests/smoke_ui.tscn
python3 -I tools/gen_podrecznik.py && python3 -I tools/gen_dokumentacja.py
tools/build_web.sh <katalog>
```
