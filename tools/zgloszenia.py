"""15.3.0 (ZG1): dopisuje nowe zgloszenia graczy (wiersze zgloszenie_* w tabeli
saves) do pliku ZGLOSZENIA.md w repo. Uruchamia go workflow "Zgloszenia graczy"
(co godzine i recznie). Kazde zgloszenie ma znacznik <!-- id: ... -->, wiec
nic nie dopisze sie drugi raz. Bez argumentow czyta z serwera (URL i klucz
z data/backend.json, SERVICE_KEY ze zmiennej srodowiska, jesli jest).
--plik ROWS.json - czyta wiersze z pliku (testy, bez serwera).
"""
import datetime
import json
import os
import pathlib
import sys
import urllib.request

# 15.3.2: plik w PRYWATNYM repo kury-backups (sciezka z ZGLOSZENIA_PLIK).
OUT = pathlib.Path(os.environ.get("ZGLOSZENIA_PLIK", "ZGLOSZENIA.md"))
HEAD = """# Zgloszenia graczy (bledy i pomysly)

Plik dopisuje automat (workflow "Zgloszenia graczy", co godzine).
Najnowsze zgloszenia sa NA DOLE. Nie edytuj znacznikow `<!-- id: ... -->`.
Godziny - czas polski.
"""


def polish(ts: float) -> str:
    utc = datetime.datetime.fromtimestamp(ts, datetime.UTC)
    year = utc.year

    def last_sunday(month: int) -> datetime.datetime:
        d = datetime.datetime(year, month, 31, 1, tzinfo=datetime.UTC)
        return d - datetime.timedelta(days=(d.weekday() + 1) % 7)
    off = 2 if last_sunday(3) <= utc < last_sunday(10) else 1
    return (utc + datetime.timedelta(hours=off)).strftime("%Y-%m-%d %H:%M")


def fetch() -> list:
    cfg = json.load(open("data/backend.json", encoding="utf-8"))
    key = os.environ.get("SERVICE_KEY") or cfg["api_key"]
    url = "%s/rest/v1/%s?select=player_id,updated_at,payload&player_id=like.zgloszenie_*&order=updated_at.asc&limit=1000" % (
        cfg["url"].rstrip("/"), cfg.get("table", "saves"))
    req = urllib.request.Request(url, headers={"apikey": key, "Authorization": "Bearer " + key})
    return json.load(urllib.request.urlopen(req, timeout=60))


def entry(row: dict) -> str:
    p = row.get("payload") or {}
    when = polish(float(p.get("czas") or row.get("updated_at") or 0))
    text = str(p.get("tekst", "")).strip().replace("\r", "")
    quoted = "\n".join("> " + line for line in text.split("\n"))
    return "\n<!-- id: %s -->\n## %s · ferma %s %s · wersja %s\n\n%s\n" % (
        row["player_id"], when, p.get("kod", "?"), p.get("nazwa", "") or "(bez nazwy)",
        p.get("wersja", "?"), quoted)


def main() -> int:
    if len(sys.argv) > 2 and sys.argv[1] == "--plik":
        rows = json.load(open(sys.argv[2], encoding="utf-8"))
    else:
        rows = fetch()
    old = OUT.read_text(encoding="utf-8") if OUT.exists() else HEAD
    added = 0
    for row in sorted(rows, key=lambda r: int(r.get("updated_at") or 0)):
        rid = str(row.get("player_id", ""))
        if not rid.startswith("zgloszenie_") or ("<!-- id: %s -->" % rid) in old:
            continue
        old += entry(row)
        added += 1
    if added:
        OUT.write_text(old, encoding="utf-8")
    print("Nowych zgloszen: %d (razem na serwerze: %d)" % (added, len(rows)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
