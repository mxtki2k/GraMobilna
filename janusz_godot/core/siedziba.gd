extends RefCounted
## Port siedziba.js: lokale, remonty, majątek, ocena firmy, kradzieże. Tabele z data/siedziba.json.

const Mathx = preload("res://core/mathx.gd")
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/siedziba.json"))
	return _data


static func fresh() -> Dictionary:
	return {"tier": 0, "up": {"okna": 0, "drzwi": 0, "dach": 0, "ogrz": 0, "szyld": 0, "alarm": 0, "kamery": 0, "ochrona": 0}, "assets": {"bus": 0}}


static func clone(hq: Dictionary) -> Dictionary:
	return {"tier": hq.tier, "up": hq.up.duplicate(), "assets": hq.assets.duplicate()}


static func next_tier(hq: Dictionary):
	var T: Array = data().TIERS
	var i := int(hq.tier) + 1
	return T[i] if i < T.size() else null


static func next_level(group: String, key: String, hq: Dictionary):
	var cur := int(hq.up[key]) if group == "up" else int(hq.assets[key])
	var def: Dictionary = (data().UPGRADES if group == "up" else data().ASSETS)[key]
	if cur < def.levels.size():
		var d: Dictionary = {"level": cur + 1, "key": key, "group": group}
		d.merge(def.levels[cur], true)
		return d
	return null


static func buy_tier(hq: Dictionary, money: float) -> Dictionary:
	var nt = next_tier(hq)
	if nt == null:
		return {"ok": false, "reason": "To już najlepsza siedziba."}
	if money < float(nt.cost):
		return {"ok": false, "reason": "Brakuje " + Mathx.num_str(float(nt.cost) - money) + " zł."}
	var h := clone(hq)
	h.tier = int(h.tier) + 1
	for k in h.up.keys():
		h.up[k] = 0
	return {"ok": true, "hq": h, "cost": nt.cost}


static func buy(hq: Dictionary, group: String, key: String, money: float) -> Dictionary:
	var nl = next_level(group, key, hq)
	if nl == null:
		return {"ok": false, "reason": "Maksymalny poziom."}
	if money < float(nl.cost):
		return {"ok": false, "reason": "Brakuje " + Mathx.num_str(float(nl.cost) - money) + " zł."}
	var h := clone(hq)
	if group == "up":
		h.up[key] = int(h.up[key]) + 1
	else:
		h.assets[key] = int(h.assets[key]) + 1
	return {"ok": true, "hq": h, "cost": nl.cost}


static func _n(v) -> float:
	return 0.0 if v == null else float(v)


static func effects(hq: Dictionary) -> Dictionary:
	var t: Dictionary = data().TIERS[int(hq.tier)]
	var trust_b := 0.0
	var comfort := 0.0
	var sec := 0.0
	var demand := 0.0
	var upk := 0.0
	var recover := 0.0
	var U: Dictionary = data().UPGRADES
	for k in U.keys():
		for i in int(hq.up.get(k, 0)):
			var l: Dictionary = U[k].levels[i]
			trust_b += _n(l.get("trust"))
			comfort += _n(l.get("comfort"))
			sec += _n(l.get("sec"))
			demand += _n(l.get("demand"))
			upk += _n(l.get("upkeep"))
			recover = maxf(recover, _n(l.get("recover")))
	var trust_a := 0.0
	var acc_mult := 1.0
	var v_up := 0.0
	var B: Array = data().ASSETS.bus.levels
	for i in int(hq.assets.bus):
		var l: Dictionary = B[i]
		acc_mult = float(l.accMult)
		v_up = float(l.upkeep)
		trust_a += _n(l.get("trust"))
	return {"tier": t, "trustBuilding": float(t.base) + float(t.mult) * trust_b, "trustAssets": trust_a,
		"comfort": Mathx.round_js(float(t.mult) * comfort), "security": clampf(sec, 0.0, 95.0), "demand": demand, "recover": recover,
		"accMult": acc_mult, "upkeep": float(t.upkeep) + v_up + upk}


static func rating(hq: Dictionary, hist: Array, ratings: Array, open_claims: float, tool_score: float) -> Dictionary:
	var e := effects(hq)
	var siedziba := 1.0 - exp(-float(e.trustBuilding) / 70.0)
	var sprzet := clampf(0.5 * float(hq.assets.get("bus", 0)) / 3.0 + 0.5 * clampf(tool_score, 0.0, 1.0), 0.0, 1.0)
	var rr: Array = ratings.slice(maxi(0, ratings.size() - 10))
	var opinie := 0.5
	if rr.size() > 0:
		var s := 0.0
		for x in rr:
			s += float(x)
		opinie = s / rr.size() / 5.0
	var hh: Array = hist.slice(maxi(0, hist.size() - 8))
	var base := 0.5
	if hh.size() > 0:
		var s2 := 0.0
		for x in hh:
			s2 += float(x.index)
		base = 1.0 - s2 / hh.size() / 100.0
	var rzetelnosc := clampf(base - 0.05 * open_claims, 0.0, 1.0)
	var score := 0.30 * siedziba + 0.15 * sprzet + 0.30 * opinie + 0.25 * rzetelnosc
	var stars := float(Mathx.round_js((1.0 + 4.0 * score) * 100.0)) / 100.0
	return {"stars": stars, "parts": {"siedziba": siedziba, "sprzet": sprzet, "opinie": opinie, "rzetelnosc": rzetelnosc}, "payMult": payout_mult(stars, float(e.demand)),
		"satBonus": Mathx.round_js((stars - 1.0) / 4.0 * 8.0), "effects": e}


static func payout_mult(stars: float, demand: float = 0.0) -> float:
	return float(Mathx.round_js(clampf(1.0 + (stars - 2.5) * 0.08, 0.85, 1.25) * (1.0 + demand / 100.0) * 1000.0)) / 1000.0


static func loot_value(hq: Dictionary) -> float:
	var v := 0.0
	var B: Array = data().ASSETS.bus.levels
	for i in int(hq.assets.bus):
		v += float(B[i].cost)
	return v


static func attractiveness(hq: Dictionary, extra: float = 0.0) -> float:
	return clampf(0.5 + (loot_value(hq) + extra) / 8000.0, 0.5, 2.5)


static func theft_chance(hq: Dictionary, extra: float = 0.0) -> float:
	return 0.08 * attractiveness(hq, extra) * (1.0 - float(effects(hq).security) / 100.0)


static func resolve_theft(hq: Dictionary, rng, extra: float = 0.0):
	if rng.next() >= theft_chance(hq, extra):
		return null
	var e := effects(hq)
	var loot := loot_value(hq) + extra
	var loss := Mathx.round_js(maxf(40.0, minf(1500.0, 60.0 + loot * (0.04 + rng.next() * 0.08))))
	var r2: float = rng.next()
	var recovered := Mathx.round_js(float(loss) * float(e.recover) * (1.0 if r2 < 0.7 else 0.0))
	var nxt := clone(hq)
	var item_stolen := false
	if extra > 0.0:
		item_stolen = rng.next() < (1.0 - float(e.security) / 100.0) * 0.4
	return {"loss": loss, "recovered": recovered, "net": loss - recovered, "itemStolen": item_stolen, "hq": nxt, "cameras": float(e.recover) > 0.0}
