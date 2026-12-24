#!/usr/bin/env bash
# Front-running sur Anvil : les transactions attendent dans la file, le plus payant passe en premier
set -euo pipefail

RPC=http://127.0.0.1:8546
# Cles PUBLIQUES de test d'Anvil
ORGANIZER=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
ALICE=0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d
BOB=0x5de4111afa1a4b94908f83103eb1f1706367c2e68ca870fc3fb9a804cdab365a

anvil --silent --port 8546 &
ANVIL_PID=$!
trap 'kill $ANVIL_PID' EXIT
sleep 3

PUZZLE=$(forge create src/vulnerable/VulnerablePuzzle.sol:VulnerablePuzzle \
  --rpc-url $RPC --private-key $ORGANIZER --broadcast --value 5ether \
  --constructor-args "$(cast keccak ethershield)" | grep "Deployed to" | awk '{print $3}' | tr -d '\r')
echo "Contrat : $PUZZLE"

# On arrete le minage automatique pour creer une file d'attente
cast rpc --rpc-url $RPC evm_setAutomine false > /dev/null

# Alice envoie en premier, avec de petits frais
TX_ALICE=$(cast send "$PUZZLE" "solve(string)" ethershield --rpc-url $RPC --private-key $ALICE \
  --gas-limit 100000 --gas-price 10gwei --priority-gas-price 1gwei --async | tr -d '\r')
# Bob envoie en second, avec de gros frais
TX_BOB=$(cast send "$PUZZLE" "solve(string)" ethershield --rpc-url $RPC --private-key $BOB \
  --gas-limit 100000 --gas-price 50gwei --priority-gas-price 40gwei --async | tr -d '\r')

cast rpc --rpc-url $RPC evm_mine > /dev/null

echo "Bob   : position $(cast receipt "$TX_BOB" transactionIndex --rpc-url $RPC), statut $(cast receipt "$TX_BOB" status --rpc-url $RPC)"
echo "Alice : position $(cast receipt "$TX_ALICE" transactionIndex --rpc-url $RPC), statut $(cast receipt "$TX_ALICE" status --rpc-url $RPC)"
echo "Fonds restants : $(cast balance "$PUZZLE" --rpc-url $RPC)"