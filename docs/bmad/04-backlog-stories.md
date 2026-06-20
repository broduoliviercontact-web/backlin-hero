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


## Note Sprint 02 — Audio Feedback & Sound Hooks (2026-06-20)
- **Portée** : système audio centralisé sans asset externe, sans toucher à la boucle de gameplay ni aux .tscn.
- **Fait** :
  - `scripts/audio_manager.gd` (nouveau) : sons synthétisés en mémoire (AudioStreamWAV mono 16 bits 44.1 kHz), mis en cache au `_ready`, joués via un pool de 6 `AudioStreamPlayer` en round-robin (anti-coupure). API publique : `play_pickup / play_drop_neutral / play_drop_error / play_delivery_success / play_win / play_lose / play_timer_warning / play_reset` + `set_enabled / is_enabled / debug_info`. Appels sûrs (silencieux si désactivé/absent).
  - `game_manager.gd` : instancie `AudioManager` dynamiquement au `_ready` ; appels gardés (`if audio_manager != null`) sur pickup, drop neutre/erreur, livraison, victoire, défaite, reset ; `build_level` préserve l'AudioManager (skip dans le nettoyage) ; timer warning par accumulateur (1 bip/s sous 15 s, 0.5 s sous 5 s, anti-spam).
  - `ui_manager.gd` : petit indicateur debug `Audio: ON/OFF` (haut droite) + `set_audio_on()`.
- **Vérifié en jeu** via `game_eval` : AudioManager présent (8 streams, 6 lecteurs), tous les hooks appelés sans crash ; intégration pickup/succès/erreur/hors-zone/win/lose ; cooldown timer respecté (accum 0.0 après 1 s, 0.3 après 0.3 s) ; AudioManager survit au reset (R). Aucune erreur runtime dans les logs.
- **DoD Sprint 02 atteint** : prototype jouable, aucun asset externe, système audio centralisé découplé, hooks sur tous les événements principaux, timer warning sans spam, victoire/défaite avec feedback audio, code propre et extensible.
- **Limites restantes** : sons 100 % procéduraux (synthèse basique, pas de mix avancé ni réverb) ; pas de musique de fond ; un seul bus master ; l'AudioManager est recréé à chaque lancement (pas d'autoload) — suffisant pour le prototype.
