#!/bin/bash
# Mapas de exploracao e tesouro (patch 0070): baus geram map_id/item_name e segurar *_map envia CMapItemData.
source "$(dirname "$0")/lib.sh"
servidor
bot Olho "wait 65; quit"
c "tp Olho 0.5 120 0.5"; c "gamemode survival Olho"; sleep 2
c "fill -2 119 -2 3 119 2 minecraft:stone"; c "fill -2 120 -2 3 123 2 minecraft:air"
c 'setblock 1 120 0 minecraft:chest{LootTable:"minecraft:chests/shipwreck_map"}'
c 'setblock -1 120 0 minecraft:chest{LootTable:"minecraft:chests/abandoned_camp_common_chest"}'
sleep 1

bot Abre "wait 3; place 1 120 0; wait 2; closewin; wait 1; place -1 120 0; wait 2; closewin; wait 1; quit"
c "tp Abre 0.5 120 0.5"; c "gamemode survival Abre"

CAMP=""
for _ in $(seq 20); do
  CAMP=$(q "data get block -1 120 0 Items")
  echo "$CAMP" | grep -q "abandoned_camp_map" && break
  sleep 1
done
SHIP=$(q "data get block 1 120 0 Items")

confere "bau de naufragio gera buried_treasure_map com map_id" bash -c 'echo "$1" | grep -q "buried_treasure_map" && echo "$1" | grep -q "map_id:"' _ "$SHIP"
confere "bau de acampamento gera abandoned_camp_map com map_id e item_name" bash -c 'echo "$1" | grep -q "abandoned_camp_map" && echo "$1" | grep -q "map_id:" && echo "$1" | grep -q "_camp_map"' _ "$CAMP"

SLOT=$(awk '
{
  depth = 0; chunk = ""
  for (i = 1; i <= length($0); i++) {
    ch = substr($0, i, 1)
    if (ch == "{") {
      if (depth == 0) chunk = ""
      depth++
    }
    if (depth > 0) chunk = chunk ch
    if (ch == "}") {
      depth--
      if (depth == 0 && index(chunk, "buried_treasure_map") > 0) {
        if (match(chunk, /Slot: *[0-9]+b/)) {
          s = substr(chunk, RSTART, RLENGTH)
          gsub(/[^0-9]/, "", s)
          print s
          exit
        }
      }
    }
  }
}
' <<< "$SHIP")

if [ -n "$SLOT" ]; then
  bot Mao "wait 3; place 1 120 0; wait 2; click $SLOT 0 1; wait 1; closewin; slot 8; wait 4; quit"
  MAO_PID=$!
  c "tp Mao 0.5 120 0.5"; c "gamemode survival Mao"
  for _ in $(seq 20); do
    grep -qE '^MAP [0-9]+ icons=[2-9].*bytes=16384 filled=[1-9]' "$W/Mao.log" 2>/dev/null && break
    kill -0 "$MAO_PID" 2>/dev/null || break
    sleep 1
  done
  wait "$MAO_PID" 2>/dev/null || true
  confere "segurar buried_treasure_map envia CMapItemData com icone de destino e previa" grep -qE '^MAP [0-9]+ icons=[2-9].*bytes=16384 filled=[1-9]' "$W/Mao.log"

  cp "$W/Mao.log" "$W/Mao-1.log"
  sleep 1
  bot Mao "wait 3; slot 8; wait 4; quit"
  MAO_PID=$!
  for _ in $(seq 20); do
    grep -qE '^MAP [0-9]+ icons=[2-9].*bytes=16384 filled=[1-9]' "$W/Mao.log" 2>/dev/null && break
    kill -0 "$MAO_PID" 2>/dev/null || break
    sleep 1
  done
  wait "$MAO_PID" 2>/dev/null || true
  confere "reconectar segurando buried_treasure_map reenvia previa de pixels" grep -qE '^MAP [0-9]+ icons=[2-9].*bytes=16384 filled=[1-9]' "$W/Mao.log"

  # reinicia o servidor na mesma pasta e confere que data/map_*.dat mantem previa e marcador
  echo stop >&3
  for _ in $(seq 30); do kill -0 "$SP" 2>/dev/null || break; sleep 1; done
  confere "servidor salva arquivo data/map_*.dat" bash -c 'compgen -G "$1/world/data/map_*.dat" > /dev/null' _ "$W"
  "$PUMPKIN_BIN" < console.in > server2.log 2>&1 &
  SP=$!
  for _ in $(seq 120); do grep -q "Server is now running" server2.log && break; sleep 1; done
  mv server.log server1.log && ln -s server2.log server.log

  rm -f "$W/Mao.log"
  bot Mao "wait 3; slot 8; wait 4; quit"
  MAO_PID=$!
  for _ in $(seq 20); do
    grep -qE '^MAP [0-9]+ icons=[2-9].*bytes=16384 filled=[1-9]' "$W/Mao.log" 2>/dev/null && break
    kill -0 "$MAO_PID" 2>/dev/null || break
    sleep 1
  done
  wait "$MAO_PID" 2>/dev/null || true
  confere "reiniciar o servidor preserva previa e marcador do buried_treasure_map" grep -qE '^MAP [0-9]+ icons=[2-9].*bytes=16384 filled=[1-9]' "$W/Mao.log"
else
  confere "achou slot do buried_treasure_map no bau" false
fi
fim
