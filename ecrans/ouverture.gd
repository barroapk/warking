extends Control
# Ecran d'ouverture : logo qui tombe, l'ecran tremble, etincelles dorees

var principal
var logo: TextureRect


func _ready() -> void:
	var fond := ColorRect.new()
	fond.color = Color("7A0D0D")
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)

	logo = UI.image("res://assets/logo/warking_logo.webp", Vector2(350, 200))
	add_child(logo)

	var etincelles := UI.particules(70, UI.OR)
	add_child(etincelles)

	var version := UI.texte("Version 0.5 · Hors connexion", 12, Color("F3C9C9"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	version.offset_top = -34
	add_child(version)

	await get_tree().process_frame
	var centre_x := size.x / 2
	var cible := Vector2(centre_x - 175, size.y * 0.30)
	logo.position = cible - Vector2(0, 500)
	logo.pivot_offset = logo.size / 2
	etincelles.position = cible + Vector2(175, 100)

	# Le logo tombe, rebondit, l'ecran tremble et les etincelles partent
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_property(logo, "position", cible, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		etincelles.emitting = true
		_trembler())
	t.tween_property(logo, "scale", Vector2(1.08, 1.08), 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(logo, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.3)
	t.tween_callback(_jouer)


func _trembler() -> void:
	var t := create_tween()
	for i in 6:
		t.tween_property(self, "position", Vector2(randf_range(-8, 8), randf_range(-8, 8)), 0.04)
	t.tween_property(self, "position", Vector2.ZERO, 0.05)


func _jouer() -> void:
	principal.aller("accueil" if Sauvegarde.a_un_heros() else "choix_heros")
