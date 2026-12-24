#!/usr/bin/env bash
# Démo finale EtherShield : tests puis attaques sur Anvil
set -euo pipefail

anvil --silent &
ANVIL_PID=$!
trap 'kill $ANVIL_PID' EXIT
sleep 3

echo "=== 1. Tests Forge ==="
forge test -vv

echo "=== 2. Signature Replay sur Anvil ==="
forge script script/SignatureReplay.s.sol --rpc-url http://127.0.0.1:8545 --broadcast
bash script/frontrunning-anvil.sh

bash script/dos-anvil.sh
