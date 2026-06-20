# 05 — Definition of Done (Prototype)

Le prototype est considéré comme **terminé** si toutes les cases suivantes sont vraies, vérifiables manuellement dans Godot.

## Lancement
- [ ] On peut lancer la scène principale (Main.tscn) sans erreur.
- [ ] Le projet s'ouvre dans Godot sans erreur d'import.

## Joueur
- [ ] Le joueur peut se déplacer (ZQSD et flèches).
- [ ] Le joueur reste dans les limites de la salle.

## Flycases
- [ ] Le joueur peut interagir avec au moins 5 flycases.
- [ ] Le joueur peut attraper, porter et lâcher un flycase (Espace / E).

## Livraison
- [ ] Les flycases peuvent être amenés aux bonnes zones.
- [ ] Les livraisons correctes sont validées (flycase figé, zone marquée remplie).
- [ ] Les erreurs de placement sont détectées et comptées.

## Système
- [ ] Le timer fonctionne (décompte régulier, affiché).
- [ ] Le score est calculé et affiché (tâches + temps restant − erreurs).
- [ ] Une condition de victoire existe ("Plateau prêt").
- [ ] Une condition d'échec existe ("Concert en retard").
- [ ] Le reset du niveau fonctionne (R).

## Qualité
- [ ] Le code est suffisamment propre et modulaire pour continuer le développement.
- [ ] L'UI est lisible (HUD + écran de fin).
- [ ] Aucun asset externe (uniquement formes simples).

## Tests manuels à effectuer
Voir section livrée à la fin de l'implémentation (résumé dans la réponse).