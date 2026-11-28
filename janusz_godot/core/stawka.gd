extends RefCounted
## Port stawka.js: ekonomia jednego zlecenia (stawka po kosztach).

const Mathx = preload("res://core/mathx.gd")
const PAYDAY_EVERY := 3


static func _r(x: float) -> float:
	return float(Mathx.round_js(x * 100.0)) / 100.0


## JS: o[k] || 0 (brak, null i 0 dają 0).
static func _g(o: Dictionary, k: String) -> float:
	var v = o.get(k, 0)
	return maxf(0.0, 0.0 if v == null else float(v))


static func _or(o: Dictionary, k: String, d: float) -> float:
	var v = o.get(k, 0)
	if v == null or float(v) == 0.0:
		return d
	return float(v)


static func job_economics(o: Dictionary) -> Dictionary:
	var lines := [
		{"key": "payout", "label": "Wypłata od klienta", "value": _r(_g(o, "payout"))},
		{"key": "materials", "label": "Materiały", "value": -_r(_g(o, "materials"))},
		{"key": "transport", "label": "Transport, awarie, mandaty", "value": -_r(_g(o, "transport"))},
		{"key": "helper", "label": "Pomocnik (udział w pensji)", "value": -_r(_g(o, "helper"))},
		{"key": "tools", "label": "Zużycie narzędzi", "value": -_r(_g(o, "tools"))},
		{"key": "tax", "label": "Podatek od faktury", "value": -_r(_g(o, "tax"))},
		{"key": "penalty", "label": "Kara za spóźnienie", "value": -_r(_g(o, "penalty"))},
		{"key": "overhead", "label": "Utrzymanie firmy (udział)", "value": -_r(_g(o, "overhead"))},
	]
	var s := 0.0
	for l in lines:
		s += float(l.value)
	var net := _r(s)
	var hours := maxf(1.0 / 60.0, _or(o, "minutes", 0.0) / 60.0)
	return {"lines": lines, "net": net, "hours": _r(hours), "perHour": _r(net / hours), "grossPerHour": _r(_g(o, "payout") / hours), "costs": _r(_g(o, "payout") - net)}


static func helper_share(worker, night: bool) -> int:
	if worker == null:
		return 0
	return Mathx.round_js(float(worker.wage) / PAYDAY_EVERY * (1.5 if night else 1.0))


static func overhead_share(upkeep = null) -> int:
	return Mathx.round_js((0.0 if upkeep == null else float(upkeep)) / PAYDAY_EVERY)


## value_fn: Callable (przedmiot -> wartość), jak Alledrogo.value w JS.
static func tool_wear(before: Array, after: Array, value_fn: Callable) -> int:
	var s := 0.0
	var aft := {}
	for i in after:
		aft[i.id] = i
	for i in before:
		var a = aft.get(i.id)
		s += maxf(0.0, float(value_fn.call(i)) - (float(value_fn.call(a)) if a != null else 0.0))
	return Mathx.round_js(s)


## Wersja do testów parytetu: wartość przedmiotu to pole v.
static func tool_wear_v(before: Array, after: Array) -> int:
	return tool_wear(before, after, func(i): return float(i.v))


static func estimate(o: Dictionary) -> Dictionary:
	var payout := float(o.base) * (0.4 + 0.6 * 0.85) * _or(o, "payMult", 1.0)
	var night: bool = bool(o.get("night", false))
	var minutes := _or(o, "deadlineUnits", 20.0) * _or(o, "timeScale", 5.0) * 0.8 * (1.1 if night else 1.0) + _or(o, "extraMinutes", 0.0)
	var materials = o.get("materials")
	var tax_rate = o.get("taxRate")
	return job_economics({
		"payout": payout, "materials": 15.0 if materials == null else float(materials), "transport": _or(o, "transport", 0.0),
		"helper": _or(o, "helper", 0.0), "tools": _or(o, "tools", 0.0),
		"tax": 0.0 if (o.has("invoice") and o.invoice == false) else payout * (0.10 if tax_rate == null else float(tax_rate)),
		"overhead": _or(o, "overhead", 0.0), "minutes": minutes})
