extends RefCounted
## Port osiedle.js: znajomi, plotki, rywal. Tabele z data/osiedle.json.

const Mathx = preload("res://core/mathx.gd")
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/osiedle.json"))
	return _data


static func fresh() -> Dictionary:
	return {"contacts": {}, "gossip": 50, "rival": {"name": "Bogdan-Bud", "power": 25, "grudge": 0}}


static func meet(os: Dictionary, id: String, money: float) -> Dictionary:
	var C: Dictionary = data().CONTACTS
	if not C.has(id):
		return {"ok": false, "reason": "Nie ma takiego znajomego."}
	var c: Dictionary = C[id]
	if os.contacts.has(id) and os.contacts[id]:
		return {"ok": false, "reason": "Już się znacie."}
	if money < float(c.meetCost):
		return {"ok": false, "reason": "Brakuje " + Mathx.num_str(float(c.meetCost) - money) + " zł na kawę i ciasto."}
	var o := os.duplicate(true)
	o.contacts[id] = {"trust": 20, "owes": 0}
	return {"ok": true, "os": o, "cost": c.meetCost}


static func use_favor(os: Dictionary, id: String) -> Dictionary:
	var C: Dictionary = data().CONTACTS
	if not C.has(id) or not os.contacts.has(id):
		return {"ok": false, "reason": "Nie znasz tej osoby."}
	var c: Dictionary = C[id]
	var k: Dictionary = os.contacts[id]
	if int(k.owes) >= 3:
		return {"ok": false, "reason": str(c.name) + " ma dość. Najpierw spłać dług wdzięczności."}
	var o := os.duplicate(true)
	o.contacts[id].owes = int(o.contacts[id].owes) + 1
	o.contacts[id].trust = clampf(float(k.trust) - 4.0, 0.0, 100.0)
	if c.favor == "gossip":
		o.gossip = clampf(float(o.gossip) + 8.0, 0.0, 100.0)
	return {"ok": true, "os": o, "effect": {"type": c.favor}}


static func repay_favor(os: Dictionary, id: String, money: float) -> Dictionary:
	if not os.contacts.has(id) or int(os.contacts[id].owes) <= 0:
		return {"ok": false, "reason": "Nie jesteś nic winien."}
	if money < 100.0:
		return {"ok": false, "reason": "Brakuje " + Mathx.num_str(100.0 - money) + " zł."}
	var k: Dictionary = os.contacts[id]
	var o := os.duplicate(true)
	o.contacts[id].owes = int(o.contacts[id].owes) - 1
	o.contacts[id].trust = clampf(float(k.trust) + 10.0, 0.0, 100.0)
	return {"ok": true, "os": o, "cost": 100}


static func owed_contact(os: Dictionary):
	for id in os.contacts.keys():
		if int(os.contacts[id].owes) >= 2:
			return id
	return null


static func update_gossip(os: Dictionary, ev: Dictionary) -> Dictionary:
	var o := os.duplicate(true)
	var g := 1.0 if ev.get("gossipy") == null else float(ev.gossipy)
	var d := (float(ev.stars) - 3.0) * g * 3.0 - (8.0 if ev.get("scandal", false) else 0.0)
	var gs := float(o.gossip)
	o.gossip = clampf(float(Mathx.round_js((gs + d + (50.0 - gs) * 0.04) * 10.0)) / 10.0, 0.0, 100.0)
	return o


static func gossip_mult(os: Dictionary) -> float:
	return float(Mathx.round_js((1.0 + (float(os.gossip) - 50.0) / 500.0) * 1000.0)) / 1000.0


static func strength(ctx: Dictionary) -> float:
	return float(ctx.rating) * 10.0 + float(ctx.tier) * 6.0


static func undercut(os: Dictionary, ctx: Dictionary) -> float:
	return clampf((float(os.rival.power) - strength(ctx)) / 150.0, 0.0, 0.15)


## ctx: {rating, tier, crew:[...]}. Zwraca {os, events}.
static func tick_rival(os: Dictionary, ctx: Dictionary, rng) -> Dictionary:
	var o := os.duplicate(true)
	var events: Array = []
	o.rival.power = float(o.rival.power) + 1.2 + float(o.rival.grudge) / 50.0
	for w in ctx.get("crew", []):
		var p := clampf((float(o.rival.power) - 40.0) / 100.0 * (0.6 - float(w.mood) / 100.0), 0.0, 0.5)
		if float(w.mood) < 45.0 and rng.next() < p:
			events.append({"type": "poach", "id": w.id})
			o.rival.power = float(o.rival.power) + 2.0
			break
	if float(o.rival.grudge) >= 30.0 and rng.next() < 0.25:
		events.append({"type": "sabotage", "cost": 150 + Mathx.round_js(rng.next() * 250.0)})
	o.rival.grudge = maxf(0.0, float(o.rival.grudge) - 3.0)
	return {"os": o, "events": events}
