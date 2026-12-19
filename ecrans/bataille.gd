extends Control
# Bataille 5 contre 5 au tour par tour, camp par camp.
# Au debut du tour d'un camp, la recharge de ses guerriers baisse de 1.
# Les guerriers a 0 peuvent agir ; une attaque remet leur recharge a sa valeur.

var principal
var echelle = Vector2.ONE
var combattants: Array = []
var tour = 0
var camp_actif = ""
var occupe = false
var choisi: Dictionary = {}
var cible: Dictionary = {}
var fini = false

var panneau: PanelContainer
var titre_action: Label
var info_cible: Label
var boutons_attaque: Array = []
var bouton_special: BoutonPro
var bandeau: Label
var compteur_tour: Label
var marque_choisi: TextureRect
var fleche: Polygon2D

const CHAMPS := ["foret", "ruines", "lagune", "celeste"]
const LIMITE_TOURS := 40
const MPOS := [Vector2(118, 300), Vector2(118, 410), Vector2(118, 520), Vector2(48, 355), Vector2(48, 465)]
const EPOS := [Vector2(272, 300), Vector2(272, 410), Vector2(272, 520), Vector2(342, 355), Vector2(342, 465)]
const LARGEUR := 64.0


func _ready() -> void:
	await get_tree().process_frame
	echelle = Vector2(size.x / 390.0, size.y / 844.0)
	var champ: String = CHAMPS[(int(Sauvegarde.d.niveau_bataille) - 1) % 4]
	add_child(UI.fond_plein("res://assets/bataille/champ_%s.webp" % champ))
	var plateau = UI.image("res://assets/bataille/plateau_%s.webp" % champ)
	plateau.stretch_mode = TextureRect.STRETCH_SCALE
	var lp = 1100.0 * echelle.x
	plateau.size = Vector2(lp, lp * 0.533)
	plateau.position = Vector2(-355 * echelle.x, 178 * echelle.y)
	add_child(plateau)

	marque_choisi = UI.aura(UI.OR, Vector2(110, 44) * echelle.x)
	marque_choisi.visible = false
	add_child(marque_choisi)
	_preparer_equipes()
	fleche = Polygon2D.new()
	fleche.polygon = PackedVector2Array([Vector2(-10, -14), Vector2(10, -14), Vector2(0, 0)])
	fleche.color = Color("FF4D6D")
	fleche.visible = false
	fleche.z_index = 20
	add_child(fleche)
	var f = create_tween().set_loops()
	f.tween_property(fleche, "offset:y", -8.0, 0.35).set_trans(Tween.TRANS_SINE)
	f.tween_property(fleche, "offset:y", 0.0, 0.35).set_trans(Tween.TRANS_SINE)

	_haut()
	_panneau()
	await create_tween().tween_interval(0.9).finished
	_debut_tour("joueur")


func P(v: Vector2) -> Vector2:
	return Vector2(v.x * echelle.x, v.y * echelle.y)


# ---------- Mise en place ----------

func _preparer_equipes() -> void:
	var miens: Array = Sauvegarde.equipe_active()
	var niv = int(Sauvegarde.d.niveau_bataille)
	var nb_ennemis = mini(5, miens.size() + (1 if niv >= 3 else 0))
	var liste = []
	for i in miens.size():
		liste.append(_combattant(miens[i], "joueur", MPOS[i]))
	for i in nb_ennemis:
		var id: String = Data.HEROS[randi() % Data.HEROS.size()]
		var nv = maxi(1, niv + randi_range(-1, 1))
		var stade = 1
		for s in [2, 3, 4]:
			if nv >= Data.NIVEAU_EVOLUTION[s]:
				stade = s
		var g = {"uid": -1 - i, "id": id, "niveau": nv, "ex": 0, "ps": nv * 3, "stade": stade}
		liste.append(_combattant(g, "ennemi", EPOS[i]))
	combattants = liste
	# Les plus loin d'abord : ceux du bas passent devant
	var ordre = liste.duplicate()
	ordre.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for c in ordre:
		_creer_unite(c)


func _combattant(g: Dictionary, camp: String, pos: Vector2) -> Dictionary:
	var pv = Data.pv_max(g)
	return {
		"g": g, "f": Data.fiche(g.id), "camp": camp, "pos": pos,
		"pv": pv, "pv_max": pv, "puissance": Data.puissance(g),
		"compteur": 0, "a_joue": false, "vivant": true,
		"esquive": false, "bouclier": false, "vol_rapide": false, "special_fait": false,
	}


func _creer_unite(c: Dictionary) -> void:
	var l = LARGEUR * echelle.x
	var u = Control.new()
	u.position = P(c.pos)
	u.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(u)
	var socle = UI.image(Data.socle(c.f.nature), Vector2(l * 0.8, l * 0.48))
	socle.position = Vector2(-l * 0.4, -l * 0.16)
	u.add_child(socle)
	var corps = TextureButton.new()
	corps.texture_normal = load(Data.image(c.g.id, int(c.g.stade)))
	corps.ignore_texture_size = true
	corps.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	corps.size = Vector2(l, l * 1.35)
	corps.position = Vector2(-l / 2, -l * 1.35 + l * 0.05)
	corps.pivot_offset = Vector2(l / 2, l * 1.35)
	# Toutes les images regardent a droite : on retourne l'equipe adverse
	corps.flip_h = c.camp == "ennemi"
	corps.pressed.connect(_toucher.bind(c))
	u.add_child(corps)
	var barre = UI.barre(c.pv, c.pv_max, Color("5BE36A"), 7)
	barre.size = Vector2(l * 0.8, 7)
	barre.position = Vector2(-l * 0.4, -l * 1.35 - 6)
	u.add_child(barre)
	var etiquette = UI.texte("", 10, Color.WHITE, 3)
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette.size = Vector2(l * 1.2, 14)
	etiquette.position = Vector2(-l * 0.6, l * 0.3)
	u.add_child(etiquette)
	c.unite = u
	c.corps = corps
	c.barre = barre
	c.etiquette = etiquette
	# Posture de combat
	var r = randf_range(0.34, 0.44)
	var t = create_tween().set_loops()
	t.tween_property(corps, "scale", Vector2(0.98, 1.04), r).set_trans(Tween.TRANS_SINE)
	t.tween_property(corps, "scale", Vector2(1.02, 0.985), r).set_trans(Tween.TRANS_SINE)
	c.posture = t


func _haut() -> void:
	var gauche = PanelContainer.new()
	gauche.add_theme_stylebox_override("panel", UI.boite(UI.PANNEAU, 12))
	gauche.add_child(UI.texte("Bataille niv %d" % int(Sauvegarde.d.niveau_bataille), 14))
	gauche.position = P(Vector2(14, 14))
	add_child(gauche)
	var droite = PanelContainer.new()
	droite.add_theme_stylebox_override("panel", UI.boite(UI.PANNEAU, 12))
	compteur_tour = UI.texte("Tour 1", 14)
	droite.add_child(compteur_tour)
	add_child(droite)
	var fuir = UI.bouton("Abandonner", Color("5A1A22"), Color("2A0A10"), Color.WHITE, 12, false)
	fuir.pressed.connect(func():
		if not fini:
			_fin(false))
	add_child(fuir)
	bandeau = UI.texte("", 26, Color.WHITE, 8)
	bandeau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bandeau.size = Vector2(size.x, 40)
	bandeau.position = P(Vector2(0, 120))
	bandeau.modulate.a = 0.0
	bandeau.z_index = 30
	add_child(bandeau)
	await get_tree().process_frame
	droite.position = Vector2(size.x - droite.size.x - 14 * echelle.x, 14 * echelle.y)
	fuir.position = Vector2((size.x - fuir.size.x) / 2, 14 * echelle.y)


func _panneau() -> void:
	panneau = PanelContainer.new()
	var st = UI.boite(Color(0.04, 0.055, 0.14, 0.95), 22)
	st.corner_radius_bottom_left = 0
	st.corner_radius_bottom_right = 0
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 12
	st.content_margin_bottom = 14
	panneau.add_theme_stylebox_override("panel", st)
	panneau.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panneau.offset_top = -220 * echelle.y
	panneau.z_index = 10
	add_child(panneau)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panneau.add_child(v)
	var h = HBoxContainer.new()
	titre_action = UI.texte("", 18, Color.WHITE, 5)
	titre_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(titre_action)
	info_cible = UI.texte("", 12, UI.TEXTE_DOUX)
	h.add_child(info_cible)
	v.add_child(h)
	var grille = GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 8)
	grille.add_theme_constant_override("v_separation", 8)
	v.add_child(grille)
	for i in 4:
		var b = UI.bouton("", Color("2A3366"), Color("151A40"), Color.WHITE, 13, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(_attaquer.bind(i))
		grille.add_child(b)
		boutons_attaque.append(b)
	bouton_special = UI.bouton("", UI.OR, UI.OR_FONCE, Color("3A2200"), 15)
	bouton_special.custom_minimum_size = Vector2(0, 46)
	bouton_special.pressed.connect(_specialite)
	v.add_child(bouton_special)


# ---------- Deroulement ----------

func _vivants(camp: String) -> Array:
	return combattants.filter(func(c): return c.camp == camp and c.vivant)


func _debut_tour(camp: String) -> void:
	if fini:
		return
	camp_actif = camp
	if camp == "joueur":
		tour += 1
		compteur_tour.text = "Tour %d · %d s" % [tour, tour * 5]
		if tour > LIMITE_TOURS:
			_fin_limite()
			return
	for c in _vivants(camp):
		c.compteur = maxi(0, int(c.compteur) - 1)
		c.a_joue = false
	_maj_etiquettes()
	await _annoncer("Ton tour" if camp == "joueur" else "Tour ennemi", UI.TURQUOISE if camp == "joueur" else Color("FF4D6D"))
	var prets = _prets(camp)
	if prets.is_empty():
		await _annoncer("Aucun guerrier prêt", UI.TEXTE_DOUX)
		_debut_tour("ennemi" if camp == "joueur" else "joueur")
		return
	if camp == "joueur":
		_choisir(prets[0])
		if cible.is_empty() or not cible.vivant:
			_viser(_meilleure_cible(choisi, _vivants("ennemi")))
		_activer_panneau(true)
	else:
		_activer_panneau(false)
		_tour_ennemi()


func _prets(camp: String) -> Array:
	return _vivants(camp).filter(func(c): return int(c.compteur) == 0 and not c.a_joue)


func _choisir(c: Dictionary) -> void:
	choisi = c
	var l = LARGEUR * echelle.x
	marque_choisi.size = Vector2(l * 1.7, l * 0.62)
	marque_choisi.pivot_offset = marque_choisi.size / 2
	marque_choisi.position = c.unite.position - Vector2(l * 0.85, l * 0.2)
	marque_choisi.visible = true
	_maj_panneau()


func _viser(c: Dictionary) -> void:
	cible = c
	if c.is_empty():
		fleche.visible = false
		return
	var l = LARGEUR * echelle.x
	fleche.position = c.unite.position - Vector2(0, l * 1.5)
	fleche.visible = true
	_maj_panneau()


func _toucher(c: Dictionary) -> void:
	if occupe or fini or camp_actif != "joueur":
		return
	if c.camp == "ennemi" and c.vivant:
		_viser(c)
	elif c.camp == "joueur" and c.vivant and int(c.compteur) == 0 and not c.a_joue:
		_choisir(c)
	elif c.camp == "joueur" and c.vivant:
		principal.message("%s est prêt dans %d tour(s)" % [c.f.nom, int(c.compteur)])


func _maj_panneau() -> void:
	if choisi.is_empty():
		return
	titre_action.text = "%s attaque" % choisi.f.nom
	info_cible.text = "Cible : %s" % (cible.f.nom if not cible.is_empty() else "-")
	for i in 4:
		var a: Dictionary = choisi.f.attaques[i]
		var bonus = ""
		if not cible.is_empty():
			var m = Data.bonus_nature(choisi.f.nature, cible.f.nature)
			if m > 1.0:
				bonus = "  ×1,5 !"
		boutons_attaque[i].text = "%s\n%d %% · recharge %d%s" % [a.nom, int(a.force * 100), int(a.recharge), bonus]
	bouton_special.text = "Spécialité : %s" % choisi.f.specialite.nom if not choisi.special_fait else "Spécialité utilisée"
	bouton_special.disabled = choisi.special_fait


func _activer_panneau(actif: bool) -> void:
	panneau.create_tween().tween_property(panneau, "modulate:a", 1.0 if actif else 0.45, 0.2)
	for b in boutons_attaque:
		b.disabled = not actif
	if not actif:
		bouton_special.disabled = true
		marque_choisi.visible = false
		fleche.visible = false


func _attaquer(i: int) -> void:
	if occupe or fini or camp_actif != "joueur" or choisi.is_empty():
		return
	if cible.is_empty() or not cible.vivant:
		_viser(_meilleure_cible(choisi, _vivants("ennemi")))
	occupe = true
	_activer_panneau(false)
	var a: Dictionary = choisi.f.attaques[i]
	await _executer(choisi, cible, a)
	occupe = false
	if _verifier_fin():
		return
	var prets = _prets("joueur")
	if prets.is_empty():
		_debut_tour("ennemi")
	else:
		_choisir(prets[0])
		if not cible.vivant:
			_viser(_meilleure_cible(choisi, _vivants("ennemi")))
		_activer_panneau(true)


func _specialite() -> void:
	if occupe or choisi.is_empty() or choisi.special_fait:
		return
	choisi.special_fait = true
	var allies = _vivants(choisi.camp)
	match choisi.g.id:
		"loup_blanc":
			for c in allies:
				var soin = int(c.pv_max * 0.25)
				c.pv = mini(c.pv_max, c.pv + soin)
				_maj_barre(c)
				_nombre(c, "+%d" % soin, Color("5BE36A"))
				_eclat(c, Color("5BE36A"))
		"sirocco":
			choisi.esquive = true
			_nombre(choisi, "Mirage", UI.OR)
		"nerea":
			var faible: Dictionary = allies[0]
			for c in allies:
				if float(c.pv) / c.pv_max < float(faible.pv) / faible.pv_max:
					faible = c
			faible.bouclier = true
			_nombre(faible, "Bouclier", Color("7CE3FF"))
			_eclat(faible, Color("7CE3FF"))
		"zenith":
			choisi.vol_rapide = true
			_nombre(choisi, "Vol rapide", UI.OR)
	_maj_panneau()


func _tour_ennemi() -> void:
	occupe = true
	for e in _prets("ennemi"):
		if fini:
			return
		if not e.vivant:
			continue
		var cibles = _vivants("joueur")
		if cibles.is_empty():
			break
		var t = _meilleure_cible(e, cibles)
		# Plus l'ennemi est haut niveau, plus il choisit ses grosses attaques
		var choix: Array = e.f.attaques.duplicate()
		var a: Dictionary = choix[mini(3, randi() % (2 + mini(2, int(Sauvegarde.d.niveau_bataille) / 3)))]
		await create_tween().tween_interval(0.35).finished
		await _executer(e, t, a)
		e.a_joue = true
		if _verifier_fin():
			occupe = false
			return
	occupe = false
	_debut_tour("joueur")


func _meilleure_cible(attaquant: Dictionary, cibles: Array) -> Dictionary:
	if cibles.is_empty():
		return {}
	var meilleure: Dictionary = cibles[0]
	var score_max = -INF
	for c in cibles:
		var score = Data.bonus_nature(attaquant.f.nature, c.f.nature) * 100.0 - float(c.pv) / c.pv_max * 60.0
		if score > score_max:
			score_max = score
			meilleure = c
	return meilleure


# ---------- Attaque et animations ----------

func _executer(att: Dictionary, cib: Dictionary, a: Dictionary) -> void:
	var depart: Vector2 = att.unite.position
	var sens = 1.0 if att.camp == "joueur" else -1.0
	var arrivee: Vector2 = cib.unite.position - Vector2(sens * 46 * echelle.x, 0)
	att.unite.z_index = 15
	var t = create_tween()
	t.tween_property(att.corps, "scale", Vector2(1.12, 0.88), 0.08)
	t.tween_property(att.unite, "position", arrivee, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(att.corps, "scale", Vector2.ONE, 0.18)
	await t.finished

	var mult = Data.bonus_nature(att.f.nature, cib.f.nature)
	var degats = int(att.puissance * float(a.force) * mult * randf_range(0.9, 1.1) * 2.5)
	if cib.esquive:
		cib.esquive = false
		degats = 0
		_nombre(cib, "Esquive !", UI.OR)
	elif cib.bouclier:
		cib.bouclier = false
		degats = int(degats * 0.3)
	if degats > 0:
		cib.pv = maxi(0, int(cib.pv) - degats)
		_impact(cib, att.f.nature, mult > 1.0)
		var texte = "-%d" % degats
		if mult > 1.0:
			texte = "-%d  Super efficace !" % degats
		_nombre(cib, texte, UI.OR if mult > 1.0 else Color.WHITE, 22 if mult > 1.0 else 18)
		if a.get("effet", "") == "ralentir" and cib.pv > 0:
			cib.compteur = int(cib.compteur) + 1
			_nombre(cib, "Ralenti", Color("7CE3FF"), 13, 26)
		_maj_barre(cib)

	var r = create_tween()
	r.tween_property(att.unite, "position", depart, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await r.finished
	att.unite.z_index = 0
	var rejoue: bool = att.vol_rapide
	att.vol_rapide = false
	att.compteur = 0 if rejoue else int(a.recharge)
	# Un guerrier n'agit qu'une fois par tour, sauf avec Vol rapide
	att.a_joue = not rejoue
	if cib.pv <= 0 and cib.vivant:
		_ko(cib)
	_maj_etiquettes()


func _impact(c: Dictionary, nature: String, fort: bool) -> void:
	var corps: TextureButton = c.corps
	var t = create_tween()
	t.tween_property(corps, "modulate", Color(3, 3, 3) if fort else Color(2, 1.2, 1.2), 0.05)
	t.tween_property(corps, "modulate", Color.WHITE, 0.2)
	var base: Vector2 = corps.position
	var s = create_tween()
	for i in 4:
		s.tween_property(corps, "position:x", base.x + (6 if i % 2 == 0 else -6), 0.03)
	s.tween_property(corps, "position:x", base.x, 0.03)
	_eclat(c, Data.couleur(nature), 40 if fort else 22)


func _eclat(c: Dictionary, couleur: Color, nb := 22) -> void:
	Son.jouer("coup", randf_range(0.9, 1.15))
	var p = UI.particules(nb, couleur.lightened(0.2))
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 240.0
	p.gravity = Vector2(0, 300)
	p.z_index = 25
	p.position = c.unite.position - Vector2(0, LARGEUR * echelle.x * 0.6)
	add_child(p)
	p.emitting = true
	create_tween().tween_callback(p.queue_free).set_delay(2.0)


func _nombre(c: Dictionary, t: String, couleur: Color, taille := 18, decalage := 0) -> void:
	var l = UI.texte(t, taille, couleur, 5)
	l.z_index = 40
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(200, 30)
	l.position = c.unite.position - Vector2(100, LARGEUR * echelle.x * 1.6 - decalage)
	add_child(l)
	l.pivot_offset = Vector2(100, 15)
	l.scale = Vector2(0.5, 0.5)
	var tw = create_tween()
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.12).set_trans(Tween.TRANS_BACK)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.tween_property(l, "position:y", l.position.y - 40, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.tween_callback(l.queue_free)


func _maj_barre(c: Dictionary) -> void:
	var b: ProgressBar = c.barre
	b.create_tween().tween_property(b, "value", float(c.pv), 0.3)
	var plein: StyleBoxFlat = b.get_theme_stylebox("fill").duplicate()
	plein.bg_color = Color("FF4D6D") if float(c.pv) / c.pv_max < 0.35 else Color("5BE36A")
	b.add_theme_stylebox_override("fill", plein)


func _ko(c: Dictionary) -> void:
	c.vivant = false
	c.posture.kill()
	var t = create_tween()
	t.tween_property(c.corps, "rotation_degrees", 80.0 if c.camp == "joueur" else -80.0, 0.35).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(c.unite, "modulate", Color(0.4, 0.4, 0.5, 0.55), 0.5)
	c.etiquette.text = "K.O."


func _maj_etiquettes() -> void:
	for c in combattants:
		if not c.vivant:
			continue
		var n = int(c.compteur)
		c.etiquette.text = "Prêt" if n == 0 else "%d tour%s" % [n, "s" if n > 1 else ""]
		c.etiquette.add_theme_color_override("font_color", Color("5BE36A") if n == 0 else UI.TEXTE_DOUX)


func _annoncer(t: String, couleur: Color) -> void:
	bandeau.text = t
	bandeau.add_theme_color_override("font_color", couleur)
	bandeau.pivot_offset = bandeau.size / 2
	bandeau.scale = Vector2(1.6, 1.6)
	var tw = create_tween()
	tw.tween_property(bandeau, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(bandeau, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.5)
	tw.tween_property(bandeau, "modulate:a", 0.0, 0.2)
	await tw.finished


# ---------- Fin de bataille ----------

func _verifier_fin() -> bool:
	if _vivants("ennemi").is_empty():
		_fin(true)
		return true
	if _vivants("joueur").is_empty():
		_fin(false)
		return true
	return false


func _part_de_vie(camp: String) -> float:
	var total = 0.0
	for c in combattants:
		if c.camp == camp:
			total += float(c.pv) / float(c.pv_max)
	return total


func _fin_limite() -> void:
	_fin(_part_de_vie("joueur") >= _part_de_vie("ennemi"))


func _ex_par_victoire(niveau: int) -> int:
	if niveau < 10:
		return 40
	if niveau < 20:
		return 25
	if niveau < 35:
		return 15
	return 10


func _fin(victoire: bool) -> void:
	if fini:
		return
	fini = true
	Son.jouer("victoire" if victoire else "defaite")
	occupe = true
	_activer_panneau(false)
	var gains = []
	var pieces = 0
	var ps = 0
	for c in combattants:
		if c.camp != "joueur":
			continue
		var g: Dictionary = Sauvegarde.guerrier(int(c.g.uid))
		var ex = _ex_par_victoire(int(g.niveau)) if victoire else 5
		g.ex = int(g.ex) + ex
		var monte = 0
		while int(g.ex) >= 100 and int(g.niveau) < 50:
			g.ex = int(g.ex) - 100
			g.niveau = int(g.niveau) + 1
			monte += 1
		if victoire:
			g.victoires = int(g.get("victoires", 0)) + 1
		gains.append([g, ex, monte])
	var etoiles = 0
	if victoire:
		var survivants = _vivants("joueur").size()
		var engages = 0
		for c in combattants:
			if c.camp == "joueur":
				engages += 1
		if survivants == engages:
			etoiles = 3
		elif survivants >= 3:
			etoiles = 2
		else:
			etoiles = 1
		pieces = 60 + 10 * int(Sauvegarde.d.niveau_bataille) + etoiles * 10
		ps = 5
		Sauvegarde.d.pieces = int(Sauvegarde.d.pieces) + pieces
		Sauvegarde.d.ps = int(Sauvegarde.d.ps) + ps
		Sauvegarde.d.niveau_bataille = int(Sauvegarde.d.niveau_bataille) + 1
	else:
		Sauvegarde.perdre_vie()
	Sauvegarde.sauver()
	await create_tween().tween_interval(0.6).finished
	_ecran_fin(victoire, etoiles, gains, pieces, ps)


func _etoile(rayon: float, couleur: Color) -> Polygon2D:
	var p = Polygon2D.new()
	var pts = PackedVector2Array()
	for i in 10:
		var r = rayon if i % 2 == 0 else rayon * 0.45
		var a = -PI / 2 + i * PI / 5
		pts.append(Vector2(cos(a), sin(a)) * r)
	p.polygon = pts
	p.color = couleur
	return p


func _ecran_fin(victoire: bool, etoiles: int, gains: Array, pieces: int, ps: int) -> void:
	var voile = ColorRect.new()
	voile.color = Color(0.02, 0.03, 0.08, 0.0)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.z_index = 50
	add_child(voile)
	voile.create_tween().tween_property(voile, "color:a", 0.9, 0.3)
	var col = VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 20
	col.offset_right = -20
	col.offset_top = 150 * echelle.y
	col.offset_bottom = -20
	col.add_theme_constant_override("separation", 16)
	voile.add_child(col)

	if victoire:
		for i in 3:
			var e = _etoile(30 * echelle.x, UI.OR if i < etoiles else Color("3A4680"))
			e.position = Vector2(size.x / 2 + (i - 1) * 76 * echelle.x, (90 - (14 if i == 1 else 0)) * echelle.y)
			e.scale = Vector2.ZERO
			voile.add_child(e)
			var te = create_tween()
			te.tween_interval(0.3 + i * 0.25)
			te.tween_property(e, "scale", Vector2(1.3, 1.3), 0.15).set_trans(Tween.TRANS_BACK)
			te.tween_property(e, "scale", Vector2.ONE, 0.1)
	var titre = UI.texte("VICTOIRE" if victoire else "DÉFAITE", 48, UI.OR if victoire else Color("FF4D6D"), 10)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titre)
	var sous = UI.texte("Bataille gagnée en %d tours" % tour if victoire else "Tu perds une vie", 15, UI.TEXTE_DOUX)
	sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sous)

	var ligne = HBoxContainer.new()
	ligne.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne.add_theme_constant_override("separation", 8)
	col.add_child(ligne)
	for gain in gains:
		var v = VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		var img = UI.image(Data.image(gain[0].id, int(gain[0].stade)), Vector2(58, 70))
		v.add_child(img)
		var ex = UI.texte("+%d EX" % gain[1], 12, Color("C9A8FF"))
		ex.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ex)
		if gain[2] > 0:
			var nv = UI.texte("Niveau %d !" % int(gain[0].niveau), 12, UI.OR, 3)
			nv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(nv)
		ligne.add_child(v)

	if victoire:
		var gains_l = HBoxContainer.new()
		gains_l.alignment = BoxContainer.ALIGNMENT_CENTER
		gains_l.add_theme_constant_override("separation", 14)
		col.add_child(gains_l)
		for el in [["res://assets/ui/piece.webp", "+%d" % pieces], ["res://assets/ui/ps.webp", "+%d PS" % ps]]:
			var p = PanelContainer.new()
			p.add_theme_stylebox_override("panel", UI.boite(Color("1F2850"), 14))
			var h = HBoxContainer.new()
			h.add_child(UI.image(el[0], Vector2(30, 30)))
			h.add_child(UI.texte(el[1], 20, Color.WHITE, 4))
			p.add_child(h)
			gains_l.add_child(p)

	var espace = Control.new()
	espace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(espace)
	var suite: BoutonPro
	if victoire:
		suite = UI.bouton("BATAILLE SUIVANTE", Color("F2A922"), Color("7A3E00"), Color.WHITE, 22)
	else:
		suite = UI.bouton("RÉESSAYER", Color("F2A922"), Color("7A3E00"), Color.WHITE, 22, true, "Il te reste %d vie(s)" % int(Sauvegarde.d.vies))
		suite.disabled = int(Sauvegarde.d.vies) <= 0
	suite.custom_minimum_size = Vector2(0, 64)
	suite.pressed.connect(func(): principal.aller("bataille"))
	col.add_child(suite)
	var camp = UI.bouton("RETOUR AU CAMP", Color("1B2148"), Color("3A4680"), Color.WHITE, 16, false)
	camp.custom_minimum_size = Vector2(0, 50)
	camp.pressed.connect(func(): principal.aller("accueil"))
	col.add_child(camp)
	col.modulate.a = 0.0
	col.create_tween().tween_property(col, "modulate:a", 1.0, 0.4).set_delay(0.2)
	if victoire:
		var pluie = UI.particules(90, UI.OR)
		pluie.position = Vector2(size.x / 2, size.y * 0.15)
		pluie.z_index = 60
		add_child(pluie)
		pluie.emitting = true
