# 01 — PRD (Prototype)

## Périmètre du prototype
Un seul niveau inspiré d'un Zénith, jouable au clavier (ZQSD / flèches). Valider la boucle : décharger le camion → transporter les flycases → les placer dans les bonnes zones → finir avant le timer.

## Fonctionnalités MVP (must)
- Joueur contrôlable en top-down, déplacement fluide.
- 6 types de matériel : batterie, basse, guitare, clavier, ampli, câbles.
- Au moins 5 flycases interactives (au moins une par type majoritaire).
- Interaction : attraper / lâcher un flycase à portée.
- Zones de destination typées sur le plateau.
- Validation : flycase amené dans la zone de son type = tâche validée.
- Détection d'erreur : flycase déposé hors de sa zone ou dans une mauvaise zone.
- Timer avant le concert.
- Score (tâches complétées, temps restant, erreurs).
- État de victoire : "Plateau prêt" (toutes les tâches validées).
- État d'échec : "Concert en retard" (timer à zéro).
- Reset du niveau (R).

## Hors périmètre du prototype
- Multijoueur coop (prévu plus tard, architecture doit le permettre).
- Son / musique.
- Animations, sprites, graphismes finaux.
- Plusieurs niveaux.
- Sauvegarde / progression.
- Caméra dynamique (vue fixe sur la salle).

## Contrôles
- ZQSD ou flèches : déplacement.
- Espace ou E : prendre / lâcher / interagir.
- R : recommencer le niveau.

## Critères d'acceptation du prototype (DoD)
Voir `05-definition-of-done.md`.

## Décors du niveau 1 (Zénith fictif)
- Camion derrière la scène (zone de départ des flycases).
- Zone backstage (entre camion et plateau).
- Plateau de scène (avec zones de placement visibles).
- Public représenté simplement devant la scène (bande colorée).