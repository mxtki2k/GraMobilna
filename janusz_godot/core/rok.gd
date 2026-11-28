extends RefCounted
## Port rok.js: podsumowanie roku, ranking osiedla, nagrody, prestiż i perki.

const Mathx = preload("res://core/mathx.gd")
const Ksiega = preload("res://core/ksiega.gd")
const PERKS := {
	"kapital": {"name": "Kapitał startowy", "desc": "+1000 zł na starcie każdej nowej gry", "max": 3, "cost": [5, 10, 15]},
	"renoma": {"name": "Renoma", "desc": "+2% do wszystkich wypłat (też w tej grze)", "max": 5, "cost": [8, 10, 12, 14, 16]},
	"znajomosci": {"name": "Znajomości", "desc": "+10 zaufania u każdego klienta na starcie", "max": 3, "cost": [6, 9, 12]},
	"kursy": {"name": "Szkoła życia", "desc": "Start z kursami: 1 hydraulik, 2 + wykończeniówka, 3 + stolarz", "max": 3, "cost": [10, 14, 18]},
}
const KURSY := ["hydr", "wyk", "stol"]
const FIRMS := [{"name": "Bogdan-Bud", "k": 1.0}, {"name": "Remonty Express", "k": 0.8}, {"name": "Mistrz-Hurt", "k": 0.6}, {"name": "Złote Rączki Sp. z o.o.", "k": 0.45}]


static func fresh_meta() -> Dictionary:
	return {"points": 0, "spent": 0, "perks": {"kapital": 0, "renoma": 0, "znajomosci": 0, "kursy": 0}, "games": 1, "years": []}


## Koszt następnego poziomu perka albo null, gdy maksimum.
static func perk_cost(meta: Dictionary, id: String):
	var p: Dictionary = PERKS[id]
	var lv := int(meta.perks.get(id, 0))
	return null if lv >= int(p.max) else p.cost[lv]


static func buy(meta: Dictionary, id: String) -> Dictionary:
	if not PERKS.has(id):
		return {"ok": false, "reason": "Nie ma takiego perka."}
	var c = perk_cost(meta, id)
	if c == null:
		return {"ok": false, "reason": "Maksymalny poziom."}
	if float(meta.points) < float(c):
		return {"ok": false, "reason": "Brakuje punktów prestiżu (" + str(c) + ")."}
	var nm := meta.duplicate(true)
	nm["points"] = meta.points - c
	nm["spent"] = meta.spent + c
	nm.perks[id] = int(meta.perks.get(id, 0)) + 1
	return {"ok": true, "cost": c, "meta": nm}


static func bonuses(meta: Dictionary) -> Dictionary:
	var p: Dictionary = meta.perks
	return {"startCash": 1000 * int(p.get("kapital", 0)), "payMult": 1.0 + 0.02 * int(p.get("renoma", 0)), "trust": 10 * int(p.get("znajomosci", 0)), "certs": KURSY.slice(0, int(p.get("kursy", 0)))}


static func summary(ledger: Dictionary, year: String) -> Dictionary:
	var months: Array = []
	for k in Ksiega.keys(ledger):
		if k.begins_with(year + "-"):
			months.append(Ksiega.summary(ledger, k, 0.0))
	var jobs := 0.0
	var hours := 0.0
	var net := 0.0
	var income := 0.0
	var costs := 0.0
	var plus := 0.0
	var invest := 0.0
	for m in months:
		jobs += float(m.jobs)
		hours += float(m.hours)
		net += float(m.net)
		income += float(m.income)
		costs += float(m.costs)
		plus += float(m.plus)
		invest += float(m.invest)
	var best = null
	var worst = null
	for m in months:  # sort stabilny w JS: przy remisie wygrywa pierwszy
		if best == null or float(m.plus) > float(best.plus):
			best = m
		if worst == null or float(m.plus) < float(worst.plus):
			worst = m
	return {"year": year, "months": months.size(), "income": Mathx.round_js(income), "costs": Mathx.round_js(costs), "plus": Mathx.round_js(plus), "invest": Mathx.round_js(invest),
		"jobs": jobs, "hours": float(Mathx.round_js(hours * 10.0)) / 10.0, "perHour": Mathx.round_js(net / hours) if hours > 0.0 else 0,
		"best": {"key": best.key, "plus": Mathx.round_js(float(best.plus))} if best != null else null, "worst": {"key": worst.key, "plus": Mathx.round_js(float(worst.plus))} if worst != null else null}


## Ranking: rows posortowane malejąco po zysku (przy remisie zachowana kolejność wstawiania), rank 1-based.
static func ranking(sum: Dictionary, rival_power: float, seed_value: int) -> Dictionary:
	var s: int = (seed_value if seed_value != 0 else 1) & 0xFFFFFFFF
	var scale := maxf(2000.0, 12000.0 * (0.6 + rival_power / 80.0))
	var rows: Array = []
	for f in FIRMS:
		s = (s * 1664525 + 1013904223) % 4294967296
		var r := float(s) / 4294967296.0
		rows.append({"name": f.name, "plus": Mathx.round_js(scale * float(f.k) * (0.7 + r * 0.6)), "you": false})
	rows.append({"name": "Ty (Janusz Biznesu)", "plus": sum.plus, "you": true})
	# sortowanie stabilne (wstawianie), jak Array.prototype.sort w JS
	for i in range(1, rows.size()):
		var x = rows[i]
		var j := i - 1
		while j >= 0 and float(rows[j].plus) < float(x.plus):
			rows[j + 1] = rows[j]
			j -= 1
		rows[j + 1] = x
	var rank := 0
	for i in rows.size():
		if rows[i].you:
			rank = i + 1
			break
	return {"rows": rows, "rank": rank}


static func awards(sum: Dictionary, stats: Dictionary) -> Array:
	var out: Array = []
	var avg_stars := float(stats.get("avgStars", 0))
	var jobs := float(sum.jobs)
	var avg_index = stats.get("avgIndex")
	if avg_stars >= 4.0 and jobs >= 20.0:
		out.append({"id": "fachowiec", "name": "Fachowiec roku", "text": "Średnia ocena co najmniej 4 ★."})
	if jobs >= 150.0:
		out.append({"id": "rączka", "name": "Złota Rączka", "text": "Ponad 150 zleceń w roku."})
	if avg_index != null and float(avg_index) >= 55.0 and jobs >= 20.0:
		out.append({"id": "krol", "name": "Król Fuszerki", "text": "Fuszerometr średnio ponad 55%. To nie jest komplement.", "joke": true})
	if stats.get("claimsOpen") != null and float(stats.claimsOpen) == 0.0 and jobs >= 30.0:
		out.append({"id": "uczciwy", "name": "Uczciwy Rzemieślnik", "text": "Zero otwartych reklamacji."})
	if float(stats.get("tendersWon", 0)) >= 1.0:
		out.append({"id": "urzednik", "name": "Ulubieniec urzędów", "text": "Wygrany przetarg publiczny."})
	if float(sum.perHour) >= 150.0:
		out.append({"id": "zlotowka", "name": "Złota godzina", "text": "Ponad 150 zł/h po kosztach."})
	return out


static func prestige(sum: Dictionary, stats: Dictionary, aw: Array, rank: int) -> int:
	var non_joke := 0
	for a in aw:
		if not a.get("joke", false):
			non_joke += 1
	var pts := int(floor(maxf(0.0, float(sum.plus)) / 1500.0)) + maxi(0, Mathx.round_js((float(stats.get("avgStars", 0)) - 2.0) * 3.0)) + 2 * non_joke + clampi(5 - rank, 0, 4) + int(stats.get("contractsDone", 0)) + 2 * int(stats.get("tendersWon", 0))
	return maxi(0, pts)
