#!/bin/sh
export HOME=/config
exec luantiserver \
  --world /config/.minetest/worlds/world \
  --gameid minetest \
  --port 30000
