extends RefCounted
## Port fuszerka.js: ocena roboty (fuszerometr, zadowolenie klienta, wypłata, ryzyko reklamacji).
## job: Dictionary {base, deadline, steps: [{id, name, options: [{id, time, cost, skill, mask, defects}]}]},
## picks: [{stepId, optionId, accuracy?}], client: {attention, strict, expert, lines, ...}.

const Mathx = preload("res://core/mathx.gd")
const LEVELS := [
	{"min": 0, "key": "solid", "name": "Solidna robota"},
	{"min": 15, "key": "oko", "name": "Na oko"},
	{"min": 40, "key": "fuszerka", "name": "Fuszerka"},
	{"min": 70, "key": "katastrofa", "name": "Katastrofa budowlana"},
]
const OBVIOUS_VIS := 0.8
const OBVIOUS_SEV := 2.5
const OBVIOUS_ATT := 0.6
const K_INDEX := 14.0
const K_SAT := 9.0
const K_CLAIM := 12.0


static func level_for(index: float) -> Dictionary:
	var lv: Dictionary = LEVELS[0]
	for l in LEVELS:
		if index >= float(l.min):
			lv = l
	return lv


static func _find_option(step: Dictionary, id: String):
	for o in step.options:
		if o.id == id:
			return o
	return null


## Zbiera wady z wyborów. Maskowanie działa wstecz (na wady z wcześniejszych kroków).
static func collect_defects(job: Dictionary, picks: Array) -> Array:
	var defects: Array = []
	for i in picks.size():
		var pk: Dictionary = picks[i]
		var step: Dictionary = job.steps[i]
		var opt = _find_option(step, pk.optionId)
		assert(opt != null, "Nieznana opcja " + str(pk.optionId))
		var mask = opt.get("mask")
		if mask != null and float(mask) != 0.0:
			for d in defects:
				d["vis"] = float(d.vis) * (1.0 - float(mask))
				d["masked"] = true
		for d in opt.get("defects", []):
			defects.append({"label": d.label, "sev": d.sev, "vis": d.vis, "hazard": _or0(d.get("hazard")), "step": step.id, "option": opt.id})
		if opt.get("skill", false):
			var a := clampf(0.6 if pk.get("accuracy") == null else float(pk.accuracy), 0.0, 1.0)
			var sev := (1.0 - a) * 3.5
			if sev >= 0.4:
				defects.append({"label": "niedbałe wykonanie (" + str(step.name).to_lower() + ")", "sev": sev, "vis": 0.7, "hazard": 0, "step": step.id, "option": opt.id})
	return defects


static func _or0(v) -> float:
	return 0.0 if v == null else float(v)


## adj: {time, defects, satBonus, payMult, hazardMult, attentionMult}.
static func evaluate(job: Dictionary, picks: Array, client: Dictionary, adj: Dictionary = {}) -> Dictionary:
	assert(picks.size() == job.steps.size(), "Brak wyborów dla wszystkich kroków")
	var defects := collect_defects(job, picks)
	for d in adj.get("defects", []):
		defects.append({"label": d.label, "sev": d.sev, "vis": d.vis, "hazard": _or0(d.get("hazard")), "step": "ekipa", "option": "ekipa"})
	if adj.get("hazardMult") != null:
		for d in defects:
			d["hazard"] = float(d.hazard) * float(adj.hazardMult)
	var time := _or0(adj.get("time"))
	var cost := 0.0
	for i in picks.size():
		var opt = _find_option(job.steps[i], picks[i].optionId)
		time += _or0(opt.get("time"))
		cost += _or0(opt.get("cost"))
	var raw := 0.0
	var v_sum := 0.0
	var h_sum := 0.0
	var z_sum := 0.0
	var v_obv := 0.0
	for d in defects:
		var sev := float(d.sev)
		var vis := float(d.vis)
		var hz := float(d.hazard)
		raw += sev * (1.0 + hz)
		if vis >= OBVIOUS_VIS and sev >= OBVIOUS_SEV:
			v_obv += sev * vis
		v_sum += sev * vis
		h_sum += sev * (1.0 - vis)
		z_sum += sev * hz
	var index := Mathx.round_js(100.0 * (1.0 - exp(-raw / K_INDEX)))
	var level := level_for(index)

	var att_m := float(adj.get("attentionMult", 0))
	var att := float(client.attention) * float(client.strict) * (att_m if att_m != 0.0 else 1.0)
	var perceived := (v_sum - v_obv) * att + v_obv * maxf(att, OBVIOUS_ATT) + (0.5 * h_sum * att if client.get("expert", false) else 0.0)
	var deadline := float(job.deadline)
	var late := time > deadline
	var late_penalty := minf(20.0, time - deadline) if late else 0.0
	var satisfaction := clampi(Mathx.round_js(100.0 * exp(-perceived / K_SAT) - late_penalty + _or0(adj.get("satBonus"))), 0, 100)
	var stars := clampi(ceili(float(satisfaction) / 20.0), 1, 5)

	var fast := time <= deadline * 0.6
	var pm := float(adj.get("payMult", 0))
	var payout := Mathx.round_js(float(job.base) * (0.4 + 0.6 * satisfaction / 100.0) * (1.1 if fast else 1.0) * (pm if pm != 0.0 else 1.0))
	var profit := payout - cost

	var hidden_load := h_sum + 1.5 * z_sum
	var chance := 1.0 - exp(-hidden_load / K_CLAIM)
	var kind := "wypadek" if z_sum >= 9.0 else "reklamacja"
	var amount := Mathx.round_js(minf(payout * 3.0, payout * (0.6 + h_sum / 20.0 + z_sum / 10.0)) * (1.5 if kind == "wypadek" else 1.0))
	var risk_delta := 30 if kind == "wypadek" else Mathx.round_js(5.0 + h_sum * 1.5)
	var top = null
	var top_score := -1.0
	for d in defects:
		var s := float(d.sev) * (1.0 - float(d.vis)) * (1.0 + float(d.hazard))
		if s > top_score:
			top_score = s
			top = d
	var top_visible = null
	var tv := 0.0
	for d in defects:
		if float(d.sev) * float(d.vis) > tv:
			tv = float(d.sev) * float(d.vis)
			top_visible = d
	return {"defects": defects, "index": index, "level": level, "V": v_sum, "H": h_sum, "Z": z_sum, "perceived": perceived, "late": late, "time": time, "cost": cost,
		"satisfaction": satisfaction, "stars": stars, "payout": payout, "profit": profit,
		"claim": {"chance": chance, "kind": kind, "amount": amount, "riskDelta": risk_delta, "top": top if top_score > 0.0 else null}, "topVisible": top_visible}


static func roll_claim(result: Dictionary, rng):
	var c: Dictionary = result.claim
	if c.top == null:
		return null
	if rng.next() < float(c.chance):
		return {"kind": c.kind, "amount": c.amount, "riskDelta": c.riskDelta, "defect": c.top.label}
	return null


static func client_comment(client: Dictionary, result: Dictionary, rng) -> String:
	var lines: Dictionary = client.lines
	var sk := str(int(result.stars))
	var pool: Array = lines[sk] if lines.has(sk) else lines["3"]
	var line: String = pool[int(floor(rng.next() * pool.size()))]
	if result.stars <= 3 and result.topVisible != null and float(result.topVisible.sev) * float(result.topVisible.vis) >= 1.5:
		line += " Zwłaszcza: " + str(result.topVisible.label) + "."
	return line
