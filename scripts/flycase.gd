# scripts/flycase.gd
# Flycase : volant de matériel typé.
# Cycle : WAITING -> CARRIED -> PLACED_CORRECTLY -> INSTALLING -> INSTALLED.
# Déposer dans la bonne zone ne valide plus la tâche : il faut ensuite installer
# le matériel en restant proche et en maintenant E/Espace (jauge de progression).

extends Area2D
class_name Flycase

enum FlycaseState { WAITING, CARRIED, PLACED_CORRECTLY, INSTALLING, INSTALLED }

@export var case_type := "batterie"
@export var flycase_size := Vector2(44, 44)

# Apparence, fixée par game_manager d'après data/level_01.gd::TYPES.
var color := Color.WHITE
var label := "?"

# État courant (source de vérité).
var fstate: FlycaseState = FlycaseState.WAITING
# Zone où le flycase a été placé (non null à partir de PLACED_CORRECTLY).
var zone = null
# Progression d'installation 0..1.
var install_progress := 0.0
const INSTALL_DURATION := 2.0  # secondes pour installer le matériel

# Flags de feedback (indépendants de l'état).
var highlighted := false
var stress_priority := false

var _font: Font = null

# Compatibilité en lecture : carried / delivered déduits de l'état (sprints 01-03).
var carried: bool:
	get:
		return fstate == FlycaseState.CARRIED
var delivered: bool:
	get:
		return fstate == FlycaseState.INSTALLED

func _ready() -> void:
	var cs := get_node("CollisionShape2D") as CollisionShape2D
	if cs and cs.shape:
		cs.shape = cs.shape.duplicate()
		cs.shape.size = flycase_size
	var c := Control.new()
	_font = c.get_theme_default_font()
	c.free()
	add_to_group("flycases")
	queue_redraw()

func _process(_delta: float) -> void:
	# Redraw continu pour les halos pulsants (proximité ou priorité câble) sur les flycases non installés/non portés.
	if (highlighted or stress_priority) and fstate != FlycaseState.INSTALLED and fstate != FlycaseState.CARRIED:
		queue_redraw()

func is_grabbable() -> bool:
	return fstate == FlycaseState.WAITING

func is_installable() -> bool:
	return fstate == FlycaseState.PLACED_CORRECTLY or fstate == FlycaseState.INSTALLING

func set_carried(value: bool) -> void:
	fstate = FlycaseState.CARRIED if value else FlycaseState.WAITING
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

# Déposé dans la bonne zone : passe "à installer" (la tâche n'est PAS validée).
func set_placed(z) -> void:
	zone = z
	fstate = FlycaseState.PLACED_CORRECTLY
	install_progress = 0.0
	if z:
		global_position = z.global_position
	queue_redraw()

# Pilote l'installation. active = joueur proche + maintient E/Espace.
func update_install(active: bool, delta: float, gm) -> void:
	if fstate == FlycaseState.INSTALLED or fstate == FlycaseState.WAITING or fstate == FlycaseState.CARRIED:
		return
	if active:
		fstate = FlycaseState.INSTALLING
		install_progress = min(1.0, install_progress + delta / INSTALL_DURATION)
		if install_progress >= 1.0:
			fstate = FlycaseState.INSTALLED
			if gm != null:
				gm.on_installed(self)
	elif fstate == FlycaseState.INSTALLING:
		# Pause : on relâche ou on s'éloigne -> la jauge gèle (pas de remontée, option la plus stable).
		fstate = FlycaseState.PLACED_CORRECTLY
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(-flycase_size * 0.5, flycase_size)

	# Priorité "câble manquant" : anneau orange pulsant (placé ou en attente, pas installé).
	if stress_priority and fstate != FlycaseState.INSTALLED and fstate != FlycaseState.CARRIED:
		var tp := Time.get_ticks_msec() * 0.008
		var pp := 0.5 + 0.5 * sin(tp)
		var pa := 0.25 + pp * 0.3
		var pr := flycase_size + Vector2(16, 16)
		draw_rect(Rect2(-pr * 0.5, pr), Color(1.0, 0.55, 0.15, pa), true)
		draw_rect(Rect2(-pr * 0.5, pr), Color(1.0, 0.6, 0.2), false, 2.0)

	# Halo de proximité : anneau pulsant blanc (flycase attrapable le plus proche).
	if highlighted and fstate == FlycaseState.WAITING:
		var t := Time.get_ticks_msec() * 0.006
		var pulse := 0.5 + 0.5 * sin(t)
		var halo_a := 0.18 + pulse * 0.18
		var halo := Rect2(-(flycase_size + Vector2(10, 10)) * 0.5, flycase_size + Vector2(10, 10))
		draw_rect(halo, Color(1, 1, 1, halo_a), true)
		draw_rect(halo, Color(1, 1, 1, 0.9), false, 2.0)

	# État "à installer" / "installation" : anneau bleu + jauge au-dessus + label.
	if fstate == FlycaseState.PLACED_CORRECTLY or fstate == FlycaseState.INSTALLING:
		var glow := Rect2(-(flycase_size + Vector2(14, 14)) * 0.5, flycase_size + Vector2(14, 14))
		draw_rect(glow, Color(0.3, 0.6, 1.0, 0.22), true)
		draw_rect(glow, Color(0.4, 0.7, 1.0), false, 2.0)
		# Jauge de progression au-dessus du flycase.
		var bw := flycase_size.x + 10.0
		var bx := -bw * 0.5
		var by := -flycase_size.y * 0.5 - 16.0
		draw_rect(Rect2(bx, by, bw, 6.0), Color(0.1, 0.1, 0.15), true)
		draw_rect(Rect2(bx, by, bw * install_progress, 6.0), Color(0.4, 0.85, 1.0), true)
		if _font:
			var msg := "À INSTALLER" if fstate == FlycaseState.PLACED_CORRECTLY else "INSTALLATION…"
			var ts := _font.get_string_size(msg, HORIZONTAL_ALIGNMENT_CENTER, -1, 11)
			draw_string(_font, Vector2(-ts.x * 0.5, by - 4.0), msg,
					HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(0.5, 0.8, 1.0))

	# Léger glow quand porté : on comprend qu'on transporte cet objet.
	if carried:
		var glow := Rect2(-(flycase_size + Vector2(12, 12)) * 0.5, flycase_size + Vector2(12, 12))
		draw_rect(glow, Color(1, 1, 1, 0.14), true)

	# Fond coloré ; si installé on rend la couleur un peu plus vive.
	var fill := color
	if delivered:
		fill = color.lightened(0.15)
	elif carried:
		fill = color.darkened(0.1)
	draw_rect(rect, fill, true)
	# Bordure selon l'état.
	var border := Color(0.05, 0.05, 0.05)
	if carried:
		border = Color(1, 1, 1)
	elif delivered:
		border = Color(0.2, 0.9, 0.2)
	elif fstate == FlycaseState.PLACED_CORRECTLY or fstate == FlycaseState.INSTALLING:
		border = Color(0.4, 0.75, 1.0)
	elif highlighted:
		border = Color(1, 1, 1)
	draw_rect(rect, border, false, 3.0)

	# Lettre du type au centre.
	if _font:
		var s := label
		var ts := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
		draw_string(_font, Vector2(-ts.x * 0.5, ts.y * 0.35), s,
				HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(0.05, 0.05, 0.05))