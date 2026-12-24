# Rapport d'audit : Front-running / MEV

## Description
`VulnerablePuzzle.solve` reçoit la réponse en clair. Elle est visible tant que la transaction attend.

## Sévérité
Élevée : toute la récompense peut être volée.

## Cause racine
La récompense dépend uniquement de l'ordre des transactions.

## Impact
Un attaquant copie la réponse, paie plus de frais et passe avant la victime.

## Preuve
- `test_FrontRunningStealsReward` (ordre simulé)
- `script/frontrunning-anvil.sh` : Bob envoie après Alice mais passe en position 0 ; la transaction d'Alice échoue.

## Correctif (`FixedPuzzle`)
Commit-reveal : empreinte liée à l'adresse et à un sel, puis révélation après la fermeture des inscriptions.

## Validation
4 tests Forge : attaque reproduite, vol bloqué, révélation anticipée refusée, fuzzing sur `closeCommits`.
La démo Anvil montre l'attaque sur le contrat vulnérable uniquement.

## Limites résiduelles
- L'organisateur doit appeler `closeCommits` (rôle de confiance).
- Les fonds restent bloqués si personne ne trouve la réponse.
- Une réponse facile à deviner peut être inscrite par n'importe qui avant la fermeture.
- Une réponse ou un sel divulgué avant la fermeture annule la protection.

## Analyse Slither
Slither ne détecte pas le front-running. Sur `FixedPuzzle`, la seule alerte est `low-level-calls`
(information : le retour est vérifié).
