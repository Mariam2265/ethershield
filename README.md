# EtherShield

Laboratoire pédagogique de sécurité des smart contracts Ethereum : exploitation contrôlée puis correction.

> **Périmètre de sécurité :** réseau local Anvil uniquement (chain ID 31337), comptes publics de test et fonds fictifs. Ne jamais utiliser ces clés ni ces contrats sur un réseau public.

## Vulnérabilités

| Faille | Contrat vulnérable | Contrat corrigé | Correction |
|---|---|---|---|
| Reentrancy | `VulnerableVault` | `FixedVault` | Checks-Effects-Interactions et/ou ReentrancyGuard |
| Access Control | `VulnerableTreasury` | `FixedTreasury` | Rôles OpenZeppelin |
| tx.origin | `VulnerableWallet` | `FixedWallet` | Vérification avec `msg.sender` |
| Signature Replay | `VulnerableSigVault` | `FixedSigVault` | Nonce, expiration, EIP-712 |
| Front-running / MEV | `VulnerablePuzzle` | `FixedPuzzle` | Commit-reveal |
| Denial of Service | `VulnerableAuction` | `FixedAuction` | Pull payment |

## Installation

Prérequis : Git, [Foundry](https://getfoundry.sh), Slither. Sous Windows, utiliser Git Bash.

```bash
git clone --recurse-submodules https://github.com/Mariam2265/ethershield.git
cd ethershield
forge build
```

## Tests

```bash
forge test
forge test --match-contract ReentrancyTest -vv
forge test --match-contract AccessControlTest -vv
forge test --match-contract TxOriginTest -vv
forge test --match-contract SignatureReplayTest -vv
forge test --match-contract FrontRunningTest -vv
forge test --match-contract DenialOfServiceTest -vv
```

Les tests couvrent l'exploitation, la protection après correction et le fuzzing. Des tests d'invariants existent pour Reentrancy, Access Control et tx.origin.

## Analyse statique

```bash
slither .
```

## Démonstration sur Anvil

### 1. Lancer le nœud (terminal 1)

```bash
anvil
```

### 2. Préparer le terminal 2

Comptes publics d'Anvil : compte 0 = victime/administrateur, compte 1 = attaquant.

```bash
export RPC=http://127.0.0.1:8545
export KEY0=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
export KEY1=0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d
export ATTACKER=0x70997970C51812dc3A010C7d01b50e0d17dc79C8
```

Après chaque déploiement, remplacer les `<...>` par les adresses affichées dans `== Logs ==`.

### 3. Reentrancy

```bash
forge script script/DeployReentrancy.s.sol --rpc-url $RPC --broadcast

export VULN=<VulnerableVault>
export ATK_VULN=<Attacker vulnerable>
export FIXED=<FixedVault>
export ATK_FIXED=<Attacker fixed>

# Attaque : le vault passe de 5 ETH à 0
cast call $VULN "totalFunds()(uint256)" --rpc-url $RPC
cast send $ATK_VULN "attack()" --value 1ether --private-key $KEY1 --rpc-url $RPC
cast call $VULN "totalFunds()(uint256)" --rpc-url $RPC
cast call $ATK_VULN "stolen()(uint256)" --rpc-url $RPC

# Corrigé : "Transfer failed", le vault garde 5 ETH
cast send $ATK_FIXED "attack()" --value 1ether --private-key $KEY1 --rpc-url $RPC
cast call $FIXED "totalFunds()(uint256)" --rpc-url $RPC
```

### 4. Access Control

```bash
forge script script/DeployAccessControl.s.sol --rpc-url $RPC --broadcast

export VT=<VulnerableTreasury>
export FT=<FixedTreasury>

# Attaque : l'attaquant devient owner et vide la trésorerie
cast send $VT "setOwner(address)" $ATTACKER --private-key $KEY1 --rpc-url $RPC
cast call $VT "owner()(address)" --rpc-url $RPC
cast send $VT "withdrawAll()" --private-key $KEY1 --rpc-url $RPC
cast balance $VT --ether --rpc-url $RPC

# Corrigé : AccessControlUnauthorizedAccount, solde 5 ETH
cast send $FT "setFee(uint256)" 100 --private-key $KEY1 --rpc-url $RPC
cast send $FT "withdrawAll()" --private-key $KEY1 --rpc-url $RPC
cast balance $FT --ether --rpc-url $RPC
```

### 5. tx.origin

```bash
forge script script/DeployTxOrigin.s.sol --rpc-url $RPC --broadcast

export WV=<VulnerableWallet>
export PV=<Phishing vulnerable>
export WF=<FixedWallet>
export PF=<Phishing fixed>

# Attaque : la victime appelle le contrat piégé, son wallet est vidé
cast send $PV "claimAirdrop()" --private-key $KEY0 --rpc-url $RPC
cast balance $WV --ether --rpc-url $RPC

# Corrigé : "Not owner", solde 5 ETH
cast send $PF "claimAirdrop()" --private-key $KEY0 --rpc-url $RPC
cast balance $WF --ether --rpc-url $RPC
```

### 6. Signature Replay

```bash
# Attaque (5 retraits avec une signature) puis replay bloqué sur le contrat corrigé
forge script script/SignatureReplay.s.sol --rpc-url $RPC --broadcast
```

### 7. Front-running / MEV

Le script démarre son propre Anvil (port 8546) et montre l'attaque sur le contrat vulnérable. La protection est vérifiée par les tests.

```bash
bash script/frontrunning-anvil.sh
```

### 8. Denial of Service

Le script démarre son propre Anvil (port 8547).

```bash
bash script/dos-anvil.sh
```

## Démonstration automatique des failles 4 à 6

Arrêter d'abord tout Anvil sur le port 8545. `demo.sh` lance tous les tests puis les trois démonstrations.

```bash
bash demo.sh
```

Pour repartir de zéro, arrêter Anvil (Ctrl+C), le relancer et redéployer.
