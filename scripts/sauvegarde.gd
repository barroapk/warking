extends Node
# Sauvegarde locale du joueur (hors connexion) dans user://sauvegarde.json

const CHEMIN := "user://sauvegarde.json"
const VIES_MAX := 5
const RECHARGE_VIE := 25 * 60  # 1 vie toutes les 25 minutes
const PLACES_DEPART := 15

var d: Dictionary = {}


func _ready() -> void:
	charger()


func nouvelle_partie() -> void:
	d = {
		"version": 1,
		"pseudo": "LoupBlanc",
		"heros": "",
		"guerriers": [],
		"equipes": [[], [], []],
		"equipe_active": 0,
		"vies": VIES_MAX,
		"temps_vie": 0,
		"pieces": 500,
		"ps": 50,
		"pierres": 0,
		"places": PLACES_DEPART,
		"niveau_bataille": 1,
		"niveau_match": 1,
		"prochain_uid": 1,
		"coffre_gratuit": 0,
	}


func charger() -> void:
	if not FileAccess.file_exists(CHEMIN):
		nouvelle_partie()
		return
	var f = FileAccess.open(CHEMIN, FileAccess.READ)
	var lu = JSON.parse_string(f.get_as_text())
	if typeof(lu) == TYPE_DICTIONARY:
		d = lu
	else:
		nouvelle_partie()


func sauver() -> void:
	var f = FileAccess.open(CHEMIN, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))


func a_un_heros() -> bool:
	return str(d.get("heros", "")) != ""


func ajouter_guerrier(id: String, niveau := 1, stade := 1) -> int:
	var uid = int(d.prochain_uid)
	d.prochain_uid = uid + 1
	d.guerriers.append({"uid": uid, "id": id, "niveau": niveau, "ex": 0, "ps": 0, "stade": stade, "victoires": 0})
	return uid


# Debut de partie : le Heros choisi + 4 recrues.
# Les recrues sont provisoirement les autres Heros au stade 1,
# en attendant les images des guerriers Simples (etape 6 du cahier des charges).
func choisir_heros(id: String) -> void:
	d.heros = id
	d.guerriers = []
	var equipe: Array = [ajouter_guerrier(id)]
	for autre in Data.HEROS:
		if autre != id:
			equipe.append(ajouter_guerrier(autre))
	d.equipes = [equipe, [], []]
	d.equipe_active = 0
	sauver()


func guerrier(uid: int) -> Dictionary:
	for g in d.guerriers:
		if int(g.uid) == uid:
			return g
	return {}


func equipe_active() -> Array:
	var res: Array = []
	for uid in d.equipes[int(d.equipe_active)]:
		var g = guerrier(int(uid))
		if not g.is_empty():
			res.append(g)
	return res


# --- Vies ---
func maj_vies() -> void:
	if int(d.vies) >= VIES_MAX:
		d.temps_vie = 0
		return
	var maintenant = Time.get_unix_time_from_system()
	var gagnees = int((maintenant - float(d.temps_vie)) / RECHARGE_VIE)
	if gagnees > 0:
		d.vies = mini(VIES_MAX, int(d.vies) + gagnees)
		d.temps_vie = float(d.temps_vie) + gagnees * RECHARGE_VIE
		if int(d.vies) >= VIES_MAX:
			d.temps_vie = 0
		sauver()


func secondes_avant_vie() -> int:
	if int(d.vies) >= VIES_MAX:
		return 0
	return maxi(0, int(float(d.temps_vie) + RECHARGE_VIE - Time.get_unix_time_from_system()))


func perdre_vie() -> void:
	maj_vies()
	if int(d.vies) >= VIES_MAX:
		d.temps_vie = Time.get_unix_time_from_system()
	d.vies = maxi(0, int(d.vies) - 1)
	sauver()
