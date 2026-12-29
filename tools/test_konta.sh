#!/usr/bin/env bash
# BZ1: test kont z atrapa serwera (bez prawdziwej bazy).
set -euo pipefail
G="${GODOT_BIN:-/home/claude/tools/Godot_v4.7.2-stable_linux.x86_64}"
PORT=$((20000 + RANDOM % 20000))
python3 -I tests/konta_mock.py "$PORT" &
MOCK=$!
trap 'kill $MOCK 2>/dev/null' EXIT
sleep 1
KONTA_PORT=$PORT KURY_BEZ_SERWERA=1 timeout 120 "$G" --headless --path . res://tests/konta_test.tscn 2>&1 | grep -E "BLAD|TESTY KONT|SCRIPT ERROR|Parse"
