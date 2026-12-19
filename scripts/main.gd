extends Control
# Chef d'orchestre : change d'ecran avec un fondu et affiche les messages

var ecran_actuel: Control
var voile: ColorRect
var params = {}


func _ready() -> void:
	voile = ColorRect.new()
	voile.color = Color.BLACK
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voile.modulate.a = 0.0
	voile.z_index = 100
	add_child(voile)
	if "--verifier" in OS.get_cmdline_user_args():
		_verifier()
		return
	aller("ouverture", false)


func aller(nom: String, fondu := true, p := {}) -> void:
	params = p
	if fondu:
		voile.mouse_filter = Control.MOUSE_FILTER_STOP
		var t = create_tween()
		t.tween_property(voile, "modulate:a", 1.0, 0.18)
		await t.finished
	if ecran_actuel:
		ecran_actuel.queue_free()
	var script = load("res://ecrans/%s.gd" % nom)
	if script == null or not script.can_instantiate():
		push_error("Ecran introuvable ou en erreur : " + nom)
		message("Écran indisponible : " + nom)
		voile.modulate.a = 0.0
		voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	var ecran: Control = script.new()
	ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.set("principal", self)
	add_child(ecran)
	move_child(ecran, 0)
	ecran_actuel = ecran
	if fondu:
		var t2 = create_tween()
		t2.tween_property(voile, "modulate:a", 0.0, 0.22)
		await t2.finished
		voile.mouse_filter = Control.MOUSE_FILTER_IGNORE


func message(t: String) -> void:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.boite(Color(0.04, 0.055, 0.14, 0.95), 14, 2, UI.OR))
	p.add_child(UI.texte(t, 15))
	p.z_index = 90
	add_child(p)
	await get_tree().process_frame
	p.position = Vector2((size.x - p.size.x) / 2, size.y - 190)
	p.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)


# Controle qualite automatique (GitHub) : on ouvre chaque ecran un par un
func _verifier() -> void:
	# Garde-fou : si un ecran bloque, on arrete au bout de 90 secondes
	get_tree().create_timer(90.0).timeout.connect(func():
		print("VERIF ECHEC : delai depasse")
		get_tree().quit(1))
	if not Sauvegarde.a_un_heros():
		Sauvegarde.choisir_heros("loup_blanc")
	var ok = true
	for nom in ["ouverture", "choix_heros", "accueil", "collection", "fiche", "equipes", "bataille", "match3", "coffres"]:
		var script = load("res://ecrans/%s.gd" % nom)
		if script == null or not script.can_instantiate():
			print("VERIF ECHEC chargement : ", nom)
			ok = false
			continue
		print("VERIF ouverture de ", nom)
		params = {"uid": 1}
		var e: Control = script.new()
		e.set_anchors_preset(Control.PRESET_FULL_RECT)
		e.set("principal", self)
		add_child(e)
		for i in 90:
			await get_tree().process_frame
		e.queue_free()
		await get_tree().process_frame
		print("VERIF ", nom, " OK")
	print("VERIF FIN ", "OK" if ok else "ECHEC")
	get_tree().quit(0 if ok else 1)
