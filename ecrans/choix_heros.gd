extends Control
# Premier lancement : le joueur choisit son Heros parmi les 4 natures

var principal
var choix := ""
var cartes := {}
var valider: Button


func _ready() -> void:
	var fond := ColorRect.new()
	fond.color = UI.NUIT
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)

	var colonne := VBoxContainer.new()
	colonne.set_anchors_preset(Control.PRESET_FULL_RECT)
	colonne.offset_left = 14
	colonne.offset_right = -14
	colonne.offset_top = 30
	colonne.offset_bottom = -20
	colonne.add_theme_constant_override("separation", 12)
	add_child(colonne)

	var titre := UI.texte("Choisis ton Héros", 30, UI.OR, 8)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(titre)
	var sous := UI.texte("Il commandera ton armée et évoluera jusqu'à sa forme légendaire.", 13, UI.TEXTE_DOUX)
	sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sous.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(sous)

	var grille := GridContainer.new()
	grille.columns = 2
	grille.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grille.add_theme_constant_override("h_separation", 10)
	grille.add_theme_constant_override("v_separation", 10)
	colonne.add_child(grille)
	for id in Data.HEROS:
		grille.add_child(_carte(id))

	valider = UI.bouton("Choisis un Héros", Color("2A3366"), Color("1A2050"), UI.TEXTE_DOUX, 22)
	valider.custom_minimum_size = Vector2(0, 62)
	valider.disabled = true
	valider.pressed.connect(_valider)
	colonne.add_child(valider)


func _carte(id: String) -> Control:
	var f: Dictionary = Data.fiche(id)
	var c := Button.new()
	c.custom_minimum_size = Vector2(0, 300)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := UI.boite(Color(Data.couleur(f.nature), 0.22), 18, 3, Color("3A4680"))
	for etat in ["normal", "hover", "pressed", "focus"]:
		c.add_theme_stylebox_override(etat, style)
	c.pressed.connect(_choisir.bind(id))

	var img := UI.image(Data.image(id, 1))
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	img.offset_top = 10
	img.offset_bottom = -78
	c.add_child(img)

	var nom := UI.texte(f.nom, 20, Color.WHITE, 6)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nom.offset_top = -74
	c.add_child(nom)
	var nat := UI.texte(Data.NATURES[f.nature].nom + " · " + f.description, 11, UI.TEXTE_DOUX)
	nat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nat.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nat.offset_top = -46
	nat.offset_left = 6
	nat.offset_right = -6
	c.add_child(nat)
	cartes[id] = {"carte": c, "image": img, "style": style}
	return c


func _choisir(id: String) -> void:
	choix = id
	for autre in cartes:
		var info: Dictionary = cartes[autre]
		var actif: bool = autre == id
		info.style.border_color = UI.OR if actif else Color("3A4680")
		info.style.set_border_width_all(5 if actif else 3)
		# Apercu de la forme legendaire sur la carte choisie
		info.image.texture = load(Data.image(autre, 4 if actif else 1))
	var c: Button = cartes[id].carte
	c.pivot_offset = c.size / 2
	c.scale = Vector2(0.92, 0.92)
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	valider.disabled = false
	valider.text = "Commencer avec " + Data.fiche(id).nom
	var s := UI.boite(UI.OR, 16)
	s.border_width_bottom = 5
	s.border_color = UI.OR_FONCE
	for etat in ["normal", "hover", "focus"]:
		valider.add_theme_stylebox_override(etat, s)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		valider.add_theme_color_override(etat, Color("3A2200"))


func _valider() -> void:
	if choix == "":
		return
	Sauvegarde.choisir_heros(choix)
	principal.aller("accueil")
