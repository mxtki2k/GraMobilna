extends RefCounted
## Port ekipa.js: pracownicy, nastroje, wypłaty, upominanie się. Kandydaci z data/kandydaci.json.

const Mathx = preload("res://core/mathx.gd")
const PAYDAY_EVERY := 3
const ALC := {"trzezwy": 0.0, "kac": 0.35, "po-piwie": 0.6, "pijany": 1.0}


static func new_worker(c: Dictionary) -> Dictionary:
	return {"id": c.id, "name": c.name, "role": c.role, "em": c.em, "skill": c.skill, "reliab": c.reliab, "greed": c.greed,
		"wage": c.wage, "patience": c.patience, "quirk": c.quirk, "mood": 70, "owed": 0, "strikes": 0,
		"diligence": c.diligence, "alcohol": c.alcohol, "license": c.license, "driving": c.driving,
		"gratitude": 0, "grudge": 0, "outJobs": 0}


static func mood_label(m: float) -> String:
	if m >= 80.0:
		return "zadowolony"
	if m >= 60.0:
		return "w porządku"
	if m >= 40.0:
		return "markotny"
	if m >= 20.0:
		return "wkurzony"
	return "na skraju"


static func mood_emoji(m: float) -> String:
	if m >= 80.0:
		return "😄"
	if m >= 60.0:
		return "🙂"
	if m >= 40.0:
		return "😐"
	if m >= 20.0:
		return "😠"
	return "🤬"


static func _n(v, d: float = 0.0) -> float:
	return d if v == null else float(v)


## pay: {id: kwota}. Zwraca {workers, spent, details}.
static func apply_pay(workers: Array, pay: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var pb := _n(opts.get("patienceBonus"))
	var rows: Array = []
	for w in workers:
		var paid := maxf(0.0, _n(pay.get(w.id)))
		var to_wage := minf(paid, float(w.wage))
		var to_owed := minf(paid - to_wage, float(w.owed))
		var bonus := maxf(0.0, paid - float(w.wage) - float(w.owed))
		var shortfall := float(w.wage) - to_wage
		var owed := float(w.owed) + shortfall - to_owed
		rows.append({"w": w, "paid": paid, "toWage": to_wage, "toOwed": to_owed, "bonus": bonus, "shortfall": shortfall, "owed": owed})
	var out: Array = []
	for r in rows:
		var w: Dictionary = r.w
		var parts := {"short": 0.0, "owed": 0.0, "bonus": 0.0, "exact": 0, "envy": 0.0, "drift": 0.0}
		parts.short = -38.0 * (float(r.shortfall) / float(w.wage)) * (0.6 + 0.8 * float(w.greed))
		parts.owed = -minf(20.0, 12.0 * float(r.owed) / float(w.wage))
		parts.bonus = minf(16.0, 24.0 * float(r.bonus) / float(w.wage))
		if r.shortfall == 0.0 and r.owed == 0.0 and r.bonus == 0.0:
			parts.exact = 4
		var envy_hits := 0
		for o in rows:
			if o.w.id != w.id and float(o.w.skill) < float(w.skill) and float(o.paid) > float(r.paid):
				envy_hits += 1
		parts.envy = -minf(16.0, 8.0 * envy_hits)
		var after := float(w.mood) + float(parts.short) + float(parts.owed) + float(parts.bonus) + float(parts.exact) + float(parts.envy)
		parts.drift = (float(w.patience) + pb - after) * 0.1
		var mood := clampi(Mathx.round_js(after + float(parts.drift)), 0, 100)
		var owed_now := Mathx.round_js(float(r.owed))
		var strikes := (_n(w.get("strikes")) + 1.0) if (mood < 15 and owed_now >= float(w.wage)) else 0.0
		var grudge := clampf(_n(w.get("grudge")) + (4.0 * envy_hits if envy_hits > 0 else 0.0) + (3.0 if r.shortfall > 0.0 else 0.0) - (3.0 if r.bonus > 0.0 else 0.0), 0.0, 100.0)
		var nw: Dictionary = w.duplicate(true)
		nw["mood"] = mood
		nw["owed"] = owed_now
		nw["strikes"] = strikes
		nw["grudge"] = grudge
		out.append({"worker": nw, "row": r, "parts": parts, "delta": mood - float(w.mood)})
	var spent := 0.0
	var workers_out: Array = []
	var details: Array = []
	for o in out:
		spent += float(o.row.paid)
		workers_out.append(o.worker)
		details.append({"id": o.worker.id, "name": o.worker.name, "paid": o.row.paid, "bonus": o.row.bonus, "shortfall": o.row.shortfall, "owed": o.worker.owed, "delta": o.delta, "mood": o.worker.mood, "parts": o.parts})
	return {"workers": workers_out, "spent": spent, "details": details}


static func risk(w: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var grudge := _n(w.get("grudge"))
	var grat := _n(w.get("gratitude"))
	var mood := float(w.mood)
	var absent := clampf((1.0 - float(w.reliab)) * 0.45 + maxf(0.0, 50.0 - mood) / 100.0 * 0.7 + grudge / 250.0 - grat / 400.0 + (0.1 if opts.get("night", false) else 0.0), 0.0, 0.85)
	var walkout := (35.0 - mood) / 35.0 * 0.6 if mood < 35.0 else 0.0
	if float(w.owed) > float(w.wage) * 2.0:
		walkout += 0.1
	walkout += grudge / 300.0 - grat / 400.0
	return {"absent": absent, "walkout": clampf(walkout, 0.0, 0.9)}


static func attendance(w: Dictionary, rng, opts: Dictionary = {}) -> String:
	return "absent" if rng.next() < float(risk(w, opts).absent) else "present"


static func walks_out(w: Dictionary, rng) -> bool:
	return rng.next() < float(risk(w).walkout)


static func _alc(state) -> float:
	var s: String = "trzezwy" if (state == null or state == "") else str(state)
	return float(ALC.get(s, 0.0))


static func helper_effect(w: Dictionary, state = null) -> Dictionary:
	var skill := float(w.skill)
	var mood := float(w.mood)
	var mood_k := 1.0 if mood >= 60.0 else 0.5 + mood / 120.0
	var dil := _n(w.get("diligence"), 0.5)
	var alc := _alc(state)
	return {"accBonus": (skill - 0.4) * 0.5 * mood_k + (dil - 0.5) * 0.15 - alc * 0.4,
		"timeFactor": 1.0 - 0.17 * skill * (1.25 if mood >= 80.0 else 1.0) - 0.1 * (dil - 0.5) + alc * 0.1}


static func sloppy(w: Dictionary, state, rng):
	var dil := _n(w.get("diligence"), 0.5)
	var alc := _alc(state)
	var p := clampf((1.0 - dil) * 0.25 + alc * 0.2, 0.0, 0.6)
	if rng.next() < p:
		return {"label": str(w.name) + " zrobił to „po swojemu”", "sev": 2.0 + alc * 2.0, "vis": 0.2}
	return null


static func moral_friction(w: Dictionary, option_id: String) -> int:
	var dil := _n(w.get("diligence"), 0.5)
	return 6 if (option_id == "fusz" and dil >= 0.75) else 0


static func demand(w: Dictionary):
	var mood := float(w.mood)
	var owed := float(w.owed)
	if mood >= 45.0 and not (owed > float(w.wage) and mood < 60.0):
		return null
	if owed > 0.0:
		return {"kind": "zaleglosc", "amount": Mathx.round_js(minf(owed, float(w.wage))), "text": str(w.name) + ": „Szefie, kiedy wypłata? Zaległości się nazbierały.”"}
	return {"kind": "podwyzka", "amount": Mathx.round_js(float(w.wage) * 0.3), "text": str(w.name) + ": „Szefie, ceny rosną, a pensja stoi. Dorzućcie coś.”"}


static func answer_demand(w: Dictionary, accepted: bool, amount: float) -> Dictionary:
	var k := clampf(float(w.greed), 0.6, 1.4)
	var n: Dictionary = w.duplicate(true)
	if accepted:
		n["mood"] = clampf(float(w.mood) + 12.0, 0.0, 100.0)
		n["owed"] = maxf(0.0, float(w.owed) - amount)
		n["gratitude"] = clampf(_n(w.get("gratitude")) + 4.0, 0.0, 100.0)
		return n
	n["mood"] = clampf(float(w.mood) - Mathx.round_js(12.0 * k), 0.0, 100.0)
	n["grudge"] = clampf(_n(w.get("grudge")) + 6.0, 0.0, 100.0)
	return n


static func quits(w: Dictionary) -> bool:
	return _n(w.get("strikes")) >= 2.0


static func side_gigs(workers: Array, rng) -> Dictionary:
	var total := 0.0
	var parts: Array = []
	for w in workers:
		var present: bool = attendance(w, rng) == "present"
		var gain := Mathx.round_js((100.0 + float(w.skill) * 200.0) * (float(w.mood) / 100.0)) if present else 0
		total += gain
		parts.append({"id": w.id, "name": w.name, "gain": gain, "present": present})
	return {"total": total, "parts": parts}


static func default_pay(workers: Array, budget: float) -> Dictionary:
	var pay := {}
	var left := budget
	var sorted: Array = workers.duplicate()
	for i in range(1, sorted.size()):  # stabilnie, malejąco po umiejętnościach
		var x = sorted[i]
		var j := i - 1
		while j >= 0 and float(sorted[j].skill) < float(x.skill):
			sorted[j + 1] = sorted[j]
			j -= 1
		sorted[j + 1] = x
	for w in sorted:
		var p := minf(left, float(w.wage) + float(w.owed))
		pay[w.id] = p
		left -= p
	return pay
