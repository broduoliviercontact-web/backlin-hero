# 02 — Boucle de Gameplay (MVP)

## Boucle principale
1. Le joueur apparaît derrière le camion.
2. Plusieurs flycases sont disponibles près du camion / en backstage.
3. Chaque flycase correspond à un type de matériel :
   - batterie
   - basse
   - guitare
   - clavier
   - ampli
   - câbles
4. Le joueur s'approche d'un flycase et appuie sur **Espace/E** pour l'attraper / pousser / transporter.
5. Des zones de destination typées sont placées sur le plateau de scène.
6. Quand le joueur dépose un flycase dans la zone de son type, la tâche est validée (flycase figé, zone marquée remplie).
7. S'il le dépose ailleurs → erreur (comptée dans le score).
8. Un timer décompte le temps avant le concert.
9. Score calculé à partir de :
   - tâches complétées (points par tâche),
   - temps restant (bonus),
   - erreurs de placement (malus).
10. Toutes les tâches validées → affichage **"Plateau prêt"** (victoire).
11. Timer à zéro avant la fin → affichage **"Concert en tard"** (défaite).

## Diagramme d'état (texte)
```
EN_PREPARATION
  ├─ toutes les tâches validées ─→ VICTOIRE ("Plateau prêt")
  └─ timer == 0                  ─→ DEFAITE ("Concert en retard")
R (reset) ─→ retour EN_PREPARATION
```

## Interactions détaillées
- **Attraper** : joueur à portée d'un flycase + Espace/E → flycase passe en mode "porté" (suit la position du joueur avec un offset devant lui).
- **Lâcher** : Espace/E en portant → on dépose. Si overlap avec une zone du bon type → succès. Sinon → erreur. Le flycase redevient libre et ramassable.
- **Flycase livré** : devient figé (non ramassable), zone marquée remplie.

## Limites MVP volontaires
- Pas de poussée physique réaliste : le portage est un "snap" devant le joueur.
- Pas de collisions entre flycases.
- Une seule instance de flycase porté à la fois.