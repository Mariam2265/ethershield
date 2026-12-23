# Rapport d'audit : Signature Replay

## Description
`VulnerableSigVault.withdrawWithSig` vérifie une signature portant uniquement sur `(to, amount)`.
Le contrat n'enregistre pas qu'elle a déjà été utilisée.

## Sévérité
Élevée : tous les fonds du vault peuvent être retirés.

## Cause racine
Aucun nonce, aucune expiration, aucun identifiant de contrat ou de chaîne dans le message signé.

## Impact
Toute personne possédant la signature peut la rejouer. Le destinataire `to` reçoit
`amount` à chaque fois, jusqu'à épuisement des fonds.

## Preuve
`test_ReplayDrainsVulnerableVault` : une signature de 1 ETH, 5 retraits réussis,
le vault passe de 5 ETH à 0.

## Correctif (`FixedSigVault`)
- Nonce par destinataire, incrémenté avant le paiement
- Deadline
- Séparation de domaine EIP-712 (chainId et adresse du contrat)
- `ECDSA.recover` d'OpenZeppelin

## Validation
6 tests Forge réussis : attaque reproduite, replay bloqué, signature expirée,
autre contrat, autre chaîne, fuzzing du montant.

## Analyse Slither
Slither ne détecte pas le replay. Alertes sur `FixedSigVault` :

| Alerte | Classement |
|---|---|
| arbitrary-send-eth | Faux positif : signature du signer exigée |
| timestamp | Risque accepté : faible écart possible |
| low-level-calls | Information : retour vérifié |
| missing-zero-check | Faible : `to` est couvert par la signature |

## Limites résiduelles
- Une seule clé `signer` : si elle fuit, les fonds sont compromis.
- Le signer ne peut pas annuler une signature avant son expiration.