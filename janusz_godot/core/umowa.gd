extends RefCounted
## Port umowa.js: ustalenia przed zleceniem (faktura, kosztorys, termin).

const Mathx = preload("res://core/mathx.gd")
const TAX_RATE := 0.10
const DEFAULT := {"invoice": true, "quote": "fair", "rush": false}


static func needs_invoice(client: Dictionary) -> bool:
	return bool(client.get("expert", false)) or float(client.get("strict", 0.0)) >= 1.2


static func detect_chance(client: Dictionary) -> float:
	return clampf(0.1 + float(client.attention) * 0.35 + (0.3 if client.get("expert", false) else 0.0), 0.0, 0.8)


## Skutki ustaleń. rng: obiekt z next(); opts: {detectMult}.
static func evaluate(terms: Dictionary, client: Dictionary, rng, opts: Dictionary = {}) -> Dictionary:
	var t: Dictionary = DEFAULT.duplicate(true)
	t.merge(terms, true)
	var out := {"payMult": 1.0, "satDelta": 0, "deadlineFactor": 1, "taxRate": TAX_RATE, "taxRiskDelta": 0, "detected": false, "notes": [], "terms": t}
	var pm := 1.0
	if not t.invoice:
		pm *= 0.96
		out.taxRate = 0
		out.taxRiskDelta = 9
		if needs_invoice(client):
			out.satDelta -= 10
			out.notes.append(client.name + " kręci nosem: „Bez faktury? A potem co?”")
		else:
			out.notes.append("Bez faktury: taniej dla klienta, bez podatku dla ciebie. Do czasu kontroli.")
	if t.quote == "inflated":
		pm *= 1.2
		var dm := float(opts.get("detectMult", 0.0))
		if dm == 0.0:
			dm = 1.0
		if rng.next() < clampf(detect_chance(client) * dm, 0.0, 0.9):
			out.detected = true
			out.satDelta -= 25
			out.notes.append("🧐 " + client.name + " sprawdził ceny w internecie i zauważył zawyżenie. Awantura.")
		else:
			out.notes.append("Zawyżony kosztorys przeszedł bez problemu. Tym razem.")
	elif t.quote == "low":
		pm *= 0.85
		out.satDelta += 10
		out.notes.append("Niska cena zachwyciła klienta. Teraz trzeba z tego wyżyć.")
	if t.rush:
		out.deadlineFactor = 0.75
		pm *= 1.1
		out.notes.append("Termin „na wczoraj”: premia za pośpiech, mniej czasu na robotę.")
	out.payMult = float(Mathx.round_js(pm * 1000.0)) / 1000.0
	return out
