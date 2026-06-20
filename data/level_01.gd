# data/level_01.gd
# Description statique du niveau 1 (Zénith fictif).
# game_manager lit LEVEL pour construire la salle.
# Pas de class_name pour éviter les soucis d'ordre d'import ; on y accède via load().

const TYPES = {
	"batterie": {"color": Color(0.90, 0.25, 0.25), "label": "BAT"},
	"basse":    {"color": Color(0.95, 0.55, 0.15), "label": "BAS"},
	"guitare":  {"color": Color(0.30, 0.80, 0.35), "label": "GUI"},
	"clavier":  {"color": Color(0.25, 0.50, 0.95), "label": "CLA"},
	"ampli":    {"color": Color(0.60, 0.30, 0.85), "label": "AMP"},
	"cables":   {"color": Color(0.95, 0.90, 0.20), "label": "CAB"},
}

# Liste des types dans l'ordre (utilisé pour le HUD / légende).
const TYPE_ORDER = ["batterie", "basse", "guitare", "clavier", "ampli", "cables"]

const LEVEL = {
	# Durée avant le concert (secondes)
	"time_limit": 120.0,

	# Limite de déplacement du joueur (Rect2 de la salle jouable)
	"room_bounds": Rect2(16, 64, 1248, 640),

	# Apparition du joueur (derrière le camion, en bas)
	"player_start": Vector2(640, 660),

	# Décor (rectangles en coordonnées écran) — dessiné par game_manager
	"decor": {
		"audience":  Rect2(0,   0,   1280, 70),
		"stage":     Rect2(0,   70,  1280, 230),
		"backstage": Rect2(0,   300, 1280, 210),
		"truck":     Rect2(0,   510, 1280, 210),
	},

	# Zones de livraison sur le plateau (une par type)
	"zones": [
		{"type": "batterie", "pos": Vector2(140, 190), "size": Vector2(140, 100)},
		{"type": "basse",    "pos": Vector2(330, 190), "size": Vector2(140, 100)},
		{"type": "guitare",  "pos": Vector2(520, 190), "size": Vector2(140, 100)},
		{"type": "clavier",  "pos": Vector2(710, 190), "size": Vector2(140, 100)},
		{"type": "ampli",    "pos": Vector2(900, 190), "size": Vector2(140, 100)},
		{"type": "cables",   "pos": Vector2(1090, 190), "size": Vector2(140, 100)},
	],

	# Flycases à décharger (un par type, disposés devant le camion)
	"flycases": [
		{"type": "batterie", "pos": Vector2(200, 605)},
		{"type": "basse",    "pos": Vector2(360, 605)},
		{"type": "guitare",  "pos": Vector2(520, 605)},
		{"type": "clavier",  "pos": Vector2(680, 605)},
		{"type": "ampli",    "pos": Vector2(840, 605)},
		{"type": "cables",   "pos": Vector2(1000, 605)},
	],
}