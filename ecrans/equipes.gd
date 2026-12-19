extends Control
# Equipes : 3 equipes de 5, on touche une place puis un guerrier pour l'y mettre

var principal
var equipe_vue := 0
var place_choisie := -1
var zone_equipe: HBoxContainer
var zone_liste: GridContainer
var onglets := []
var info: Label
var utiliser: BoutonPro


func _ready() -> void:
	equipe_vue = int(Sauvegarde.d.equipe_active)
	UI.fond_sombre(self)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 14
	col.offset_right = -14
	col.offset_top = 18
	col.offset_bottom = -14
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	col.add_child(UI.entete(principal, "Équipes", "3 équipes, une seule part en bataille"))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	col.add_child(tabs)
	for i in 3:
		var b := Button.new()
		b.text = "Équipe %d" % (i + 1)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func():
			equipe_vue = i
			place_choisie = -1
			_rafraichir())
		tabs.add_child(b)
		onglets.append(b)

	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", UI.boite(Color(0.06, 0.08, 0.2, 0.85), 18, 2, Color("3A4680")))
	col.add_child(cadre)
	var dedans := VBoxContainer.new()
	cadre.add_child(dedans)
	info = UI.texte("", 14)
	dedans.add_child(info)
	zone_equipe = HBoxContainer.new()
	zone_equipe.alignment = BoxContainer.ALIGNMENT_CENTER
	zone_equipe.add_theme_constant_override("separation", 6)
	dedans.add_child(zone_equipe)

	col.add_child(UI.texte("Touche une place, puis le guerrier à y mettre", 13, UI.TEXTE_DOUX))
	var defil := ScrollContainer.new()
	defil.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(defil)
	zone_liste = GridContainer.new()
	zone_liste.columns = 4
	zone_liste.add_theme_constant_override("h_separation", 10)
	zone_liste.add_theme_constant_override("v_separation", 10)
	defil.add_child(zone_liste)

	utiliser = UI.bouton("COMBATTRE AVEC CETTE ÉQUIPE", Color("F2A922"), Color("7A3E00"), Color.WHITE, 18)
	utiliser.custom_minimum_size = Vector2(0, 60)
	utiliser.pressed.connect(func():
		Sauvegarde.d.equipe_active = equipe_vue
		Sauvegarde.sauver()
		principal.aller("accueil"))
	col.add_child(utiliser)
	await get_tree().process_frame
	_rafraichir()


func _rafraichir() -> void:
	for i in 3:
		var actif: bool = i == equipe_vue
		var b: Button = onglets[i]
		for etat in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(etat, UI.boite(UI.OR if actif else Color("1F2850"), 12))
		b.add_theme_color_override("font_color", Color("3A2200") if actif else UI.TEXTE_DOUX)
		b.add_theme_color_override("font_hover_color", Color("3A2200") if actif else Color.WHITE)
	var equipe: Array = Sauvegarde.d.equipes[equipe_vue]
	var puissance := 0
	for uid in equipe:
		puissance += Data.puissance(Sauvegarde.guerrier(int(uid)))
	info.text = "Équipe %d · %d / 5 guerriers · Puissance %d" % [equipe_vue + 1, equipe.size(), puissance]
	utiliser.disabled = equipe.is_empty()

	for e in zone_equipe.get_children():
		e.queue_free()
	var l := (size.x - 28 - 24 - 24) / 5.0
	for i in 5:
		var case_: BaseButton
		if i < equipe.size():
			case_ = UI.carte(Sauvegarde.guerrier(int(equipe[i])), l)
		else:
			var vide := Button.new()
			vide.custom_minimum_size = Vector2(l, l * 1.333)
			vide.text = "+"
			vide.add_theme_font_size_override("font_size", 26)
			vide.add_theme_stylebox_override("normal", UI.boite(Color(0.06, 0.08, 0.2, 0.6), 12, 2, Color("3A4680")))
			case_ = vide
		case_.pressed.connect(_choisir_place.bind(i))
		if i == place_choisie:
			case_.modulate = Color(1.3, 1.25, 0.8)
			case_.pivot_offset = Vector2(l / 2, l * 0.66)
			case_.scale = Vector2(1.08, 1.08)
		zone_equipe.add_child(case_)

	for e in zone_liste.get_children():
		e.queue_free()
	var l2 := (size.x - 28 - 30) / 4.0
	for g in Sauvegarde.d.guerriers:
		var c := UI.carte(g, l2)
		if int(g.uid) in equipe.map(func(u): return int(u)):
			c.modulate = Color(0.55, 0.55, 0.65)
		c.pressed.connect(_choisir_guerrier.bind(int(g.uid)))
		zone_liste.add_child(c)


func _choisir_place(i: int) -> void:
	place_choisie = -1 if place_choisie == i else i
	_rafraichir()


func _choisir_guerrier(uid: int) -> void:
	var equipe: Array = Sauvegarde.d.equipes[equipe_vue]
	var deja := -1
	for k in equipe.size():
		if int(equipe[k]) == uid:
			deja = k
	if place_choisie == -1:
		# Sans place choisie : on ajoute ou on retire le guerrier
		if deja >= 0:
			equipe.remove_at(deja)
		elif equipe.size() < 5:
			equipe.append(uid)
		else:
			principal.message("Équipe complète : touche d'abord une place")
			return
	else:
		if deja >= 0 and place_choisie < equipe.size():
			var autre = equipe[place_choisie]
			equipe[place_choisie] = uid
			equipe[deja] = autre
		elif place_choisie < equipe.size():
			equipe[place_choisie] = uid
		elif deja < 0:
			equipe.append(uid)
		place_choisie = -1
	Sauvegarde.sauver()
	_rafraichir()
