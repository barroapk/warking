extends Control
# Accueil : le camp, l'equipe de bataille sur ses socles, Bataille et Match

var principal
var vies_label: Label
var pieces_label: Label
var ps_label: Label
var echelle = Vector2.ONE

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
	var braises = UI.particules(26, Color("FFB347"), false)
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

	var minuterie = Timer.new()
	minuterie.wait_time = 1.0
	minuterie.autostart = true
	minuterie.timeout.connect(_maj_compteurs)
	add_child(minuterie)
	_maj_compteurs()


func P(x: float, y: float) -> Vector2:
	return Vector2(x * echelle.x, y * echelle.y)


func _barre_haut() -> void:
	var barre = HBoxContainer.new()
	barre.position = P(12, 14)
	barre.size = Vector2(size.x - 24 * echelle.x, 40)
	barre.alignment = BoxContainer.ALIGNMENT_CENTER
	barre.add_theme_constant_override("separation", 10)
	add_child(barre)
	var v = UI.pastille("res://assets/ui/coeur.webp", "5")
	var p = UI.pastille("res://assets/ui/piece.webp", "0")
	var s = UI.pastille("res://assets/ui/ps.webp", "0")
	for el in [v, p, s]:
		el[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		barre.add_child(el[0])
	vies_label = v[1]
	pieces_label = p[1]
	ps_label = s[1]


func _titre() -> void:
	var titre = UI.texte("Camp de " + str(Sauvegarde.d.pseudo), 30, UI.OR, 8)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.position = P(0, 62)
	titre.size = Vector2(size.x, 40)
	add_child(titre)
	var niv = PanelContainer.new()
	niv.add_theme_stylebox_override("panel", UI.boite(UI.PANNEAU, 10))
	niv.add_child(UI.texte("Bataille niv %d · Match niv %d" % [int(Sauvegarde.d.niveau_bataille), int(Sauvegarde.d.niveau_match)], 13))
	add_child(niv)
	await get_tree().process_frame
	niv.position = Vector2((size.x - niv.size.x) / 2, P(0, 106).y)


func _equipe() -> void:
	var equipe: Array = Sauvegarde.equipe_active()
	# Le Heros du joueur va toujours au centre
	equipe.sort_custom(func(a, b): return a.id == Sauvegarde.d.heros and b.id != Sauvegarde.d.heros)
	var ordre = []
	for i in mini(equipe.size(), PLACES.size()):
		ordre.append([PLACES[i], equipe[i], i == 0])
	# Les plus eloignes d'abord pour que les plus proches passent devant
	ordre.sort_custom(func(a, b): return a[0].y < b[0].y)
	var rang = 0
	for o in ordre:
		_guerrier(o[1], o[0], o[2], 4 if o[2] else rang)
		if not o[2]:
			rang += 1


func _guerrier(g: Dictionary, place: Vector3, heros: bool, rang: int) -> void:
	var f: Dictionary = Data.fiche(g.id)
	var c = Data.couleur(f.nature)
	var l = place.z * echelle.x
	var pied = P(place.x, place.y)

	# Halo de la nature sous le socle, qui pulse
	var halo = UI.aura(UI.OR if heros else c, Vector2(l * 1.5, l * 0.55))
	halo.position = Vector2(pied.x - l * 0.75, pied.y - l * 0.12)
	halo.modulate.a = 0.0
	add_child(halo)
	var socle = UI.image(Data.socle(f.nature), Vector2(l, l * 0.6))
	socle.position = Vector2(pied.x - l / 2, pied.y - l * 0.18)
	socle.modulate.a = 0.0
	add_child(socle)

	var corps = TextureButton.new()
	corps.texture_normal = load(Data.image(g.id, int(g.stade)))
	corps.ignore_texture_size = true
	corps.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	corps.size = Vector2(l, l * 1.35)
	var repos = Vector2(pied.x - l / 2, pied.y - l * 1.35 + l * 0.05)
	corps.position = repos - Vector2(0, 520)
	corps.pivot_offset = Vector2(l / 2, l * 1.35)
	add_child(corps)

	var poussiere = UI.particules(18, c.lightened(0.3))
	poussiere.initial_velocity_min = 60.0
	poussiere.initial_velocity_max = 160.0
	poussiere.gravity = Vector2(0, 260)
	poussiere.direction = Vector2(0, -1)
	poussiere.spread = 80.0
	poussiere.position = pied
	add_child(poussiere)

	# Entree : chute du ciel, impact, ecrasement puis rebond
	var arrivee = 0.25 + rang * 0.18
	var t = create_tween()
	t.tween_interval(arrivee)
	t.tween_property(socle, "modulate:a", 1.0, 0.2)
	t.parallel().tween_property(halo, "modulate:a", 1.0, 0.3)
	t.tween_property(corps, "position", repos, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): poussiere.emitting = true)
	t.tween_property(corps, "scale", Vector2(1.18, 0.8), 0.07)
	t.tween_property(corps, "scale", Vector2(0.92, 1.1), 0.1)
	t.tween_property(corps, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		_posture(corps, halo, l)
		_actions(corps, halo, c, pied, l, heros))

	if heros:
		var etoiles = UI.particules(18, UI.OR, false)
		etoiles.lifetime = 1.6
		etoiles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		etoiles.emission_rect_extents = Vector2(l * 0.4, 6)
		etoiles.initial_velocity_min = 30.0
		etoiles.initial_velocity_max = 70.0
		etoiles.position = pied
		add_child(etoiles)
		create_tween().tween_callback(func(): etoiles.emitting = true).set_delay(arrivee + 0.6)

	corps.pressed.connect(func():
		_saut(corps, 40.0)
		principal.message("%s · niveau %d · %s" % [f.nom, int(g.niveau), Data.NATURES[f.nature].nom]))


# Posture de combat : rebond rapide, balancement, halo qui respire
func _posture(corps: Control, halo: Control, l: float) -> void:
	var rythme = randf_range(0.36, 0.46)
	var a = create_tween().set_loops()
	a.tween_property(corps, "scale", Vector2(0.98, 1.045), rythme).set_trans(Tween.TRANS_SINE)
	a.tween_property(corps, "scale", Vector2(1.02, 0.985), rythme).set_trans(Tween.TRANS_SINE)
	var b = create_tween().set_loops()
	b.tween_property(corps, "rotation_degrees", 2.5, rythme * 2.2).set_trans(Tween.TRANS_SINE)
	b.tween_property(corps, "rotation_degrees", -2.5, rythme * 2.2).set_trans(Tween.TRANS_SINE)
	var h = create_tween().set_loops()
	h.tween_property(halo, "scale", Vector2(1.15, 1.15), 0.9).set_trans(Tween.TRANS_SINE)
	h.tween_property(halo, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)


# Actions au hasard : saut, explosion de puissance, coup d'arme
func _actions(corps: Control, halo: Control, c: Color, pied: Vector2, l: float, heros: bool) -> void:
	await create_tween().tween_interval(randf_range(1.5, 4.0)).finished
	if not is_inside_tree():
		return
	match randi() % 3:
		0:
			_saut(corps, 30.0)
		1:
			var eclat = UI.particules(30, c.lightened(0.2))
			eclat.initial_velocity_min = 80.0
			eclat.initial_velocity_max = 220.0
			eclat.gravity = Vector2(0, -60)
			eclat.position = pied - Vector2(0, l * 0.6)
			add_child(eclat)
			eclat.emitting = true
			create_tween().tween_callback(eclat.queue_free).set_delay(2.0)
			var p = create_tween()
			p.tween_property(corps, "modulate", Color(1.8, 1.8, 1.8), 0.08)
			p.parallel().tween_property(halo, "scale", Vector2(1.6, 1.6), 0.15)
			p.tween_property(corps, "modulate", Color.WHITE, 0.3)
		2:
			var coup = create_tween()
			coup.tween_property(corps, "rotation_degrees", -12.0, 0.12).set_trans(Tween.TRANS_BACK)
			coup.tween_property(corps, "rotation_degrees", 9.0, 0.08)
			coup.tween_property(corps, "rotation_degrees", 0.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_actions(corps, halo, c, pied, l, heros)


func _saut(corps: Control, hauteur: float) -> void:
	var y = corps.position.y
	var s = create_tween()
	s.tween_property(corps, "scale", Vector2(1.12, 0.86), 0.07)
	s.tween_property(corps, "position:y", y - hauteur, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	s.parallel().tween_property(corps, "scale", Vector2(0.94, 1.08), 0.16)
	s.tween_property(corps, "position:y", y, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	s.tween_property(corps, "scale", Vector2(1.1, 0.9), 0.06)
	s.tween_property(corps, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _boutons() -> void:
	var puissance = 0
	for g in Sauvegarde.equipe_active():
		puissance += Data.puissance(g)
	var equipe = UI.bouton("Équipe %d  ·  Puissance %d  ·  Changer" % [int(Sauvegarde.d.equipe_active) + 1, puissance], Color("1B2148"), UI.OR, Color.WHITE, 14, false)
	equipe.custom_minimum_size = Vector2(0, 40)
	add_child(equipe)
	equipe.pressed.connect(func(): principal.aller("equipes"))

	var ligne = HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	ligne.position = P(14, 676)
	ligne.size = Vector2(size.x - 28 * echelle.x, 74)
	add_child(ligne)
	var bataille = UI.bouton("BATAILLE", Color("F2A922"), Color("7A3E00"), Color.WHITE, 24, true, "Gagne des EX")
	var bouton_match = UI.bouton("MATCH", Color("1FA8B8"), Color("0A4A5A"), Color.WHITE, 24, true, "Gagne des PS")
	for b in [bataille, bouton_match]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 74)
		ligne.add_child(b)
	bataille.pressed.connect(func():
		Sauvegarde.maj_vies()
		if int(Sauvegarde.d.vies) <= 0:
			principal.message("Plus de vies : une revient toutes les 25 minutes")
		elif Sauvegarde.equipe_active().is_empty():
			principal.message("Ton équipe est vide")
		else:
			principal.aller("bataille"))
	bouton_match.pressed.connect(func():
		Sauvegarde.maj_vies()
		if int(Sauvegarde.d.vies) <= 0:
			principal.message("Plus de vies : une revient toutes les 25 minutes")
		else:
			principal.aller("match3"))

	await get_tree().process_frame
	equipe.position = Vector2((size.x - equipe.size.x) / 2, P(0, 626).y)


func _navigation() -> void:
	var fond = PanelContainer.new()
	fond.add_theme_stylebox_override("panel", UI.boite(Color(0.04, 0.055, 0.14, 0.92), 18))
	fond.position = P(10, 772)
	fond.size = Vector2(size.x - 20 * echelle.x, 62 * echelle.y)
	add_child(fond)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	fond.add_child(h)
	for nom in ["Camp", "Équipes", "Collection", "Coffres"]:
		var actif: bool = nom == "Camp"
		var b = Button.new()
		b.text = nom
		b.flat = not actif
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", UI.OR if actif else UI.TEXTE_DOUX)
		if actif:
			b.add_theme_stylebox_override("normal", UI.boite(Color("2E3A72"), 14))
		else:
			var cible = {"Équipes": "equipes", "Collection": "collection", "Coffres": "coffres"}.get(nom, "")
			if cible != "":
				b.pressed.connect(func(): principal.aller(cible))
			else:
				b.pressed.connect(func(): principal.message("%s : prochaine version" % nom))
		h.add_child(b)


func _maj_compteurs() -> void:
	Sauvegarde.maj_vies()
	var vies = int(Sauvegarde.d.vies)
	if vies >= Sauvegarde.VIES_MAX:
		vies_label.text = "%d  pleine" % vies
	else:
		var s = Sauvegarde.secondes_avant_vie()
		vies_label.text = "%d  %02d:%02d" % [vies, s / 60, s % 60]
	pieces_label.text = str(int(Sauvegarde.d.pieces))
	ps_label.text = "%d PS" % int(Sauvegarde.d.ps)
