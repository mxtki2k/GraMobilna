extends RefCounted
## Port klienci.js: zaufanie klientów, stali klienci, rywal.

const Mathx = preload("res://core/mathx.gd")


static func fresh() -> Dictionary:
	return {}


static func get_rel(rel: Dictionary, id: String) -> Dictionary:
	return rel[id] if rel.has(id) else {"trust": 0, "jobs": 0}


static func after_job(rel: Dictionary, id: String, stars: int, grudge: float = 1.0) -> Dictionary:
	var d: float = [-20.0, -10.0, 0.0, 5.0, 10.0][clampi(stars, 1, 5) - 1]
	var g := grudge if grudge != 0.0 else 1.0
	var n := rel.duplicate(true)
	var c := get_rel(rel, id)
	n[id] = {"trust": clampi(Mathx.round_js(float(c.trust) + (d * g if d < 0.0 else d)), -100, 100), "jobs": c.jobs + 1}
	return n


static func level(t: float) -> String:
	if t >= 50.0:
		return "stały klient"
	if t >= 20.0:
		return "zaufany"
	if t > -20.0:
		return "znajomy"
	if t > -50.0:
		return "nieufny"
	return "wróg"


static func pay_mult(t: float) -> float:
	return float(Mathx.round_js(clampf(1.0 + (t * 0.001 if t >= 0.0 else t * 0.0005), 0.95, 1.1) * 1000.0)) / 1000.0


static func weight(t: float) -> float:
	if t <= -50.0:
		return 0.05
	if t < 0.0:
		return 0.5
	return 1.0 + t / 50.0


## Losuje identyfikator klienta z wagami zależnymi od zaufania.
static func pick(rng, ids: Array, rel: Dictionary) -> String:
	var w: Array = []
	var sum := 0.0
	for id in ids:
		var x := weight(float(get_rel(rel, id).trust))
		w.append(x)
		sum += x
	var x: float = rng.next() * sum
	for i in ids.size():
		x -= w[i]
		if x <= 0.0:
			return ids[i]
	return ids[ids.size() - 1]


static func contest_chance(rival_power: float, strength: float, trust: float) -> float:
	var base := clampf(0.1 + (rival_power - strength) / 200.0, 0.05, 0.45)
	var f := 0.25 if trust >= 50.0 else (0.5 if trust >= 30.0 else 1.0)
	return float(Mathx.round_js(base * f * 1000.0)) / 1000.0


static func contest(choice: String, trust: float, rng) -> Dictionary:
	if choice == "cut":
		return {"won": true, "priceMult": 0.85}
	return {"won": rng.next() < clampf(0.5 + trust / 200.0, 0.2, 0.8), "priceMult": 1}


## rate może być null (domyślnie 0,5 pkt dziennie).
static func decay(rel: Dictionary, days: float, rate = null) -> Dictionary:
	var n := {}
	for id in rel.keys():
		var c: Dictionary = rel[id]
		var d: float = days * (0.5 if rate == null else float(rate))
		var t: float = maxf(0.0, float(c.trust) - d) if c.trust > 0 else minf(0.0, float(c.trust) + d)
		n[id] = {"trust": Mathx.round_js(t), "jobs": c.jobs}
	return n
