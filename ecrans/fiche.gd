extends Control
# Fiche d'un guerrier : stats, attaques, specialite, PS et evolution

var principal
var g: Dictionary
var f: Dictionary
var contenu: VBoxContainer
var portrait: TextureRect
var panneau: Panel


func _ready() -> void:
	g = Sauvegarde.guerrier(int(principal.params.get("uid", 0)))
	if g.is_empty():
		g = Sauvegarde.d.guerriers[0]
	f = Data.fiche(g.id)
	UI.fond_sombre(self)
	var defil := ScrollContainer.new()
	defil.set_anchors_preset(Control.PRESET_FULL_RECT)
	defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(defil)
	contenu = VBoxContainer.new()
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenu.add_theme_constant_override("separation", 10)
	var marge := MarginContainer.new()
	marge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for cote in ["left", "right", "top", "bottom"]:
		marge.add_theme_constant_override("margin_" + cote, 14)
	marge.add_child(contenu)
	defil.add_child(marge)
	_construire()


func _construire() -> void:
	for e in contenu.get_children():
		e.queue_free()
	var rarete: Dictionary = Data.RARETES[f.rarete]
	contenu.add_child(UI.entete(principal, f.nom, "%s · %s" % [rarete.nom, Data.NATURES[f.nature].nom], "collection"))

	# Portrait sur fond de nature
	panneau = Panel.new()
	panneau.custom_minimum_size = Vector2(0, 280)
	panneau.add_theme_stylebox_override("panel", UI.boite(Color(Data.couleur(f.nature), 0.28), 20, 2, Color(Data.couleur(f.nature), 0.7)))
	contenu.add_child(panneau)
	var aura := UI.aura(Data.couleur(f.nature), Vector2(300, 220))
	aura.position = Vector2(30, 40)
	panneau.add_child(aura)
	portrait = UI.image(Data.image(g.id, int(g.stade)))
	portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait.offset_top = 8
	portrait.offset_bottom = -8
	panneau.add_child(portrait)
	var stade := UI.texte("Stade %d / %d" % [int(g.stade), int(rarete.stades)], 13)
	var ps := PanelContainer.new()
	ps.add_theme_stylebox_override("panel", UI.boite(UI.NUIT, 10))
	ps.add_child(stade)
	ps.position = Vector2(10, 10)
	panneau.add_child(ps)
	var nat := UI.badge_nature(f.nature)
	nat.position = Vector2(10, 44)
	panneau.add_child(nat)

	# Chiffres
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	contenu.add_child(ligne)
	ligne.add_child(_case("Niveau", str(int(g.niveau))))
	ligne.add_child(_case("Vie", "%d PV" % Data.pv_max(g)))
	ligne.add_child(_case("Victoires", str(int(g.get("victoires", 0)))))

	var pui := Data.puissance(g)
	var lim := Data.puissance_limite(g)
	contenu.add_child(_ligne_barre("Puissance (limite du niveau)", "%d / %d" % [pui, lim], pui, lim, Color("FF7A45")))
	contenu.add_child(_ligne_barre("Expérience", "%d / 100 EX" % int(g.ex), int(g.ex), 100, Color("A77BFF")))

	contenu.add_child(UI.texte("4 attaques", 20, Color.WHITE, 5))
	for a in f.attaques:
		contenu.add_child(_attaque(a))
	var spec := PanelContainer.new()
	spec.add_theme_stylebox_override("panel", UI.boite(Color("3A2A10"), 12, 2, UI.OR))
	var st := UI.texte("Spécialité · %s : %s" % [f.specialite.nom, f.specialite.texte], 13, UI.OR)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spec.add_child(st)
	contenu.add_child(spec)

	# Actions
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	actions.custom_minimum_size = Vector2(0, 66)
	contenu.add_child(actions)
	var donner := UI.bouton("DONNER 5 PS", Color("3FB8E8"), Color("0E5470"), Color.WHITE, 18, true, "Tu as %d PS" % int(Sauvegarde.d.ps))
	donner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	donner.disabled = int(Sauvegarde.d.ps) < 5 or pui >= lim
	donner.pressed.connect(_donner_ps)
	actions.add_child(donner)
	var evo := _condition_evolution()
	var evoluer := UI.bouton("ÉVOLUER", Color("B15CFF"), Color("4A1A80"), Color.WHITE, 18, true, evo.texte)
	evoluer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	evoluer.disabled = not evo.ok
	evoluer.pressed.connect(_evoluer)
	actions.add_child(evoluer)


func _case(titre: String, valeur: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UI.boite(Color("1F2850"), 12))
	var v := VBoxContainer.new()
	v.add_child(UI.texte(titre, 12, UI.TEXTE_DOUX))
	v.add_child(UI.texte(valeur, 20, Color.WHITE, 4))
	p.add_child(v)
	return p


func _ligne_barre(titre: String, val: String, v: float, m: float, c: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	var h := HBoxContainer.new()
	var t := UI.texte(titre, 13, UI.TEXTE_DOUX)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(UI.texte(val, 13))
	box.add_child(h)
	var b := UI.barre(0, m, c)
	box.add_child(b)
	b.create_tween().tween_property(b, "value", v, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return box


func _attaque(a: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.boite(Color("1F2850"), 12))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var pastille := Panel.new()
	pastille.custom_minimum_size = Vector2(34, 34)
	pastille.add_theme_stylebox_override("panel", UI.boite(Data.couleur(f.nature), 10))
	h.add_child(pastille)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	v.add_child(UI.texte(a.nom, 15))
	var effet := " · ralentit" if a.get("effet", "") == "ralentir" else ""
	v.add_child(UI.texte("Force %d %%%s" % [int(a.force * 100), effet], 12, UI.TEXTE_DOUX))
	h.add_child(v)
	var r := int(a.recharge)
	var rech := PanelContainer.new()
	rech.add_theme_stylebox_override("panel", UI.boite(Color("0B1028"), 8))
	rech.add_child(UI.texte("Recharge %d tour%s" % [r, "s" if r > 1 else ""], 12))
	h.add_child(rech)
	return p


func _condition_evolution() -> Dictionary:
	var max_stade: int = Data.RARETES[f.rarete].stades
	var stade := int(g.stade)
	if stade >= max_stade:
		return {"ok": false, "texte": "Forme finale"}
	var niv: int = Data.NIVEAU_EVOLUTION[stade + 1]
	var pierres_requises: int = [0, 0, 1, 3, 5][stade + 1]
	if int(g.niveau) < niv:
		return {"ok": false, "texte": "Au niveau %d" % niv}
	if int(Sauvegarde.d.pierres) < pierres_requises:
		return {"ok": false, "texte": "%d pierre(s) requise(s)" % pierres_requises}
	return {"ok": true, "texte": "Vers le stade %d" % (stade + 1)}


func _donner_ps() -> void:
	Sauvegarde.d.ps = int(Sauvegarde.d.ps) - 5
	g.ps = int(g.ps) + 5
	Sauvegarde.sauver()
	var eclat := UI.particules(24, Color("7CE3FF"))
	eclat.position = panneau.global_position + panneau.size / 2
	add_child(eclat)
	eclat.emitting = true
	_construire()


# Evolution : ecran sombre, tourbillon de lumiere, eclair, nouvelle forme
func _evoluer() -> void:
	var stade := int(g.stade)
	Sauvegarde.d.pierres = int(Sauvegarde.d.pierres) - [0, 0, 1, 3, 5][stade + 1]
	g.stade = stade + 1
	Sauvegarde.sauver()
	var noir := ColorRect.new()
	noir.color = Color(0, 0, 0, 0)
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(noir)
	var image := UI.image(Data.image(g.id, stade), Vector2(300, 380))
	image.position = Vector2((size.x - 300) / 2, size.y * 0.22)
	image.pivot_offset = Vector2(150, 190)
	add_child(image)
	var tourbillon := UI.particules(80, Data.couleur(f.nature).lightened(0.3), false)
	tourbillon.lifetime = 1.2
	tourbillon.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	tourbillon.emission_sphere_radius = 160.0
	tourbillon.gravity = Vector2.ZERO
	tourbillon.radial_accel_min = -260.0
	tourbillon.radial_accel_max = -180.0
	tourbillon.tangential_accel_min = 200.0
	tourbillon.tangential_accel_max = 300.0
	tourbillon.position = image.position + image.size / 2
	add_child(tourbillon)
	var titre := UI.texte("%s évolue !" % f.nom, 30, UI.OR, 8)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.position = Vector2(0, size.y * 0.1)
	titre.size = Vector2(size.x, 40)
	titre.modulate.a = 0.0
	add_child(titre)
	var t := create_tween()
	t.tween_property(noir, "color:a", 0.88, 0.4)
	t.parallel().tween_property(titre, "modulate:a", 1.0, 0.4)
	t.tween_callback(func(): tourbillon.emitting = true)
	t.tween_property(image, "modulate", Color(4, 4, 4), 1.4)
	t.parallel().tween_property(image, "scale", Vector2(0.85, 0.85), 1.4)
	t.tween_callback(func():
		image.texture = load(Data.image(g.id, stade + 1))
		tourbillon.emitting = false
		var eclat := UI.particules(90, UI.OR)
		eclat.position = image.position + image.size / 2
		add_child(eclat)
		eclat.emitting = true)
	t.tween_property(image, "scale", Vector2(1.12, 1.12), 0.25).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_property(image, "modulate", Color.WHITE, 0.5)
	t.tween_property(image, "scale", Vector2.ONE, 0.3)
	t.tween_interval(1.4)
	t.tween_property(noir, "color:a", 0.0, 0.3)
	t.parallel().tween_property(image, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(titre, "modulate:a", 0.0, 0.3)
	t.tween_callback(func():
		noir.queue_free()
		image.queue_free()
		titre.queue_free()
		_construire())
