# scripts/stress_event_manager.gd
# Système d'événements de stress "régie" : ajoute de la pression crédible
# avant un concert (régisseur qui change le plan, câble manquant, manager impatient).
#
# Découplé : reçoit une référence au game_manager et n'agit que pendant State.PREP.
# Désactivable via STRESS_EVENTS_ENABLED. Ne casse ni victoire, ni défaite, ni reset.

extends Node
class_name StressEventManager

# Coupe tout le système de stress events d'un seul booléen.
const STRESS_EVENTS_ENABLED := true
const FIRST_EVENT_DELAY := 10.0   # aucun événement pendant les 10 premières secondes
const MIN_GAP := 20.0             # écart minimum entre deux événements
const MAX_GAP := 30.0             # écart maximum entre deux événements
const MAX_EVENTS := 3             # pas plus de 3 événements par partie
const CABLE_WINDOW := 15.0        # fenêtre de bonus "câble prioritaire" (s)

var gm: GameManager = null
var running := false
var elapsed := 0.0
var next_event_time := 0.0
var events_fired := 0
var _last_event := -1
var _rng := RandomNumberGenerator.new()

# Priorité câbles (event 02).
var cable_priority_active := false
var cable_priority_until := 0.0

func bind_game_manager(g: GameManager) -> void:
	gm = g

func reset() -> void:
	# Remet le système à zéro (appelé par game_manager.build_level).
	elapsed = 0.0
	next_event_time = FIRST_EVENT_DELAY
	events_fired = 0
	_last_event = -1
	clear_cable_priority()
	_rng.randomize()

func start() -> void:
	running = true

func stop() -> void:
	running = false
	clear_cable_priority()

func _process(delta: float) -> void:
	if not STRESS_EVENTS_ENABLED or not running:
		return
	if gm == null or gm.state != GameManager.State.PREP:
		return
	elapsed += delta
	# Expiration de la priorité câbles (fenêtre de bonus dépassée).
	if cable_priority_active and elapsed >= cable_priority_until:
		clear_cable_priority()
	if events_fired >= MAX_EVENTS:
		return
	if elapsed >= next_event_time:
		trigger_random_event()
		events_fired += 1
		next_event_time = elapsed + _rng.randf_range(MIN_GAP, MAX_GAP)

# Déclenche un événement au hasard (public, utile pour les tests).
func trigger_random_event() -> void:
	if gm == null:
		return
	# Le câble n'est éligible que s'il reste à livrer.
	var pool: Array[int] = [0, 2]
	if _cables_available():
		pool = [0, 1, 2]
	# Évite de répéter le même événement deux fois de suite si possible.
	var choice := _rng.randi() % pool.size()
	var evt: int = pool[choice]
	if evt == _last_event and pool.size() > 1:
		evt = pool[(choice + 1) % pool.size()]
	_last_event = evt
	match evt:
		0: _event_regisseur()
		1: _event_cable_missing()
		2: _event_manager_impatient()

func _cables_available() -> bool:
	if gm == null:
		return false
	for f in gm.flycases:
		if f.case_type == "cables" and not f.delivered:
			return true
	return false

# Event 01 — "Le régisseur change le plan" : déplace une zone non remplie.
func _event_regisseur() -> void:
	var unfilled: Array[DeliveryZone] = []
	for z in gm.zones:
		if not z.filled:
			unfilled.append(z)
	if unfilled.is_empty():
		return  # tout est livré : rien à déplacer, silencieux (pas de crash)
	var z: DeliveryZone = unfilled[_rng.randi() % unfilled.size()]
	var stage = gm.level_data["decor"]["stage"]  # Rect2 (Variant)
	var half := z.zone_size * 0.5
	# Décalage aléatoire modéré, clampe pour rester dans la scène.
	var np: Vector2 = z.position + Vector2(_rng.randf_range(-70.0, 70.0), _rng.randf_range(-45.0, 45.0))
	np.x = clampf(np.x, stage.position.x + half.x + 4.0, stage.end.x - half.x - 4.0)
	np.y = clampf(np.y, stage.position.y + half.y + 4.0, stage.end.y - half.y - 4.0)
	z.position = np
	z.flash(Color(1.0, 0.6, 0.2))  # flash orange sur la zone déplacée
	_notify("Le régisseur change le plan : déplace un emplacement !", Color(1.0, 0.75, 0.3))

# Event 02 — "Câble manquant" : priorité temporaire sur les câbles (+ bonus si livré vite).
func _event_cable_missing() -> void:
	var cf: Flycase = null
	for f in gm.flycases:
		if f.case_type == "cables" and not f.delivered:
			cf = f
			break
	if cf == null:
		return  # câbles déjà livrés : silencieux (ne devrait pas arriver, _cables_available filtre)
	cable_priority_active = true
	cable_priority_until = elapsed + CABLE_WINDOW
	cf.set_stress_priority(true)
	_notify("Câble manquant : livraison câbles prioritaire !", Color(1.0, 0.75, 0.3))

# Event 03 — "Manager impatient" : retire 10 secondes au timer.
func _event_manager_impatient() -> void:
	gm.time_left = max(0.0, gm.time_left - 10.0)
	if gm.ui != null:
		gm.ui.flash(Color(0.95, 0.45, 0.2), 0.3)  # flash rouge/orange plein écran
	_notify("Le manager s'impatiente : -10 secondes !", Color(1.0, 0.5, 0.3))

# Message HUD + audio communs aux trois événements.
func _notify(text: String, color: Color) -> void:
	if gm != null and gm.ui != null:
		gm.ui.show_event_message(text, color)
	if gm != null and gm.audio_manager != null:
		gm.audio_manager.play_stress_event()

# --- Priorité câbles (API utilisée par game_manager) ------------------------

func clear_cable_priority() -> void:
	cable_priority_active = false
	if gm == null:
		return
	for f in gm.flycases:
		if f.case_type == "cables":
			f.set_stress_priority(false)

func cable_bonus_available() -> bool:
	return cable_priority_active