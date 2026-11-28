extends RefCounted
## Port kontrakty.js: kilkuetapowe zlecenia u jednego klienta (zaliczka, transze, odbiór końcowy, audyt).
## Tabela kontraktów (z przetargami zarejestrowanymi jako p_*) pochodzi z data/kontrakty.json.

const Mathx = preload("res://core/mathx.gd")
const PREMIUM := 1.0
const DEPOSIT := 0.25
const TRANCHE := 0.75
const EXPECT := 0.85
const LATE_PCT := 0.03
const LATE_CAP := 0.4
const BONUS := 0.10
const CANCEL_PCT := 0.10
const REWORK_PER_SEV := 25
const HIDDEN_VIS := 0.5
const HIDDEN_SEV := 2
const AUDIT_BONUS := 0.15
const AUDIT_FAIL := 0.35
static var _contracts: Dictionary = {}


static func contracts() -> Dictionary:
	if _contracts.is_empty():
		_contracts = JSON.parse_string(FileAccess.get_file_as_string("res://data/kontrakty.json"))
	return _contracts


static func _n(v, d: float = 0.0) -> float:
	return d if v == null else float(v)


static func premium_of(c: Dictionary) -> float:
	var p := _n(c.get("premium"))
	return p if p != 0.0 else PREMIUM


static func tranche_of(c: Dictionary) -> float:
	return float(Mathx.round_js(premium_of(c) * (1.0 - DEPOSIT) * 10000.0)) / 10000.0


static func fresh() -> Dictionary:
	return {"active": null, "others": [], "done": {}}


static func slots(tier: int) -> int:
	return 3 if tier >= 4 else (2 if tier >= 2 else 1)


static func count_active(state: Dictionary) -> int:
	return (1 if state.get("active") != null else 0) + state.get("others", []).size()


static func can_accept(state: Dictionary, limit = null) -> bool:
	var l := _n(limit)
	return count_active(state) < (int(l) if l != 0.0 else 1)


static func promote(state: Dictionary) -> Dictionary:
	var others: Array = state.get("others", [])
	if state.get("active") == null and others.size() > 0:
		var n := state.duplicate(true)
		n["active"] = others[0]
		n["others"] = others.slice(1)
		return n
	return state


static func switch_to(state: Dictionary, id: String) -> Dictionary:
	var others: Array = state.get("others", [])
	var i := -1
	for k in others.size():
		if others[k].id == id:
			i = k
			break
	if i < 0:
		return state
	var oth: Array = others.duplicate(true)
	oth.remove_at(i)
	if state.get("active") != null:
		oth.insert(0, state.active.duplicate(true))
	var n := state.duplicate(true)
	n["active"] = others[i].duplicate(true)
	n["others"] = oth
	return n


static func _hm(t: String) -> int:
	var p := t.split(":")
	return int(p[0]) * 60 + int(p[1])


static func quote(c: Dictionary, jobs: Dictionary) -> Dictionary:
	var nominal := 0.0
	for st in c.stages:
		nominal += float(jobs[st.job].base) * float(st.mult)
	var pm := premium_of(c)
	return {"nominal": Mathx.round_js(nominal), "deposit": Mathx.round_js(nominal * EXPECT * pm * DEPOSIT), "tranche": tranche_of(c), "expected": Mathx.round_js(nominal * EXPECT * pm), "deadlineDays": c.deadline, "stages": c.stages.size()}


static func available(done: float, _stars = null) -> Array:
	var out: Array = []
	for c in contracts().values():
		if not c.get("tender", false) and done >= float(c.minDone):
			out.append(c)
	return out


static func accept(state: Dictionary, id: String, clock: float, jobs: Dictionary, opts: Dictionary = {}, limit = null) -> Dictionary:
	var C := contracts()
	if not C.has(id):
		return {"ok": false, "reason": "Nie ma takiego kontraktu."}
	var c: Dictionary = C[id]
	var lim := _n(limit)
	if not can_accept(state, limit):
		return {"ok": false, "reason": "Masz już aktywny kontrakt" + (" (limit: " + Mathx.num_str(lim) + ")." if lim > 1.0 else ".")}
	var active = state.get("active")
	var running: bool = active != null and active.id == id
	for a in state.get("others", []):
		if a.id == id:
			running = true
	if running:
		return {"ok": false, "reason": "Ten kontrakt już trwa."}
	var q := quote(c, jobs)
	var pm := _n(opts.get("priceMult"))
	var pmul := pm if pm != 0.0 else 1.0
	var day0: float = floor(clock / 1440.0) * 1440.0
	q["deposit"] = Mathx.round_js(float(q.deposit) * pmul)
	var rec := {"id": id, "stage": 0, "acceptedAt": clock, "deadlineAt": day0 + float(c.deadline) * 1440.0 + 1439.0, "deposit": q.deposit, "nominal": q.nominal, "results": [], "terms": null, "priceMult": pmul, "wadium": _n(opts.get("wadium"))}
	var st := state.duplicate(true)
	if active != null:
		var oth: Array = state.get("others", []).duplicate(true)
		oth.append(active.duplicate(true))
		st["others"] = oth
	st["active"] = rec
	return {"ok": true, "deposit": q.deposit, "quote": q, "state": st}


static func stage_level(state: Dictionary, clock: float) -> Dictionary:
	var a: Dictionary = state.active
	var c: Dictionary = contracts()[a.id]
	var st: Dictionary = c.stages[int(a.stage)]
	var day0: float = floor(float(a.acceptedAt) / 1440.0) * 1440.0
	var start_at: float = day0 + float(st.day) * 1440.0 + _hm(st.time)
	if start_at < clock + 20.0:
		start_at = clock + 20.0
	var hour := int(floor(fmod(start_at, 1440.0) / 60.0))
	var night := hour >= 22 or hour < 6
	var pm := _n(a.get("priceMult"))
	var lv := {"job": st.job, "client": c.client, "mult": st.mult, "slot": "noc" if night else "dzien", "time": st.time, "startAt": start_at,
		"priceMult": float(Mathx.round_js(tranche_of(c) * (pm if pm != 0.0 else 1.0) * 10000.0)) / 10000.0,
		"contract": {"id": a.id, "stage": a.stage, "of": c.stages.size(), "title": c.title}}
	if st.get("due") != null and st.get("due") != "":
		lv["due"] = st.due
	return lv


static func record_stage(state: Dictionary, r: Dictionary, payout: float = 0.0) -> Dictionary:
	var a: Dictionary = state.active
	var c: Dictionary = contracts()[a.id]
	var hidden: Array = []
	for d in r.get("defects", []):
		if float(d.vis) < HIDDEN_VIS and float(d.sev) >= HIDDEN_SEV:
			hidden.append({"label": d.label, "sev": d.sev, "hazard": _n(d.get("hazard")), "stage": a.stage})
	var res := {"stage": a.stage, "stars": r.stars, "index": r.index, "payout": Mathx.round_js(payout), "hidden": hidden}
	var nxt: Dictionary = a.duplicate(true)
	nxt["stage"] = int(a.stage) + 1
	nxt.results = a.results.duplicate(true)
	nxt.results.append(res)
	var ns := state.duplicate(true)
	ns["active"] = nxt
	return {"state": ns, "last": int(nxt.stage) >= c.stages.size(), "result": res}


static func final(state: Dictionary, clock: float, client: Dictionary, rng) -> Dictionary:
	var a: Dictionary = state.active
	var c: Dictionary = contracts()[a.id]
	var all: Array = []
	for r in a.results:
		all.append_array(r.hidden)
	var p := clampf(float(client.attention) * float(client.strict) * 0.9 + (0.3 if client.get("expert", false) else 0.0), 0.1, 0.95)
	var audit: bool = bool(c.get("audit", false))
	var pf := 0.95 if audit else p
	var found: Array = []
	for d in all:
		if rng.next() < pf:
			found.append(d)
	var notes: Array = []
	var failed := false
	if audit:
		for d in found:
			if float(d.hazard) > 0.0:
				failed = true
	var rework_f := 0.0
	for d in found:
		rework_f += float(d.sev) * REWORK_PER_SEV
	var rework := Mathx.round_js(rework_f)
	var late_days := maxi(0, ceili((clock - float(a.deadlineAt)) / 1440.0))
	var late_penalty := Mathx.round_js(float(a.nominal) * minf(LATE_CAP, late_days * LATE_PCT))
	var sum := 0.0
	for r in a.results:
		sum += float(r.stars)
	var avg := sum / maxf(1.0, float(a.results.size()))
	var stars := 1 if failed else clampi(Mathx.round_js(avg - 0.5 * found.size()), 1, 5)
	var clean := found.size() == 0 and late_days == 0 and avg >= 4.0
	var bonus := 0
	if not failed and clean:
		bonus = Mathx.round_js(float(a.nominal) * EXPECT * premium_of(c) * (AUDIT_BONUS if audit else BONUS))
	var audit_penalty := Mathx.round_js(float(a.nominal) * AUDIT_FAIL) if failed else 0
	var wadium := _n(a.get("wadium"))
	var wadium_lost := wadium if failed else 0.0
	var wadium_back := 0.0 if failed else wadium
	if failed:
		var labels: Array = []
		for d in found:
			if float(d.hazard) > 0.0:
				labels.append(str(d.label))
		notes.append("AUDYT NIEZALICZONY: wykryto wady zagrażające bezpieczeństwu (" + ", ".join(labels) + "). Kara " + str(audit_penalty) + " zł, wadium przepada.")
	if found.size() > 0:
		var fl: Array = []
		for d in found:
			fl.append(str(d.label))
		notes.append("Przy odbiorze wyszły ukryte wady: " + ", ".join(fl) + ". Poprawki: " + str(rework) + " zł.")
	elif all.size() > 0:
		notes.append("Ukryte wady (" + str(all.size()) + ") nie wyszły przy odbiorze. Tym razem.")
	if late_days > 0:
		notes.append("Kontrakt spóźniony o " + str(late_days) + " dni: kara " + str(late_penalty) + " zł.")
	if bonus > 0:
		notes.append("Odbiór bez poprawek i w terminie: premia " + str(bonus) + " zł.")
	var net := bonus - rework - late_penalty - audit_penalty
	var prev: Dictionary = state.done.get(a.id, {})
	var done: Dictionary = state.done.duplicate(true)
	done[a.id] = {"stars": stars, "count": int(prev.get("count", 0)) + 1, "best": maxi(int(prev.get("best", 0)), stars)}
	var ns := state.duplicate(true)
	ns["active"] = null
	ns["done"] = done
	return {"stars": stars, "avg": float(Mathx.round_js(avg * 100.0)) / 100.0, "found": found, "hiddenTotal": all.size(), "rework": rework, "lateDays": late_days, "latePenalty": late_penalty, "bonus": bonus,
		"auditPenalty": audit_penalty, "failed": failed, "wadiumLost": wadium_lost, "wadiumBack": wadium_back, "net": net, "notes": notes, "state": promote(ns)}


static func cancel(state: Dictionary) -> Dictionary:
	var a: Dictionary = state.active
	var penalty := Mathx.round_js(float(a.deposit) + float(a.nominal) * CANCEL_PCT + _n(a.get("wadium")))
	var ns := state.duplicate(true)
	ns["active"] = null
	return {"penalty": penalty, "deposit": a.deposit, "state": promote(ns)}
