# scripts/audio_manager.gd
# Système audio centralisé, sans asset externe.
# Tous les sons sont synthétisés en mémoire au _ready (AudioStreamWAV mono 16 bits 44.1 kHz)
# puis mis en cache et joués via un petit pool de AudioStreamPlayer (round-robin, pas de coupure).
#
# Découplé du gameplay : si une méthode échoue, elle reste silencieuse (jamais de crash).
# Pour remplacer par de vrais WAV plus tard : assigner un AudioStream dans _streams[name]
# (ou charger un .wav et le passer à _play), l'API publique ne change pas.

extends Node
class_name AudioManager

const SR := 44100

# Sons synthétisés mis en cache (nom -> AudioStreamWAV).
var _streams: Dictionary = {}
# Pool de lecteurs (round-robin) pour laisser les sons se chevaucher.
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _enabled := true

func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.name = "ASP%d" % i
		add_child(p)
		_players.append(p)
	_prebuild()

# --- API publique (appels sûrs, ne lèvent jamais) -----------------------------

func play_pickup() -> void: _play("pickup", -6.0)
func play_drop_neutral() -> void: _play("drop_neutral", -5.0)
func play_drop_error() -> void: _play("drop_error", -5.0)
func play_delivery_success() -> void: _play("delivery_success", -4.0)
func play_win() -> void: _play("win", -3.0)
func play_lose() -> void: _play("lose", -3.0)
func play_timer_warning() -> void: _play("timer_warning", -7.0)
func play_reset() -> void: _play("reset", -6.0)
func play_stress_event() -> void: _play("stress_event", -5.0)
func play_install_start() -> void: _play("install_start", -6.0)

func set_enabled(v: bool) -> void:
	_enabled = v

func is_enabled() -> bool:
	return _enabled

func debug_info() -> Dictionary:
	return { "enabled": _enabled, "streams": _streams.size(), "players": _players.size() }

# --- Lecture interne ----------------------------------------------------------

func _play(name: String, vol_db: float) -> void:
	if not _enabled:
		return
	if not _streams.has(name):
		return
	if _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.volume_db = vol_db
	p.play()

# --- Synthèse des sons -------------------------------------------------------

func _prebuild() -> void:
	# Pickup : click mécanique court (poignée de flycase).
	_streams["pickup"] = _tone(1800.0, 0.06, 14.0, "square", 0.5)
	# Drop hors zone : thud neutre (grave, court).
	_streams["drop_neutral"] = _tone(120.0, 0.16, 7.0, "sine", 0.6)
	# Mauvaise zone : buzz d'erreur (carré + tremolo).
	_streams["drop_error"] = _buzz(220.0, 0.20, 8.0)
	# Livraison correcte : petit motif montant positif.
	_streams["delivery_success"] = _seq([
		[880.0, 0.06, 0.4],
		[1320.0, 0.08, 0.4],
	], "sine", 9.0)
	# Victoire : motif montant "plateau prêt".
	_streams["win"] = _seq([
		[523.0, 0.10, 0.4],
		[659.0, 0.10, 0.4],
		[784.0, 0.10, 0.4],
		[1047.0, 0.22, 0.5],
	], "triangle", 7.0)
	# Défaite : chute grave (retard / stress).
	_streams["lose"] = _seq([
		[330.0, 0.18, 0.45],
		[247.0, 0.22, 0.45],
		[165.0, 0.30, 0.5],
	], "sine", 6.0)
	# Timer warning : bip de tension court.
	_streams["timer_warning"] = _tone(660.0, 0.09, 9.0, "sine", 0.5)
	# Reset : petit retour à zéro (glissement descendant).
	_streams["reset"] = _sweep([440.0, 220.0], 0.12, 0.5, "sine", 10.0)
	# Stress event : deux notes dissonantes tendues (signal d'alerte régie).
	_streams["stress_event"] = _seq([
		[300.0, 0.10, 0.4],
		[283.0, 0.12, 0.4],
	], "square", 9.0)
	# Installation démarrée : court cliquetis doux (on commence à installer le matériel).
	_streams["install_start"] = _tone(620.0, 0.08, 16.0, "sine", 0.4)

# Une note simple : onde + enveloppe exponentielle (decay = vitesse d'extinction).
func _tone(freq: float, dur: float, decay: float, kind: String, amp: float) -> AudioStreamWAV:
	var n := int(SR * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / SR
		var env := exp(-t * decay)
		var s := _wave(kind, t * freq)
		var v := int(clamp(s * env * amp, -1.0, 1.0) * 32767)
		data.encode_s16(i * 2, v)
	return _to_stream(data)

# Buzz d'erreur : onde carrée + tremolo (sensation de "mauvais patch").
func _buzz(freq: float, dur: float, decay: float) -> AudioStreamWAV:
	var n := int(SR * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / SR
		var env := exp(-t * decay)
		var trem := 0.6 + 0.4 * sin(t * 30.0)
		var s := _wave("square", t * freq) * trem
		var v := int(clamp(s * env * 0.45, -1.0, 1.0) * 32767)
		data.encode_s16(i * 2, v)
	return _to_stream(data)

# Sweep : glissement entre deux fréquences.
func _sweep(freqs: Array, dur: float, amp: float, kind: String, decay: float) -> AudioStreamWAV:
	var n := int(SR * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var f0 := float(freqs[0])
	var f1 := float(freqs[freqs.size() - 1])
	for i in n:
		var t := float(i) / SR
		var f := lerpf(f0, f1, t / dur)
		var env := exp(-t * decay)
		var s := _wave(kind, t * f)
		var v := int(clamp(s * env * amp, -1.0, 1.0) * 32767)
		data.encode_s16(i * 2, v)
	return _to_stream(data)

# Séquence de notes séparées (motif).
func _seq(notes: Array, kind: String, decay: float) -> AudioStreamWAV:
	var total := 0
	for nd in notes:
		total += int(SR * float(nd[1]))
	var data := PackedByteArray()
	data.resize(total * 2)
	var off := 0
	for nd in notes:
		var freq := float(nd[0])
		var dur := float(nd[1])
		var amp := float(nd[2])
		var n := int(SR * dur)
		for i in n:
			var t := float(i) / SR
			var env := exp(-t * decay) * (1.0 - float(i) / float(n) * 0.3)
			var s := _wave(kind, t * freq)
			var v := int(clamp(s * env * amp, -1.0, 1.0) * 32767)
			data.encode_s16((off + i) * 2, v)
		off += n
	return _to_stream(data)

# Forme d'onde élémentaire (phase = t * freq ; partie fractionnaire = position dans la période).
func _wave(kind: String, phase: float) -> float:
	var p := fmod(phase, 1.0)
	match kind:
		"square":
			return -1.0 if p < 0.5 else 1.0
		"triangle":
			return 4.0 * abs(p - 0.5) - 1.0
		"saw":
			return 2.0 * p - 1.0
		_:
			return sin(p * TAU)

# Empaquette les samples en AudioStreamWAV (PCM 16 bits little-endian, mono).
func _to_stream(data: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SR
	s.stereo = false
	s.data = data
	return s