extends RefCounted
## Port ubrania.js: szafa szefa i ciuchy firmowe ekipy. Tabele z data/ubrania.json.

const Mathx = preload("res://core/mathx.gd")
const WASH := 15
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/ubrania.json"))
	return _data


static func _r1(x: float) -> float:
	return float(Mathx.round_js(x * 100.0)) / 100.0


static func _n(v, d: float = 0.0) -> float:
	return d if v == null else float(v)


static func messy(job_id: String) -> float:
	var M: Dictionary = data().MESSY
	return float(M[job_id]) if M.has(job_id) else 0.3


static func fresh() -> Dictionary:
	return {"owned": [{"uid": 1, "id": "wlasne", "cond": 100, "dirty": false, "smell": false}], "worn": 1, "nextUid": 2, "crew": {}}


static func current(w: Dictionary) -> Dictionary:
	for x in w.owned:
		if int(x.uid) == int(w.worn):
			return x
	return w.owned[0]


static func impression(item: Dictionary, client_id: String, ctx: Dictionary = {}) -> float:
	var o: Dictionary = data().OUTFITS[item.id]
	var T: Dictionary = data().TASTE
	var t: Dictionary = T[client_id] if T.has(client_id) else T["mirek"]
	var dirty: bool = bool(item.dirty)
	var q := (0.5 + 0.5 * float(item.cond) / 100.0) * (0.7 if dirty else 1.0)
	var imp := float(t.style) * (float(o.style) * q - 0.3) + float(t.work) * (float(o.work) - 0.3) * (0.6 if dirty else 1.0)
	if ctx.get("formal", false):
		imp += (float(o.style) * q - 0.4) * 0.8 - float(o.work) * 0.2
	if dirty:
		imp -= 0.15 * float(t.notice)
	var job = ctx.get("job")
	if job != null and job != "" and messy(str(job)) >= 0.5 and float(o.dirt) > 0.6:
		imp -= 0.15 * float(t.notice)
	if t.critic:
		imp -= 0.1
	return _r1(clampf(imp, -1.0, 1.0))


static func effect(item: Dictionary, client_id: String, ctx: Dictionary = {}) -> Dictionary:
	var o: Dictionary = data().OUTFITS[item.id]
	var imp := impression(item, client_id, ctx)
	var dirty: bool = bool(item.dirty)
	var cred := clampf(float(o.cred) * (0.5 + 0.5 * float(item.cond) / 100.0) * (0.6 if dirty else 1.0) - (0.15 if item.smell else 0.0), 0.0, 1.0)
	var tender := 0.0
	if ctx.get("formal", false):
		tender = _r1(clampf((float(o.style) - 0.3) * 0.25 * (0.5 + 0.5 * float(item.cond) / 100.0) * (0.6 if dirty else 1.0), -0.1, 0.15))
	return {"imp": imp, "cred": _r1(cred), "satBonus": Mathx.round_js(imp * 12.0), "pay": _r1(1.0 + 0.08 * imp), "detect": _r1(1.1 - 0.5 * cred), "attention": _r1(1.0 - 0.2 * cred), "tender": tender}


static func after_job(w: Dictionary, job_id: String, rng) -> Dictionary:
	var it := current(w)
	var notes: Array = []
	if it.id == "wlasne":
		return {"w": w, "notes": notes}
	var o: Dictionary = data().OUTFITS[it.id]
	var m := messy(job_id)
	var wear := 100.0 / float(o.dur) * (1.0 + m * float(o.dirt) * 1.5)
	var dirty: bool = bool(it.dirty) or rng.next() < m * float(o.dirt) * 0.8
	var cond := maxf(0.0, float(it.cond) - wear)
	var owned: Array = []
	for x in w.owned:
		if int(x.uid) == int(it.uid):
			var nx: Dictionary = x.duplicate(true)
			nx["cond"] = float(Mathx.round_js(cond * 10.0)) / 10.0
			nx["dirty"] = dirty
			owned.append(nx)
		else:
			owned.append(x)
	var worn = w.worn
	if dirty and not it.dirty:
		notes.append("👔 " + str(o.name) + " się ubrudził(o). Pranie kosztuje " + str(WASH) + " zł.")
	if cond <= 0.0:
		var kept: Array = []
		for x in owned:
			if int(x.uid) != int(it.uid):
				kept.append(x)
		owned = kept
		worn = 1
		notes.append("👔 " + str(o.name) + " nadaje(ą) się do wyrzucenia. Wracasz do starych dżinsów.")
	var nw: Dictionary = w.duplicate(true)
	nw["owned"] = owned
	nw["worn"] = worn
	return {"w": nw, "notes": notes}


static func _find(w: Dictionary, uid: int):
	for x in w.owned:
		if int(x.uid) == uid:
			return x
	return null


static func wash(w: Dictionary, uid: int, money: float) -> Dictionary:
	var it = _find(w, uid)
	if it == null or not it.dirty:
		return {"ok": false, "reason": "Nie trzeba prać."}
	if money < WASH:
		return {"ok": false, "reason": "Brakuje " + str(WASH) + " zł."}
	var nw: Dictionary = w.duplicate(true)
	for x in nw.owned:
		if int(x.uid) == uid:
			x["dirty"] = false
			x["cond"] = maxf(0.0, float(x.cond) - 1.0)
	return {"ok": true, "cost": WASH, "w": nw}


static func wear(w: Dictionary, uid: int) -> Dictionary:
	if _find(w, uid) != null:
		var nw: Dictionary = w.duplicate(true)
		nw["worn"] = uid
		return nw
	return w


static func buy(w: Dictionary, id: String, money: float, price_mult = null, extra = null) -> Dictionary:
	var O: Dictionary = data().OUTFITS
	if not O.has(id) or id == "wlasne":
		return {"ok": false, "reason": "Nie ma takiego ubrania."}
	var o: Dictionary = O[id]
	var pm := 1.0 if (price_mult == null or float(price_mult) == 0.0) else float(price_mult)
	var cost: float = float(extra.price) if (extra != null and extra.get("price") != null) else float(Mathx.round_js(float(o.price) * pm))
	if money < cost:
		return {"ok": false, "reason": "Brakuje " + Mathx.num_str(cost - money) + " zł."}
	var item := {"uid": w.nextUid, "id": id, "cond": float(extra.cond) if (extra != null and extra.get("cond") != null) else 100, "dirty": false, "smell": extra != null and bool(extra.get("smell", false))}
	var nw: Dictionary = w.duplicate(true)
	nw.owned.append(item)
	nw["nextUid"] = int(w.nextUid) + 1
	return {"ok": true, "cost": cost, "item": item, "w": nw}


static func sell(w: Dictionary, uid: int) -> Dictionary:
	var it = _find(w, uid)
	if it == null or it.id == "wlasne":
		return {"ok": false, "reason": "Tego nie sprzedasz."}
	var price := Mathx.round_js(float(data().OUTFITS[it.id].price) * 0.3 * float(it.cond) / 100.0)
	var nw: Dictionary = w.duplicate(true)
	var kept: Array = []
	for x in nw.owned:
		if int(x.uid) != uid:
			kept.append(x)
	nw["owned"] = kept
	nw["worn"] = 1 if int(w.worn) == uid else w.worn
	return {"ok": true, "price": price, "w": nw}


static func lumpeks(day: int) -> Array:
	var s: int = (day * 2654435761) & 0xFFFFFFFF
	var ids := ["dres", "robocze", "koszula", "garnitur", "lux"]
	var out: Array = []
	for i in 3:
		s = (s * 1664525 + 1013904223) % 4294967296
		var id: String = ids[int(floor(float(s) / 4294967296.0 * ids.size()))]
		s = (s * 1664525 + 1013904223) % 4294967296
		var cond := Mathx.round_js(30.0 + float(s) / 4294967296.0 * 45.0)
		s = (s * 1664525 + 1013904223) % 4294967296
		var smell: bool = float(s) / 4294967296.0 < 0.35
		out.append({"id": day * 10 + i, "outfit": id, "cond": cond, "smell": smell, "price": Mathx.round_js(float(data().OUTFITS[id].price) * (0.25 + 0.4 * cond / 100.0))})
	return out


static func logo_mult(sign = null) -> float:
	return 0.8 + 0.1 * clampf(_n(sign), 0.0, 3.0)


static func buy_uniform(w: Dictionary, worker_id: String, id: String, money: float) -> Dictionary:
	var U: Dictionary = data().UNIFORMS
	if not U.has(id):
		return {"ok": false, "reason": "Nie ma takiego zestawu."}
	var u: Dictionary = U[id]
	if money < float(u.price):
		return {"ok": false, "reason": "Brakuje " + Mathx.num_str(float(u.price) - money) + " zł."}
	var nw: Dictionary = w.duplicate(true)
	nw.crew[worker_id] = {"id": id, "cond": 100}
	return {"ok": true, "cost": u.price, "w": nw}


static func uniform_of(w: Dictionary, worker_id: String):
	if not w.crew.has(worker_id) or not w.crew[worker_id]:
		return null
	var c: Dictionary = w.crew[worker_id]
	var d: Dictionary = data().UNIFORMS[c.id].duplicate(true)
	d["cond"] = c.cond
	return d


static func uniform_cred(w: Dictionary, worker_id: String, sign = null) -> float:
	var u = uniform_of(w, worker_id)
	if u == null:
		return 0.0
	return _r1(float(u.cred) * logo_mult(sign) * (0.5 + 0.5 * float(u.cond) / 100.0))


static func crew_sat(w: Dictionary, worker_id: String, sign = null) -> int:
	return Mathx.round_js(uniform_cred(w, worker_id, sign) * 6.0)


static func crew_cred(w: Dictionary, crew: Array, sign = null) -> float:
	if crew.size() == 0:
		return 0.0
	var s := 0.0
	for x in crew:
		s += uniform_cred(w, x.id, sign)
	return _r1(s / crew.size())


static func bhp_ok(w: Dictionary, crew: Array) -> bool:
	for x in crew:
		var u = uniform_of(w, x.id)
		if not (u != null and u.bhp and float(u.cond) > 20.0):
			return false
	return true


static func crew_mood(w: Dictionary, crew: Array) -> float:
	if crew.size() == 0:
		return 0.0
	var s := 0.0
	for x in crew:
		var u = uniform_of(w, x.id)
		s += float(u.mood) if (u != null and float(u.cond) > 30.0) else 0.0
	return _r1(s / crew.size())


static func uniform_after_job(w: Dictionary, worker_id: String, job_id: String) -> Dictionary:
	if not w.crew.has(worker_id) or not w.crew[worker_id]:
		return w
	var u: Dictionary = w.crew[worker_id]
	var d := 100.0 / float(data().UNIFORMS[u.id].dur) * (1.0 + messy(job_id) * 0.8)
	var nw: Dictionary = w.duplicate(true)
	nw.crew[worker_id]["cond"] = maxf(0.0, float(Mathx.round_js((float(u.cond) - d) * 10.0)) / 10.0)
	return nw
