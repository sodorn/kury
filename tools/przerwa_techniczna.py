"""15.3.0: przerwa techniczna przy wdrozeniu (zasada wlasciciela 21.12):
na poczatku wdrozenia ZATRZYMAJ czas gry i ZABLOKUJ wejscie graczom, po
wdrozeniu - odwrotnie. Zmienia wiersz "ustawienia_gry" w tabeli saves
(blokada = zamrozenie + blokada wejscia; pauzy: [start, 0] otwarta).

  python3 -I tools/przerwa_techniczna.py WL | WYL | POKAZ

Klucz: zmienna SERVICE_KEY (sekret SUPABASE_SERVICE_KEY w GitHub). Adres
z data/backend.json. Uruchamia go workflow "Przerwa techniczna".
"""
import json
import os
import sys
import time
import urllib.request


def main() -> int:
    tryb = (sys.argv[1] if len(sys.argv) > 1 else "POKAZ").upper()
    cfg = json.load(open("data/backend.json", encoding="utf-8"))
    url = cfg["url"].rstrip("/")
    table = cfg.get("table", "saves")
    key = os.environ["SERVICE_KEY"]
    head = {"apikey": key, "Authorization": "Bearer " + key, "Content-Type": "application/json"}
    q = "%s/rest/v1/%s?player_id=eq.ustawienia_gry&select=payload" % (url, table)
    rows = json.load(urllib.request.urlopen(urllib.request.Request(q, headers=head), timeout=30))
    p = rows[0]["payload"] if rows else {}
    print("PRZED: blokada=%s pauza=%s wylaczona=%s ostatnie pauzy=%s" % (
        p.get("blokada"), p.get("pauza"), p.get("wylaczona"), (p.get("pauzy") or [])[-2:]))
    if tryb == "POKAZ":
        return 0
    now = time.time()
    pauzy = [list(x) for x in (p.get("pauzy") or [])]
    otwarta = bool(pauzy) and float(pauzy[-1][1]) == 0.0
    if tryb == "WL":
        p["blokada"] = True
        if not otwarta:
            pauzy.append([now, 0.0])
    elif tryb == "WYL":
        p["blokada"] = False
        if otwarta and not p.get("pauza") and not p.get("wylaczona"):
            pauzy[-1][1] = now
    else:
        print("Zly tryb: %s (WL / WYL / POKAZ)" % tryb)
        return 2
    p["pauzy"] = pauzy[-50:]
    p["wyslano"] = now
    body = json.dumps([{"player_id": "ustawienia_gry", "payload": p, "updated_at": int(now)}]).encode()
    req = urllib.request.Request("%s/rest/v1/%s?on_conflict=player_id" % (url, table), data=body, method="POST",
                                 headers=dict(head, Prefer="resolution=merge-duplicates,return=minimal"))
    print("ZAPIS HTTP", urllib.request.urlopen(req, timeout=30).status)
    print("PO: blokada=%s ostatnie pauzy=%s" % (p["blokada"], p["pauzy"][-2:]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
