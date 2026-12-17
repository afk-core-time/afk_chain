#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

if [ ! -f "./target/release/afk_chain" ]; then
  echo "Kompiliere AFK-Node im Release-Modus..."
  cargo build --release
fi

PORT="${1:-9000}"
echo "Starte AFK-Node auf Port $PORT (DNS-Seed Auto-Connect aktiv)..."
./target/release/afk_chain "$PORT"
