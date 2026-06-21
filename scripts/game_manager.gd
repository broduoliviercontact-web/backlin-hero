# scripts/game_manager.gd
# Cœur du prototype : construit le niveau, gère timer / score / victoire / défaite / reset.
# Attaché au noeud racine de Main.tscn (Node2D). Dessine aussi le décor de la salle.

extends Node2D
class_name GameManager

const LEVEL_SCRIPT = preload("res://data/level_01.gd")
const PLAYER_SCENE = preload("res://scenes/Player.tscn")
const FLYCASE_SCENE = preload("res://scenes/Flycase.tscn")
const DELIVERY_SCENE = preload("res://scenes/DeliveryZone.tscn")

# Rayon d'interaction pour installer un flycase posé (maintenir E/Espace).
const INSTALL_RADIUS := 90.0

enum State { PREP, WIN, LOSE }

var level_data: Dictionary
var player: Player = null
var flycases: Array[Flycase] = []
var zones: Array[DeliveryZone] = []

var time_left := 0.0
var state: int = State.PREP
var tasks_done := 0
var tasks_total := 0
var errors := 0

var _font: Font = null

# Audio (créé au _ready). Découplé : chaque appel est gardé (safe si absent).
var audio_manager: AudioManager = null
# Stress events (créé au _ready). Découplé, désactivable côté manager.
var stress_manager: StressEventManager = null
# Accumulateur pour le bip de timer (anti-spam, pas à chaque frame).
var _warn_accum := 0.0
# Bonus de score (ex. câble prioritaire livré vite).
var bonus_score := 0

@onready var ui = $UI

func _ready() -> void:
	var c := Control.new()
	_font = c.get_theme_default_font()
	c.free()
	# Audio manager centralisé, créé dynamiquement (pas de .tscn à modifier).
	audio_manager = load("res://scripts/audio_manager.gd").new()
	audio_manager.name = "AudioManager"
	add_child(audio_manager)
	# Stress event manager centralisé, créé dynamiquement et lié au game_manager.
	stress_manager = load("res://scripts/stress_event_manager.gd").new()
	stress_manager.name = "StressEventManager"
	stress_manager.bind_game_manager(self)
	add_child(stress_manager)
	if ui != null:
		ui.set_audio_on(true)
	build_level()

func _process(delta: float) -> void:
	if state == State.PREP:
		time_left -= delta
		# Bip de tension quand il reste <= 15 s (cooldown par accumulateur, pas de spam).
		if time_left <= 15.0 and time_left > 0.0:
			_warn_accum += delta
			var interval := 1.0
			if time_left <= 5.0:
				interval = 0.5  # plus serré à la fin
			if _warn_accum >= interval:
				_warn_accum = 0.0
				if audio_manager != null:
					audio_manager.play_timer_warning()
		else:
			_warn_accum = 0.0
		if time_left <= 0.0:
			time_left = 0.0
			_set_state(State.LOSE)
		elif tasks_done >= tasks_total:
			_set_state(State.WIN)
	_update_feedback()
	_update_install(delta)
	_refresh_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset"):
		if audio_manager != null:
			audio_manager.play_reset()
		build_level()

# --- Feedback visuel (proximité + aperçu de dépôt) ---------------------------

func _update_feedback() -> void:
	# Highlight : un seul flycase mis en évidence, jamais si on porte ou partie finie.
	var target: Flycase = null
	if state == State.PREP and player != null and player.carried_flycase == null:
		target = _nearest_grabbable_flycase()
	for f in flycases:
		f.set_highlight(f == target)
	# Aperçu de dépôt : couleur selon la zone visée par le point de lâcher.
	if player != null:
		if state == State.PREP and player.carried_flycase != null:
			var drop := player.global_position + player.facing * 46.0
			player.drop_preview_color = _drop_preview_color(drop, player.carried_flycase)
		else:
			player.drop_preview_color = Color.TRANSPARENT
	# Indice contextuel d'installation : "Maintiens E pour installer" si un flycase posé est à portée.
	if ui != null:
		if state == State.PREP and player != null and player.carried_flycase == null and _nearest_installable_flycase() != null:
			ui.set_context_hint("Maintiens E pour installer")
		else:
			ui.set_context_hint("")

func _drop_preview_color(drop: Vector2, carried: Flycase) -> Color:
	for z in zones:
		if z.filled:
			continue
		if _point_in_zone(drop, z):
			if z.zone_type == carried.case_type:
				return Color(0.2, 0.9, 0.2, 0.9)  # vert : bonne zone
			return Color(0.9, 0.2, 0.2, 0.9)      # rouge : mauvaise zone
	return Color(1, 1, 1, 0.5)                    # neutre : hors zone

# --- Construction / reset du niveau -----------------------------------------

func build_level() -> void:
	# Nettoie les entités de la partie précédente (on garde l'UI, l'AudioManager et le StressEventManager).
	for c in get_children():
		if c == ui or c == audio_manager or c == stress_manager:
			continue
		c.queue_free()
	flycases.clear()
	zones.clear()

	level_data = LEVEL_SCRIPT.LEVEL
	queue_redraw()

	# Zones de livraison
	for z in level_data["zones"]:
		var zn := DELIVERY_SCENE.instantiate() as DeliveryZone
		zn.zone_type = z["type"]
		zn.zone_size = z["size"]
		zn.color = LEVEL_SCRIPT.TYPES[z["type"]]["color"]
		zn.position = z["pos"]
		add_child(zn)
		zones.append(zn)

	# Flycases
	for f in level_data["flycases"]:
		var fc := FLYCASE_SCENE.instantiate() as Flycase
		fc.case_type = f["type"]
		fc.color = LEVEL_SCRIPT.TYPES[f["type"]]["color"]
		fc.label = LEVEL_SCRIPT.TYPES[f["type"]]["label"]
		fc.position = f["pos"]
		add_child(fc)
		flycases.append(fc)

	# Joueur
	player = PLAYER_SCENE.instantiate() as Player
	player.position = level_data["player_start"]
	player.room_bounds = level_data["room_bounds"]
	add_child(player)
	player.interact.connect(_on_player_interact)

	# État de partie
	time_left = level_data["time_limit"]
	tasks_total = zones.size()
	tasks_done = 0
	errors = 0
	_warn_accum = 0.0
	bonus_score = 0
	state = State.PREP
	ui.hide_end()
	_refresh_hud()
	# Stress events : remise à zéro et démarrage d'une nouvelle partie.
	if stress_manager != null:
		stress_manager.reset()
		stress_manager.start()

# --- Interaction joueur ------------------------------------------------------

func _on_player_interact() -> void:
	if state != State.PREP or player == null:
		return
	if player.carried_flycase != null:
		# Lâcher
		var f := player.carried_flycase as Flycase
		player.carried_flycase = null
		f.set_carried(false)
		_resolve_drop(f)
	else:
		# Attraper le flycase le plus proche à portée
		var f := _nearest_grabbable_flycase()
		if f != null:
			player.carried_flycase = f
			f.set_carried(true)
			if audio_manager != null:
				audio_manager.play_pickup()

func _nearest_grabbable_flycase() -> Flycase:
	var best: Flycase = null
	var best_d := player.grab_radius
	for f in flycases:
		if not f.is_grabbable():
			continue
		var d := f.global_position.distance_to(player.global_position)
		if d <= best_d:
			best_d = d
			best = f
	return best

# Dépose : on regarde dans quelle zone se trouve le centre du flycase.
func _resolve_drop(f: Flycase) -> void:
	var matched: DeliveryZone = null
	var wrong: DeliveryZone = null
	for z in zones:
		if z.filled:
			continue
		if _point_in_zone(f.global_position, z):
			if z.zone_type == f.case_type:
				matched = z
			else:
				wrong = z
			break
	if matched != null:
		# Bonne zone : le flycase est posé "à installer" (la tâche n'est PAS validée ici).
		matched.set_filled(f)
		f.set_placed(matched)
		if ui != null:
			ui.toast("Flycase en place — installe le matériel", 1.4, Color(0.5, 0.8, 1.0))
		if audio_manager != null:
			audio_manager.play_install_start()
	else:
		errors += 1
		if wrong != null:
			wrong.flash(Color(0.9, 0.2, 0.2))
			ui.toast("Mauvais emplacement !", 1.3)
			if audio_manager != null:
				audio_manager.play_drop_error()
		else:
			ui.toast("Hors zone", 1.0)
			if audio_manager != null:
				audio_manager.play_drop_neutral()
		ui.flash(Color(0.9, 0.2, 0.2), 0.18)
	_refresh_hud()

func _point_in_zone(p: Vector2, z: DeliveryZone) -> bool:
	var h := z.zone_size * 0.5
	var c := z.global_position
	return abs(p.x - c.x) <= h.x and abs(p.y - c.y) <= h.y

# --- Installation du matériel (2e étape de gameplay) --------------------------

func _update_install(delta: float) -> void:
	if state != State.PREP or player == null:
		return
	# On n'installe que si on ne porte rien et qu'on maintient E/Espace.
	var holding := player.carried_flycase == null and Input.is_action_pressed("interact")
	var target: Flycase = null
	if holding:
		target = _nearest_installable_flycase()
	for f in flycases:
		if f.is_installable():
			f.update_install(f == target, delta, self)

func _nearest_installable_flycase() -> Flycase:
	var best: Flycase = null
	var best_d := INSTALL_RADIUS
	for f in flycases:
		if not f.is_installable():
			continue
		var d := f.global_position.distance_to(player.global_position)
		if d <= best_d:
			best_d = d
			best = f
	return best

# Appelé par un flycase quand sa jauge d'installation atteint 100 %.
func on_installed(f: Flycase) -> void:
	tasks_done += 1
	if f.zone != null:
		f.zone.set_installed()
	ui.flash(Color(0.2, 0.9, 0.2), 0.22)
	if audio_manager != null:
		audio_manager.play_delivery_success()
	# Bonus "câble prioritaire" : accordé à l'installation (pas au simple dépôt).
	if f.case_type == "cables" and stress_manager != null and stress_manager.cable_bonus_available():
		bonus_score += 100
		stress_manager.clear_cable_priority()
		ui.toast("Câble prioritaire installé !  +100", 1.8, Color(0.4, 0.95, 0.4))
	_refresh_hud()

func _placed_count() -> int:
	var c := 0
	for f in flycases:
		if f.is_installable():
			c += 1
	return c

# --- État / score / HUD ------------------------------------------------------

func _set_state(s: int) -> void:
	state = s
	if stress_manager != null:
		stress_manager.stop()
	if audio_manager != null:
		if s == State.WIN:
			audio_manager.play_win()
		elif s == State.LOSE:
			audio_manager.play_lose()

func current_score() -> int:
	# tâches complétées + bonus temps restant - malus erreurs + bonus câble prioritaire, planché à 0.
	var s := tasks_done * 100 + int(time_left) * 5 - errors * 30 + bonus_score
	return max(0, s)

func _refresh_hud() -> void:
	if ui == null:
		return
	ui.set_hud({
		"done": tasks_done,
		"total": tasks_total,
		"time": time_left,
		"score": current_score(),
		"errors": errors,
		"placed": _placed_count(),
	})
	if state == State.WIN:
		ui.show_end("PLATEAU PRÊT", "Score : %d   —   R pour rejouer" % current_score())
	elif state == State.LOSE:
		ui.show_end("CONCERT EN RETARD", "Tâches : %d/%d   —   R pour rejouer" % [tasks_done, tasks_total])
	else:
		ui.hide_end()

# --- Décor de la salle (dessiné derrière les entités) -----------------------

func _draw() -> void:
	if level_data.is_empty():
		return
	var decor: Dictionary = level_data["decor"]

	# Fond global
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.08, 0.08, 0.10), true)

	# Public (bande du haut)
	var aud: Rect2 = decor["audience"]
	draw_rect(aud, Color(0.20, 0.18, 0.28), true)
	# Petits points = têtes du public
	for x in range(40, 1280, 60):
		draw_circle(Vector2(x, aud.position.y + 40), 6, Color(0.55, 0.50, 0.60))
	draw_string(_font, Vector2(16, aud.position.y + 20),
			"PUBLIC", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.7, 0.75))

	# Scène
	var stage: Rect2 = decor["stage"]
	draw_rect(stage, Color(0.14, 0.14, 0.16), true)
	draw_rect(stage, Color(0.6, 0.6, 0.65), false, 2.0)
	draw_string(_font, Vector2(stage.position.x + 12, stage.position.y + 22),
			"PLATEAU — SCÈNE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.8, 0.8, 0.85))

	# Backstage
	var bs: Rect2 = decor["backstage"]
	draw_rect(bs, Color(0.10, 0.10, 0.13), true)
	draw_string(_font, Vector2(bs.position.x + 12, bs.position.y + 22),
			"BACKSTAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.7, 0.72))

	# Camion
	var tr: Rect2 = decor["truck"]
	draw_rect(tr, Color(0.12, 0.10, 0.08), true)
	draw_rect(tr, Color(0.7, 0.55, 0.2), false, 2.0)
	draw_string(_font, Vector2(tr.position.x + 12, tr.position.y + 22),
			"CAMION", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9, 0.75, 0.3))