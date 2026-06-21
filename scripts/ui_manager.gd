# scripts/ui_manager.gd
# HUD + écran de fin + feedbacks (flash plein écran + toast temporaire).
# Construit ses contrôles en code (pas de .tscn UI lourd).
# Attaché au noeud "UI" (CanvasLayer) enfant de Main.

extends CanvasLayer
class_name UIManager

const LEVEL_SCRIPT = preload("res://data/level_01.gd")

var lbl_tasks: Label
var lbl_timer: Label
var lbl_score: Label
var lbl_errors: Label
var lbl_hint: Label
var lbl_end: Label
var lbl_end_sub: Label
var lbl_toast: Label
var lbl_audio: Label
var lbl_context: Label
var root: Control

# Flash plein écran.
var flash_rect: ColorRect
var flash_time := 0.0
var flash_duration := 0.0
# Toast temporaire (message court).
var toast_time := 0.0
var toast_duration := 0.0

func _ready() -> void:
	# Racine plein écran pour permettre l'ancrage des Labels.
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Flash plein écran (derrière les labels, par-dessus le jeu).
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color.TRANSPARENT
	root.add_child(flash_rect)

	lbl_tasks = _mk_label("Installés : 0/0   Placées : 0", 20)
	lbl_tasks.position = Vector2(16, 12)
	root.add_child(lbl_tasks)

	lbl_timer = _mk_label("Temps : 0.0 s", 20)
	lbl_timer.position = Vector2(16, 38)
	root.add_child(lbl_timer)

	lbl_score = _mk_label("Score : 0", 20)
	lbl_score.position = Vector2(16, 64)
	root.add_child(lbl_score)

	lbl_errors = _mk_label("Erreurs : 0", 20)
	lbl_errors.position = Vector2(16, 90)
	root.add_child(lbl_errors)

	# Légende des types (en haut, sous les compteurs).
	var legend := "Types : "
	var order: Array = LEVEL_SCRIPT.TYPE_ORDER
	for i in range(order.size()):
		legend += String(order[i])
		if i < order.size() - 1:
			legend += "  -  "
	var lbl_legend := _mk_label(legend, 14)
	lbl_legend.position = Vector2(16, 120)
	lbl_legend.add_theme_color_override("font_color", Color(0.75, 0.75, 0.78))
	root.add_child(lbl_legend)

	# Petit indicateur audio (debug temporaire, optionnel, haut à droite).
	lbl_audio = _mk_label("Audio: ON", 13)
	lbl_audio.position = Vector2(1180, 14)
	lbl_audio.size = Vector2(90, 20)
	lbl_audio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_audio.add_theme_color_override("font_color", Color(0.55, 0.8, 0.55))
	root.add_child(lbl_audio)

	# Indice contextuel d'action (ex. "Maintiens E pour installer"), centré, sous le toast.
	lbl_context = Label.new()
	lbl_context.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_context.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_context.position = Vector2(0, 184)
	lbl_context.add_theme_font_size_override("font_size", 18)
	lbl_context.add_theme_color_override("font_color", Color(0.5, 0.85, 1.0))
	lbl_context.text = ""
	lbl_context.hide()
	root.add_child(lbl_context)

	# Toast : message court centré en haut.
	lbl_toast = Label.new()
	lbl_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast.position = Vector2(0, 150)
	lbl_toast.add_theme_font_size_override("font_size", 26)
	lbl_toast.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	lbl_toast.text = ""
	lbl_toast.hide()
	root.add_child(lbl_toast)

	# Indice de contrôles, ancrée en bas.
	lbl_hint = _mk_label("ZQSD / Fleches : bouger   |   Espace / E : attraper-lacher   |   R : reset", 16)
	lbl_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl_hint.position = Vector2(16, -28)
	lbl_hint.add_theme_color_override("font_color", Color(0.8, 0.8, 0.82))
	root.add_child(lbl_hint)

	# Écran de fin, centré.
	lbl_end = Label.new()
	lbl_end.set_anchors_preset(Control.PRESET_CENTER)
	lbl_end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_end.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_end.add_theme_font_size_override("font_size", 56)
	lbl_end.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	root.add_child(lbl_end)

	lbl_end_sub = Label.new()
	lbl_end_sub.set_anchors_preset(Control.PRESET_CENTER)
	lbl_end_sub.position = Vector2(0, 60)
	lbl_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_end_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_end_sub.add_theme_font_size_override("font_size", 22)
	lbl_end_sub.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	root.add_child(lbl_end_sub)

	hide_end()

func _process(delta: float) -> void:
	# Fade du flash plein écran.
	if flash_time > 0.0:
		flash_time = max(0.0, flash_time - delta)
		var a := 0.0
		if flash_duration > 0.0:
			a = (flash_time / flash_duration) * 0.4
		flash_rect.color = Color(flash_rect.color.r, flash_rect.color.g, flash_rect.color.b, a)
		if flash_time == 0.0:
			flash_rect.color = Color.TRANSPARENT
	# Fade / masquage du toast.
	if toast_time > 0.0:
		toast_time = max(0.0, toast_time - delta)
		if toast_time == 0.0 and lbl_toast != null:
			lbl_toast.hide()

# Petit utilitaire pour créer un Label stylé.
func _mk_label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	return l

func set_hud(d: Dictionary) -> void:
	if lbl_tasks == null:
		return
	lbl_tasks.text = "Installés : %d/%d   Placées : %d" % [d["done"], d["total"], d.get("placed", 0)]
	lbl_timer.text = "Temps : %.1f s" % d["time"]
	lbl_score.text = "Score : %d" % d["score"]
	lbl_errors.text = "Erreurs : %d" % d["errors"]

# Indice contextuel d'action (chaîne vide pour masquer).
func set_context_hint(text: String) -> void:
	if lbl_context == null:
		return
	if text.is_empty():
		lbl_context.hide()
	else:
		lbl_context.text = text
		lbl_context.show()

# Flash plein écran d'une couleur donnée, pendant duration (s).
func flash(c: Color, duration: float = 0.25) -> void:
	flash_rect.color = Color(c.r, c.g, c.b, 0.4)
	flash_time = duration
	flash_duration = duration

# Message court en haut de l'écran. color = couleur du texte (or par défaut).
func toast(text: String, duration: float = 1.2, color: Color = Color(1, 0.85, 0.3)) -> void:
	if lbl_toast == null:
		return
	lbl_toast.text = text
	lbl_toast.add_theme_color_override("font_color", color)
	lbl_toast.show()
	toast_time = duration
	toast_duration = duration

# Message d'événement de stress (alias coloré de toast, durée fixe 2 s).
func show_event_message(text: String, color: Color = Color.WHITE) -> void:
	toast(text, 2.0, color)

func show_end(title: String, sub: String) -> void:
	if lbl_end == null:
		return
	lbl_end.text = title
	lbl_end_sub.text = sub
	lbl_end.show()
	lbl_end_sub.show()

func hide_end() -> void:
	if lbl_end == null:
		return
	lbl_end.hide()
	lbl_end_sub.hide()

# Bascule l'indicateur audio (debug).
func set_audio_on(on: bool) -> void:
	if lbl_audio == null:
		return
	if on:
		lbl_audio.text = "Audio: ON"
		lbl_audio.add_theme_color_override("font_color", Color(0.55, 0.8, 0.55))
	else:
		lbl_audio.text = "Audio: OFF"
		lbl_audio.add_theme_color_override("font_color", Color(0.8, 0.5, 0.5))