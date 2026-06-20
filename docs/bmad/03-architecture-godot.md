# 03 — Architecture Godot

## Vue d'ensemble
Top-down 2D, scène unique `Main.tscn` qui orchestre le niveau. Les entités réutilisables (Player, Flycase, DeliveryZone) sont des scènes dédiées instanciées par le `game_manager` à partir des données de niveau.

## Structure de fichiers
```
/project.godot
/scenes/Main.tscn         # racine : Node2D + game_manager + ui_manager
/scenes/Player.tscn        # CharacterBody2D + grab Area2D
/scenes/Flycase.tscn       # Area2D + CollisionShape2D (dessin via _draw)
/scenes/DeliveryZone.tscn  # Area2D + CollisionShape2D (dessin via _draw)
/scripts/player.gd         # déplacement + attraper/lâcher
/scripts/flycase.gd        # type, état porté, suivi joueur, livré
/scripts/delivery_zone.gd  # type attendu, état rempli, détection d'overlap
/scripts/game_manager.gd  # build du niveau, timer, score, victoire/défaite, reset
/scripts/ui_manager.gd    # HUD : timer, score, tâches, messages de fin
/data/level_01.gd          # description du niveau (dictionnaire statique)
```

## Flux de responsabilité
```
Main.tscn (Node2D)
 └─ game_manager.gd   ← lit data/level_01.gd, instancie Player/Flycase/DeliveryZone
     ├─ Player        ← émet signal "interact_requested" → game_manager gère le portage
     ├─ Flycase[]     ← signal "dropped_at(pos)" → game_manager vérifie la livraison
     ├─ DeliveryZone[]← signal area_entered → check type, marque rempli
     └─ ui_manager    ← signaux update_timer / update_score / show_end
```

## Signaux (contrats entre nœuds)
- `Player.interacted(flycase_or_null)` : le joueur appuie sur Espace/E. Si portait déjà → lâcher ; sinon → tente de ramasser le flycase le plus proche dans la portée.
- `Flycase.delivered(zone)` : notifie game_manager qu'un flycase a été déposé dans une zone.
- `GameManager.state_changed(state)` : enum `PREP / WIN / LOSE` → ui_manager.
- `GameManager.hud_updated(timer, score, done, total, errors)` : rafraîchit le HUD.

## Points d'extension (prévu plus tard, non implémenté)
- Plus de niveaux : ajouter `data/level_02.gd`, game_manager prend un level en paramètre.
- Coop : plusieurs instances de Player, gestion de qui porte quoi.
- Son : hooks dans game_manager sur les événements (pickup, deliver, error, win, lose).
- Poussée physique : remplacer le snap par un RigidBody2D appliquant une force.

## Choix techniques
- Dessin sans assets : `_draw()` sur les Area2D/CharacterBody2D (Node2D-based) pour tracer carrés/cercles colorés.
- Collision : shapes simples (RectangleShape2D / CircleShape2D).
- Timer : `Timer` node Godot + signal `timeout` décrémenté par game_manager, ou variable `time_left` décrémentée dans `_process`. On utilise une variable `time_left` gérée dans `_process` pour rester simple et lisible.