"""Pelna kopia bazy gry (wszystkie tabele widoczne przez PostgREST) do jednego
pliku JSON. Uruchamia go workflow "Kopia calej bazy" (codziennie + recznie),
ktory potem pakuje i SZYFRUJE plik (AES-256, haslo = sekret
SUPABASE_SERVICE_KEY) i zapisuje w PRYWATNYM repo sodorn/kury-backups
(galaz "dzienne"; kopia godzinowa samych ferm - galaz "godzinowe").

  SERVICE_KEY=... python3 -I tools/kopia_bazy.py WYJSCIE.json

Odszyfrowanie (na komputerze z openssl, haslo = klucz serwisowy Supabase):
  openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -in kopia-RRRR-MM-DD.tar.gz.enc \\
      -out kopia.tar.gz -pass env:KLUCZ   (KLUCZ = klucz serwisowy)
  tar -xzf kopia.tar.gz
"""
import json
import os
import sys
import time
import urllib.request

PAGE = 1000


def main() -> int:
    out_path = sys.argv[1]
    cfg = json.load(open("data/backend.json", encoding="utf-8"))
    url = cfg["url"].rstrip("/")
    key = os.environ["SERVICE_KEY"]
    head = {"apikey": key, "Authorization": "Bearer " + key}
    # Lista tabel z opisu API (OpenAPI) - kopiujemy wszystko, co baza wystawia.
    spec = json.load(urllib.request.urlopen(urllib.request.Request(url + "/rest/v1/", headers=head), timeout=60))
    tables = sorted(p.strip("/") for p in spec.get("paths", {}) if p.count("/") == 1 and p != "/" and not p.startswith("/rpc"))
    # TABELE=saves - tylko wybrane tabele (kopia godzinowa: same fermy).
    only = [t for t in os.environ.get("TABELE", "").split(",") if t.strip()]
    if only:
        tables = [t for t in tables if t in only]
    dump = {"czas_utc": time.strftime("%Y-%m-%d %H:%M:%S", time.gmtime()), "url": url, "tabele": {}}
    for t in tables:
        rows = []
        start = 0
        while True:
            query = "select=*"
            # 15.3.2: SNAPSHOTY_GODZIN=24 - z tabeli kopii co 15 min tylko ostatnia
            # doba (starsze sa w kopiach z poprzednich dni) - plik 7x mniejszy.
            hours = float(os.environ.get("SNAPSHOTY_GODZIN", "0") or 0)
            if t == "saves_snapshots" and hours > 0:
                since = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() - hours * 3600))
                query += "&taken_at=gte." + since + "&order=taken_at.asc"
            req = urllib.request.Request("%s/rest/v1/%s?%s" % (url, t, query),
                                         headers=dict(head, Range="%d-%d" % (start, start + PAGE - 1),
                                                      **{"Range-Unit": "items"}))
            try:
                part = json.load(urllib.request.urlopen(req, timeout=120))
            except urllib.error.HTTPError as e:
                if e.code == 416:
                    break
                print("Tabela %s: blad HTTP %d" % (t, e.code))
                part = None
                break
            rows.extend(part)
            if len(part) < PAGE:
                break
            start += PAGE
        dump["tabele"][t] = rows
    # (filtr kopii co 15 min - patrz SNAPSHOTY_GODZIN)
        print("Tabela %-20s wierszy: %d" % (t, len(rows)))
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(dump, f, ensure_ascii=False)
    print("Zapisano %s (%.1f MB)" % (out_path, os.path.getsize(out_path) / 1e6))
    return 0


if __name__ == "__main__":
    sys.exit(main())
