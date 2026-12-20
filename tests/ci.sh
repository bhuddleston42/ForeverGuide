#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
lua5.1 tests/profession-search.lua .
lua5.1 tests/search-arrival.lua .
lua5.1 tests/recipe-search.lua .
lua5.1 tests/card-layout.lua .

lua5.1 tests/routing.lua .
lua5.1 tests/dock-arrows.lua .
lua5.1 tests/native-daylight.lua .

lua5.1 tests/overseas-search.lua .
lua5.1 tests/flight-master.lua .

lua5.1 tests/transport-arrow.lua .
lua5.1 tests/handoff.lua .
lua5.1 tests/quest-npcs.lua .
lua5.1 tests/journey-menu.lua .
