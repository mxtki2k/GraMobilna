extends RefCounted
## Port przetargi.js: przetargi publiczne (oferty, wymagania, wadium). Tabele przetargów z data/przetargi.json;
## kontrakty p_* są w data/kontrakty.json (rejestracja w Kontrakty.CONTRACTS robi eksport).

const Mathx = preload("res://core/mathx.gd")
const Kontrakty = preload("res://core/kontrakty.gd")
const WADIUM := 0.10
const COOLDOWN_DAYS := 7
const PREMIUM := 1.0
const BIDS := {"low": {"name": "Oferta niska (−15%)", "mult": 0.85}, "std": {"name": "Oferta rynkowa", "mult": 1.0}, "high": {"name": "Oferta wysoka (+15%)", "mult": 1.15}}
static var _t: Dictionary = {}


static func tenders() -> Dictionary:
	if _t.is_empty():
		_t = JSON.parse_string(FileAccess.get_file_as_string("res://data/przetargi.json"))
	return _t


static func cid(id: String) -> String:
	return "p_" + id


## JS toFixed(1) z przecinkiem: remisy dokładne (x.25, x.75) zaokrąglane w górę, jak w JS.
static func fixed1(x: float) -> String:
	var ax := absf(x)
	var q := ax * 4.0
	if q == floor(q) and int(q) % 2 != 0:
		ax += 0.05
	return ("-" if x < 0.0 else "") + ("%.1f" % ax).replace(".", ",")


static func missing(t: Dictionary, ctx: Dictionary) -> Array:
	var out: Array = []
	var r: Dictionary = t.req
	if float(ctx.stars) < float(r.stars):
		out.append("ocena firmy " + fixed1(float(r.stars)) + " ★ (masz " + fixed1(float(ctx.stars)) + ")")
	if float(ctx.tier) < float(r.tier):
		out.append("siedziba poziomu " + Mathx.num_str(float(r.tier)))
	var spec: Dictionary = r.get("spec", {})
	var have: Dictionary = ctx.get("spec", {})
	for a in spec.keys():
		if float(have.get(a, 0)) < float(spec[a]):
			out.append(str(a) + " poziom " + Mathx.num_str(float(spec[a])))
	return out


static func win_chance(bid_key: String, ctx: Dictionary) -> float:
	var b: Dictionary = BIDS[bid_key]
	var trust := float(ctx.get("trust", 0) if ctx.get("trust") != null else 0)
	var rp = ctx.get("rivalPower")
	var rival := 25.0 if (rp == null or float(rp) == 0.0) else float(rp)
	var of = ctx.get("outfit")
	var outfit := 0.0 if of == null else float(of)
	var v := clampf(0.5 + (float(ctx.stars) - 3.0) * 0.08 + trust * 0.002 + (1.0 - float(b.mult)) * 1.6 - (rival - 30.0) / 200.0 + outfit, 0.05, 0.9)
	return float(Mathx.round_js(v * 1000.0)) / 1000.0


static func bid(bid_key: String, ctx: Dictionary, rng) -> Dictionary:
	var chance := win_chance(bid_key, ctx)
	return {"won": rng.next() < chance, "chance": chance}


static func terms(t: Dictionary, bid_key: String, jobs: Dictionary) -> Dictionary:
	var q := Kontrakty.quote(Kontrakty.contracts()[cid(t.id)], jobs)
	var mult: float = BIDS[bid_key].mult
	return {"wadium": Mathx.round_js(float(q.nominal) * WADIUM * mult), "priceMult": mult, "quote": q}


static func cooldown_ok(cool: Dictionary, id: String, day: float) -> bool:
	var v = cool.get(id)
	return v == null or float(v) == 0.0 or day - float(v) >= COOLDOWN_DAYS
