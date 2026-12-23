#!/usr/bin/env python3
"""Sklada PODRECZNIK_GRACZA.txt z prawdziwych danych gry (13.8.0: dawniej
INSTRUKCJA.txt i tools/gen_instrukcja.py).

Instrukcja pisana recznie rozjedzie sie z gra przy pierwszej zmianie ceny.
Dlatego wszystkie liczby - ceny, pojemnosci, czasy, tabela ras - sa czytane
z `data/balance.json`, `data/breeds.json` i `data/strings.csv`. Tekst
opisowy siedzi tutaj, w tym pliku.

Po KAZDEJ zmianie balansu:

    python3 -I tools/gen_podrecznik.py

Sprawdza to test `_test_podrecznik_aktualny` - jesli zapomnisz, testy
zapala sie na czerwono.
"""

import csv
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import dane  # noqa: E402  (poziomy budynkow z data/rozbudowy.json)

BAL = dane.load_balance()
BREEDS = dane.load_breeds()

W = 78  # szerokosc ramki


def strings() -> dict:
    out = {}
    with (ROOT / "data" / "strings.csv").open(encoding="utf-8", newline="") as fh:
        for row in csv.reader(fh):
            if len(row) >= 2:
                out[row[0]] = row[1]
    return out


S = strings()
L = []


def raw(text: str = "") -> None:
    L.append(text)


def rule(ch: str = "=") -> None:
    L.append(ch * W)


def box(lines: list, indent: str = "  ") -> None:
    """Ramka o stalej szerokosci. Padding liczony, nie klepany recznie."""
    inner = W - len(indent) - 4
    L.append("")
    L.append(indent + "+" + "-" * (inner + 2) + "+")
    for text in lines:
        L.append(indent + "|  " + text.ljust(inner) + "|")
    L.append(indent + "+" + "-" * (inner + 2) + "+")


def title(text: str) -> None:
    if L and L[-1].strip():
        L.append("")
    rule("=")
    L.append(" " + text.upper())
    rule("=")


def head(text: str) -> None:
    L.append("")
    L.append("  " + text)
    L.append("  " + "-" * (W - 4))


def para(text: str, indent: str = "  ") -> None:
    """Lamie akapit na szerokosc ramki, bez rozwalania slow.

    Akapity rozdziela PUSTA LINIA. Pojedyncze zlamanie wiersza w zrodle to
    tylko wygoda pisania — tekst i tak sklada sie od nowa.
    """
    for block in text.strip("\n").split("\n\n"):
        block = " ".join(block.split())
        if not block:
            continue
        if L and L[-1].strip():
            L.append("")
        line = indent
        for word in block.split():
            if len(line) + len(word) > W and line.strip():
                L.append(line.rstrip())
                line = indent
            line += word + " "
        L.append(line.rstrip())


def table(headers: list, rows: list, align: str = "") -> None:
    """Prosta tabela ASCII. `align` to ciag 'l'/'r' dla kolejnych kolumn."""
    cols = len(headers)
    align = (align + "l" * cols)[:cols]
    widths = [len(str(h)) for h in headers]
    for r in rows:
        for i, cell in enumerate(r):
            widths[i] = max(widths[i], len(str(cell)))
    def line(ch="-", cross="+"):
        return "  " + cross + cross.join(ch * (w + 2) for w in widths) + cross
    def row(cells):
        out = []
        for i, cell in enumerate(cells):
            text = str(cell)
            out.append(" " + (text.rjust(widths[i]) if align[i] == "r" else text.ljust(widths[i])) + " ")
        return "  |" + "|".join(out) + "|"
    if L and L[-1].strip():
        L.append("")
    L.append(line("="))
    L.append(row(headers))
    L.append(line("="))
    for r in rows:
        L.append(row(r))
    L.append(line("-"))


def zl(value) -> str:
    value = float(value)
    whole = int(round(value)) if abs(value - round(value)) < 0.005 else value
    if isinstance(whole, int):
        return "{:,}".format(whole).replace(",", " ") + " zl"
    return ("%.2f" % value).replace(".", ",") + " zl"


def gr(value) -> str:
    """Cena jajka zawsze z groszami, zeby kolumna byla rowna."""
    return ("%.2f" % float(value)).replace(".", ",") + " zl"


def num(value) -> str:
    return "{:,}".format(int(value)).replace(",", " ")


def real_seconds(game_seconds: float) -> float:
    """Sekundy przy zegarku z sekund gry. Gra chodzi `scale` razy wolniej."""
    return float(game_seconds) / SCALE


def czas_krotki(seconds: float) -> str:
    """Zwiezly czas do tabeli: 12s, 7m30, 1h02."""
    seconds = int(round(float(seconds)))
    if seconds < 60:
        return "%ds" % seconds
    if seconds < 3600:
        return "%dm%02d" % (seconds // 60, seconds % 60)
    return "%dh%02d" % (seconds // 3600, (seconds % 3600) // 60)


def czas(seconds: float) -> str:
    seconds = round(float(seconds))
    if seconds < 60:
        return "%d s" % seconds
    if seconds < 3600:
        return "%d min %02d s" % (seconds // 60, seconds % 60)
    return "%d h %02d min" % (seconds // 3600, (seconds % 3600) // 60)


SCALE = float(BAL["offline"]["scale"])
ECO = BAL["economy"]

# --------------------------------------------------------------------------

rule("=")
raw("""
   ####  #   # #   # #   # #     #####  ##### #####  ####
  #      #  #  #   # ##  # #       #    #     #   #  #   #
   ###   ###   #   # # # # #       #    ###   #####  ####
      #  #  #  #   # #  ## #       #    #     #  #   #   #
  ####   #   #  ###  #   # #####   #    ##### #   #  ####

           S Y M U L A T O R   H O D O W L I   K U R C Z A K O W
""".rstrip("\n"))
rule("=")
raw("")
def wersja() -> str:
    for line in (ROOT / "project.godot").read_text(encoding="utf-8").splitlines():
        if line.startswith("config/version="):
            return line.split("=", 1)[1].strip().strip('"')
    return "?"


para("PODRECZNIK GRACZA  ***  gra w wersji %s" % wersja())
para("Gra dziala w przegladarce: https://sodorn.github.io/kury/")
para("Plik generowany automatycznie przez tools/gen_podrecznik.py - nie poprawiaj go recznie, bo kolejne uruchomienie skryptu nadpisze zmiany.")
raw("")

# 15.0.0 (wlasciciel 14.12): ten sam tekst co okienko CO NOWEGO w grze.
_news = json.loads((ROOT / "data" / "nowosci.json").read_text(encoding="utf-8"))
title("CO NOWEGO W WERSJI %s" % _news["version"])
para(_news["title"])
for _p in _news["body"]:
    para(_p)

title("1. O CO CHODZI W TEJ GRZE")
para("""
Prowadzisz hodowle kur. Kury znosza jaja na sprzedaz. Wybrana PARA
ROZPLODOWA (kogut + kura tej samej rasy) daje jaja ZAPLODNIONE - te wkladasz
do inkubatora. Z jaj wykluwaja sie pisklęta, pisklęta rosna i staja sie
doroslymi kurami, ktore mozesz sprzedac drozej, niz kosztowalo ich
wyhodowanie. Kazdy ptak ma CECHY (sile, urode, odpornosc), ktore pisklę
dziedziczy po parze, i zyje kilka tygodni.
""")
para("""
Jest siedemnascie ras. Im drozsza rasa, tym drozsze jaja i tym wiecej dostaniesz
za dorosla sztuke - ale tym dluzej trwa odchow i tym czesciej taka kura choruje.
""")
para("""
Przeszkody sa trzy: PASZA (kosztuje i konczy sie sama), ZARAZA (przechodzi
z kury na kure i nie ma na nia leku - chronia tylko szczepienia) i LIS (wchodzi na wybieg
i zabija kury jedna po drugiej, a bez psa potrafi wybic cale stado).
""")
para("CEL: uzbierac %s." % zl(BAL["win"]["money"]))

title("2. PIERWSZE URUCHOMIENIE I KOD FERMY")
para("""
Przy wejsciu do gry zobaczysz ekran powitalny. Sa na nim dwie drogi:
""")
raw("""
    NOWA FERMA        - zaklada swieze gospodarstwo i nadaje mu nowy kod.
    WCZYTAJ Z KODU    - wpisujesz szesciocyfrowy kod i wracasz na swoja ferme.
""".rstrip("\n"))
box([
    "ZAPISZ SOBIE KOD SWOJEJ FERMY. GDZIES POZA GRA.",
    "",
    "Kod to jedyny sposob, zeby wrocic do gospodarstwa. Gra trzyma go",
    "w pamieci przegladarki. Wyczyszczenie ciasteczek, tryb prywatny",
    "albo inne urzadzenie oznaczaja, ze przegladarka tego kodu juz nie",
    "zna - i bez zapisanego kodu nie ma jak odnalezc fermy.",
    "",
    "Stan fermy lezy na serwerze, nie w przegladarce. Z kodem wrocisz",
    "do niej z kazdego telefonu i kazdego komputera.",
])
para("""
Kod widzisz na ekranie powitalnym przy kazdym wejsciu do gry. Ten sam kod mozesz
podac koledze - wejdzie na TWOJA ferme i bedzie na niej gral razem z toba.
""")

head("NAZWA FERMY (od 13.6.0)")
para("""
Zebatka w prawym gornym rogu -> NAZWIJ FERME -> wpisz nazwe (do 24 znakow)
-> OK. Inni gracze w panelu osiagniec widza TYLKO nazwe twojej fermy, nie jej
kod. Ferma bez nazwy pokazuje sie jako "Ferma Bez Nazwy". Kod nadal widzisz
ty (ekran powitalny, Opcje).
""")
head("PREZENTY (od 13.6.0)")
para("""
Ferma moze dostac prezent pieniezny od innej fermy. Pieniadze wpadaja same,
a okienko mowi, od ktorej fermy przyszly. Na razie prezenty wysyla tylko
admin; dawanie prezentow miedzy graczami jest w planach.
""")
head("OPCJE - ZEBATKA W PRAWYM GORNYM ROGU")
raw("""
    Wersja gry, kod i nazwa fermy   - do odczytania; NAZWIJ FERME
                                      (od 15.3.0 nazwa jest obowiazkowa)
    WCZYTAJ FERME Z KODU            - wpisujesz kod INNEJ fermy (np. swojej
                                      z innego telefonu) i przechodzisz na nia
    ? SAMOUCZEK                     - kilka okienek o grze, od jaj do nocy
    PODRECZNIK GRACZA               - ten podrecznik, na caly ekran
    PRZYCISKI: SUWAK CZY KLIK       - osobno dla kazdego rodzaju przycisku
""".rstrip("\n"))
para("""
SAMOUCZEK pokazuje sie sam na nowej fermie: jaja, sklep, pasza, kogut,
inkubator, lis, zaraza i noc. "Pomin" zamyka go od razu; obejrzysz go
jeszcze raz w Opcjach.
""")
head("DOPLATA Z ARiMR")
para("""
Gdy na fermie nie zostanie zadna kura (pisklęta i jaja w inkubatorze tez sie
licza), a pieniedzy nie starczy na 2 kury i koguta najtanszej rasy, Agencja
przysyla za darmo zestaw: %d kury %s, koguta i worek paszy. Raz na dobe
kalendarzowa. Dopiero gdy doplata z dzisiaj juz byla, a ferma znow jest
bankrutem, gra konczy sie plansza GAME OVER.
""" % (BAL.get("subsidy", {}).get("hens", 2), BAL.get("subsidy", {}).get("breed", "leghorn")))
head("PRZELEW, PASZA I KLATWA DLA INNYCH FERM")
para("""
W MAGAZYNIE sa trzy przyciski. WYSLIJ PRZELEW i WYSLIJ PASZE: wybierasz
ferme z listy (albo wpisujesz jej kod), kwote albo kilogramy i "Tytulem" -
dowolny tekst, np. prezent, zapomoga, pomoc socjalna. Pieniadze i pasza
znikaja od razu u Ciebie; jesli wysylka sie nie uda, wracaja. Odbiorca
dostaje przesylke w ciagu minuty, gdy gra (inaczej przy wejsciu, do 7 dni).
RZUC KLATWE: zaraza na wybranej fermie za %s zl, raz na dobe. Szczepione
kury sie nie zaraza - w pelni zaszczepiona ferma klatwe odbija.
Dwie klatwy wyslane naraz nie przepadaja: druga czeka, az skonczy sie
zaraza po pierwszej (do 6 godzin od wyslania).
""" % int(BAL.get("curse", {}).get("cost", 200)))
head("ZAPIS NA SERWERZE (od 13.6.0)")
para("""
Gra zapisuje ferme na serwerze co kilka sekund. Jesli grasz na dwoch
urzadzeniach albo w dwoch kartach, zapis ze starszego miejsca NIE nadpisze
juz nowszego: gra wykryje, ze ferma byla zmieniona gdzie indziej, wczyta
nowszy stan i powie o tym komunikatem. Bez internetu gra dziala dalej, ale
na serwer wysyla dopiero po odzyskaniu polaczenia.
""")

title("3. EKRAN GRY")
raw("""
  +------------------------------------------------------------------------+
  |  [monety]  150      [jajko]  12      [worek]  20      [kura]  4/20     |
  +------------------------------------------------------------------------+
         kasa           jaja w         pasza          ptaki / miejsca
                        magazynie      w kg           w kurniku
  |                                                                        |
  |     KURNIK                    INKUBATOR                                |
  |     (dotknij, zeby otworzyc    (dotknij, zeby wlozyc jaja              |
  |      panel kurnika)             i odebrac pisklęta)                    |
  |                                                                        |
  |   ========================= WYBIEG ==================================  |
  |                                                                        |
  |     kury chodza, znosza jaja. Jaja lezace na trawie ZBIERASZ PALCEM.   |
  |     Tu tez wchodzi lis - w lisa sie KLIKA, zeby go przegonic.          |
  |                                                                        |
  |   =====================================================================|
  |                                                                        |
  |     MAGAZYN                   SKLEP                                    |
  |     (pasza i pojemnosc        (sprzedaz jaj, kupno paszy,              |
  |      na jaja)                  kupno kur i kogutow, szczepionki)       |
  +------------------------------------------------------------------------+
""".rstrip())
para("""
Pies, jesli go kupisz, stoi przy kurniku (w nocy spi i go nie widac). Plot
widac dookola wybiegu - zmienia wyglad przy kazdej rozbudowie.
""")
para("""
LOPATA (brazowe kolko w lewym dolnym rogu) pojawia sie, gdy na wybiegu leza
padle ptaki. Jedno dotkniecie zakopuje wszystkie. Bez lopaty zwloki leza
%s (czas przy zegarku), potem same znikaja. Ofiary zarazy leza cale
i zielonkawe, bez krwi.
""" % czas(float(BAL["hunger"]["corpse_seconds"])))

title("4. PETLA GRY - OD CZEGO ZACZAC")
para("""
SUWAKI. Kupno i sprzedaz kur, ubicie chorej, pasza, szczepienie, plot, pies
i kazda rozbudowa to SUWAK: przeciagnij palcem w prawo. Wystarczy 2/3 drogi
- gdy galka pokaze ptaszek, a pole pojasnieje, pusc palec. Samo dotkniecie
nic nie robi - nie kupisz nic przypadkiem. W sklepie kazda rasa ma dwie
kolumny: po lewej KUP KURE i KUP KOGUTA, po prawej SPRZEDAJ KURE
i SPRZEDAJ KOGUTA. Sprzedaz jaj i wkladanie jaj do inkubatora to zwykle
przyciski, bo klika sie je co chwile. W Opcjach (PRZYCISKI: SUWAK CZY KLIK)
kazdy rodzaj przycisku przestawisz na zwykle klikniecie.
""")
raw("""
  1. ZBIERAJ JAJA z wybiegu. Dotknij jajka palcem, idzie do magazynu.
     Jaj powyzej %d sztuk naraz gra nie kladzie na trawie - nadmiar
     ladzie prosto w magazynie.

  2. SPRZEDAWAJ JAJA w sklepie, po %d sztuk na dotkniecie. Ida najstarsze,
     bo te najszybciej gnija. To biezacy przychod na pasze.

  3. KUPUJ PASZE, zanim sie skonczy. Pusty magazyn = stado zaczyna padac
     po %g minutach.

  4. WYBIERZ PARE i WKLADAJ JAJA ZAPLODNIONE DO INKUBATORA. %d jajo
     = jedno pisklę. Pisklę rosnie i zmienia sie w dorosla kure albo koguta.

  5. SPRZEDAWAJ WYHODOWANE KURY. Za dorosla sztuke dostajesz 70%% jej ceny
     zakupu - a wyhodowana z wlasnych jaj nie kosztowala cie nic poza pasza.

  6. ROZBUDOWUJ. Wiekszy kurnik to wiecej kur, wiekszy inkubator to wiecej
     piskląt naraz, wiekszy magazyn to wiecej jaj i tanszy worek paszy.
""" % (BAL["run"]["max_eggs_on_ground"], ECO["egg_sale_lot"],
       round(BAL["hunger"]["grace_minutes"] / SCALE, 1),
       BAL["incubator"]["eggs_per_chick"]))
raw("")
para("""
WAZNE: kury znosza jaja na sprzedaz takze bez koguta. PISKLETA sa tylko
z PARY ROZPLODOWEJ (rozdzial STADO). Kogut kosztuje %d%% ceny kury tej samej
rasy (kura za %s to kogut za %s); do pary wystarczy jeden. Przy sprzedazy
dziala ten sam mnoznik: kogut idzie za %d%% ceny skupu kury (kura %s, kogut
%s).
""" % (round(ECO.get("rooster_price_multiplier", 2.5) * 100),
       zl(BREEDS[0]["price"]),
       zl(float(BREEDS[0]["price"]) * ECO.get("rooster_price_multiplier", 2.5)),
       round(ECO.get("rooster_price_multiplier", 2.5) * 100),
       zl(BREEDS[0]["sell_price"]),
       zl(float(BREEDS[0]["sell_price"]) * ECO.get("rooster_price_multiplier", 2.5))))

title("5. JAJA: ZNOSZENIE, MAGAZYN, GNICIE")
para("""
Kazda rasa znosi w swoim tempie (tabela ras nizej). Jaja z wybiegu zbierasz
palcem; gdy nie ma cie w grze, jaja omijaja wybieg i ida prosto do magazynu.
""")
para("""
MAGAZYN MA LIMIT. Przy pelnym magazynie kury przestaja odkladac jaja - nowe
po prostu przepadaja. Limit podnosisz rozbudowa magazynu.
""")
para("""
JAJA GNIJA. Niesprzedane jajko psuje sie po %g godzinach
i znika z magazynu. Lepszy magazyn przechowuje dluzej: kazdy poziom wydluza
ten czas, a najwyzszy - %g razy (%g h). Nie da sie zrobic zapasu na tydzien.
""" % (round(ECO["egg_spoil_hours"], 1), BAL["buildings"]["storage"].get("spoil_slowdown_max", 3.0),
       round(ECO["egg_spoil_hours"] * BAL["buildings"]["storage"].get("spoil_slowdown_max", 3.0), 1)))

title("6. PASZA I GLOD")
para("""
Kazdy dorosly ptak zjada %g kg paszy na godzine, pisklę %g tego. Na starcie
kilogram paszy kosztuje %s (cena jak w sklepie rolniczym). W sklepie sa dwa
przyciski: %s. Wieksze opakowanie jest tansze za kilogram.
""" % (round(ECO["feed_per_hen_minute"] * 60 * SCALE, 2), ECO.get("chick_feed_multiplier", 0.5),
       "%.2f zl" % ECO["feed_price_kg"],
       " i ".join("%s %s za %s" % (o["unit"], dane.weight(o["size"]), zl(round(o["size"] * o["per_kg"], 2)))
                  for o in ECO["feed_options"])))
para("""
ZANIM WYJDZIESZ Z GRY: kup paszy na cala przerwe. Kury jedza tez wtedy, gdy nie
grasz, a magazyn trzyma tylko tyle jaj, ile sie w nim miesci - reszta przepada.
""")
para("""
Gdy pasza sie skonczy: przez %g minut nic sie nie dzieje, potem kury zaczynaja
padac - jedna co %g sekund przy stadzie %d sztuk, czesciej przy wiekszym.
Bez paszy STOI TEZ INKUBATOR I ODCHOW piskląt.
""" % (round(BAL["hunger"]["grace_minutes"] / SCALE, 1),
       round(BAL["hunger"]["death_interval_seconds"] / SCALE),
       BAL["hunger"]["reference_hens"]))

title("7. ROZMNAZANIE - TU SA PIENIADZE")
para("""
Do inkubatora wkladasz tylko jaja ZAPLODNIONE od pary rozplodowej (rozdzial
STADO): %d jajo = jedno pisklę. Inkubator ma miejsca - kazde miejsce grzeje
jedno jajo. Na starcie masz %d miejsc.
""" % (BAL["incubator"]["eggs_per_chick"], BAL["incubator"]["slots"]))
para("""
Pelny cykl to WYLEG (inkubator) plus ODCHOW (pisklę rosnie na wybiegu). Czasy
dla kazdej rasy sa w tabeli nizej, w czasie przy zegarku.
""")
para("""
Z jaj wykluwa sie mniej wiecej tyle samo KOGUTKOW co KUREK (jak w naturze -
%d%% to kogutki). Kogutek nie niesie, ale idzie do skupu za %d%% ceny kury tej
rasy - jeden kogut na rase wystarczy, reszte sprzedawaj.
""" % (round(BAL["incubator"].get("rooster_share", 0.5) * 100),
       round(ECO.get("rooster_price_multiplier", 2.5) * 100)))
para("""
Dorosla sztuka sprzedaje sie za 70% ceny zakupu rasy. Kupiona kura to strata;
WYHODOWANA to czysty zysk, bo jaja byly twoje. Na tym stoi cala gra - i dlatego
hamulcem jest czas odchowu, a nie pieniadze.
""")

title("8. TABELA RAS")
rows = []
for b in BREEDS:
    name = S.get(b["name"], b["id"])
    cycle = real_seconds(float(b["incubate_seconds"]) + float(b["grow_seconds"]))
    rows.append([
        name,
        zl(b["price"]),
        zl(b["sell_price"]),
        gr(b["egg_value"]),
        czas_krotki(real_seconds(b["egg_seconds"])),
        czas_krotki(cycle),
        b.get("coop_level", 0),
    ])
table(["rasa", "kupno", "sprzed.", "jajko", "znosi", "odchow", "lvl"],
      rows, align="lrrrrrr")
para("""
"lvl" to poziom kurnika, od ktorego rasa jest w ogole dostepna w sklepie.
"znosi" to odstep miedzy jajami jednej kury, "odchow" to pelny czas od
wlozenia jaj do inkubatora do doroslej sztuki. Oba przy zegarku.
""")

def budowa(u) -> str:
    m = float(u.get("build_minutes", 0))
    return "od razu" if m <= 0 else ("%d min" % m if m < 60 else "%g h" % (m / 60))


def poziomy(cfg, wartosc, naglowek):
    """Lista poziomow, po dwie linijki na poziom - tabela z dlugimi nazwami
    nie miescila sie w 78 znakach (czytane na telefonie). Poziom startowy to 1.
    `naglowek` zostal dla zgodnosci wywolan."""
    def linie(nr, nazwa, opis):
        raw("  %2d. %s\n      %s" % (nr, nazwa, opis))
    linie(1, S.get(cfg.get("name", ""), cfg.get("name", "")), "%s - na start" % wartosc(cfg, None))
    for i, u in enumerate(cfg["upgrades"], start=2):
        linie(i, S.get(u["name"], u["name"]),
              "%s - %s, budowa %s" % (wartosc(cfg, u), zl(u["price"]), budowa(u)))


title("9. KURNIK")
coop = BAL["buildings"]["coop"]
poziomy(coop, lambda c, u: "%s miejsc" % num((u or c)["capacity"]), "miejsc")
para("""
Limit liczy WSZYSTKIE dorosle ptaki razem z kogutami. Ponad limit nie kupisz
ptaka, a podrosniete pisklę czeka przy inkubatorze, az zwolni sie miejsce.
Kurnik zmienia wyglad na poziomie 4 i 7.
""")
para("""
ROZBUDOWA TRWA. Kurnik, magazyn i inkubator buduja sie od %d minut do %d minut
(czas przy zegarku, leci tez, gdy nie grasz). Placisz od razu, a do konca
budowy budynek dziala na starym poziomie. Nad budynkiem wisi tabliczka
z czasem. Plot tez sie buduje (polowe czasu kurnika na tym samym poziomie),
tylko pies jest od razu.
""" % (min(u.get("build_minutes", 0) for u in coop["upgrades"]),
       max(u.get("build_minutes", 0) for u in coop["upgrades"])))

title("10. MAGAZYN")
st = BAL["buildings"]["storage"]
poziomy(st, lambda c, u: "limit %s jaj" % num((u or c)["egg_capacity"]), "limit jaj")
para("""
Rozbudowa magazynu podnosi limit jaj i wydluza przechowywanie jaj (na
najwyzszym poziomie 3 razy dluzej). Magazynu NIE trzeba oprozniac przed
rozbudowa. Ceny paszy nie zmienia - tansza jest tylko wieksza paczka
(big-bag). Magazyn zmienia wyglad na poziomie 4 i 7.
""")

title("11. INKUBATOR")
inc = BAL["incubator"]
poziomy(inc, lambda c, u: "%s jaj naraz (%s pisklat)" % (num((u or c)["eggs"]), num((u or c)["slots"])),
        "jaj / pisklat")
para("""
Z %d jaja zaplodnionego wykluwa sie jedno pisklę, wiec inkubator na 48 jaj
grzeje naraz 48 pisklat. Inkubatory sa tanie jak w sklepie rolniczym - drogie
sa kurniki.
""" % BAL["incubator"]["eggs_per_chick"])

title("12. LIS")
fox = BAL["fox"]
para("""
Lis to glowny powod, dla ktorego warto wydac pieniadze na obrone.
""")
raw("""
  KIEDY PRZYCHODZI
    zawsze             kostka co %g min realnych, szansa %.0f%%
                       - tak samo, gdy grasz i gdy nie grasz
    gdy nie grasz      cala wizyta dzieje sie od razu: lis zabija
                       i znika, nie czeka na Ciebie. Co zrobil,
                       przeczytasz w KRONICE FERMY
    nie przyjdzie      przez pierwsze %g min nowej fermy
                       ani gdy masz mniej niz %d kur

  JAK PRZYCHODZI
    najpierw CZAI SIE w krzakach na polnoc albo na poludnie od wybiegu
    (%g-%g s - zza krzaka widac uszy), potem idzie pod plot (%g s).
    Lis w krzaku bywa calkiem schowany albo wystaja mu uszy. KLIKNIJ KRZAK:
    krzak sie trzesie, a jesli lis tam siedzi - wyskakuje na widok. Wtedy
    bij go palcem (pasek zycia); po kazdym trafieniu jednym dlugim susem
    przeskakuje do innego krzaka i znow sie chowa. Z owczarkiem albo
    kangalem pies od razu rzuca sie na wyploszonego lisa i przegania go.
    Wygoniony palcem z krzakow wraca NA PEWNO po %g-%g minutach (raz;
    wygoniony drugi raz z rzedu czeka juz na zwykla kostke). Przegnany
    przez owczarka nie wraca na pewno. Przy bardzo szybkim tempie gry
    lis i tak nie rzuca kostka czesciej niz co 20 minut.
    W NOCY (13.8.0) jest inaczej - patrz LIS W NOCY nizej.
    Pod plotem plot losuje, czy lisa zatrzyma. Jesli tak - lis drapie,
    zawraca i znika w krzakach. Jesli nie - przeskakuje plot.

  CO ROBI NA WYBIEGU
    zabija %g-%g%% stada (zwykle okolo %g%%), po jednej kurze co %g-%g
    sekund REALNYCH - przy duzym stadzie szybciej, bo caly lup bierze
    w okolo %g sekund. Psy i palec skracaja jego wizyte.
    bezpiecznik: nie zostaje dluzej niz %g minut; na fermie BEZ psa
    i BEZ plotu grasuje %g razy dluzej

  JAK GO PRZEGONIC RECZNIE
    KLIKAJ W NIEGO. Lis ma %d-%d punktow zycia (zwykle %d), kazde
    trafienie zabiera 1. Czerwony pasek nad lisem pokazuje, ile zostalo.
    Przegoniony reka wraca %g razy szybciej niz normalnie -
    chyba ze masz psa albo plot.

  RZEZ
    Gdy ferma NIE MA PSA, okolo %.0f%% lisow, ktore wejda na wybieg,
    wpada w szal: zabija %g razy szybciej i nie odchodzi, dopoki nie
    wybije CALEGO stada. Ratunek: klikac (do konca paska) albo
    miec psa - przy psie rzezi nie ma wcale.

  RZEZ PO SMIERCI PSA (od 15.3.0)
    Gdy pies zdechnie ze starosci, a Ty nie kupisz nowego przez %g h,
    w kazdej kolejnej godzinie lis z szansa %.0f%% podchodzi pod plot,
    zeby zrobic RZEZ. Plot (w nocy kurnik) chroni normalnie. Dziala tez,
    gdy nie grasz. Kupno psa konczy odliczanie.

  OCHRONA NOWEJ FERMY (od 15.3.0)
    Nowa ferma przez %g dni nie ma zwyklego lisa ani zarazy. Ochrona
    konczy sie wczesniej, gdy ferma ma psa, kurnik na poziomie 3 i plot
    na poziomie 3 (wpis w dzienniku).

  LIS W NOCY
    przychodzi najwyzej RAZ na noc, z szansa %.0f%%, bez wzgledu na
    wielkosc stada.
    Kury sa w kurniku, wiec PLOT NIE DZIALA, a PIES SPI (w nocy go nie
    widac). Chroni tylko KURNIK: poziom 10 zatrzymuje lisa w %.0f%%,
    kazdy nizszy o 10 mniej (9: 85%%, 8: 75%% ... 1: 5%%).
    Nawet najlepszy kurnik przepuszcza lisa w %.0f%% nocy.
    Lis w kurniku zabija od %.0f%% do 100%% kur - najczesciej okolo
    %.0f%%; z szansa %.0f%% - WSZYSTKIE.
    Z drzwi kurnika sypia sie piora i tryska krew.
""".rstrip() % (
    fox["roll_minutes"], fox["chance"] * 100,
    fox["grace_minutes"], fox["min_hens"],
    fox.get("lurk_min_seconds", 10), fox.get("lurk_max_seconds", 30), fox.get("approach_seconds", 4),
    fox["lurk_comeback_min_minutes"], fox["lurk_comeback_max_minutes"],
    fox["kill_share_min"], fox["kill_share_max"], fox["kill_share_mean"],
    fox["kill_interval_min"], fox["kill_interval_max"], fox["kill_all_seconds"],
    fox["visit_max_minutes"], fox.get("unguarded_visit_factor", 2.0),
    fox["hp_min"], fox["hp_max"], fox["hp_mean"], 1.0 / fox["hand_return_factor"],
    fox["massacre_chance"] * 100, round(1.0 / fox["massacre_pace_factor"], 1),
    fox.get("dog_gone_wait_seconds", 21600) / 3600.0, fox.get("dog_gone_chance", 1 / 3) * 100,
    BAL["start"].get("protect_days", 3),
    fox.get("night_chance", 1 / 3) * 100,
    fox.get("night_coop_block_max", 0.95) * 100, 100 - fox.get("night_coop_block_max", 0.95) * 100,
    fox.get("night_kill_min", 10), fox.get("night_kill_mean", 30), fox.get("night_kill_full_chance", 0.01) * 100))

title("13. PSY I PLOT")
dogs = BAL["buildings"]["dog"]["upgrades"]
raw("  PSY:")
for nr, d in enumerate(dogs, start=1):
    extra = ""
    if d.get("deaf_chance", 0) > 0:
        extra += ", w %.0f%% wizyt nie slyszy lisa" % (d["deaf_chance"] * 100)
    if d.get("quit_chance", 0) > 0:
        extra += ", w %.0f%% wizyt po %g s ucieka do budy" % (d["quit_chance"] * 100, d["quit_after"])
    if d.get("cap_hens", -1) >= 0:
        extra += "; lis zabierze najwyzej %d kur albo %.0f%% stada (mniej z tych dwoch)" % (
            d["cap_hens"], d.get("cap_share", 1) * 100)
        if d.get("cap_min_share", 0) > 0:
            extra += ", ale co najmniej %g%% stada" % round(d["cap_min_share"] * 100, 1)
    raw("  %2d. %s\n      %s - co %g s rzuca sie na lisa, gryzie w %.0f%% prob za %d-%d pkt zycia, "
        "przy zerze %s%s"
        % (nr, d["name"], zl(d["price"]), d["interval"], d["chance"] * 100, d["damage_min"],
           d["damage_max"], "zagryza" if d["kill_chance"] >= 1 else "lis ucieka", extra))
para("""
Pies pracuje sam, bez twojego udzialu, takze gdy nie patrzysz. Lis ma %d-%d
punktow zycia (zwykle ok. %d) - pasek nad nim. Twoj palec zabiera 1 punkt,
ugryzienie psa wiecej. Gdy zycie spadnie do zera, przy kundlach lis ucieka,
a owczarek i kangal go ZAGRYZAJA - wtedy lis zostaje rozszarpany na wybiegu,
a nastepny przychodzi %g razy pozniej niz zwykle. Z owczarkiem i kangalem
pies sam wyrywa lisa z krzakow po jednym twoim kliknieciu.

PIES NIE ZYJE WIECZNIE. Kazdy pies ma swoja dlugosc zycia (losowana przy
zakupie). Ile mu zostalo, widac w panelu psa przy napisie "Twoj pies".
Gdy pies umrze, trzeba kupic nowego.
""" % (fox["hp_min"], fox["hp_max"], fox["hp_mean"], fox["killed_return_multiplier"]))
gcfg = BAL["buildings"]["guard"]
guard = gcfg["upgrades"]
raw("")
raw("  PLOTY (10 poziomow; poziom 1 stoi od startu, lis zawraca tylko W DZIEN):")
raw("   1. %s\n      od startu - lis zawraca w %.0f%% podejsc" % (gcfg["name"], gcfg["block_chance"] * 100))
for nr, u in enumerate(guard, start=2):
    raw("  %2d. %s\n      %s, budowa %s - lis zawraca w %.0f%% podejsc" % (
        nr, u["name"], zl(u["price"]), czas(u["build_minutes"] * 60.0), u["block_chance"] * 100))
para("""
Plot dziala INACZEJ niz pies: nie wygania lisa z wybiegu, tylko z takim
prawdopodobienstwem w ogole go nie wpuszcza. Plot i pies licza sie osobno,
wiec najlepiej miec oba. Plot zmienia wyglad na kazdym poziomie.
Plot i pies chronia TYLKO W DZIEN. W nocy kury siedza w kurniku, pies spi
- broni tylko kurnik (rozdzial LIS, "Lis w nocy").
""")

title("14. ZARAZA")
dis = BAL["disease"]
_ch = dane.czas_cfg()["choroba"]
CHOROBA_ZARAZANIE = "%s-%s" % (_ch["zarazanie_min"].replace(" zegara", ""), _ch["zarazanie_max"].replace(" zegara", ""))
def ryzyko(n):
    pts = dis["rate_per_hour"]
    if n <= pts[0][0]:
        return pts[0][1]
    for a, b in zip(pts, pts[1:]):
        if n <= b[0]:
            return a[1] + (b[1] - a[1]) * (n - a[0]) / float(b[0] - a[0])
    return pts[-1][1]
def co_ile(n):
    r = ryzyko(n)
    if r <= 0:
        return "nigdy"
    h = 1.0 / r
    return "srednio co %g h" % round(h, 1) if h >= 1 else "srednio co %d min" % round(h * 60)
raw("""
  KIEDY WYBUCHA  co minute kostka; szansa rosnie z wielkoscia stada:
                   do %d ptakow     %s
                   %d ptakow        %s
                   %d ptakow        %s
                   %d i wiecej     %s
                 (licza sie dorosle ptaki, kury i koguty). Tak samo, gdy
                 grasz i gdy nie grasz. Przez pierwsze %g min nowej fermy
                 nikt nie choruje.

  JAKA RASA      zaraza atakuje JEDNA rase naraz, losowo.
                 Inne rasy sa odporne - im wiecej ras, tym mniej tracisz.

  JAK SIE SZERZY pierwszy ptak (zawsze DOROSLY) choruje od razu, potem
                 zaraza przechodzi na kolejnego zdrowego, NIEZASZCZEPIONEGO
                 ptaka tej rasy - jednego naraz, co %s (losowo, czas
                 przy zegarku) - az przejdzie przez cala rase.
                 SZCZEPIONE NIGDY NIE CHORUJA. Kury z wysoka ODPORNOSCIA
                 czesto sie nie zarazaja (rozdzial STADO).

  MUTACJA        gdy zaraza przejdzie przez cala rase, w %.0f%% przypadkow
                 mutuje i atakuje kolejna rase. W pozostalych wygasa.

  PISKLĘTA       ognisko nie zaczyna sie od piskląt, ale pisklę moze
                 zlapac zaraze od chorej kury SWOJEJ rasy. Chore pisklę
                 nie rosnie i ZAWSZE pada (panel inkubatora: "Chore -
                 padnie za ...").

  CHORY PTAK     nie znosi. Po %g minutach pada albo zdrowieje: przezywa
                 od %.0f%% do %.0f%% chorych (losowane przy wybuchu, co
                 %.0f%%). Ozdrowialy jest odporny do konca zycia. LEKU NIE
                 MA - chorego mozesz sprzedac do McDonalda za %s.

  SZCZEPIENIE    %s za kazda ZDROWA kure, chroni DO KONCA ZYCIA. Chorej nie
                 wyleczy. Dziala na kury zyjace w chwili szczepienia - nowe
                 pisklęta trzeba zaszczepic osobno. Zaszczepienie stada,
                 gdy ognisko juz ruszylo, ratuje te, ktorych jeszcze nie
                 zlapalo.

  PO OGNISKU     zwykle jest chwila oddechu, ale gra nie mowi, jak dluga.
                 Zaraza jest losowa - nie da sie jej przewidziec co do
                 godziny.

  STAN W KURNIKU panel kurnika pokazuje wiersz ZARAZA: ognisko w toku
                 albo ryzyko wybuchu przy obecnym stadzie.
""".rstrip() % (
    dis["rate_per_hour"][0][0], co_ile(dis["rate_per_hour"][0][0]),
    dis["rate_per_hour"][1][0], co_ile(dis["rate_per_hour"][1][0]),
    dis["rate_per_hour"][2][0], co_ile(dis["rate_per_hour"][2][0]),
    dis["rate_per_hour"][-1][0], co_ile(dis["rate_per_hour"][-1][0]),
    dis["grace_minutes"], CHOROBA_ZARAZANIE, dis.get("mutation_chance", 1.0) * 100, dis["death_minutes"],
    dis["survive_share_min"] * 100, dis["survive_share_max"] * 100, dis["survive_share_step"] * 100,
    zl(dis["mcdonalds_price"]), zl(dis["vaccine_price_per_hen"])))

title("15. STADO, CECHY I PARA ROZPLODOWA")
_tc = BAL["traits"]
_pt = dane.czas_cfg()["ptaki"]
para("""
W panelu KURNIKA jest przycisk STADO. Pokazuje kazdego ptaka wybranej rasy
(strzalki < > zmieniaja rase): numer, cechy, ile zostalo mu zycia i stan.
Liste sortujesz po urodzie, sile, odpornosci albo wieku, a filtrujesz na
kury i koguty. Gwiazdka obok filtrow pokazuje TYLKO ULUBIONE (w ramach
wybranego filtra). Liste przewijasz, przeciagajac palcem w dowolnym miejscu.
""")
raw("""
  CECHY        SILA, URODA i ODPORNOSC, poziomy %d-%d. Kupione i startowe
               ptaki maja %d-%d (od 15.3.0 wszystkie cechy 1) - kazda
               wyzsza cecha pochodzi wylacznie z hodowli.
               ODPORNOSC: kazdy poziom ponad 1 to %.0f%% szansy (od 10
               poziomu po 4,5%%), ze kura nie zlapie zarazy (i juz jej
               nie zlapie): poziom 10 = 45%%, poziom 20 = 90%%.
               W STADZIE przy ptaku widac, skad odpornosc: zaszczepiona,
               przezyla zaraze albo odporna z natury.

  PARA         przycisk PARA na karcie koguta i karcie kury tej samej rasy.
               TYLKO KURA Z PARY znosi jaja zaplodnione (ze znakiem plemnika
               na wybiegu); pozostale kury - jaja na sprzedaz. Jedna para na
               rase. Bez pary nie ma pisklat: inkubator nie przyjmie jaj
               rasy bez pary, a gotowe jajo w srodku CZEKA, az wybierzesz
               nowa pare. Para rozpada sie, gdy ktos z niej odejdzie.

  DZIEDZICZENIE  cechy pisklęcia losuja sie przy WYKLUCIU - od pary, ktora
               jest wybrana W TEJ CHWILI (jajo to po prostu jajo; lepsza
               para = lepsze pisklęta takze z jaj zebranych wczesniej).
               Kazda cecha osobno. Pisklę ma najwyzej o 1 wiecej niz
               SLABSZY rodzic (zeby dostac 6, oboje rodzice musza miec
               co najmniej 5). Im wyzszy poziom, tym trudniej o wiecej
               (od 15.3.1) - szansa na poziom slabszego rodzica + 1:
                 1+1: 33%%   5+5: 26%%   10+10: 18%%   15+15: 9%%
                 17+17: 5,5%%   18+18: 4%%   19+19: 2%% (20 to maksimum).
               Szansa na poziom nizszy o 1: 1/3 (przy 1+1 sie nie da).
               Reszta - taki sam poziom jak slabszy rodzic.
               Przyklad 19+19: 2%% -> 20, ok. 65%% -> 19, 33%% -> 18.

  JAJA ZAPLODNIONE  zbierasz palcem jak zwykle; w magazynie leza osobno,
               ale zajmuja miejsce jak zwykle jaja (jedna pojemnosc
               magazynu na wszystkie jaja). Nie sprzedaja sie, ida tylko
               do inkubatora.

  ULUBIONY     zlota gwiazdka na karcie.

  SORTOWANIE   po urodzie, sile, odpornosci albo wieku (najmlodsze na
               gorze). Przy remisie decyduja kolejne cechy:
                 uroda -> uroda, sila, odpornosc,
                 sila -> sila, uroda, odpornosc,
                 odpornosc -> odpornosc, sila, uroda. Drugie dotkniecie wybranego przycisku wylacza
               sortowanie - wtedy na gorze sa ULUBIONE.

  OCHRONA      ptaka w PARZE albo ULUBIONEGO NIE DA SIE SPRZEDAC (takze
               chorego - moze jeszcze wyzdrowiec). Sprzedaz w sklepie bierze
               zawsze NAJSLABSZEGO ptaka bez ochrony; gdy zostaly tylko
               chronione, gra mowi, jak je odblokowac: wyjac z pary i/lub
               zdjac gwiazdke. Konkretnego ptaka bez ochrony sprzedasz na
               jego karcie (Tak / Anuluj).

  STAROSC      dorosly ptak zyje %s-%s (najczesciej srodek), kura i kogut
               tak samo. Potem pada ze starosci - zwloki zostaja na wybiegu.
               Stado trzeba odnawiac pisklętami.
""".rstrip("\n") % (_tc["level_min"], _tc["level_max"], _tc["start_min"], _tc["start_max"],
       _tc["resist_per_level"] * 100,
       _pt["zycie_min"].replace(" zegara", ""), _pt["zycie_max"].replace(" zegara", "")))

para("""
PRZERWIJ ROZBUDOWE. W trakcie rozbudowy budynek nie dziala (np. inkubator
nie przyjmie jaj). Rozmyslisz sie - w panelu budynku jest przycisk
"Przerwij rozbudowe": dostajesz z powrotem CALA zaplacona kwote, a budynek
od razu dziala na dotychczasowym poziomie. (Odbudowy po pozarze sie nie
przerywa.)
""")
para("""
SKUP JAJ. Czasem skup przyjmuje tylko okreslona liczbe jaj dziennie po
pelnej cenie - wtedy w sklepie widac napis, ile jeszcze dzis. Reszte
kupuje taniej. Limit rosnie z poziomem magazynu i odnawia sie o polnocy.
""")

title("15a. ZAMOWIENIA SPECJALNE")
_zm = BAL["zamowienia"]
para("""
Sklep -> zakladka ZAMOWIENIA. Raz dziennie, o losowej godzinie miedzy %d
a %d, klient zamawia kilka ptakow jednej rasy i plci (kury albo koguty)
z wyhodowana cecha (np. uroda co najmniej 3). Zamowienie jest wazne %g h,
potem przepada. Placi %g razy cene ptaka w sklepie za sztuke.
Zamowienie jest dopasowane do TWOJEJ fermy (od 15.3.1): tylko rasa i plec,
ktore masz, a liczba ptakow i poziom cechy tak, zeby dalo sie je oddac -
z ptakow, ktore juz masz (zdrowe, nie ulubione, nie z pary), i z tych,
ktore zdazysz wyhodowac z obecnych jaj zaplodnionych. Wieksza ferma
(sredni poziom kurnika, magazynu, inkubatora i plotu) = wieksze zamowienie
(najwyzej %g + %g x srednia ptakow). Gdy nie masz z czego - tego dnia
zamowienia nie ma.
ZREALIZUJ oddaje pasujace ptaki - najpierw te z najnizsza suma cech.
""" % (_zm["hour_from"], _zm["hour_to"], _zm["valid_hours"], _zm["price_factor"],
       _zm["n_base"], _zm["n_per_level"]))

title("15b. ZGLOS BLAD / POMYSL")
para("""
Opcje (zebatka) -> "Zglos blad / pomysl": opisz, co sie stalo albo co warto
dodac (do 1000 znakow, najwyzej 5 zgloszen dziennie z jednej fermy).
Zgloszenia czyta tworca gry.
""")

title("16. KONKURS PIEKNOSCI")
_ct = BAL["contest"]
para("""
Od czasu do czasu ogloszony jest KONKURS PIEKNOSCI - dla kur albo dla
kogutow jednej rasy. Dostajesz okienko z ogloszeniem i wpis w dzienniku,
a na gorze ekranu wisi zloty BANER konkursu. Zgloszenia trwaja %d godzin.
""" % _ct["hours"])
raw("""
  ZGLOSZENIE   dotknij baneru, wybierz JEDNEGO ptaka wylosowanej rasy
               i plci (najpiekniejsze sa na gorze) i potwierdz. Placisz
               wpisowe = cena ptaka zaokraglona w gore (np. kura za 35 zl
               - 40 zl). Ptak wyjezdza z fermy do wynikow.

  WYNIKI       po koncu zgloszen wygrywa najwyzsza URODA (remis - losuje
               jury). Ptak wraca na ferme. Nagrody to wielokrotnosc ceny
               ptaka: zloto %dx, srebro %dx, braz %dx ceny kury (u kogutow
               tyle samo zlotych). Najwyzsza nagroda: Ayam Cemani - zloto
               1 000 000 zl. W wynikach widac tylko NAZWY ferm (ferma
               bez nazwy: "ferma bez nazwy").

  MEDALE       zostaja na zawsze w OSIAGNIECIACH, zakladka "Medale".
               "Pokaz inne fermy" pokazuje RANKING MEDALI wszystkich ferm
               (najpierw zlote, potem srebrne, brazowe) i liczbe medali
               przy kazdej fermie; dotkniecie fermy - jej medale.

  ODWOLANIE    gdy konkurs zostanie odwolany, ptak i wpisowe wracaja.
""".rstrip("\n") % tuple(_ct["prize_mult_hen"]))

title("17. POZAR I ODBUDOWA")
_pz = dane.czas_cfg()["pozar"]
para("""
Czasem na fermie wybucha POZAR - w kurniku, magazynie albo inkubatorze. Nad
budynkiem widac ogien i dym. Straty sa od razu: kurnik w nocy - wszystkie
kury, magazyn - cala pasza i jaja, inkubator - jaja i pisklęta. Czerwony
przycisk 998 obok budynku (i w jego panelu) WZYWA STRAZ: dojazd %s-%s,
gaszenie %s-%s. Ugaszony na czas budynek stoi, ale NIE DZIALA, dopoki go
nie odbudujesz. Jesli ogien plonie dluzej niz %s, budynek SPLONIE.
""" % (_pz["straz_dojazd_min"].replace(" zegara", ""), _pz["straz_dojazd_max"].replace(" zegara", ""),
       _pz["gaszenie_min"].replace(" zegara", ""), _pz["gaszenie_max"].replace(" zegara", ""),
       _pz["plonie"].replace(" zegara", "")))
para("""
ODBUDOWA. Uszkodzony budynek odbudujesz w jego panelu ("Odbuduj po
pozarze") - %d razy szybciej niz zwykla budowa, takze w nocy. Splonony
spada do poziomu 1 ("Zbuduj na nowo", taniej i szybciej). Czasem
pomagaja WOLONTARIUSZE: odbudowuja wszystko do poziomu sprzed pozaru,
a gra mowi o tym osobnym okienkiem.
""" % 12)

title("18. PARUVEX - ODBIOR PADLYCH KUR")
_pv = BAL["paruvex"]
para("""
Gdy na wybiegu leza padle kury, obok LOPATY pojawia sie okragly przycisk
PARUVEX (Zuk z parowka). Dotknij go i zadzwon do Janusza.
Zolty Zuk z napisem PARUVEX SP. Z O.O. przyjezdza po %d-%d s, staje na wybiegu na %s
i laduje zwloki po jednej. Za kazda zabrana kure dostajesz %s.
Na koniec gra mowi, ile kur zabral i ile zaplacil. Zwloki, ktore padna
w czasie postoju, tez zabiera.
""" % (_pv["arrive_min"], _pv["arrive_max"], czas(float(_pv["stand_seconds"])),
       zl(_pv["price_per_corpse"])))

title("19. SWIETA I MAGICZNE STWORZENIA")
para("""
W czasie swiat nad ferma przelatuja sanie Mikolaja. Z nieba spadaja
GWIAZDY, ktore na trawie zamieniaja sie w KOLOROWE JAJA. Dotknij jajka
palcem, zeby je podniesc. Takie jaja wkladasz w panelu INKUBATORA (nie
zajmuja miejsc na zwykle jaja) - przez
%s widac "Wykluwa sie: nieznana kura", a potem wychodzi z niego
MAGICZNE STWORZENIE: Czerwony Smok albo jednorozec (rozowy lub bialy).
""" % dane.czas_cfg()["swieta"]["wyklucie"].replace(" zegara", ""))
para("""
Stworzenia chodza po wybiegu. W sklepie, w dziale
MAGICZNE STWORZENIA, mozesz je ODESLAC. Po koncu swiat stworzenia
uciekaja z fermy, a magiczne jaja znikaja. Na wybiegu stoi tez choinka.
""")

title("20. CZAS W GRZE")
para("""
Czasy w grze sa wziete z natury: kura znosi tyle jaj rocznie co prawdziwa,
jaja wysiaduje sie 21 dni, pisklę dorasta tyle tygodni co w zyciu. Gra
biegnie jednak %s razy szybciej niz natura (tempo gry). Przy tym tempie
leghorn znosi jajko co ok. %s, wyleg trwa %s, a pisklę leghorna
dorasta %s. Wszystkie czasy w tej instrukcji i W GRZE (panele, budowy,
"pasza starczy na") sa podane przy zegarku.
""" % (zl(dane.czas_cfg()["tempo_gry"]).replace(" zl", ""),
       czas(dane.load_breeds()[0]["egg_seconds"]), czas(dane.load_breeds()[0]["incubate_seconds"]),
       czas(dane.load_breeds()[0]["grow_seconds"])))
para("""
Tempo moze zmienic admin gry - wtedy wszystkie czasy w grze skracaja sie albo
wydluzaja. Noc jest prawdziwa (wschod i zachod slonca nad Polska) albo - gdy tak
ustawi admin gry - w stalych godzinach (np. dzien 7:00-20:00, czas polski)
na wszystkich fermach naraz. Dzien gospodarstwa to dzien kalendarzowy.
""")
para("""
Gra liczy czas TAK SAMO, gdy grasz i gdy nie grasz. Zostawiona na noc ferma
znosi jaja, zjada pasze, choruje i goszczy lisa. Po powrocie gra nadrabia
zaleglosci - maksymalnie %d godziny za jednym razem.
""" % BAL["offline"]["max_hours"])
para("""
Stan zapisuje sie sam co kilka sekund i trafia na serwer. Zapis idzie takze
w chwili, gdy przelaczasz sie na inna karte albo zamykasz gre.
""")

title("21. CEL")
para("""
Uzbieraj %s. Droga najkrotsza: zbuduj stado jednej z drozszych ras, trzymaj
inkubator caly czas pelny i sprzedawaj odchowane sztuki. Jaja sprzedawaj na
biezaco, zeby bylo na pasze.
""" % zl(BAL["win"]["money"]))
para("""
GAME OVER. Najpierw przychodzi DOPLATA Z ARiMR (rozdzial 2) - raz na dobe.
Gdy na fermie nie zostanie zadna para kura + kogut tej samej rasy,
inkubator i odchow stoja puste, w magazynie nie ma jaj na wyleg, a za cala
gotowke (z jajami i ptakami na sprzedaz) nie da sie dokupic brakujacej pary
- gra konczy sie plansza GAME OVER: "Niestety, jesteś marnym hodowcą.
Poniosłeś bankructwo." Przycisk zaczyna nowa ferme pod TYM SAMYM kodem.
""")
para("""
NOWA RASA I OSIAGNIECIA. Pierwsza sztuka kazdej rasy otwiera wielkie okno
z gratulacjami, malowanym portretem rasy, jej historia i trzema
ciekawostkami. Wszystkie zdobyte karty ras sa potem pod GWIAZDKA w lewym
gornym rogu (OSIAGNIECIA). Niezdobyte rasy widac tam jako ciemne sylwetki.
""")
para("""
KRONIKA FERMY. Po przerwie dluzszej niz %g godziny gra pokazuje kronike:
ile jaj zniosly kury, ile przepadlo, ile razy byl lis i co zabral, czy
wybuchla zaraza, co sie zbudowalo - i dziennik z godzinami ("02:14 Lis
wszedl na wybieg. Zabral ptakow: 6.").
""" % BAL["offline"].get("report_hours", 3))

title("22. SCIAGAWKA")
raw("""
  Nie ma jaj do inkubatora     -> wybierz PARE: Kurnik -> Stado -> Para
  Rasa wyszarzona w sklepie    -> za niski poziom kurnika (patrz tabela ras)
  Jaja znikaja z magazynu      -> gnija po %g h, albo magazyn jest pelny
  Kury padaja bez ostrzezenia  -> skonczyla sie pasza
  Kury zielenieja i padaja     -> ZARAZA: szczep zdrowe, chore do McDonalda
  Pisklę nie wyrasta           -> brak paszy albo pelny kurnik
  Lis na wybiegu               -> KLIKAJ W NIEGO (%d razy), kup psa i plot
  Lis w nocy wybil kurnik      -> w nocy chroni tylko KURNIK - rozbuduj go
  Padle ptaki na wybiegu       -> LOPATA w lewym dolnym rogu
  Ferma bez kur i bez kasy     -> poczekaj na DOPLATE Z ARiMR (raz na dobe)
  Nie moge wrocic do fermy     -> potrzebny KOD: Opcje -> WCZYTAJ FERME Z KODU
  Budynek sie pali             -> czekaj na straz; potem ODBUDUJ w panelu
  Padle kury na wybiegu        -> LOPATA albo PARUVEX (w magazynie)
  Gra wyglada na cofnieta      -> odswiez z Ctrl+Shift+R
""".rstrip() % (ECO["egg_spoil_hours"], fox["scare_taps"]))

raw("")
rule("=")
raw("  Milej hodowli. Lis i tak przyjdzie.")
rule("=")

(ROOT / "PODRECZNIK_GRACZA.txt").write_text("\n".join(L) + "\n", encoding="utf-8")
print("zapisano PODRECZNIK_GRACZA.txt (%d wierszy)" % len(L))
