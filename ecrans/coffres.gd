extends Control
# Coffres : un coffre gratuit toutes les 4 h, et deux coffres a acheter avec les pieces

const ATTENTE_GRATUIT = 4 * 3600
const COFFRES = [
	{"id": "gratuit", "nom": "Coffre du camp", "prix": 0, "teinte": Color(0.75, 0.85, 1.0), "aura": Color("27C2B0")},
	{"id": "bronze", "nom": "Coffre de bronze", "prix": 150, "teinte": Color(1.0, 0.78, 0.55), "aura": Color("E8932C")},
	{"id": "royal", "nom": "Coffre royal", "prix": 600, "teinte": Color(1.0, 1.0, 1.0), "aura": Color("FFC83D")},
]

var principal
var compteurs = {}
var gratuit_label: Label
var gratuit_bouton: BaseButton
var ouverture = false


func _ready() -> void:
	UI.fond_sombre(self)
	var ecran = get_viewport_rect().size
	var col = VBoxContainer.new()
	col.position = Vector2(14, 18)
	col.size = Vector2(ecran.x - 28, ecran.y - 32)
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	col.add_child(UI.entete(principal, "Coffres", "Ouvre-les pour gagner des trésors"))

	var barre = HBoxContainer.new()
	barre.alignment = BoxContainer.ALIGNMENT_CENTER
	barre.add_theme_constant_override("separation", 8)
	col.add_child(barre)
	for info in [["pieces", "res://assets/ui/piece.webp"], ["ps", "res://assets/ui/ps.webp"], ["pierres", "res://assets/pions/pierre.webp"]]:
		var p = UI.pastille(info[1], str(int(Sauvegarde.d.get(info[0], 0))))
		barre.add_child(p[0])
		compteurs[info[0]] = p[1]

	var i = 0
	for c in COFFRES:
		col.add_child(_ligne(c, i))
		i += 1
	_maj_gratuit()


func _ligne(c: Dictionary, rang: int) -> Control:
	var panneau = PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", UI.boite(UI.PANNEAU, 20, 2, c.aura.darkened(0.2)))
	panneau.custom_minimum_size = Vector2(0, 150)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	panneau.add_child(h)
	var zone = Control.new()
	zone.custom_minimum_size = Vector2(130, 130)
	h.add_child(zone)
	var halo = UI.aura(c.aura, Vector2(150, 150))
	halo.position = Vector2(-10, -10)
	halo.pivot_offset = Vector2(75, 75)
	zone.add_child(halo)
	var t = halo.create_tween().set_loops()
	t.tween_property(halo, "scale", Vector2(1.12, 1.12), 1.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(halo, "scale", Vector2(0.92, 0.92), 1.0).set_trans(Tween.TRANS_SINE)
	var img = UI.image("res://assets/ui/coffre.webp", Vector2(120, 120))
	img.position = Vector2(5, 5)
	img.modulate = c.teinte
	img.pivot_offset = Vector2(60, 90)
	zone.add_child(img)
	var flotte = img.create_tween().set_loops()
	flotte.tween_property(img, "position:y", -2.0, 1.2 + rang * 0.2).set_trans(Tween.TRANS_SINE)
	flotte.tween_property(img, "position:y", 8.0, 1.2 + rang * 0.2).set_trans(Tween.TRANS_SINE)

	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	h.add_child(v)
	v.add_child(UI.texte(c.nom, 20, Color.WHITE, 5))
	var desc = {"gratuit": "Pièces et PS", "bronze": "PS, pièces, parfois une pierre", "royal": "Beaucoup de PS, pierres, chance de guerrier"}[c.id]
	var dl = UI.texte(desc, 12, UI.TEXTE_DOUX)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(dl)
	var b: BaseButton
	if c.id == "gratuit":
		b = UI.bouton("GRATUIT", Color("1FA8B8"), Color("0A4A5A"), Color.WHITE, 18, true)
		gratuit_bouton = b
		gratuit_label = UI.texte("", 12, UI.TURQUOISE)
		v.add_child(gratuit_label)
	else:
		b = UI.bouton("%d pièces" % int(c.prix), Color("F2A922"), Color("7A3E00"), Color("2A1600"), 18, c.id == "royal")
	b.custom_minimum_size = Vector2(0, 50)
	b.pressed.connect(func(): _acheter(c, img))
	v.add_child(b)
	return panneau


func _process(_delta: float) -> void:
	_maj_gratuit()


func _maj_gratuit() -> void:
	if gratuit_label == null:
		return
	var reste = int(Sauvegarde.d.get("coffre_gratuit", 0)) - int(Time.get_unix_time_from_system())
	if reste <= 0:
		gratuit_label.text = "Prêt à ouvrir !"
		gratuit_bouton.disabled = false
	else:
		gratuit_label.text = "Prochain dans %dh %02dmin" % [reste / 3600, (reste % 3600) / 60]
		gratuit_bouton.disabled = true


func _acheter(c: Dictionary, img: Control) -> void:
	if ouverture:
		return
	var d = Sauvegarde.d
	if c.id == "gratuit":
		if int(d.get("coffre_gratuit", 0)) > int(Time.get_unix_time_from_system()):
			return
		d.coffre_gratuit = int(Time.get_unix_time_from_system()) + ATTENTE_GRATUIT
	else:
		if int(d.pieces) < int(c.prix):
			principal.message("Pas assez de pièces : gagne des batailles !")
			return
		d.pieces = int(d.pieces) - int(c.prix)
	var gains = _tirer(c.id)
	Sauvegarde.sauver()
	_ouvrir(c, gains)


func _tirer(id: String) -> Array:
	var d = Sauvegarde.d
	var g = []
	match id:
		"gratuit":
			g.append(["pieces", randi_range(50, 120)])
			g.append(["ps", randi_range(5, 15)])
		"bronze":
			g.append(["pieces", randi_range(80, 200)])
			g.append(["ps", randi_range(15, 30)])
			if randf() < 0.35:
				g.append(["pierres", 1])
		"royal":
			g.append(["ps", randi_range(40, 70)])
			g.append(["pierres", randi_range(1, 2)])
			if randf() < 0.5 and d.guerriers.size() < int(d.places):
				var ids = Data.GUERRIERS.keys()
				var choix: String = ids[randi() % ids.size()]
				Sauvegarde.ajouter_guerrier(choix)
				g.append(["guerrier", choix])
			else:
				g.append(["pieces", randi_range(250, 400)])
	for r in g:
		if r[0] != "guerrier":
			d[r[0]] = int(d.get(r[0], 0)) + int(r[1])
	return g


func _ouvrir(c: Dictionary, gains: Array) -> void:
	ouverture = true
	var ecran = get_viewport_rect().size
	var voile = ColorRect.new()
	voile.color = Color(0.01, 0.02, 0.08, 0.0)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	create_tween().tween_property(voile, "color:a", 0.88, 0.25)
	var centre = Vector2(ecran.x / 2, ecran.y * 0.38)
	var halo = UI.aura(c.aura, Vector2(380, 380))
	halo.position = centre - Vector2(190, 190)
	halo.pivot_offset = Vector2(190, 190)
	halo.scale = Vector2(0.3, 0.3)
	voile.add_child(halo)
	var coffre = UI.image("res://assets/ui/coffre.webp", Vector2(200, 200))
	coffre.position = centre - Vector2(100, 100)
	coffre.pivot_offset = Vector2(100, 150)
	coffre.modulate = c.teinte
	coffre.scale = Vector2(0.2, 0.2)
	voile.add_child(coffre)
	var tw = create_tween()
	tw.tween_property(coffre, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Le coffre tremble de plus en plus
	for k in 6:
		var a = 4.0 + k * 2.0
		tw.tween_property(coffre, "rotation_degrees", a, 0.06)
		tw.tween_property(coffre, "rotation_degrees", -a, 0.06)
	tw.tween_property(coffre, "rotation_degrees", 0.0, 0.05)
	tw.parallel().tween_property(halo, "scale", Vector2(1.2, 1.2), 0.6)
	await tw.finished
	Son.jouer("coffre")
	var flash = ColorRect.new()
	flash.color = Color(1, 1, 0.9, 0.9)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voile.add_child(flash)
	create_tween().tween_property(flash, "modulate:a", 0.0, 0.5)
	var e = UI.particules(70, c.aura.lightened(0.3))
	e.position = centre
	voile.add_child(e)
	e.emitting = true
	var rayons = halo.create_tween().set_loops()
	rayons.tween_property(halo, "rotation_degrees", 360.0, 8.0).from(0.0)
	var sort = create_tween().set_parallel(true)
	sort.tween_property(coffre, "scale", Vector2(1.4, 1.4), 0.3)
	sort.tween_property(coffre, "modulate:a", 0.0, 0.35)

	# Les gains apparaissent un par un
	var rang = HBoxContainer.new()
	rang.alignment = BoxContainer.ALIGNMENT_CENTER
	rang.add_theme_constant_override("separation", 10)
	rang.position = Vector2(10, centre.y - 70)
	rang.size = Vector2(ecran.x - 20, 170)
	voile.add_child(rang)
	var k = 0
	for g in gains:
		var carte = _carte_gain(g)
		carte.modulate.a = 0.0
		carte.scale = Vector2(0.3, 0.3)
		rang.add_child(carte)
		var t2 = create_tween()
		t2.tween_interval(0.25 + k * 0.3)
		t2.tween_callback(func():
			carte.pivot_offset = carte.size / 2
			Son.jouer("pop", 1.0 + k * 0.1))
		t2.tween_property(carte, "modulate:a", 1.0, 0.15)
		t2.parallel().tween_property(carte, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		k += 1
	await create_tween().tween_interval(0.5 + k * 0.3).finished
	var ok = UI.bouton("SUPER !", Color("F2A922"), Color("7A3E00"), Color("2A1600"), 22, true)
	ok.position = Vector2(40, centre.y + 150)
	ok.size = Vector2(ecran.x - 80, 64)
	ok.pressed.connect(func():
		voile.queue_free()
		ouverture = false
		for cle in compteurs:
			compteurs[cle].text = str(int(Sauvegarde.d.get(cle, 0))))
	voile.add_child(ok)


func _carte_gain(g: Array) -> Control:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.boite(Color("1B2148"), 16, 3, UI.OR))
	p.custom_minimum_size = Vector2(100, 140)
	var v = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var chemin = ""
	var texte = ""
	match str(g[0]):
		"pieces":
			chemin = "res://assets/ui/piece.webp"
			texte = "+%d" % int(g[1])
		"ps":
			chemin = "res://assets/ui/ps.webp"
			texte = "+%d PS" % int(g[1])
		"pierres":
			chemin = "res://assets/pions/pierre.webp"
			texte = "+%d pierre" % int(g[1])
		"guerrier":
			chemin = Data.image(str(g[1]), 1)
			texte = Data.fiche(str(g[1])).nom
	var cc = CenterContainer.new()
	cc.add_child(UI.image(chemin, Vector2(70, 70)))
	v.add_child(cc)
	var l = UI.texte(texte, 16, UI.OR, 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return p
