# scripts/player.gd
# Joueur : déplacement top-down + signal d'interaction.
# La logique de portage (qui porte quoi) est gérée par game_manager ;
# le joueur se contente de déplacer le flycase porté devant lui.

extends CharacterBody2D
class_name Player

const SPEED := 260.0
# Accélération / décélération (px/s²). move_toward => contrôle précis, pas glissant.
const ACCEL := 2400.0

# Rayon de ramassage (le flycase le plus proche dans ce rayon est attrapé).
@export var grab_radius := 72.0

# Limite de déplacement (clamp à la salle). Fixé par game_manager.
var room_bounds := Rect2(0, 0, 1280, 720)

# Flycase actuellement porté (géré par game_manager).
var carried_flycase = null

# Direction de marche (pour placer le flycase devant le joueur).
var facing := Vector2(0, 1)

# Couleur de l'aperçu de dépôt (vert/rouge/neutre), fixée par game_manager.
var drop_preview_color := Color.TRANSPARENT

# Signal émis quand le joueur appuie sur Espace/E. game_manager décide de l'action.
signal interact

func _ready() -> void:
	queue_redraw()

func _physics_process(delta: float) -> void:
	var v := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if v.length() > 1.0:
		v = v.normalized()
	# Accélération / décélération douce mais précise (pas de glissade).
	velocity = velocity.move_toward(v * SPEED, ACCEL * delta)
	move_and_slide()

	# Mémorise la direction pour placer le flycase devant.
	if v.length() > 0.01:
		facing = v.normalized()

	# Clamp dans la salle jouable.
	var p := global_position
	p.x = clampf(p.x, room_bounds.position.x, room_bounds.end.x)
	p.y = clampf(p.y, room_bounds.position.y, room_bounds.end.y)
	global_position = p

	# Le flycase porté suit, devant le joueur.
	if carried_flycase != null:
		carried_flycase.global_position = global_position + facing * 46.0

	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		emit_signal("interact")

# Dessin : corps du joueur + aperçu de dépôt + portée de ramassage.
func _draw() -> void:
	# Aperçu de dépôt (ghost) devant le joueur quand on porte un flycase.
	if carried_flycase != null and drop_preview_color.a > 0.0:
		var gp := facing * 46.0
		var sz: Vector2 = carried_flycase.flycase_size
		var gr := Rect2(gp - sz * 0.5, sz)
		draw_rect(gr, Color(drop_preview_color.r, drop_preview_color.g, drop_preview_color.b, 0.28), true)
		draw_rect(gr, drop_preview_color, false, 2.0)

	# Léger disque de portée de ramassage quand on ne porte rien.
	if carried_flycase == null:
		draw_circle(Vector2.ZERO, grab_radius, Color(1, 1, 1, 0.05), true)

	# Corps du joueur.
	draw_circle(Vector2.ZERO, 20.0, Color(0.20, 0.30, 0.55))
	draw_circle(Vector2.ZERO, 20.0, Color(1, 1, 1, 0.85), false, 2.0)
	# Repère directionnel.
	var tip := facing * 26.0
	draw_line(Vector2.ZERO, tip, Color(1, 1, 1, 0.9), 2.0)