# scripts/delivery_zone.gd
# Zone de livraison typée sur le plateau de scène.
# `filled` = occupée (flycase posé, installé ou non) ; `installed` = matériel installé (état final).
# Seul `installed` valide le poste (croix verte). `filled` sans `installed` affiche un cadre bleu "à installer".

extends Area2D
class_name DeliveryZone

@export var zone_type := "batterie"
@export var zone_size := Vector2(140, 100)

# Apparence, fixée par game_manager.
var color := Color.WHITE
var filled := false       # occupée (flycase posé)
var installed := false    # matériel installé (validé)

# Flash bref (vert = installé, orange = régisseur déplace, rouge = mauvaise zone).
var flash_color := Color.TRANSPARENT
var flash_time := 0.0
var flash_duration := 0.0

var _font: Font = null

func _ready() -> void:
	# Duplique la shape (sinon toutes les zones partagent la même ressource).
	var cs := get_node("CollisionShape2D") as CollisionShape2D
	if cs and cs.shape:
		cs.shape = cs.shape.duplicate()
		cs.shape.size = zone_size
	var c := Control.new()
	_font = c.get_theme_default_font()
	c.free()
	add_to_group("delivery_zones")
	queue_redraw()

func _process(delta: float) -> void:
	if flash_time > 0.0:
		flash_time = max(0.0, flash_time - delta)
		queue_redraw()

func set_filled(_f) -> void:
	filled = true
	queue_redraw()

func set_installed() -> void:
	installed = true
	filled = true
	queue_redraw()

func flash(c: Color, duration: float = 0.45) -> void:
	flash_color = c
	flash_time = duration
	flash_duration = duration
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(-zone_size * 0.5, zone_size)
	# Fond léger + contour de la couleur du type.
	var bg := color.darkened(0.55)
	bg.a = 0.35
	draw_rect(rect, bg, true)
	draw_rect(rect, color, false, 3.0)
	if installed:
		# Croix verte : poste validé.
		draw_rect(rect, Color(0.2, 0.9, 0.2), false, 6.0)
	elif filled:
		# Flycase posé mais pas encore installé : cadre bleu "à installer".
		draw_rect(rect, Color(0.4, 0.75, 1.0), false, 5.0)
	# Flash bref (succès / erreur / régisseur).
	if flash_time > 0.0 and flash_duration > 0.0:
		var a := (flash_time / flash_duration) * 0.55
		draw_rect(rect, Color(flash_color.r, flash_color.g, flash_color.b, a), true)
	# Label du type attendu.
	if _font:
		var s := zone_type.substr(0, 3).to_upper()
		var ts := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, 16)
		draw_string(_font, Vector2(-ts.x * 0.5, ts.y * 0.35 - zone_size.y * 0.25), s,
				HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(1, 1, 1, 0.9))