# scripts/flycase.gd
# Flycase : un volant de matériel typé. Peut être ramassé, porté puis livré.
# Détection de livraison faite par game_manager (maths de rectangle, robuste).
# L'Area2D + CollisionShape2D sont conservés pour une future physique de poussée.

extends Area2D
class_name Flycase

@export var case_type := "batterie"
@export var flycase_size := Vector2(44, 44)

# Apparence, fixée par game_manager d'après data/level_01.gd::TYPES.
var color := Color.WHITE
var label := "?"

var carried := false
var delivered := false
# Flycase le plus proche à portée du joueur (feedback de proximité).
var highlighted := false
# Priorité "câble manquant" (stress event) : anneau orange pulsant temporaire.
var stress_priority := false

var _font: Font = null

func _ready() -> void:
	# Duplique la shape pour ne pas muter une ressource partagée entre instances.
	var cs := get_node("CollisionShape2D") as CollisionShape2D
	if cs and cs.shape:
		cs.shape = cs.shape.duplicate()
		cs.shape.size = flycase_size
	# Récupère la police par défaut du thème (ThemeDB.get_default_font n'existe pas en 4.7).
	var c := Control.new()
	_font = c.get_theme_default_font()
	c.free()
	add_to_group("flycases")
	queue_redraw()

func _process(_delta: float) -> void:
	# Le halo pulsant nécessite un redraw continu quand le flycase est mis en évidence ou prioritaire.
	if (highlighted or stress_priority) and not delivered and not carried:
		queue_redraw()

func set_carried(value: bool) -> void:
	carried = value
	queue_redraw()

func set_highlight(value: bool) -> void:
	if highlighted == value:
		return
	highlighted = value
	queue_redraw()

func set_stress_priority(value: bool) -> void:
	if stress_priority == value:
		return
	stress_priority = value
	queue_redraw()

func set_delivered(zone) -> void:
	carried = false
	delivered = true
	# Figé au centre de la zone de livraison.
	if zone:
		global_position = zone.global_position
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(-flycase_size * 0.5, flycase_size)

	# Halo de proximité : anneau pulsant blanc autour du flycase le plus proche.
	if highlighted and not delivered and not carried:
		var t := Time.get_ticks_msec() * 0.006
		var pulse := 0.5 + 0.5 * sin(t)
		var halo_a := 0.18 + pulse * 0.18
		var halo := Rect2(-(flycase_size + Vector2(10, 10)) * 0.5, flycase_size + Vector2(10, 10))
		draw_rect(halo, Color(1, 1, 1, halo_a), true)
		draw_rect(halo, Color(1, 1, 1, 0.9), false, 2.0)

	# Priorité "câble manquant" : anneau orange pulsant (plus large que le halo).
	if stress_priority and not delivered and not carried:
		var tp := Time.get_ticks_msec() * 0.008
		var pp := 0.5 + 0.5 * sin(tp)
		var pa := 0.25 + pp * 0.3
		var pr := flycase_size + Vector2(16, 16)
		draw_rect(Rect2(-pr * 0.5, pr), Color(1.0, 0.55, 0.15, pa), true)
		draw_rect(Rect2(-pr * 0.5, pr), Color(1.0, 0.6, 0.2), false, 2.0)

	# Léger glow quand porté : on comprend qu'on transporte cet objet.
	if carried:
		var glow := Rect2(-(flycase_size + Vector2(12, 12)) * 0.5, flycase_size + Vector2(12, 12))
		draw_rect(glow, Color(1, 1, 1, 0.14), true)

	# Fond coloré ; si livré on rend la couleur un peu plus vive/pleine.
	var fill := color
	if delivered:
		fill = color.lightened(0.15)
	if carried:
		fill = color.darkened(0.1)
	draw_rect(rect, fill, true)
	# Bordure : blanc si porté ou mis en évidence, vert si livré, sinon trait foncé.
	var border := Color(0.05, 0.05, 0.05)
	if carried:
		border = Color(1, 1, 1)
	elif delivered:
		border = Color(0.2, 0.9, 0.2)
	elif highlighted:
		border = Color(1, 1, 1)
	draw_rect(rect, border, false, 3.0)

	# Lettre du type au centre (police par défaut du thème).
	if _font:
		var s := label
		var ts := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
		draw_string(_font, Vector2(-ts.x * 0.5, ts.y * 0.35), s,
				HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(0.05, 0.05, 0.05))