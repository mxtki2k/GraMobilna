extends RefCounted
## Port specjalizacje.js (globalny Spec): poziomy 0-3 z doświadczenia i uprawnień. Obszary z data/obszary.json.

const Mathx = preload("res://core/mathx.gd")
const XP := [0, 15, 45, 100]
const CAP_NO_CERT := 1
static var _areas: Dictionary = {}


static func areas() -> Dictionary:
	if _areas.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/obszary.json"))
		_areas = parsed if parsed != null else {}
	return _areas


static func area_of(job_id: String):
	var a := areas()
	for k in a.keys():
		if job_id in a[k].jobs:
			return k
	return null


static func fresh() -> Dictionary:
	return {"hydraulika": 0, "elektryka": 0, "wykonczenia": 0, "stolarka": 0}


static func _has_cert(certs, area: String) -> bool:
	return certs != null and bool(certs.get(areas()[area].cert, false))


static func level(xp: float, area: String, certs = null) -> int:
	var lv := 0
	for i in XP.size():
		if xp >= XP[i]:
			lv = i
	return mini(lv, 3 if _has_cert(certs, area) else CAP_NO_CERT)


static func gain(stars: float, big: bool) -> float:
	var s := stars if stars != 0.0 else 1.0
	return float(Mathx.round_js(s * (1.5 if big else 1.0) * 10.0)) / 10.0


static func add_xp(state: Dictionary, job_id: String, stars: float, big: bool = false) -> Dictionary:
	var a = area_of(job_id)
	if a == null:
		return state
	var n := state.duplicate(true)
	n[a] = float(Mathx.round_js((float(state.get(a, 0)) + gain(stars, big)) * 10.0)) / 10.0
	return n


static func mods(state: Dictionary, certs, job_id: String) -> Dictionary:
	var a = area_of(job_id)
	var lv := level(float(state.get(a, 0)), a, certs) if a != null else 0
	return {"area": a, "level": lv, "acc": 0.02 * lv, "time": 0.015 * lv, "hazard": float(Mathx.round_js((1.0 - 0.05 * lv) * 100.0)) / 100.0, "pay": 1.0 + 0.02 * lv}


static func next(state: Dictionary, certs, area: String) -> Dictionary:
	var xp := float(state.get(area, 0))
	var lv := level(xp, area, certs)
	var no_cert := not _has_cert(certs, area)
	var lock: bool = lv >= CAP_NO_CERT and no_cert and xp >= XP[mini(lv + 1, 3)]
	if lv >= 3:
		return {"level": lv, "need": null, "locked": false}
	return {"level": lv, "need": maxf(0.0, XP[lv + 1] - xp), "locked": lock or (lv >= CAP_NO_CERT and no_cert)}
