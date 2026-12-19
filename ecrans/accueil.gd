extends Control
# Accueil : le camp, l'equipe de bataille sur ses socles, Bataille et Match

var principal
var vies_label: Label
var pieces_label: Label
var ps_label: Label
var echelle := Vector2.ONE

# Places sur la place du camp (maquette 390 x 844) : x, pied, largeur
const PLACES := [
	Vector3(195, 600, 130),  # le Heros, devant au centre
	Vector3(62, 572, 90),
	Vector3(328, 572, 90),
	Vector3(112, 478, 86),
	Vector3(280, 478, 86),
]


func _ready() -> void:
	Sauvegarde.maj_vies()
	add_child(UI.fond_plein("res://assets/decors/decor_camp.webp"))

	# Braises qui montent doucement dans le camp
	var braises := UI.particules(26, Color("FFB347"), false)
	braises.lifetime = 6.0
	braises.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	braises.emission_rect_extents = Vector2(200, 10)
	braises.scale_amount_min = 1.5
	braises.scale_amount_max = 3.0
	add_child(braises)

	await get_tree().process_frame
	echelle = Vector2(size.x / 390.0, size.y / 844.0)
	braises.position = Vector2(size.x / 2, size.y * 0.75)
	braises.emitting = true

	_barre_haut()
	_titre()
	_equipe()
	_boutons()
	_navigation()

	var minuterie := Timer.new()
	minuterie.wait_time = 1.0
	minuterie.autostart = true
	minuterie.timeout.connect(_maj_compteurs)
	add_child(minuterie)
	_maj_compteurs()


func P(x: float, y: float) -> Vector2:
	return Vector2(x * echelle.x, y * echelle.y)


func _barre_haut() -> void:
	var barre := HBoxContainer.new()
	barre.position = P(12, 14)
	barre.size = Vector2(size.x - 24 * echelle.x, 40)
	barre.alignment = BoxContainer.ALIGNMENT_CENTER
	barre.add_theme_constant_override("separation", 10)
	add_child(barre)
	var v := UI.pastille("res://assets/ui/coeur.webp", "5")
	var p := UI.pastille("res://assets/ui/piece.webp", "0")
	var s := UI.pastille("res://assets/ui/ps.webp", "0")
	for el in [v, p, s]:
		el[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		barre.add_child(el[0])
	vies_label = v[1]
	pieces_label = p[1]
	ps_label = s[1]


func _titre() -> void:
	var titre := UI.texte("Camp de " + str(Sauvegarde.d.pseudo), 30, UI.OR, 8)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.position = P(0, 62)
	titre.size = Vector2(size.x, 40)
	add_child(titre)
	var niv := PanelContainer.new()
	niv.add_theme_stylebox_override("panel", UI.boite(UI.PANNEAU, 10))
	niv.add_child(UI.texte("Bataille niv %d · Match niv %d" % [int(Sauvegarde.d.niveau_bataille), int(Sauvegarde.d.niveau_match)], 13))
	add_child(niv)
	await get_tree().process_frame
	niv.position = Vector2((size.x - niv.size.x) / 2, P(0, 106).y)


func _equipe() -> void:
	var equipe: Array = Sauvegarde.equipe_active()
	# Le Heros du joueur va toujours au centre
	equipe.sort_custom(func(a, b): return a.id == Sauvegarde.d.heros and b.id != Sauvegarde.d.heros)
	var ordre := []
	for i in mini(equipe.size(), PLACES.size()):
		ordre.append([PLACES[i], equipe[i], i == 0])
	# Les plus eloignes d'abord pour que les plus proches passent devant
	ordre.sort_custom(func(a, b): return a[0].y < b[0].y)
	for o in ordre:
		_guerrier(o[1], o[0], o[2])


func _guerrier(g: Dictionary, place: Vector3, heros: bool) -> void:
	var f: Dictionary = Data.fiche(g.id)
	var l := place.z * echelle.x
	var pied := P(place.x, place.y)
	var socle := UI.image(Data.socle(f.nature), Vector2(l, l * 0.6))
	socle.position = Vector2(pied.x - l / 2, pied.y - l * 0.18)
	add_child(socle)

	var corps := TextureButton.new()
	corps.texture_normal = load(Data.image(g.id, int(g.stade)))
	corps.ignore_texture_size = true
	corps.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	corps.size = Vector2(l, l * 1.35)
	corps.position = Vector2(pied.x - l / 2, pied.y - l * 1.35 + l * 0.05)
	corps.pivot_offset = Vector2(l / 2, l * 1.35)
	add_child(corps)
	if heros:
		corps.self_modulate = Color(1.08, 1.05, 0.95)
		var halo := UI.particules(14, UI.OR, false)
		halo.lifetime = 2.0
		halo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		halo.emission_rect_extents = Vector2(l * 0.35, 4)
		halo.position = pied
		add_child(halo)
		halo.emitting = true

	# Respiration au repos, decalee pour chaque guerrier
	var t := create_tween().set_loops()
	t.tween_interval(randf_range(0.0, 0.8))
	t.tween_property(corps, "scale", Vector2(1.0, 1.035), 1.1).set_trans(Tween.TRANS_SINE)
	t.tween_property(corps, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_SINE)

	corps.pressed.connect(func():
		var s := create_tween()
		s.tween_property(corps, "position:y", corps.position.y - 18, 0.12).set_ease(Tween.EASE_OUT)
		s.tween_property(corps, "position:y", corps.position.y, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		principal.message("%s · niveau %d · %s" % [f.nom, int(g.niveau), Data.NATURES[f.nature].nom]))


func _boutons() -> void:
	var puissance := 0
	for g in Sauvegarde.equipe_active():
		puissance += Data.puissance(g)
	var equipe := UI.bouton("Équipe %d · Puissance %d   Changer" % [int(Sauvegarde.d.equipe_active) + 1, puissance], Color(0.04, 0.055, 0.14, 0.9), UI.OR, Color.WHITE, 14)
	equipe.custom_minimum_size = Vector2(0, 40)
	add_child(equipe)
	equipe.pressed.connect(func(): principal.message("Écran Équipes : prochaine version"))

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	ligne.position = P(14, 676)
	ligne.size = Vector2(size.x - 28 * echelle.x, 74)
	add_child(ligne)
	var bataille := UI.bouton("Bataille\nGagne des EX", UI.OR, UI.OR_FONCE, Color("3A2200"), 22)
	var bouton_match := UI.bouton("Match\nGagne des PS", UI.TURQUOISE, UI.TURQUOISE_FONCE, Color("062F2B"), 22)
	for b in [bataille, bouton_match]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 74)
		ligne.add_child(b)
	bataille.pressed.connect(func(): principal.message("La bataille arrive à la prochaine version"))
	bouton_match.pressed.connect(func(): principal.message("Le Match arrive à la prochaine version"))

	await get_tree().process_frame
	equipe.position = Vector2((size.x - equipe.size.x) / 2, P(0, 626).y)


func _navigation() -> void:
	var fond := PanelContainer.new()
	fond.add_theme_stylebox_override("panel", UI.boite(Color(0.04, 0.055, 0.14, 0.92), 18))
	fond.position = P(10, 772)
	fond.size = Vector2(size.x - 20 * echelle.x, 62 * echelle.y)
	add_child(fond)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	fond.add_child(h)
	for nom in ["Camp", "Équipes", "Collection", "Coffres"]:
		var actif: bool = nom == "Camp"
		var b := Button.new()
		b.text = nom
		b.flat = not actif
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", UI.OR if actif else UI.TEXTE_DOUX)
		if actif:
			b.add_theme_stylebox_override("normal", UI.boite(Color("2E3A72"), 14))
		else:
			b.pressed.connect(func(): principal.message("%s : prochaine version" % nom))
		h.add_child(b)


func _maj_compteurs() -> void:
	Sauvegarde.maj_vies()
	var vies := int(Sauvegarde.d.vies)
	if vies >= Sauvegarde.VIES_MAX:
		vies_label.text = "%d  pleine" % vies
	else:
		var s := Sauvegarde.secondes_avant_vie()
		vies_label.text = "%d  %02d:%02d" % [vies, s / 60, s % 60]
	pieces_label.text = str(int(Sauvegarde.d.pieces))
	ps_label.text = "%d PS" % int(Sauvegarde.d.ps)
