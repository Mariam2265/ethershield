# Rapport d'audit : Denial of Service

## Description
`VulnerableAuction.bid` rembourse l'ancien enchérisseur avant d'accepter la nouvelle offre.

## Sévérité
Élevée : l'enchère peut être bloquée définitivement.

## Cause racine
La fonction dépend du succès d'un appel externe vers une adresse non fiable.

## Impact
Un contrat qui refuse les paiements reste meilleur enchérisseur pour toujours.

## Preuve
`test_DosBlocksVulnerableAuction` et `script/dos-anvil.sh` : toute nouvelle offre échoue avec `Refund failed`.

## Correctif (`FixedAuction`)
Pull payment : la somme due est notée dans `pendingReturns`, puis retirée avec `withdraw`.

## Validation
4 tests Forge : blocage reproduit, enchère résistante, double retrait refusé, fuzzing du montant.

## Analyse Slither
Slither ne signale pas le DoS. Il signale `reentrancy-eth` sur `VulnerableAuction`
(état modifié après l'appel externe), corrigé car `FixedAuction.bid` ne fait plus d'appel externe.
Sur `FixedAuction` : `low-level-calls` et `solc-version` (informations).

## Limites résiduelles
- Chacun doit retirer son remboursement lui-même.
- L'enchère n'a pas de date de fin ni de fonction pour toucher l'offre gagnante.