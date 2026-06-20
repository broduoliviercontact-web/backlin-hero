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

## Audio — AudioManager (Sprint 02)
- `scripts/audio_manager.gd` (`class_name AudioManager`, `extends Node`) est instancié dynamiquement par `game_manager.gd` au `_ready` et ajouté comme enfant de `Main` (pas de .tscn à modifier). Arbre runtime :
  ```
  Main (Node2D, game_manager.gd)
  ├── UI (CanvasLayer, ui_manager.gd)
  └── AudioManager (Node, audio_manager.gd)
      └── ASP0..ASP5 (AudioStreamPlayer)  # pool round-robin
  ```
- Sons 100 % procéduraux, sans asset externe : synthèse de PCM 16 bits dans un `PackedByteArray` → `AudioStreamWAV` (mono, 44.1 kHz), mis en cache dans `_streams` au `_ready`. Formes d'onde : `sine / square / triangle / saw` + enveloppe exponentielle (decay). Motifs multi-notes via `_seq`.
- Lecture : pool de 6 `AudioStreamPlayer` en round-robin (`_next`) pour laisser les sons se chevaucher sans coupure ; `set_enabled(false)` coupe tout (mode silencieux sans erreur).
- Découplage gameplay/audio : `game_manager` garde chaque appel (`if audio_manager != null`) → le jeu ne dépend pas de l'audio. `build_level` (reset R) skippe l'AudioManager dans son nettoyage, il persiste entre les parties.
- Pour remplacer par de vrais sons plus tard : assigner un `.wav` chargé dans `_streams[name]` (ou charger un `AudioStream` et le passer via une nouvelle méthode), l'API publique `play_*` ne change pas.


## Stress Events — StressEventManager (Sprint 03)
- `scripts/stress_event_manager.gd` (`class_name StressEventManager`, `extends Node`) est instancié dynamiquement par `game_manager.gd` au `_ready` et lié via `bind_game_manager(self)`. Arbre runtime :
  ```
  Main (Node2D, game_manager.gd)
  ├── UI (CanvasLayer, ui_manager.gd)
  ├── AudioManager (Node, audio_manager.gd)
  └── StressEventManager (Node, stress_event_manager.gd)
  ```
- Découplé : n'agit que pendant `GameManager.State.PREP`. Désactivable via `const STRESS_EVENTS_ENABLED`. `build_level` le skippe dans le nettoyage (persiste entre les parties, comme l'AudioManager) puis appelle `reset()` + `start()` ; `_set_state` appelle `stop()`.
- Timing : accumulateur `elapsed` (s) ; aucun event pendant `FIRST_EVENT_DELAY=10 s` ; ensuite 1 event par fenêtre `[MIN_GAP=20, MAX_GAP=30] s` ; `MAX_EVENTS=3` par partie. `trigger_random_event()` choisit parmi les events éligibles (câble exclu si déjà livré), évite la répétition immédiate.
- 3 événements : régisseur (déplace une zone non remplie, clampée dans `decor.stage`) ; câble manquant (priorité temporaire 15 s sur le flycase câbles + bonus +100 si livré dans la fenêtre) ; manager impatient (−10 s au timer). Feedback réutilise `ui.show_event_message`, `ui.flash`, `zone.flash`, `audio_manager.play_stress_event`.
- Pour ajouter un event : une méthode `_event_xxx()` + une entrée dans le `match` de `trigger_random_event` (et l'ajouter au pool si conditionnel). Aucune autre dépendance.
