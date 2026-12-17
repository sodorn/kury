#!/usr/bin/env python3
"""15.1.0 (KW1): wyniki konkursow pieknosci.

Co 10 minut (workflow konkurs-wyniki.yml): dla kazdego konkursu "ogloszony",
ktorego zgloszenia juz sie skonczyly, zbiera zgloszenia z zapisow ferm
(payload.contest_entry.c == id konkursu), ustawia ranking po urodzie ptaka
(cecha t[1]; remis - md5 z id konkursu i kodu fermy, jak w grze i w bazie) i zapisuje wyniki w wierszu "konkursy".
Nagrody i medale wyplaca sama gra przy nastepnym wejsciu gracza.

Uzycie: SERVICE_KEY=... python3 tools/konkurs_wyniki.py [--dry]"""
import json
import os
import hashlib
import sys
import time
import urllib.parse
import urllib.request

CONTESTS_ID = "konkursy"


def call(url, key, path, method="GET", body=None, extra=None):
    headers = {"apikey": key, "Authorization": "Bearer " + key, "Content-Type": "application/json"}
    headers.update(extra or {})
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url + "/rest/v1/" + path, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=60) as r:
        text = r.read().decode()
        return json.loads(text) if text.strip() else None


def rank(cid, entries):
    """entries: [{"p", "f", "bird"}] -> wyniki z miejscami (1 = najpiekniejszy).
    15.2.1 (KW2): ten sam ranking co w grze (ContestRules.rank) i w bazie
    (rozstrzygnij_konkursy): uroda malejaco, remis md5("<id>:<kod>") rosnaco."""
    rows = []
    for e in entries:
        bird = e.get("bird") or {}
        traits = bird.get("t") or [1, 1, 1]
        beauty = int(float(traits[1])) if len(traits) > 1 else 1
        key = hashlib.md5(("%s:%s" % (cid, e["p"])).encode()).hexdigest()
        rows.append({"p": e["p"], "f": e.get("f") or e["p"], "id": int(float(bird.get("id") or 0)),
                     "u": beauty, "_r": key})
    rows.sort(key=lambda r: (-r["u"], r["_r"]))
    for i, r in enumerate(rows):
        r["m"] = i + 1
        del r["_r"]
    return rows


def settle(lista, fetch_entries, now):
    """Rozstrzyga konkursy po terminie. Zwraca liste rozstrzygnietych id."""
    done = []
    for c in lista:
        if c.get("status") != "ogloszony" or float(c.get("koniec", 0)) > now:
            continue
        c["wyniki"] = rank(c["id"], fetch_entries(c["id"]))
        c["status"] = "rozstrzygniety"
        c["rozstrzygnieto"] = now
        done.append(c["id"])
    return done


def main():
    dry = "--dry" in sys.argv
    key = os.environ.get("SERVICE_KEY", "").strip()
    if not key:
        raise SystemExit("Brak sekretu SUPABASE_SERVICE_KEY")
    cfg = json.load(open("data/backend.json", encoding="utf-8"))
    url = cfg["url"].rstrip("/")
    table = cfg.get("table", "saves")
    rows = call(url, key, "%s?player_id=eq.%s&select=payload" % (table, CONTESTS_ID)) or []
    if dry:
        # Proba zapytania o zgloszenia (sprawdza skladnie filtra JSON).
        # 15.2.1: to samo zapytanie co gra i fetch_entries (z nazwa fermy).
        probe = call(url, key, "%s?select=player_id,name:payload->>farm_name,entry:payload->contest_entry"
                     "&payload->contest_entry->>c=eq.proba&limit=1" % table)
        print("Proba zapytania o zgloszenia: OK (%d)" % len(probe or []))
    if not rows:
        print("Brak wiersza konkursy - nic do zrobienia.")
        return
    payload = rows[0].get("payload") or {}
    lista = payload.get("lista") or []

    def fetch_entries(cid):
        q = "%s?select=player_id,name:payload->>farm_name,entry:payload->contest_entry&payload->contest_entry->>c=eq.%s" % (
            table, urllib.parse.quote(cid))
        out = []
        for r in call(url, key, q) or []:
            entry = r.get("entry") or {}
            if entry.get("c") == cid and isinstance(entry.get("bird"), dict):
                out.append({"p": r["player_id"], "f": r.get("name"), "bird": entry["bird"]})
        return out

    done = settle(lista, fetch_entries, time.time())
    if not done:
        print("Brak konkursow do rozstrzygniecia.")
        return
    for c in lista:
        if c["id"] in done:
            print("Rozstrzygnieto %s (%s %s): %d zgloszen" % (c["id"], c.get("kat"), c.get("rasa"), len(c["wyniki"])))
            for r in c["wyniki"][:3]:
                print("  %d. %s #%d uroda %d" % (r["m"], r["f"], r["id"], r["u"]))
    if dry:
        print("--dry: nic nie zapisano")
        return
    payload["lista"] = lista
    payload["zapisano"] = time.time()
    call(url, key, "%s?on_conflict=player_id" % table, "POST",
         [{"player_id": CONTESTS_ID, "payload": payload, "updated_at": int(time.time())}],
         {"Prefer": "resolution=merge-duplicates,return=minimal"})
    print("Zapisano wyniki.")


if __name__ == "__main__":
    main()
