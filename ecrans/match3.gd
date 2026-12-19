extends Control
# Mode Match : aligner 3 pions de meme nature. Gagne des PS (et parfois des pierres).

const COLS = 8
const LIGNES = 8
const NATURES = ["foret", "desert", "aquatique", "celeste"]

var principal
var cellule = 44.0
var origine = Vector2.ZERO
var plateau: Control
var grille = []          # grille[x][y] = {"t": nature/"pierre"/"orbe", "b": bonus, "n": noeud}
var occupe = false
var choisi = Vector2i(-1, -1)
var appui_pos = Vector2.ZERO
var appui_case = Vector2i(-1, -1)
var niveau = 1
var coups = 20
var objectifs = {}       # nature -> reste
var obj_labels = {}
var obj_icones = {}
var coups_label: Label
var combo = 0
var fini = false
var inactif = 0.0
var indice_tw: Tween


func _ready() -> void:
	var ecran = get_viewport_rect().size
	niveau = int(Sauvegarde.d.niveau_match)
	var fond = UI.fond_plein("res://assets/decors/decor_tente.webp")
	add_child(fond)
	var voile = ColorRect.new()
	voile.color = Color(0.03, 0.04, 0.12, 0.35)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)

	_preparer_niveau()

	# En-tete
	var haut = UI.entete(principal, "Match · Niveau %d" % niveau, "Aligne 3 pions de même nature")
	haut.position = Vector2(14, 16)
	add_child(haut)

	# Panneau des objectifs + coups
	var panneau = PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", UI.boite(UI.PANNEAU, 18, 2, Color("3A4680")))
	panneau.position = Vector2(14, 86)
	panneau.custom_minimum_size = Vector2(ecran.x - 28, 84)
	add_child(panneau)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	panneau.add_child(h)
	var bloc_coups = VBoxContainer.new()
	bloc_coups.add_theme_constant_override("separation", -4)
	bloc_coups.custom_minimum_size = Vector2(78, 0)
	bloc_coups.add_child(_centre(UI.texte("COUPS", 12, UI.TEXTE_DOUX)))
	coups_label = UI.texte(str(coups), 34, UI.OR, 6)
	bloc_coups.add_child(_centre(coups_label))
	h.add_child(bloc_coups)
	for cle in objectifs:
		var v = VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		var ic = UI.image("res://assets/pions/%s.webp" % cle, Vector2(40, 40))
		ic.pivot_offset = Vector2(20, 20)
		var boite_ic = CenterContainer.new()
		boite_ic.add_child(ic)
		v.add_child(boite_ic)
		var l = UI.texte(str(objectifs[cle]), 18, Color.WHITE, 5)
		v.add_child(_centre(l))
		h.add_child(v)
		obj_labels[cle] = l
		obj_icones[cle] = ic

	# Plateau
	cellule = floor((ecran.x - 24.0) / COLS)
	var largeur = cellule * COLS
	origine = Vector2((ecran.x - largeur) / 2.0, 196)
	var cadre = Panel.new()
	cadre.add_theme_stylebox_override("panel", UI.boite(Color(0.05, 0.07, 0.18, 0.88), 18, 3, Color("C9952B")))
	cadre.position = origine - Vector2(8, 8)
	cadre.size = Vector2(largeur + 16, cellule * LIGNES + 16)
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cadre)
	for x in COLS:
		for y in LIGNES:
			if (x + y) % 2 == 0:
				var c = ColorRect.new()
				c.color = Color(1, 1, 1, 0.05)
				c.position = origine + Vector2(x, y) * cellule
				c.size = Vector2(cellule, cellule)
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(c)
	plateau = Control.new()
	plateau.position = origine
	plateau.size = Vector2(largeur, cellule * LIGNES)
	plateau.clip_contents = true
	plateau.mouse_filter = Control.MOUSE_FILTER_STOP
	plateau.gui_input.connect(_entree)
	add_child(plateau)

	# Legende des bonus
	var aide = UI.texte("4 alignés = Épée   ·   en L ou T = Bombe   ·   5 alignés = Orbe", 12, UI.TEXTE_DOUX)
	aide.position = Vector2(14, origine.y + cellule * LIGNES + 20)
	aide.size = Vector2(ecran.x - 28, 20)
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(aide)

	_remplir_depart()
	_bandeau("Niveau %d" % niveau, UI.OR)


func _centre(n: Control) -> CenterContainer:
	var c = CenterContainer.new()
	c.add_child(n)
	return c


func _preparer_niveau() -> void:
	coups = 20 + (niveau % 3) * 2
	var a: String = NATURES[(niveau - 1) % 4]
	var b: String = NATURES[(niveau + 1) % 4]
	objectifs[a] = mini(40, 12 + niveau * 2)
	objectifs[b] = mini(36, 10 + niveau * 2)
	if niveau >= 2:
		objectifs["pierre"] = 0


func _process(delta: float) -> void:
	if occupe or fini:
		inactif = 0.0
		return
	inactif += delta
	if inactif > 5.0 and indice_tw == null:
		_montrer_indice()


# ---------- Creation des pions ----------

func _remplir_depart() -> void:
	grille = []
	for x in COLS:
		var colonne = []
		for y in LIGNES:
			colonne.append(null)
		grille.append(colonne)
	var nb_pierres = 0
	if niveau >= 2:
		nb_pierres = mini(14, 3 + niveau)
	for x in COLS:
		for y in LIGNES:
			var t = ""
			if nb_pierres > 0 and y >= 3 and randf() < 0.25:
				t = "pierre"
				nb_pierres -= 1
			else:
				var essais = 0
				t = NATURES[randi() % 4]
				while essais < 20 and _forme_ligne(x, y, t):
					t = NATURES[randi() % 4]
					essais += 1
			grille[x][y] = _nouveau(t, "", x, y)
			var n: Control = grille[x][y].n
			n.position = _pos(x, y) - Vector2(0, cellule * (LIGNES + 1 - y) * 0.6)
			n.modulate.a = 0.0
			var tw = create_tween().set_parallel(true)
			tw.tween_property(n, "position", _pos(x, y), 0.45 + y * 0.04).set_delay(x * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "modulate:a", 1.0, 0.25).set_delay(x * 0.03)
	if objectifs.has("pierre"):
		var total = 0
		for x in COLS:
			for y in LIGNES:
				if grille[x][y].t == "pierre":
					total += 1
		objectifs["pierre"] = total
		if obj_labels.has("pierre"):
			obj_labels["pierre"].text = str(total)
	if not _a_un_coup():
		_melanger()


func _forme_ligne(x: int, y: int, t: String) -> bool:
	if x >= 2 and grille[x - 1][y] != null and grille[x - 2][y] != null:
		if grille[x - 1][y].t == t and grille[x - 2][y].t == t:
			return true
	if y >= 2 and grille[x][y - 1] != null and grille[x][y - 2] != null:
		if grille[x][y - 1].t == t and grille[x][y - 2].t == t:
			return true
	return false


func _pos(x: int, y: int) -> Vector2:
	return Vector2(x, y) * cellule


func _nouveau(t: String, bonus: String, x: int, y: int) -> Dictionary:
	var n = Control.new()
	n.size = Vector2(cellule, cellule)
	n.pivot_offset = n.size / 2
	n.position = _pos(x, y)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plateau.add_child(n)
	var p = {"t": t, "b": bonus, "n": n}
	_habiller(p)
	return p


func _habiller(p: Dictionary) -> void:
	var n: Control = p.n
	for enfant in n.get_children():
		enfant.queue_free()
	var bonus: String = p.b
	var marge = cellule * 0.06
	if bonus != "":
		# Effet special des bonus : halo qui pulse + etincelles
		var couleur = UI.OR if p.t == "orbe" else Data.couleur(p.t)
		var halo = UI.aura(couleur.lightened(0.3), Vector2(cellule * 1.5, cellule * 1.5))
		halo.position = Vector2(-cellule * 0.25, -cellule * 0.25)
		halo.pivot_offset = Vector2(cellule * 0.75, cellule * 0.75)
		n.add_child(halo)
		var pulse = halo.create_tween().set_loops()
		pulse.tween_property(halo, "scale", Vector2(1.18, 1.18), 0.5).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(halo, "scale", Vector2(0.9, 0.9), 0.5).set_trans(Tween.TRANS_SINE)
		var fichier = {"epee_h": "bonus_epee", "epee_v": "bonus_epee", "bombe": "bonus_bombe", "orbe": "bonus_orbe"}[bonus]
		if p.t != "orbe":
			var fond = UI.image("res://assets/pions/%s.webp" % p.t, Vector2(cellule - marge * 2, cellule - marge * 2))
			fond.position = Vector2(marge, marge)
			fond.modulate = Color(1, 1, 1, 0.55)
			n.add_child(fond)
		var ic = UI.image("res://assets/pions/%s.webp" % fichier, Vector2(cellule * 0.86, cellule * 0.86))
		ic.position = Vector2(cellule * 0.07, cellule * 0.07)
		ic.pivot_offset = Vector2(cellule * 0.43, cellule * 0.43)
		if bonus == "epee_v":
			ic.rotation_degrees = 90
		n.add_child(ic)
		if bonus == "orbe":
			var tour = ic.create_tween().set_loops()
			tour.tween_property(ic, "rotation_degrees", 360.0, 3.0).from(0.0)
		var et = UI.particules(6, couleur.lightened(0.5), false)
		et.position = Vector2(cellule / 2, cellule / 2)
		et.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		et.emission_sphere_radius = cellule * 0.35
		et.scale_amount_max = 3.0
		et.emitting = true
		n.add_child(et)
	else:
		var img = UI.image("res://assets/pions/%s.webp" % p.t, Vector2(cellule - marge * 2, cellule - marge * 2))
		img.position = Vector2(marge, marge)
		n.add_child(img)


# ---------- Commandes du joueur ----------

func _case_sous(pos: Vector2) -> Vector2i:
	var x = int(pos.x / cellule)
	var y = int(pos.y / cellule)
	if x < 0 or y < 0 or x >= COLS or y >= LIGNES:
		return Vector2i(-1, -1)
	return Vector2i(x, y)


func _entree(ev: InputEvent) -> void:
	if occupe or fini:
		return
	if ev is InputEventMouseButton:
		if ev.button_index != MOUSE_BUTTON_LEFT:
			return
		var appuye: bool = ev.pressed
		if appuye:
			appui_pos = ev.position
			appui_case = _case_sous(ev.position)
		else:
			var c = _case_sous(ev.position)
			if appui_case.x >= 0 and c == appui_case:
				_toucher(c)
			appui_case = Vector2i(-1, -1)
	elif ev is InputEventMouseMotion:
		if appui_case.x < 0:
			return
		var d: Vector2 = ev.position - appui_pos
		if d.length() > cellule * 0.4:
			var dir = Vector2i(1, 0) if d.x > 0 else Vector2i(-1, 0)
			if absf(d.y) > absf(d.x):
				dir = Vector2i(0, 1) if d.y > 0 else Vector2i(0, -1)
			var depart = appui_case
			appui_case = Vector2i(-1, -1)
			_deselectionner()
			_essayer(depart, depart + dir)


func _toucher(c: Vector2i) -> void:
	if choisi.x < 0:
		_selectionner(c)
		return
	if choisi == c:
		_deselectionner()
		return
	if absi(choisi.x - c.x) + absi(choisi.y - c.y) == 1:
		var a = choisi
		_deselectionner()
		_essayer(a, c)
	else:
		_deselectionner()
		_selectionner(c)


func _selectionner(c: Vector2i) -> void:
	if grille[c.x][c.y] == null or grille[c.x][c.y].t == "pierre":
		return
	choisi = c
	var n: Control = grille[c.x][c.y].n
	create_tween().tween_property(n, "scale", Vector2(1.15, 1.15), 0.12)
	Son.jouer("clic")


func _deselectionner() -> void:
	if choisi.x >= 0 and grille[choisi.x][choisi.y] != null:
		var n: Control = grille[choisi.x][choisi.y].n
		create_tween().tween_property(n, "scale", Vector2.ONE, 0.12)
	choisi = Vector2i(-1, -1)


func _dans(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < LIGNES


func _essayer(a: Vector2i, b: Vector2i) -> void:
	if not _dans(a) or not _dans(b) or occupe or fini:
		return
	var pa = grille[a.x][a.y]
	var pb = grille[b.x][b.y]
	if pa == null or pb == null or pa.t == "pierre" or pb.t == "pierre":
		return
	_cacher_indice()
	occupe = true
	combo = 0
	Son.jouer("swap")
	await _echanger(a, b)
	# Bonus combines ou orbe : declenchement immediat
	if pa.b != "" and pb.b != "" or pa.t == "orbe" or pb.t == "orbe":
		_utiliser_coup()
		var cibles = _combo_bonus(a, b, pa, pb)
		await _detruire(cibles)
		await _cascade()
		_fin_tour()
		return
	var lignes = _trouver_lignes()
	if lignes.is_empty():
		Son.jouer("clic", 0.7)
		await _echanger(a, b)
		occupe = false
		return
	_utiliser_coup()
	await _resoudre(lignes, [a, b])
	await _cascade()
	_fin_tour()


func _echanger(a: Vector2i, b: Vector2i) -> void:
	var pa = grille[a.x][a.y]
	var pb = grille[b.x][b.y]
	grille[a.x][a.y] = pb
	grille[b.x][b.y] = pa
	var tw = create_tween().set_parallel(true)
	tw.tween_property(pa.n, "position", _pos(b.x, b.y), 0.16).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(pb.n, "position", _pos(a.x, a.y), 0.16).set_trans(Tween.TRANS_QUAD)
	await tw.finished


func _utiliser_coup() -> void:
	coups -= 1
	coups_label.text = str(coups)
	coups_label.pivot_offset = coups_label.size / 2
	var t = create_tween()
	t.tween_property(coups_label, "scale", Vector2(1.3, 1.3), 0.08)
	t.tween_property(coups_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	if coups <= 5:
		coups_label.add_theme_color_override("font_color", Color("FF5A4A"))


# ---------- Regles ----------

func _trouver_lignes() -> Array:
	var lignes = []
	for y in LIGNES:
		var x = 0
		while x < COLS:
			var t = _type(x, y)
			var fin = x + 1
			while fin < COLS and t != "" and _type(fin, y) == t:
				fin += 1
			if t != "" and fin - x >= 3:
				var cases = []
				for i in range(x, fin):
					cases.append(Vector2i(i, y))
				lignes.append({"cases": cases, "h": true})
			x = fin
	for x in COLS:
		var y = 0
		while y < LIGNES:
			var t = _type(x, y)
			var fin = y + 1
			while fin < LIGNES and t != "" and _type(x, fin) == t:
				fin += 1
			if t != "" and fin - y >= 3:
				var cases = []
				for i in range(y, fin):
					cases.append(Vector2i(x, i))
				lignes.append({"cases": cases, "h": false})
			y = fin
	return lignes


func _type(x: int, y: int) -> String:
	var p = grille[x][y]
	if p == null or p.t == "pierre" or p.t == "orbe":
		return ""
	return p.t


func _resoudre(lignes: Array, preferees: Array) -> void:
	var a_vider = {}
	var nouveaux = []    # [case, nature, bonus]
	var compte = {}
	for l in lignes:
		for c in l.cases:
			a_vider[c] = true
			compte[c] = int(compte.get(c, 0)) + 1
	var deja = {}
	for l in lignes:
		var cases: Array = l.cases
		var pivot: Vector2i = cases[cases.size() / 2]
		for c in cases:
			if c in preferees:
				pivot = c
		var t: String = grille[pivot.x][pivot.y].t
		var croix = Vector2i(-1, -1)
		for c in cases:
			if int(compte[c]) > 1:
				croix = c
		if croix.x >= 0:
			if not deja.has(croix):
				deja[croix] = true
				nouveaux.append([croix, t, "bombe"])
		elif cases.size() >= 5:
			nouveaux.append([pivot, "orbe", "orbe"])
			deja[pivot] = true
		elif cases.size() == 4:
			nouveaux.append([pivot, t, "epee_h" if l.h else "epee_v"])
			deja[pivot] = true
	await _detruire(a_vider.keys())
	for nv in nouveaux:
		var c: Vector2i = nv[0]
		if grille[c.x][c.y] == null:
			var p = _nouveau(nv[1], nv[2], c.x, c.y)
			grille[c.x][c.y] = p
			p.n.scale = Vector2(0.2, 0.2)
			create_tween().tween_property(p.n, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Son.jouer("bonus")


# Cases touchees par un bonus place en c
func _zone(c: Vector2i, bonus: String, rayon := 1) -> Array:
	var z = []
	match bonus:
		"epee_h":
			for x in COLS:
				z.append(Vector2i(x, c.y))
			_trait(c, true)
		"epee_v":
			for y in LIGNES:
				z.append(Vector2i(c.x, y))
			_trait(c, false)
		"bombe":
			for dx in range(-rayon, rayon + 1):
				for dy in range(-rayon, rayon + 1):
					var v = c + Vector2i(dx, dy)
					if _dans(v):
						z.append(v)
			_onde(c, rayon)
	return z


func _combo_bonus(a: Vector2i, b: Vector2i, pa: Dictionary, pb: Dictionary) -> Array:
	var cibles = {}
	if pa.t == "orbe" or pb.t == "orbe":
		var autre = pb if pa.t == "orbe" else pa
		var ici = a if pa.t == "orbe" else b
		cibles[ici] = true
		cibles[b if ici == a else a] = true
		for x in COLS:
			for y in LIGNES:
				var p = grille[x][y]
				if p != null and (autre.t == "orbe" or p.t == autre.t):
					cibles[Vector2i(x, y)] = true
					_rayon_orbe(ici, Vector2i(x, y))
		Son.jouer("bonus", 1.2)
		return cibles.keys()
	cibles[a] = true
	cibles[b] = true
	if pa.b == "bombe" and pb.b == "bombe":
		for v in _zone(b, "bombe", 2):
			cibles[v] = true
	else:
		for v in _zone(b, "epee_h"):
			cibles[v] = true
		for v in _zone(b, "epee_v"):
			cibles[v] = true
		if pa.b == "bombe" or pb.b == "bombe":
			for d in [-1, 1]:
				for v in _zone(b + Vector2i(d, 0), "epee_v"):
					if _dans(v):
						cibles[v] = true
				for v in _zone(b + Vector2i(0, d), "epee_h"):
					if _dans(v):
						cibles[v] = true
	pa.b = ""
	pb.b = ""
	return cibles.keys()


func _detruire(cases: Array) -> void:
	var file = cases.duplicate()
	var vu = {}
	var touches_pierre = {}
	var explosion = false
	while not file.is_empty():
		var c: Vector2i = file.pop_back()
		if vu.has(c) or not _dans(c):
			continue
		vu[c] = true
		var p = grille[c.x][c.y]
		if p == null:
			continue
		if p.t != "pierre":
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				touches_pierre[c + d] = true
		if p.b != "" and p.t != "orbe":
			explosion = true
			for v in _zone(c, p.b):
				file.append(v)
	# Les pierres voisines d'une destruction se brisent aussi
	for c in touches_pierre:
		if _dans(c) and not vu.has(c) and grille[c.x][c.y] != null and grille[c.x][c.y].t == "pierre":
			vu[c] = true
	if explosion:
		Son.jouer("explosion")
	combo += 1
	Son.jouer("pop", 1.0 + mini(combo, 6) * 0.08)
	for c in vu:
		var p = grille[c.x][c.y]
		if p == null:
			continue
		grille[c.x][c.y] = null
		_compter(p.t, p.n.position)
		var n: Control = p.n
		var e = UI.particules(10, Color("C8C0B0") if p.t == "pierre" else (UI.OR if p.t == "orbe" else Data.couleur(p.t)).lightened(0.25))
		e.position = n.position + n.size / 2
		e.initial_velocity_min = 60.0
		e.initial_velocity_max = 180.0
		e.lifetime = 0.7
		plateau.add_child(e)
		e.emitting = true
		create_tween().tween_callback(e.queue_free).set_delay(1.2)
		var tw = create_tween().set_parallel(true)
		tw.tween_property(n, "scale", Vector2(1.3, 1.3), 0.12)
		tw.tween_property(n, "modulate:a", 0.0, 0.18).set_delay(0.06)
		tw.chain().tween_callback(n.queue_free)
	await create_tween().tween_interval(0.22).finished
	if combo >= 3:
		_bandeau(["Bien !", "Super !", "Génial !", "Incroyable !"][mini(combo - 3, 3)], Color.WHITE)


func _compter(t: String, pos_locale: Vector2) -> void:
	if not objectifs.has(t) or int(objectifs[t]) <= 0:
		return
	objectifs[t] = int(objectifs[t]) - 1
	var ic: Control = obj_icones[t]
	# Un petit pion vole jusqu'a l'objectif
	var vol = UI.image("res://assets/pions/%s.webp" % t, Vector2(cellule * 0.7, cellule * 0.7))
	vol.position = plateau.position + pos_locale
	vol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vol)
	var cible = ic.global_position - global_position
	var tw = create_tween()
	tw.tween_property(vol, "position", cible, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(vol, "scale", Vector2(0.6, 0.6), 0.45)
	tw.tween_callback(func():
		vol.queue_free()
		var l: Label = obj_labels[t]
		var reste = int(objectifs[t])
		l.text = "OK" if reste <= 0 else str(reste)
		if reste <= 0:
			l.add_theme_color_override("font_color", Color("7CFF6B"))
		var p = create_tween()
		p.tween_property(ic, "scale", Vector2(1.25, 1.25), 0.08)
		p.tween_property(ic, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK))


func _cascade() -> void:
	while true:
		await _tomber()
		var lignes = _trouver_lignes()
		if lignes.is_empty():
			break
		await _resoudre(lignes, [])
	if not _a_un_coup():
		_bandeau("Mélange !", UI.TURQUOISE)
		_melanger()


func _tomber() -> void:
	var tw = create_tween().set_parallel(true)
	var bouge = false
	for x in COLS:
		var bas = LIGNES - 1
		for y in range(LIGNES - 1, -1, -1):
			if grille[x][y] != null:
				if y != bas:
					grille[x][bas] = grille[x][y]
					grille[x][y] = null
					tw.tween_property(grille[x][bas].n, "position", _pos(x, bas), 0.22 + (bas - y) * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					bouge = true
				bas -= 1
		var manque = bas + 1
		for y in range(bas, -1, -1):
			var p = _nouveau(NATURES[randi() % 4], "", x, y)
			grille[x][y] = p
			p.n.position = _pos(x, y - manque)
			tw.tween_property(p.n, "position", _pos(x, y), 0.3 + manque * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			bouge = true
	if bouge:
		await tw.finished
	else:
		tw.kill()


func _a_un_coup() -> bool:
	return not _trouver_coup().is_empty()


func _trouver_coup() -> Array:
	for x in COLS:
		for y in LIGNES:
			var p = grille[x][y]
			if p == null or p.t == "pierre":
				continue
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b = Vector2i(x, y) + d
				if not _dans(b) or grille[b.x][b.y] == null or grille[b.x][b.y].t == "pierre":
					continue
				var q = grille[b.x][b.y]
				if p.t == "orbe" or q.t == "orbe" or (p.b != "" and q.b != ""):
					return [Vector2i(x, y), b]
				grille[x][y] = q
				grille[b.x][b.y] = p
				var ok = not _trouver_lignes().is_empty()
				grille[x][y] = p
				grille[b.x][b.y] = q
				if ok:
					return [Vector2i(x, y), b]
	return []


func _melanger() -> void:
	for essai in 30:
		var libres = []
		for x in COLS:
			for y in LIGNES:
				if grille[x][y].t != "pierre":
					libres.append(grille[x][y])
		libres.shuffle()
		var i = 0
		for x in COLS:
			for y in LIGNES:
				if grille[x][y].t != "pierre":
					grille[x][y] = libres[i]
					i += 1
		if _trouver_lignes().is_empty() and _a_un_coup():
			break
	for x in COLS:
		for y in LIGNES:
			create_tween().tween_property(grille[x][y].n, "position", _pos(x, y), 0.4).set_trans(Tween.TRANS_BACK)


# ---------- Effets ----------

func _trait(c: Vector2i, horizontal: bool) -> void:
	var r = ColorRect.new()
	r.color = Color(1, 0.95, 0.7, 0.9)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if horizontal:
		r.position = Vector2(0, c.y * cellule + cellule * 0.35)
		r.size = Vector2(cellule * COLS, cellule * 0.3)
		r.pivot_offset = Vector2(c.x * cellule, cellule * 0.15)
		r.scale = Vector2(0.05, 1)
	else:
		r.position = Vector2(c.x * cellule + cellule * 0.35, 0)
		r.size = Vector2(cellule * 0.3, cellule * LIGNES)
		r.pivot_offset = Vector2(cellule * 0.15, c.y * cellule)
		r.scale = Vector2(1, 0.05)
	plateau.add_child(r)
	var tw = create_tween()
	tw.tween_property(r, "scale", Vector2.ONE, 0.12)
	tw.tween_property(r, "modulate:a", 0.0, 0.25)
	tw.tween_callback(r.queue_free)


func _onde(c: Vector2i, rayon: int) -> void:
	var a = UI.aura(Color(1, 0.7, 0.3), Vector2(cellule, cellule) * (rayon * 2 + 1) * 1.4)
	a.pivot_offset = a.size / 2
	a.position = _pos(c.x, c.y) + Vector2(cellule, cellule) / 2 - a.size / 2
	a.scale = Vector2(0.2, 0.2)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plateau.add_child(a)
	var tw = create_tween()
	tw.tween_property(a, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(a, "modulate:a", 0.0, 0.25)
	tw.tween_callback(a.queue_free)


func _rayon_orbe(depuis: Vector2i, vers: Vector2i) -> void:
	var l = Line2D.new()
	l.width = 4.0
	l.default_color = Color(1, 0.9, 0.5, 0.9)
	l.add_point(_pos(depuis.x, depuis.y) + Vector2(cellule, cellule) / 2)
	l.add_point(_pos(vers.x, vers.y) + Vector2(cellule, cellule) / 2)
	plateau.add_child(l)
	var tw = create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


func _bandeau(t: String, couleur: Color) -> void:
	var l = UI.texte(t, 40, couleur, 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(get_viewport_rect().size.x, 60)
	l.position = Vector2(0, origine.y + cellule * 3)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.3, 0.3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw = create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


func _montrer_indice() -> void:
	var coup = _trouver_coup()
	if coup.is_empty():
		return
	indice_tw = create_tween().set_loops(3).set_parallel(true)
	for c in coup:
		var n: Control = grille[c.x][c.y].n
		indice_tw.tween_property(n, "scale", Vector2(1.15, 1.15), 0.3)
		indice_tw.tween_property(n, "scale", Vector2.ONE, 0.3).set_delay(0.3)


func _cacher_indice() -> void:
	inactif = 0.0
	if indice_tw != null:
		indice_tw.kill()
		indice_tw = null
		for x in COLS:
			for y in LIGNES:
				if grille[x][y] != null:
					grille[x][y].n.scale = Vector2.ONE


# ---------- Fin de partie ----------

func _objectifs_atteints() -> bool:
	for cle in objectifs:
		if int(objectifs[cle]) > 0:
			return false
	return true


func _fin_tour() -> void:
	occupe = false
	indice_tw = null
	if _objectifs_atteints():
		_terminer(true)
	elif coups <= 0:
		_terminer(false)


func _terminer(victoire: bool) -> void:
	if fini:
		return
	fini = true
	occupe = true
	await create_tween().tween_interval(0.6).finished
	var d = Sauvegarde.d
	var ps = 0
	var pieces = 0
	var pierres = 0
	var etoiles = 0
	if victoire:
		etoiles = 3 if coups >= 8 else (2 if coups >= 4 else 1)
		ps = 10 + niveau * 2 + coups
		pieces = 30 + niveau * 5
		if etoiles == 3 or niveau % 3 == 0:
			pierres = 1
		d.ps = int(d.ps) + ps
		d.pieces = int(d.pieces) + pieces
		d.pierres = int(d.pierres) + pierres
		d.niveau_match = niveau + 1
		Son.jouer("victoire")
	else:
		Sauvegarde.perdre_vie()
		Son.jouer("defaite")
	Sauvegarde.sauver()

	var voile = ColorRect.new()
	voile.color = Color(0.02, 0.03, 0.1, 0.0)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	create_tween().tween_property(voile, "color:a", 0.82, 0.3)
	var ecran = get_viewport_rect().size
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.position = Vector2(24, 0)
	col.size = Vector2(ecran.x - 48, ecran.y)
	voile.add_child(col)
	var titre = UI.texte("VICTOIRE !" if victoire else "PLUS DE COUPS", 44, UI.OR if victoire else Color("FF6A5A"), 12)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titre)
	if victoire:
		var et = UI.texte("★".repeat(etoiles) + "☆".repeat(3 - etoiles), 48, UI.OR, 8)
		et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(et)
		var gains = HBoxContainer.new()
		gains.alignment = BoxContainer.ALIGNMENT_CENTER
		gains.add_theme_constant_override("separation", 10)
		gains.add_child(UI.pastille("res://assets/ui/ps.webp", "+%d PS" % ps)[0])
		gains.add_child(UI.pastille("res://assets/ui/piece.webp", "+%d" % pieces)[0])
		if pierres > 0:
			gains.add_child(UI.pastille("res://assets/pions/pierre.webp", "+%d" % pierres)[0])
		col.add_child(gains)
		var pluie = UI.particules(60, UI.OR, false)
		pluie.position = Vector2(ecran.x / 2, -10)
		pluie.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		pluie.emission_rect_extents = Vector2(ecran.x / 2, 4)
		pluie.direction = Vector2(0, 1)
		pluie.gravity = Vector2(0, 160)
		pluie.lifetime = 3.0
		pluie.emitting = true
		voile.add_child(pluie)
	else:
		var info = UI.texte("Tu perds 1 vie. Réessaie avec une autre stratégie !", 16, UI.TEXTE_DOUX)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.autowrap_mode = TextServer.AUTOWRAP_WORD
		col.add_child(info)
	var suite = UI.bouton("MATCH SUIVANT" if victoire else "RÉESSAYER", Color("1FA8B8"), Color("0A4A5A"), Color.WHITE, 22, true)
	suite.custom_minimum_size = Vector2(0, 66)
	suite.pressed.connect(func():
		Sauvegarde.maj_vies()
		if int(Sauvegarde.d.vies) <= 0:
			principal.message("Plus de vies : une revient toutes les 25 minutes")
			principal.aller("accueil")
		else:
			principal.aller("match3"))
	col.add_child(suite)
	var retour = UI.bouton("RETOUR AU CAMP", Color("2E3A72"), Color("141A3A"), Color.WHITE, 18, false)
	retour.custom_minimum_size = Vector2(0, 54)
	retour.pressed.connect(func(): principal.aller("accueil"))
	col.add_child(retour)
	col.scale = Vector2(0.85, 0.85)
	col.pivot_offset = col.size / 2
	create_tween().tween_property(col, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
