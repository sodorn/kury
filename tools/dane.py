"""Wspolne wczytywanie danych gry dla narzedzi w tools/.

Od 12.22 poziomy budynkow (nazwy, ceny, czasy budowy, pojemnosci, pasza,
plot i pies) sa w data/rozbudowy.json - pliku do recznej edycji. Gra
przepisuje go na uklad balance.json w GameData.apply_upgrades; ta funkcja
robi dokladnie to samo, zeby generatory dokumentacji widzialy te same liczby
co gra.
"""

import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "data"


def load_json(name: str):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def rozbudowy() -> dict:
    return load_json("rozbudowy.json")


# ---------------------------------------------------------------- 13.7.0
# Czas: data/czas.json trzyma czasy NATURY, gra dzieli je przez tempo
# (tempo_gry x tempo grupy). Generatory dokumentow pisza czasy na ZEGARKU przy
# tempie z pliku, wiec tlumaczymy je tu na dawne klucze w sekundach/minutach
# zegara (offline.scale = 1: "sekunda gry" = sekunda zegara).

_UNITS = {"": 1, "s": 1, "sek": 1, "min": 60, "m": 60, "h": 3600, "godz": 3600,
          "d": 86400, "dni": 86400, "dzien": 86400, "doba": 86400, "tyg": 604800,
          "mies": 2592000, "rok": 31536000, "lat": 31536000}


def parse(value) -> float:
    """Jak Czas.parse w grze: "30 s", "15 min", "6 h 24 min", "21 d", "18 tyg"."""
    if isinstance(value, (int, float)):
        return float(value)
    total = 0.0
    for num, unit in re.findall(r"([0-9]+(?:[.,][0-9]+)?)\s*([a-ząćęłńóśźż]*)", str(value).lower()):
        total += float(num.replace(",", ".")) * _UNITS.get(unit, 0)
    return total


def czas_cfg() -> dict:
    return load_json("czas.json")


def tempo(group: str) -> float:
    c = czas_cfg()
    return float(c.get("tempo_gry", 1)) * float(c.get("tempo", {}).get(group, 1))


def real(group: str, nature) -> float:
    """Czas natury -> sekundy zegara przy tempie z pliku. "X zegara" (14.2.0)
    to juz czas zegara przy tempie z pliku."""
    if "zegar" in str(nature):
        return parse(nature)
    return parse(nature) / tempo(group)


def load_breeds() -> list:
    """breeds.json + czasy z czas.json w SEKUNDACH ZEGARA (tempo z pliku)."""
    breeds = load_json("breeds.json")
    rasy = czas_cfg()["rasy"]
    for b in breeds:
        r = rasy[b["id"]]
        b["eggs_per_year"] = float(r["jaj_rocznie"])
        b["egg_seconds"] = 365.25 * 86400 / float(r["jaj_rocznie"]) / tempo("jaja")
        b["incubate_seconds"] = real("inkubacja", r["wysiadywanie"])
        b["grow_seconds"] = real("dorastanie", r["dojrzewanie"])
    return breeds


def legacy_time_keys(bal: dict) -> dict:
    """Dawne klucze czasu (zegar przy tempie z pliku) - dla generatorow."""
    c = czas_cfg()
    eco = bal.setdefault("economy", {})
    hun = bal.setdefault("hunger", {})
    fox = bal.setdefault("fox", {})
    dis = bal.setdefault("disease", {})
    bal.setdefault("offline", {})["scale"] = 1.0
    p = c["pasza"]
    eco["feed_per_hen_minute"] = float(p["kura_dziennie_kg"]) * float(p.get("mnoznik_zuzycia", 1.0)) * tempo("pasza") / 1440.0
    eco["chick_feed_multiplier"] = float(p["piskle_czesc_porcji"])
    hun["grace_minutes"] = real("pasza", p["glod_karencja"]) / 60.0
    hun["death_interval_seconds"] = real("pasza", p["glod_padniecie_co"])
    hun["corpse_seconds"] = real("zwloki", c["psucie"]["zwloki_leza_na_zegarku"])
    eco["egg_spoil_hours"] = real("psucie", c["psucie"]["jaja_psuja_sie_po"]) / 3600.0
    lis = c["lis"]
    fox["roll_minutes"] = real("lis", lis["losowanie_co"]) / 60.0
    fox["grace_minutes"] = real("lis", lis["karencja_na_starcie"]) / 60.0
    fox["lurk_comeback_min_minutes"] = real("lis", lis["powrot_z_krzakow_min"]) / 60.0
    fox["lurk_comeback_max_minutes"] = real("lis", lis["powrot_z_krzakow_max"]) / 60.0
    ch = c["choroba"]
    dis["roll_seconds"] = real("choroba", ch["losowanie_co"])
    dis["rate_per_hour"] = [[n, r * tempo("choroba") / 24.0] for n, r in ch["szansa_na_dobe"]]
    dis["grace_minutes"] = real("choroba", ch["karencja_na_starcie"]) / 60.0
    dis["death_minutes"] = real("choroba", ch["smierc_chorej_po"]) / 60.0
    dis["spread_seconds"] = real("choroba", ch["zarazanie_co"])
    dis["spread_min_seconds"] = real("choroba", ch["zarazanie_najszybciej_co"])
    if "zarazanie_min" in ch:
        dis["spread_rand_min"] = real("choroba", ch["zarazanie_min"])
        dis["spread_rand_max"] = max(dis["spread_rand_min"], real("choroba", ch["zarazanie_max"]))
    dis["calm_hours_min"] = parse(ch["spokoj_po_ognisku_min"]) / 3600.0
    dis["calm_hours_max"] = parse(ch["spokoj_po_ognisku_max"]) / 3600.0
    sw = c.get("swieta", {})
    if sw:
        bal.setdefault("magic", {})["hatch_seconds"] = real("inkubacja", sw["wyklucie"])
    pt = c.get("ptaki", {})
    if pt:
        birds = bal.setdefault("birds", {})
        birds["life_seconds_min"] = real("starzenie", pt["zycie_min"])
        birds["life_seconds_max"] = max(birds["life_seconds_min"], real("starzenie", pt["zycie_max"]))
        birds["life_days_max"] = max(1, int(str(pt["zycie_max"]).split()[0]))
    poz = c.get("pozar", {})
    if poz:
        fire = bal.setdefault("fire", {})
        fire["burn_seconds"] = real("budowy", poz["plonie"])
        fire["truck_min"] = real("budowy", poz["straz_dojazd_min"])
        fire["truck_max"] = max(fire["truck_min"], real("budowy", poz["straz_dojazd_max"]))
        fire["extinguish_min"] = real("budowy", poz["gaszenie_min"])
        fire["extinguish_max"] = max(fire["extinguish_min"], real("budowy", poz["gaszenie_max"]))
    return bal


def _common(lv: dict) -> dict:
    return {"name": lv["nazwa"], "price": float(lv.get("cena", 0)),
            "build_minutes": real("budowy", lv.get("budowa", 0)) / 60.0}


def apply_upgrades(bal: dict, plik: dict) -> dict:
    b = bal.setdefault("buildings", {})
    eco = bal.setdefault("economy", {})
    inc = bal.setdefault("incubator", {})
    per_chick = max(1, int(inc.get("eggs_per_chick", 3)))

    k = plik["kurnik"]
    coop = b.setdefault("coop", {})
    coop.update(name=k[0]["nazwa"], capacity=int(k[0]["miejsc"]))
    coop["upgrades"] = [dict(_common(lv), capacity=int(lv["miejsc"])) for lv in k[1:]]

    m = plik["magazyn"]
    st = b.setdefault("storage", {})
    st.update(name=m[0]["nazwa"], egg_capacity=int(m[0]["jaj"]))
    base = float(plik["pasza_zl_kg"])
    eco["feed_price_kg"] = base
    eco["feed_options"] = [{"unit": o["nazwa"], "size": float(o["kg"]),
                            "discount": float(o.get("znizka_proc", 0)) / 100.0,
                            "per_kg": base * (1 - float(o.get("znizka_proc", 0)) / 100.0)}
                           for o in plik["pasza_do_kupienia"]]
    eco["feed_pack_size"] = eco["feed_options"][0]["size"]
    eco["feed_pack_price"] = eco["feed_pack_size"] * eco["feed_options"][0]["per_kg"]
    st["upgrades"] = [dict(_common(lv), egg_capacity=int(lv["jaj"])) for lv in m[1:]]

    i = plik["inkubator"]
    inc.update(name=i[0]["nazwa"], slots=max(1, int(i[0]["jaj"]) // per_chick), eggs=int(i[0]["jaj"]))
    inc["upgrades"] = [dict(_common(lv), slots=max(1, int(lv["jaj"]) // per_chick), eggs=int(lv["jaj"]))
                       for lv in i[1:]]

    # 14.0: plot ma poziom startowy 0 (jak kurnik) i czas budowy.
    p = plik["plot"]
    gu = b.setdefault("guard", {})
    gu.update(name=p[0]["nazwa"], block_chance=float(p[0]["lis_zawraca_proc"]) / 100.0)
    gu["upgrades"] = [dict(_common(lv), block_chance=float(lv["lis_zawraca_proc"]) / 100.0)
                      for lv in p[1:]]
    b.setdefault("dog", {})["upgrades"] = [
        {"name": lv["nazwa"], "price": float(lv["cena"]), "interval": float(lv["probuje_co_s"]),
         "chance": float(lv["przegania_proc"]) / 100.0,
         "kill_chance": float(lv["zagryza_proc"]) / 100.0,
         "damage_min": int(lv["obrazenia_min"]), "damage_max": int(lv["obrazenia_max"]),
         "deaf_chance": float(lv["nie_slyszy_proc"]) / 100.0,
         "quit_chance": float(lv["tchorzy_proc"]) / 100.0, "quit_after": float(lv["tchorzy_po_s"]),
         "life_days_min": real("pies", lv["zyje_min"]) / 86400.0,
         "life_days_max": real("pies", lv["zyje_max"]) / 86400.0,
         "cap_hens": int(lv.get("lis_bierze_max_kur", -1)),
         "cap_share": float(lv.get("lis_bierze_max_proc", 100)) / 100.0,
         "cap_min_share": float(lv.get("lis_bierze_min_proc", 0)) / 100.0}
        for lv in plik["pies"]]
    return bal


def load_balance() -> dict:
    """balance.json z nalozonymi poziomami z rozbudowy.json - tak jak w grze."""
    return legacy_time_keys(apply_upgrades(load_json("balance.json"), rozbudowy()))


def weight(kg: float) -> str:
    if kg < 1000:
        return "%d kg" % round(kg)
    t = round(kg / 100.0)
    return ("%d t" % (t // 10)) if t % 10 == 0 else ("%d,%d t" % (t // 10, t % 10))
