extends Control
# Ecran d'ouverture : logo qui tombe, l'ecran tremble, etincelles dorees

var principal
var logo: TextureRect
var invite: Button


func _ready() -> void:
	var fond := ColorRect.new()
	fond.color = Color("7A0D0D")
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)

	logo = UI.image("res://assets/logo/warking_logo.webp", Vector2(350, 200))
	add_child(logo)

	var etincelles := UI.particules(70, UI.OR)
	add_child(etincelles)

	invite = UI.bouton("Touchez pour jouer", UI.OR, UI.OR_FONCE, Color("3A2200"), 24)
	invite.custom_minimum_size = Vector2(280, 60)
	invite.modulate.a = 0.0
	invite.pressed.connect(_jouer)
	add_child(invite)

	var version := UI.texte("Version 0.4 · Hors connexion", 12, Color("F3C9C9"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	version.offset_top = -34
	add_child(version)

	await get_tree().process_frame
	var centre_x := size.x / 2
	var cible := Vector2(centre_x - 175, size.y * 0.30)
	logo.position = cible - Vector2(0, 500)
	logo.pivot_offset = logo.size / 2
	invite.position = Vector2(centre_x - 140, size.y * 0.62)
	etincelles.position = cible + Vector2(175, 100)

	# Le logo tombe, rebondit, l'ecran tremble et les etincelles partent
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_property(logo, "position", cible, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		etincelles.emitting = true
		_trembler())
	t.tween_property(invite, "modulate:a", 1.0, 0.4)
	t.tween_callback(_pulser)


func _trembler() -> void:
	var t := create_tween()
	for i in 6:
		t.tween_property(self, "position", Vector2(randf_range(-8, 8), randf_range(-8, 8)), 0.04)
	t.tween_property(self, "position", Vector2.ZERO, 0.05)


func _pulser() -> void:
	invite.pivot_offset = invite.size / 2
	var t := create_tween().set_loops()
	t.tween_property(invite, "scale", Vector2(1.06, 1.06), 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(invite, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)


func _jouer() -> void:
	principal.aller("accueil" if Sauvegarde.a_un_heros() else "choix_heros")
