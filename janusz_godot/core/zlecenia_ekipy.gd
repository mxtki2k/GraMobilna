extends RefCounted
## Port zlecenia_ekipy.js: zlecenia wykonywane przez ekipę (tablica, dojazdy, symulacja).

const Mathx = preload("res://core/mathx.gd")
const Spec = preload("res://core/spec.gd")
const Fuszerka = preload("res://core/fuszerka.gd")
const Czas = preload("res://core/czas.gd")
const DISTRICTS := {"baza": "siedziba", "osiedle": "osiedle", "centrum": "centrum", "wies": "wieś"}
const TRAVEL := {"baza": {"baza": 0, "osiedle": 8, "centrum": 18, "wies": 35}, "osiedle": {"osiedle": 5, "centrum": 12, "wies": 30, "baza": 8}, "centrum": {"centrum": 5, "osiedle": 12, "wies": 25, "baza": 18}, "wies": {"wies": 5, "osiedle": 30, "centrum": 25, "baza": 35}}
const CLIENT_DISTRICT := {"mirek": "osiedle", "grazyna": "osiedle", "karyna": "centrum", "sebix": "centrum", "tesciowa": "wies", "heniek": "wies"}
const DIFFICULTY := {"kran": 0.2, "polka": 0.2, "syfon": 0.25, "drzwi": 0.35, "grzejnik": 0.4, "okno": 0.4, "malowanie": 0.45, "sciana": 0.5, "plytki": 0.7, "gniazdko": 0.9}
const ALC := {"trzezwy": 0.0, "kac": 0.35, "po-piwie": 0.6, "pijany": 1.0}
const FUEL_PER_MIN := 0.6
static var _jobs: Dictionary = {}
static var _clients: Dictionary = {}


static func jobs() -> Dictionary:
	if _jobs.is_empty():
		_jobs = JSON.parse_string(FileAccess.get_file_as_string("res://data/roboty.json"))
	return _jobs


static func clients() -> Dictionary:
	if _clients.is_empty():
		_clients = JSON.parse_string(FileAccess.get_file_as_string("res://data/klienci.json"))
	return _clients


static func _n(v, d: float = 0.0) -> float:
	return d if v == null else float(v)


static func _alc(state) -> float:
	return float(ALC.get(str(state), 0.0)) if (state != null and state != "") else 0.0


static func speed(w: Dictionary) -> float:
	return 1.3 - 0.35 * float(w.skill)


static func lvl(w: Dictionary, job_id: String, certs = null) -> int:
	var a = Spec.area_of(job_id)
	if a == null:
		return 0
	var xp: Dictionary = w.get("xp", {}) if w.get("xp") != null else {}
	return Spec.level(_n(xp.get(a)), a, certs if certs != null else {})


static func difficulty(id: String) -> float:
	return float(DIFFICULTY[id]) if DIFFICULTY.has(id) else 0.45


static func can_do(w: Dictionary, job_id: String, certs = null) -> bool:
	return difficulty(job_id) <= float(Mathx.round_js((float(w.skill) + 0.3 + 0.05 * lvl(w, job_id, certs)) * 100.0)) / 100.0


static func board_size(tier = null) -> int:
	return mini(9, 4 + maxi(0, int(_n(tier))))


static func add_xp(w: Dictionary, job_id: String, stars: float, half: bool = false) -> Dictionary:
	var a = Spec.area_of(job_id)
	if a == null:
		return w
	var xp: Dictionary = w.get("xp", {}).duplicate(true) if w.get("xp") != null else {}
	xp[a] = float(Mathx.round_js((_n(xp.get(a)) + Spec.gain(stars, false) * (0.5 if half else 1.0)) * 10.0)) / 10.0
	var n: Dictionary = w.duplicate(true)
	n["xp"] = xp
	return n


static func travel(a: String, b: String) -> int:
	var row: Dictionary = TRAVEL[a] if TRAVEL.has(a) else TRAVEL["baza"]
	return int(row[b]) if row.has(b) else 15


static func district_of(id: String) -> String:
	return CLIENT_DISTRICT[id] if CLIENT_DISTRICT.has(id) else "osiedle"


static func make_board(day: int, rng, stars, job_ids: Array, client_ids: Array, n = null) -> Array:
	var out: Array = []
	var count := int(_n(n)) if _n(n) != 0.0 else 4
	var st := 2.5 if (stars == null or float(stars) == 0.0) else float(stars)
	for i in count:
		var job: String = job_ids[int(floor(rng.next() * job_ids.size()))]
		var client: String = client_ids[int(floor(rng.next() * client_ids.size()))]
		out.append({"id": day * 10 + i, "job": job, "client": client, "district": district_of(client), "mult": float(Mathx.round_js((0.8 + rng.next() * 0.4) * (0.85 + st * 0.06) * 10.0)) / 10.0, "day": day})
	return out


static func quality(w: Dictionary, state, offer: Dictionary, certs = null) -> float:
	var dil := _n(w.get("diligence"), 0.5)
	var alc := _alc(state)
	return clampf(0.15 + 0.65 * float(w.skill) + 0.25 * (dil - 0.5) + 0.1 * (float(w.mood) - 60.0) / 40.0 - 0.55 * difficulty(offer.job) - 0.45 * alc + 0.03 * lvl(w, offer.job, certs), 0.03, 0.95)


static func accuracy(w: Dictionary, state, offer: Dictionary, certs = null) -> float:
	return clampf(0.35 + 0.5 * float(w.skill) + 0.1 * float(w.mood) / 100.0 - 0.3 * difficulty(offer.job) - 0.3 * _alc(state) + 0.02 * lvl(w, offer.job, certs), 0.1, 0.95)


## Wykonanie zlecenia przez pracownika. ctx: {payMult, satBonus, from, clock, certs}.
static func simulate(w: Dictionary, state, offer: Dictionary, rng, ctx: Dictionary) -> Dictionary:
	var job: Dictionary = jobs()[offer.job]
	var client: Dictionary = clients()[offer.client]
	var certs = ctx.get("certs")
	var q := quality(w, state, offer, certs)
	var acc := accuracy(w, state, offer, certs)
	var picks: Array = []
	for s in job.steps:
		var x: float = rng.next()
		var opt := "dobrze" if x < q else ("skrot" if x < q + (1.0 - q) * 0.6 else "fusz")
		picks.append({"stepId": s.id, "optionId": opt, "accuracy": clampf(acc + (rng.next() - 0.5) * 0.2, 0.0, 1.0)})
	var j: Dictionary = job.duplicate(true)
	j["base"] = Mathx.round_js(float(job.base) * float(offer.mult))
	var pm := _n(ctx.get("payMult"))
	var res := Fuszerka.evaluate(j, picks, client, {"payMult": pm if pm != 0.0 else 1.0, "time": 0, "satBonus": _n(ctx.get("satBonus"))})
	var work := Mathx.round_js(float(Czas.minutes(maxf(1.0, float(res.time)), false)) * speed(w))
	var from_d: String = ctx.get("from") if (ctx.get("from") != null and ctx.get("from") != "") else "baza"
	var trav := travel(from_d, offer.district)
	var claim = Fuszerka.roll_claim(res, rng)
	return {"r": res, "q": q, "minutes": work + trav, "travelMin": trav, "fuel": Mathx.round_js(trav * FUEL_PER_MIN), "payout": res.payout, "cost": res.cost,
		"claim": claim.amount if claim != null else 0, "claimInfo": claim, "endAt": float(ctx.clock) + work + trav}


static func preview(w: Dictionary, state, offer: Dictionary, ctx: Dictionary) -> Dictionary:
	var q := quality(w, state, offer, ctx.get("certs"))
	var from_d: String = ctx.get("from") if (ctx.get("from") != null and ctx.get("from") != "") else "baza"
	var label := "solidnie" if q >= 0.7 else ("różnie" if q >= 0.45 else ("słabo" if q >= 0.25 else "fuszerka"))
	return {"q": q, "label": label, "travelMin": travel(from_d, offer.district)}


static func build_plan(day_start: float, items: Array) -> Array:
	var day := 1440.0
	var out: Array = []
	for it in items:
		var a := maxf(float(it.start), day_start)
		var b := minf(float(it.end), day_start + day)
		if b <= a:
			continue
		var n: Dictionary = it.duplicate(true)
		n["from"] = a - day_start
		n["to"] = b - day_start
		n["left"] = float(Mathx.round_js((a - day_start) / day * 1000.0)) / 10.0
		n["width"] = maxf(0.8, float(Mathx.round_js((b - a) / day * 1000.0)) / 10.0)
		out.append(n)
	return out
