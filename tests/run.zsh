#!/bin/zsh
set -eu
cd "${0:A:h:h}"
data="${1:-$HOME/Library/Application Support/Steam/steamapps/common/dont_starve/dontstarve_steam.app/Contents/data}"
lua="${LUA:-lua5.1}"
for dlc in 0 1 2 3; do
    if [[ "$dlc" != 0 && ! -f "$data/DLC000$dlc/scripts/recipes.lua" ]]; then
        echo "DLC $dlc missing, skipping"
        continue
    fi
    "$lua" tests/integration.lua "$data" "$dlc"
done
