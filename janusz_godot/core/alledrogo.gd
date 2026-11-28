extends RefCounted
## Port alledrogo.js: rynek narzędzi (oferty, licytacje, zamówienia, zużycie, serwis, spory). Tabele z data/alledrogo.json.

const Mathx = preload("res://core/mathx.gd")
const Rng = preload("res://core/rng.gd")
const TIER_PRICE := [0.6, 1.0, 1.8]
const TIER_MULT := [0.7, 1.0, 1.25]
const TIER_WEAR := [8.0, 6.0, 4.0]
static var _data: Dictionary = {}
static var _seq: int = 100000


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/alledrogo.json"))
	return _data


static func _n(v, d: float = 0.0) -> float:
	return d if v == null else float(v)


static func _pick(a: Array, rng):
	return a[int(floor(rng.next() * a.size()))]


static func _between(lo: float, hi: float, rng) -> int:
	return Mathx.round_js(lo + (hi - lo) * rng.next())


static func _cls_index(id: String) -> int:
	var C: Array = data().CLASSES
	for i in C.size():
		if C[i].id == id:
			return i
	return -1


static func new_price(type: String, tier: int) -> int:
	return Mathx.round_js(float(data().TYPES[type].base) * TIER_PRICE[tier - 1])


static func class_for_cond(cond: float, broken: bool) -> String:
	if broken or cond < 25.0:
		return "na_czesci"
	if cond >= 90.0:
		return "jak_nowe"
	if cond >= 55.0:
		return "uzywane"
	return "po_przejsciach"


static func gen_listings(seed_value: int, count: int, start_id: int = 0) -> Array:
	var s0: int = seed_value & 0xFFFFFFFF
	var rng = Rng.new(s0 if s0 != 0 else 1)
	var D := data()
	var types: Dictionary = D.TYPES
	var type_keys: Array = types.keys()
	var sellers: Array = D.SELLERS
	var C: Array = D.CLASSES
	var out: Array = []
	for i in count:
		var type: String = _pick(type_keys, rng)
		var tier := 1 if rng.next() < 0.3 else (2 if rng.next() < 0.6 else 3)
		var seller: Dictionary = _pick(sellers, rng)
		var h := float(seller.honesty)
		var shop: bool = seller.kind == "sklep"
		var real := 0
		if not shop:
			var r: float = rng.next()
			real = 0 if r < 0.05 else (1 if r < 0.25 else (2 if r < 0.65 else (3 if r < 0.9 else 4)))
		var claimed := real
		if not shop and rng.next() < (1.0 - h):
			claimed = maxi(0, real - (1 if rng.next() < 0.5 else 2))
		var cc: Dictionary = C[real]
		var cond := _between(float(cc.cond[0]), float(cc.cond[1]), rng)
		var life := _between(float(cc.life[0]), float(cc.life[1]), rng)
		var hidden := false
		if not shop and real >= 2:
			hidden = rng.next() < clampf((1.0 - h) * 0.6 + 0.12, 0.0, 0.8)
		var fake := false
		if not shop:
			fake = rng.next() < (1.0 - h) * 0.25
		var lying := claimed != real
		var jitter: float = (0.72 + rng.next() * 0.2) if lying else (0.9 + rng.next() * 0.25)
		var price := maxi(10, Mathx.round_js(float(types[type].base) * TIER_PRICE[tier - 1] * float(C[claimed].price) * jitter))
		var stars := float(Mathx.round_js(clampf(3.6 + 1.2 * h + (rng.next() - 0.5) * 0.5, 1.0, 5.0) * 10.0)) / 10.0
		var brand: String = _pick(types[type].brands, rng)
		var reviews := _between(8.0, 900.0, rng)
		var shipping := 15 if shop else _between(12.0, 25.0, rng)
		var eta := _between(1.0, 3.0, rng)
		var mode := "buynow"
		if not shop:
			mode = "auction" if rng.next() < 0.3 else "buynow"
		var desc: String = _pick(D.DESC[C[claimed].id], rng)
		out.append({"id": start_id + i + 1, "type": type, "tier": tier, "brand": brand, "seller": {"id": seller.id, "name": seller.name, "kind": seller.kind, "stars": stars, "reviews": reviews},
			"claimed": C[claimed].id, "price": price, "shipping": shipping, "eta": eta, "mode": mode, "desc": desc, "asked": false,
			"truth": {"real": C[real].id, "cond": cond, "life": life, "hidden": hidden, "fake": fake, "honesty": h}})
	return out


static func refresh(market, day: float, force: bool = false) -> Dictionary:
	if not force and market != null and market.get("listings") != null and market.listings.size() >= 3 and day - float(market.day) < 3.0:
		return market
	var nxt := int(_n(market.get("nextId"))) if market != null else 0
	return {"day": day, "listings": gen_listings(int(day) * 7919 + 13, 8, nxt), "nextId": nxt + 8}


static func remove_listing(market: Dictionary, id: int) -> Dictionary:
	var n: Dictionary = market.duplicate(true)
	var kept: Array = []
	for l in n.listings:
		if int(l.id) != id:
			kept.append(l)
	n["listings"] = kept
	return n


static func ask(listing: Dictionary, rng) -> Dictionary:
	var t: Dictionary = listing.truth
	var honest: bool = rng.next() < float(t.honesty)
	var text := ""
	if honest:
		if t.hidden:
			text = "Szczerze? Czasem się zawiesza i nie wiem czemu."
		elif _cls_index(t.real) >= 3:
			text = "Ma swoje lata i ślady. Działa, ale nie obiecuję cudów."
		elif t.fake:
			text = "To raczej tańszy zamiennik, nie oryginał."
		else:
			text = "Działa dobrze, używałem go bez problemów."
	else:
		text = "Wszystko działa, proszę kupować, nie pytać." if rng.next() < 0.5 else "Pewnie, że w idealnym stanie. Kto by sprzedawał coś zepsutego?"
	var l: Dictionary = listing.duplicate(true)
	l["asked"] = true
	return {"text": text, "truthful": honest, "listing": l}


static func make_order(listing: Dictionary, paid: float) -> Dictionary:
	var t: Dictionary = listing.truth
	return {"id": listing.id, "listingId": listing.id, "type": listing.type, "tier": listing.tier, "brand": listing.brand, "claimed": listing.claimed, "sellerName": listing.seller.name, "sellerKind": listing.seller.kind,
		"sellerHonesty": t.honesty, "real": t.real, "cond": t.cond, "life": t.life, "hidden": t.hidden, "fake": t.fake, "paid": paid, "eta": listing.eta, "status": "wysłane"}


static func buy_now(listing: Dictionary, money: float) -> Dictionary:
	var cost := float(listing.price) + float(listing.shipping)
	if listing.mode != "buynow":
		return {"ok": false, "reason": "To licytacja."}
	if money < cost:
		return {"ok": false, "reason": "Brakuje " + Mathx.num_str(cost - money) + " zł."}
	return {"ok": true, "order": make_order(listing, cost), "cost": cost}


static func bid(listing: Dictionary, max_bid: float, money: float, rng) -> Dictionary:
	if listing.mode != "auction":
		return {"ok": false, "reason": "To nie licytacja."}
	var comp: float = float(listing.price) * (0.7 + rng.next() * 0.5)
	if max_bid < comp:
		return {"ok": true, "won": false, "text": "Ktoś przebił cię w ostatniej sekundzie."}
	var pay := minf(max_bid, float(Mathx.round_js(comp * 1.03) + 1))
	var cost := pay + float(listing.shipping)
	if money < cost:
		return {"ok": false, "reason": "Wygrywasz, ale brakuje " + Mathx.num_str(cost - money) + " zł."}
	return {"ok": true, "won": true, "order": make_order(listing, cost), "cost": cost, "price": pay}


static func tick_orders(orders: Array, rng) -> Dictionary:
	var pending: Array = []
	var arrived: Array = []
	var events: Array = []
	for o in orders:
		var n: Dictionary = o.duplicate(true)
		n["eta"] = float(o.eta) - 1.0
		if float(n.eta) > 0.0:
			pending.append(n)
			continue
		if rng.next() < 0.03:
			events.append({"type": "lost", "order": n, "text": "📦 Paczka z „" + str(n.brand) + "” zaginęła u kuriera. Można odzyskać pieniądze."})
			arrived.append({"lost": true, "order": n})
			continue
		var cond := float(n.cond)
		if rng.next() < 0.08:
			cond = maxf(0.0, cond - 20.0)
			events.append({"type": "damaged", "order": n, "text": "📦 Paczka z „" + str(n.brand) + "” przyszła pognieciona. Kurier „tylko rzucił”."})
		arrived.append({"lost": false, "item": to_item(n, cond)})
	return {"orders": pending, "arrived": arrived, "events": events}


static func to_item(o: Dictionary, cond: float) -> Dictionary:
	return {"id": o.id, "type": o.type, "tier": o.tier, "brand": o.brand, "claimed": o.claimed, "cond": cond, "life": o.life, "hidden": o.hidden, "fake": o.fake, "paid": o.paid, "source": o.sellerKind, "sellerName": o.sellerName,
		"sellerHonesty": o.sellerHonesty, "uses": 0, "status": "sprawny", "unboxed": false, "protectUses": 3 if o.sellerKind == "sklep" else 1}


static func unbox(item: Dictionary) -> Dictionary:
	var cls := class_for_cond(float(item.cond), false)
	var diff := _cls_index(cls) - _cls_index(item.claimed)
	var text := "Wygląda tak, jak w opisie." if diff <= 0 else ("Trochę gorzej niż w opisie." if diff == 1 else "Wygląda dużo gorzej, niż obiecywano w ogłoszeniu.")
	var n: Dictionary = item.duplicate(true)
	n["unboxed"] = true
	return {"item": n, "text": text + " Stan: " + str(Mathx.round_js(float(item.cond))) + "%."}


static func eff_tier(item: Dictionary) -> int:
	return maxi(1, int(item.tier) - 1) if item.fake else int(item.tier)


static func bonus(item: Dictionary) -> Dictionary:
	if item.status != "sprawny":
		return {"acc": 0.0, "time": 0.0, "hazardMult": 1}
	var T: Dictionary = data().TYPES[item.type]
	var f: float = TIER_MULT[eff_tier(item) - 1] * (0.5 + 0.5 * clampf(float(item.cond), 0.0, 100.0) / 100.0)
	var hm := _n(T.get("hazardMult"))
	return {"acc": float(T.acc) * f, "time": float(T.time) * f, "hazardMult": hm if hm != 0.0 else 1.0}


static func for_job(inv: Array, job_id: String) -> Array:
	var best := {}
	var T: Dictionary = data().TYPES
	for it in inv:
		if it.status != "sprawny" or not (job_id in T[it.type].jobs):
			continue
		var v := float(bonus(it).acc)
		if not best.has(it.type) or v > float(bonus(best[it.type]).acc):
			best[it.type] = it
	return best.values()


static func total_bonus(items: Array) -> Dictionary:
	var acc := 0.0
	var time := 0.0
	var hm := 1.0
	for it in items:
		var b := bonus(it)
		acc += float(b.acc)
		time += float(b.time)
		hm *= float(b.hazardMult)
	return {"acc": minf(0.2, acc), "time": minf(0.15, time), "hazardMult": hm}


static func fail_chance(item: Dictionary) -> float:
	var p := 0.5 if (item.hidden and int(item.uses) == 0) else 0.0
	var life := float(item.life)
	p += 0.35 if life <= 2.0 else (0.12 if life <= 4.0 else 0.01)
	if float(item.cond) < 30.0:
		p += 0.1
	return clampf(p, 0.0, 0.95)


static func break_item(item: Dictionary) -> Dictionary:
	var n: Dictionary = item.duplicate(true)
	n["status"] = "zepsute"
	return n


static func wear(item: Dictionary) -> Dictionary:
	var n: Dictionary = item.duplicate(true)
	n["cond"] = clampf(float(item.cond) - TIER_WEAR[eff_tier(item) - 1], 0.0, 100.0)
	n["life"] = float(item.life) - 1.0
	n["uses"] = int(item.uses) + 1
	if n.status == "sprawny" and (float(n.cond) <= 0.0 or float(n.life) <= 0.0):
		n["status"] = "zepsute"
	return n


static func dispute(item: Dictionary, rng) -> Dictionary:
	if item.status != "zepsute":
		return {"ok": false, "reason": "Przedmiot działa, więc spór byłby bezpodstawny."}
	if float(item.uses) > float(item.protectUses):
		return {"ok": false, "reason": "Ochrona kupującego już minęła."}
	var shop: bool = item.source == "sklep"
	var chance := 0.85 if shop else clampf(0.15 + 0.5 * float(item.sellerHonesty), 0.0, 0.7)
	if rng.next() < chance:
		var refund := Mathx.round_js(float(item.paid) * (0.85 if shop else 0.6))
		return {"ok": true, "success": true, "refund": refund, "text": str(item.sellerName) + " przyznaje rację i oddaje " + str(refund) + " zł."}
	return {"ok": true, "success": false, "refund": 0, "text": str(item.sellerName) + " odrzuca reklamację: „Kupujesz na własne ryzyko.”"}


static func refund_lost(order: Dictionary) -> Dictionary:
	return {"ok": true, "refund": Mathx.round_js(float(order.paid) * 0.9)}


static func value(item: Dictionary) -> int:
	var cls := class_for_cond(float(item.cond), item.status != "sprawny")
	return Mathx.round_js(float(data().TYPES[item.type].base) * TIER_PRICE[int(item.tier) - 1] * float(data().CLASSES[_cls_index(cls)].price))


static func inventory_value(inv: Array) -> int:
	var s := 0
	for i in inv:
		s += value(i)
	return s


static func sell(item: Dictionary, mode: String, rng) -> Dictionary:
	var base := value(item)
	var defective: bool = item.status != "sprawny" or item.hidden or float(item.cond) < 55.0
	if mode == "honest":
		return {"price": Mathx.round_js(base * 0.85), "complaint": false, "gossip": 0, "text": "Sprzedane zgodnie z opisem. Kupiec zadowolony."}
	var price := Mathx.round_js(base * 1.25)
	if defective and rng.next() < 0.6:
		return {"price": Mathx.round_js(price * 0.3), "complaint": true, "gossip": -8, "text": "Kupiec wrócił z awanturą i odzyskał większość pieniędzy. Na osiedlu już wiedzą."}
	return {"price": price, "complaint": false, "gossip": 0, "text": "Kupiec nie zauważył. Tym razem."}


static func make_item(o: Dictionary = {}) -> Dictionary:
	_seq += 1
	var base := {"id": _seq, "type": "zestaw", "tier": 2, "brand": "Walizka majstra", "claimed": "uzywane", "cond": 80, "life": 25, "hidden": false, "fake": false, "paid": 0, "source": "start",
		"sellerName": "własne", "sellerHonesty": 1, "uses": 0, "status": "sprawny", "unboxed": true, "protectUses": 0}
	base.merge(o, true)
	return base


static func starter_kit() -> Dictionary:
	return make_item({"type": "zestaw", "tier": 1, "brand": "Zestaw z supermarketu", "claimed": "uzywane", "cond": 55, "life": 12, "source": "start", "sellerName": "supermarket"})


static func coverage(inv: Array) -> Dictionary:
	var out := {}
	for j in data().ALL_JOBS:
		out[j] = total_bonus(for_job(inv, j))
	return out


static func tool_score(inv: Array) -> float:
	var c := coverage(inv)
	var s := 0.0
	for j in data().ALL_JOBS:
		s += float(c[j].acc) / 0.2
	return clampf(s / data().ALL_JOBS.size(), 0.0, 1.0)


static func repair_cost(item: Dictionary) -> int:
	var T: Dictionary = data().TYPES[item.type]
	if item.status != "sprawny":
		return maxi(30, Mathx.round_js(float(T.base) * TIER_PRICE[int(item.tier) - 1] * 0.5))
	return Mathx.round_js((100.0 - float(item.cond)) * (0.4 + 0.3 * float(item.tier)))


static func repair(item: Dictionary, money: float, rng) -> Dictionary:
	var broken: bool = item.status != "sprawny"
	if not broken and float(item.cond) >= 100.0:
		return {"ok": false, "reason": "Narzędzie jest w pełni sprawne."}
	var cost := repair_cost(item)
	if money < cost:
		return {"ok": false, "reason": "Brakuje " + Mathx.num_str(cost - money) + " zł."}
	if not broken:
		var n: Dictionary = item.duplicate(true)
		n["cond"] = 100
		return {"ok": true, "success": true, "cost": cost, "item": n, "text": "Serwis: " + str(item.brand) + " wrócił do pełnego stanu."}
	if rng.next() < 0.6:
		var n2: Dictionary = item.duplicate(true)
		n2["status"] = "sprawny"
		n2["cond"] = maxf(float(item.cond), 70.0)
		n2["life"] = float(item.life) + 3.0
		n2["hidden"] = false
		return {"ok": true, "success": true, "cost": cost, "item": n2, "text": "Udało się naprawić „" + str(item.brand) + "”. Ukryta wada też zniknęła."}
	return {"ok": true, "success": false, "cost": cost, "item": item, "text": "Serwisant rozłożył ręce: „" + str(item.brand) + "” nie nadaje się do naprawy. Pieniądze przepadły."}


## Do testów: ustawia licznik id przedmiotów (jak setSeq w JS).
static func set_seq(n: int) -> void:
	_seq = n
