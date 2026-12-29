#!/usr/bin/env bash
# 15.3.4 (KB1): JEDNA kopia ferm (tabela saves) - zrzut, szyfrowanie, test
# odszyfrowania, zapis w prywatnym repo kury-backups (galaz "godzinowe",
# 30 dni / 720 plikow / 200 MB). Wywoluje workflow "Kopia godzinowa ferm".
# Wymaga SERVICE_KEY (= klucz szyfrowania) i KOPIE_TOKEN.
set -euo pipefail
G=$(date -u +%Y-%m-%d-%H)
W=$(mktemp -d)
TABELE=saves python3 -I tools/kopia_bazy.py "$W/baza.json"
tar -czf "$W/kopia.tar.gz" -C "$W" baza.json
KLUCZ="$SERVICE_KEY" openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -salt \
    -in "$W/kopia.tar.gz" -out "$W/kopia-$G.tar.gz.enc" -pass env:KLUCZ
KLUCZ="$SERVICE_KEY" openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 \
    -in "$W/kopia-$G.tar.gz.enc" -out "$W/test.tar.gz" -pass env:KLUCZ
cmp "$W/kopia.tar.gz" "$W/test.tar.gz"
ls -la "$W/kopia-$G.tar.gz.enc"
bash tools/kopia_do_repo.sh "$W/kopia-$G.tar.gz.enc" godzinowe 30 200 720
rm -rf "$W"
echo "Kopia $G gotowa."
