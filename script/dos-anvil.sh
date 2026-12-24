#!/usr/bin/env bash
# Denial of Service sur Anvil
set -euo pipefail

RPC=http://127.0.0.1:8547
# Cles PUBLIQUES de test d'Anvil
DEPLOYER=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
ALICE=0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d
BOB=0x5de4111afa1a4b94908f83103eb1f1706367c2e68ca870fc3fb9a804cdab365a
ALICE_ADDR=0x70997970C51812dc3A010C7d01b50e0d17dc79C8

anvil --silent --port 8547 &
ANVIL_PID=$!
trap 'kill $ANVIL_PID' EXIT
sleep 3

deploy() {
  forge create "$1" --rpc-url $RPC --private-key "$2" --broadcast | grep "Deployed to" | awk '{print $3}' | tr -d '\r'
}

attaque() {
  cast send "$1" "bid()" --value 1ether --rpc-url $RPC --private-key $ALICE > /dev/null
  cast send "$ATTACKER" "attack(address)" "$1" --value 2ether --rpc-url $RPC --private-key $BOB > /dev/null
}

ATTACKER=$(deploy src/vulnerable/DosAttacker.sol:DosAttacker $BOB)
VULNERABLE=$(deploy src/vulnerable/VulnerableAuction.sol:VulnerableAuction $DEPLOYER)
FIXED=$(deploy src/fixed/FixedAuction.sol:FixedAuction $DEPLOYER)

attaque "$VULNERABLE"
# On simule l'enchere d'Alice et on lit la reponse du contrat
RESULT=$(cast call "$VULNERABLE" "bid()" --value 3ether --from $ALICE_ADDR --rpc-url $RPC 2>&1 || true)
if ! echo "$RESULT" | grep -q "Refund failed"; then
  echo "VULNERABLE : resultat inattendu -> $RESULT"
  exit 1
fi
echo "VULNERABLE : enchere d'Alice refusee -> Refund failed"

attaque "$FIXED"
cast send "$FIXED" "bid()" --value 3ether --rpc-url $RPC --private-key $ALICE > /dev/null
echo "FIXED : meilleur encherisseur = $(cast call "$FIXED" "highestBidder()(address)" --rpc-url $RPC)"
echo "FIXED : adresse d'Alice        = $ALICE_ADDR"