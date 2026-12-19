extends Control
# Collection : tous les guerriers du joueur, filtre par nature, places libres

var principal
var grille: GridContainer
var filtre := ""
var puces := {}


func _ready() -> void:
	UI.fond_sombre(self)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 14
	col.offset_right = -14
	col.offset_top = 18
	col.offset_bottom = -14
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	var nb: int = Sauvegarde.d.guerriers.size()
	col.add_child(UI.entete(principal, "Collection", "%d guerriers sur %d places" % [nb, int(Sauvegarde.d.places)]))

	var filtres := HBoxContainer.new()
	filtres.add_theme_constant_override("separation", 6)
	col.add_child(filtres)
	for cle in ["", "foret", "desert", "aquatique", "celeste"]:
		var nom: String = "Tous" if cle == "" else Data.NATURES[cle].nom
		var b := Button.new()
		b.text = nom
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(_filtrer.bind(cle))
		filtres.add_child(b)
		puces[cle] = b

	var defil := ScrollContainer.new()
	defil.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(defil)
	grille = GridContainer.new()
	grille.columns = 3
	grille.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grille.add_theme_constant_override("h_separation", 12)
	grille.add_theme_constant_override("v_separation", 12)
	defil.add_child(grille)
	await get_tree().process_frame
	_filtrer("")


func _filtrer(cle: String) -> void:
	filtre = cle
	for k in puces:
		var b: Button = puces[k]
		var actif: bool = k == cle
		b.button_pressed = actif
		b.add_theme_stylebox_override("normal", UI.boite(UI.OR if actif else Color("1F2850"), 14))
		b.add_theme_stylebox_override("pressed", UI.boite(UI.OR, 14))
		b.add_theme_stylebox_override("hover", UI.boite(UI.OR if actif else Color("2A3366"), 14))
		b.add_theme_color_override("font_color", Color("3A2200") if actif else UI.TEXTE_DOUX)
		b.add_theme_color_override("font_pressed_color", Color("3A2200"))
	for enfant in grille.get_children():
		enfant.queue_free()
	var largeur := (size.x - 28 - 24) / 3.0
	var affiches := 0
	for g in Sauvegarde.d.guerriers:
		if cle != "" and Data.fiche(g.id).nature != cle:
			continue
		var c := UI.carte(g, largeur)
		c.pressed.connect(func(): principal.aller("fiche", true, {"uid": int(g.uid)}))
		grille.add_child(c)
		affiches += 1
		# Apparition en cascade
		c.modulate.a = 0.0
		c.create_tween().tween_property(c, "modulate:a", 1.0, 0.25).set_delay(affiches * 0.04)
	if cle == "":
		for i in maxi(0, int(Sauvegarde.d.places) - Sauvegarde.d.guerriers.size()):
			var libre := PanelContainer.new()
			libre.custom_minimum_size = Vector2(largeur, largeur * 1.333)
			var st := UI.boite(Color(0.06, 0.08, 0.2, 0.6), 14, 2, Color("3A4680"))
			libre.add_theme_stylebox_override("panel", st)
			var t := UI.texte("Place libre", 12, Color("8C97C9"))
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			libre.add_child(t)
			grille.add_child(libre)
