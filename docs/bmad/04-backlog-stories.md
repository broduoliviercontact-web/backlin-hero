# 04 — Backlog (Stories)

Convention : US-MVP = dans le prototype actuel. US-NEXT = recommandé pour la suite.

## US-MVP-01 — Base du projet Godot
**En tant que** dev, **je veux** un projet Godot 4.x propre, **afin de** pouvoir lancer le prototype sans configuration.
- DoD : `project.godot` valide, Main.tscn est la scène de démarrage, le projet s'ouvre sans erreur.

## US-MVP-02 — Joueur contrôlable
**En tant que** joueur, **je veux** déplacer mon personnage au clavier (ZQSD/flèches), **afin de** naviguer dans la salle.
- DoD : déplacement 8 directions fluide, le joueur ne sort pas de la salle.

## US-MVP-03 — Flycases interactives
**En tant que** joueur, **je veux** attraper, porter et lâcher un flycase avec Espace/E, **afin de** déplacer le matériel.
- DoD : au moins 5 flycases ramassables, portage devant le joueur, lâcher à l'appui.

## US-MVP-04 — Zones de livraison typées
**En tant que** joueur, **je veux** des zones de destination typées visibles, **afin de** savoir où déposer chaque matériel.
- DoD : une zone par type (6 types), couleur/label distinctif, état "rempli" visible.

## US-MVP-05 — Validation & erreurs
**En tant que** système, **je veux** valider ou détecter une erreur de placement, **afin de** scorer.
- DoD : déposer dans la bonne zone = tâche validée (flycase figé) ; déposer ailleurs = erreur comptée.

## US-MVP-06 — Timer
**En tant que** joueur, **je veux** un timer décompter le temps avant le concert, **afin de** sentir la pression.
- DoD : timer affiché au HUD, décompte régulier, défaite à 0.

## US-MVP-07 — Score & HUD
**En tant que** joueur, **je veux** voir score / tâches / erreurs / timer, **afin de** suivre ma progression.
- DoD : HUD lisible, màj en temps réel.

## US-MVP-08 — Victoire / Défaite / Reset
**En tant que** joueur, **je veux** un écran de fin et un reset (R), **afin de** rejouer.
- DoD : "Plateau prêt" si tout validé ; "Concert en retard" si timer à 0 ; R relance le niveau.

---

## US-NEXT recommandées (post-prototype)
- **US-NEXT-01** : Coop 2 joueurs (2 instances de Player, partage du portage).
- **US-NEXT-02** : Poussée physique des flycases (RigidBody2D + force, à la Moving Out).
- **US-NEXT-03** : Plusieurs niveaux & sélection de niveau.
- **US-NEXT-04** : Son & musique (pickup, deliver, error, win, lose).
- **US-NEXT-05** : Sortir le matériel de la flycase (2e étape : ouvrir la flycase, placer l'instrument sur le plateau).
- **US-NEXT-06** : Obstacles / collisions dans la salle (poteaux, rampes).
- **US-NEXT-07** : Caméra & vue 2.5D isométrique.
- **US-NEXT-08** : Tutoriel intégré (premier niveau guidé).
- **US-NEXT-09** : Persistance du meilleur score.
- **US-NEXT-10** : Difficulté paramétrable (durée timer, nombre de flycases).

## Note Sprint 01 — Game Feel & Feedback (2026-06-20)
- **Portée** : feedback visuel et ressenti de contrôle, sans toucher à la boucle de gameplay ni aux .tscn.
- **Fait** :
  - `player.gd` : déplacement accélération/décélération (`move_toward`, non glissant), garder ZQSD/WASD/flèches.
  - `flycase.gd` : halo pulsant blanc sur le flycase attrapable le plus proche (`highlighted`), glow quand porté.
  - `player.gd` : aperçu de dépôt (ghost) devant le joueur — vert (bonne zone), rouge (mauvaise zone), neutre (hors zone).
  - `delivery_zone.gd` + `ui_manager.gd` : flash vert/rouge + toast ("Mauvais emplacement !" / "Hors zone").
- **Vérifié en jeu** via MCP `game_eval` : highlight, portage, 3 couleurs d aperçu, succès (tasks_done+1, zone remplie), erreur (errors+1, toast visible "Mauvais emplacement !", flash rouge).
- **DoD Sprint 01 atteint** : le joueur comprend quel flycase attraper, ce qu il porte, où il va déposer, et si ce sera correct ou non.
- **Artefact de test noté** : une première exécution `game_eval` avait renvoyé `errors=0 tasks_done=2` sur le drop erroné — c était un artefact d exécution (ordonnancement de l eval précédent), le code `_resolve_drop` est correct (confirmé par exécution isolée instrumentée : `errors=1 tasks_done=1`, toast affiché).
