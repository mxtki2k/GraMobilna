extends RefCounted
## Port szkolenia.js: kursy i uprawnienia. Tabela kursów (z robotami z generatora) pochodzi z data/kursy.json.

static var _certs: Dictionary = {}


static func certs_table() -> Dictionary:
	if _certs.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/kursy.json"))
		_certs = parsed if parsed != null else {}
	return _certs


## certs: {id: true}. Zwraca kurs obejmujący robotę, jeśli gracz go ma, inaczej null.
static func for_job(certs, job_id: String):
	var t := certs_table()
	for k in t.keys():
		if job_id in t[k].jobs:
			return t[k] if (certs != null and certs.get(k, false)) else null
	return null


static func mods_for(certs, job_id: String) -> Dictionary:
	var c = for_job(certs, job_id)
	if c != null:
		return {"hazard": c.hazard, "acc": c.acc, "pay": c.pay}
	return {"hazard": 1, "acc": 0, "pay": 1}


static func buy(certs: Dictionary, id: String, money: float) -> Dictionary:
	var t := certs_table()
	if not t.has(id):
		return {"ok": false, "reason": "Nieznane szkolenie."}
	var c: Dictionary = t[id]
	if certs.get(id, false):
		return {"ok": false, "reason": "Już masz te uprawnienia."}
	if money < float(c.cost):
		return {"ok": false, "reason": "Za mało gotówki."}
	var nc := certs.duplicate(true)
	nc[id] = true
	return {"ok": true, "cost": c.cost, "hours": c.hours, "certs": nc}
