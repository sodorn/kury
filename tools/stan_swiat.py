"""15.3.3 (SW4, wlasciciel 25.12): raport TYLKO DO ODCZYTU - stan swiat na
fermach aktywnych w ostatnich DNI dniach (domyslnie 3). Nic nie zapisuje
w bazie. Wynik: plik z RAPORT (prywatne repo kury-backups)."""
import datetime
import json
import os
import re
import sys
import time
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zgloszenia import polish  # noqa: E402

DNI = float(os.environ.get("DNI", "3"))
OUT = os.environ.get("RAPORT", "STAN_SWIAT.md")
XMAS_WORDS = ("Mikołaj", "święta", "Święta", "świąt", "tajemnicz", "Wykluł", "smok", "jednoroż")


def get(path: str):
    cfg = json.load(open("data/backend.json", encoding="utf-8"))
    key = os.environ.get("SERVICE_KEY") or cfg["api_key"]
    req = urllib.request.Request(cfg["url"].rstrip("/") + "/rest/v1/" + path,
                                 headers={"apikey": key, "Authorization": "Bearer " + key})
    return json.load(urllib.request.urlopen(req, timeout=120))


def t(v) -> str:
    try:
        v = float(v)
    except (TypeError, ValueError):
        return "-"
    return polish(v) if v > 1e9 else "-"


def main() -> int:
    since = int(time.time() - DNI * 86400)
    sett = get("saves?select=payload&player_id=eq.ustawienia_gry")
    acts = (sett[0]["payload"] or {}).get("akcje", {}) if sett else {}
    rows = get("saves?select=player_id,updated_at,payload&updated_at=gte.%d&order=updated_at.desc&limit=1000" % since)
    L = ["# Stan swiat na fermach (raport tylko do odczytu)", "",
         "Zrobiony: %s (czas polski). Fermy z zapisem w ostatnich %g dniach." % (polish(time.time()), DNI), "",
         "Akcje admina na wszystkich fermach (ustawienia_gry.akcje):",
         "- Swieta wszedzie: %s" % t(acts.get("swieta")),
         "- Koniec eventow wszedzie: %s" % t(acts.get("koniec_eventow")), ""]
    n = {"farm": 0, "on_wait": 0, "on_opened": 0, "off_opened": 0, "off_never": 0}
    for r in rows:
        code = str(r["player_id"])
        if not re.fullmatch(r"\d{6}", code):
            continue
        p = r.get("payload") or {}
        n["farm"] += 1
        on, opened = bool(p.get("xmas_on")), bool(p.get("xmas_opened"))
        key = ("on_" if on else "off_") + ("opened" if opened else ("wait" if on else "never"))
        n[key] = n.get(key, 0) + 1
        gd = p.get("global_done") or {}
        L.append("## %s %s" % (code, p.get("farm_name") or "(bez nazwy)"))
        L.append("- ostatni zapis: %s" % t(r.get("updated_at")))
        L.append("- swieta wlaczone: %s; paczka otwarta: %s; swieta od: %s" % (
            "TAK" if on else "nie", "TAK" if opened else "nie", t(p.get("xmas_since"))))
        L.append("- przyjete 'Swieta wszedzie': %s; przyjety 'Koniec eventow': %s" % (
            t(gd.get("swieta")), t(gd.get("koniec_eventow"))))
        L.append("- jaja na wybiegu %d, zebrane %d, w inkubatorze %d, stworzenia: %s" % (
            len(p.get("magic_ground") or []), len(p.get("magic_eggs") or []),
            len(p.get("magic_incubating") or []), ", ".join(map(str, p.get("creatures") or [])) or "brak"))
        wpisy = [e for e in (p.get("journal") or [])
                 if isinstance(e, list) and len(e) > 1 and any(w in str(e[1]) for w in XMAS_WORDS)]
        for e in wpisy[-8:]:
            L.append("  - %s  %s" % (t(e[0]), str(e[1]).replace("\n", " ")[:140]))
        L.append("")
    L[7:7] = ["Podsumowanie: ferm %d; swieta wlaczone + paczka CZEKA: %d; wlaczone + otwarta: %d; "
              "wylaczone, paczka byla otwarta: %d; wylaczone, nigdy nie otwarta: %d" % (
                  n["farm"], n["on_wait"], n["on_opened"], n["off_opened"], n["off_never"]), ""]
    # DIAG kont (30.12): lista kont i wlasciciel 111111 - tylko odczyt.
    try:
        cfg = json.load(open("data/backend.json", encoding="utf-8"))
        key = os.environ.get("SERVICE_KEY")
        req = urllib.request.Request(cfg["url"].rstrip("/") + "/auth/v1/admin/users?per_page=200",
                                     headers={"apikey": key, "Authorization": "Bearer " + key})
        users = json.load(urllib.request.urlopen(req, timeout=60)).get("users", [])
        L.append("## KONTA (auth.users)")
        for u in users:
            L.append("- %s id=%s utworzone=%s potwierdzone=%s ostatnie_logowanie=%s" % (
                u.get("email"), u.get("id"), u.get("created_at"), u.get("email_confirmed_at"), u.get("last_sign_in_at")))
        own = get("saves?select=player_id,owner&owner=not.is.null")
        L.append("## FERMY Z WLASCICIELEM")
        for r in own:
            L.append("- %s owner=%s" % (r.get("player_id"), r.get("owner")))
    except Exception as e:
        L.append("DIAG BLAD: %s" % e)
    open(OUT, "w", encoding="utf-8").write("\n".join(L) + "\n")
    print("Fermy: %d (szczegoly w prywatnym repo)" % n["farm"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
