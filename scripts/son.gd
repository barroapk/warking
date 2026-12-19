extends Node
# Sons du jeu, fabriques par le code (aucun fichier audio a telecharger)

const FREQ = 22050
var sons = {}
var lecteurs = []
var suivant = 0


func _ready() -> void:
	sons["clic"] = _ton([900.0], 0.05, 0.25)
	sons["swap"] = _ton([520.0, 700.0], 0.05, 0.25)
	sons["pop"] = _ton([660.0, 990.0], 0.045, 0.3)
	sons["bonus"] = _ton([523.0, 659.0, 784.0, 1046.0], 0.06, 0.35)
	sons["explosion"] = _ton([180.0, 120.0, 80.0], 0.07, 0.45)
	sons["victoire"] = _ton([523.0, 659.0, 784.0, 1046.0, 1318.0], 0.11, 0.4)
	sons["defaite"] = _ton([392.0, 330.0, 262.0, 196.0], 0.14, 0.35)
	sons["coffre"] = _ton([392.0, 523.0, 659.0, 784.0, 1046.0, 1568.0], 0.07, 0.35)
	sons["coup"] = _ton([220.0, 140.0], 0.05, 0.45)
	for i in 6:
		var l = AudioStreamPlayer.new()
		add_child(l)
		lecteurs.append(l)


func _ton(notes: Array, duree: float, volume: float) -> AudioStreamWAV:
	var par_note = int(FREQ * duree)
	var total = par_note * notes.size()
	var octets = PackedByteArray()
	octets.resize(total * 2)
	var phase = 0.0
	for i in total:
		var n = i / par_note
		var f: float = notes[n]
		var t = float(i % par_note) / par_note
		var env = minf(1.0, t * 12.0) * (1.0 - t * 0.7)
		if n == notes.size() - 1:
			env *= (1.0 - t)
		phase += TAU * f / FREQ
		var v = sin(phase) * 0.75 + sin(phase * 2.0) * 0.25
		octets.encode_s16(i * 2, int(clampf(v * env * volume, -1.0, 1.0) * 32000.0))
	var s = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = FREQ
	s.stereo = false
	s.data = octets
	return s


func jouer(nom: String, hauteur := 1.0) -> void:
	if not sons.has(nom) or lecteurs.is_empty():
		return
	var l: AudioStreamPlayer = lecteurs[suivant]
	suivant = (suivant + 1) % lecteurs.size()
	l.stream = sons[nom]
	l.pitch_scale = hauteur
	l.play()
