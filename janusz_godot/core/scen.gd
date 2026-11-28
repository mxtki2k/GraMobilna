extends RefCounted
## Scenariusz parytetu „kontrakt do końca”: przyjęcie kontraktu, wszystkie etapy (ocena fuszerką), odbiór końcowy
## i księgowanie. Ta sama skryptowana rozgrywka działa w JS (tools/golden.js) i tutaj; wynik musi być identyczny.

const Mathx = preload("res://core/mathx.gd")
const Rng = preload("res://core/rng.gd")
const Czas = preload("res://core/czas.gd")
const Ksiega = preload("res://core/ksiega.gd")
const Kontrakty = preload("res://core/kontrakty.gd")
const Fuszerka = preload("res://core/fuszerka.gd")
const Roboty = preload("res://core/roboty.gd")


static func kontrakt_do_konca(seed_value: int, cid: String) -> Dictionary:
	var rng = Rng.new(seed_value)
	var jobs := Roboty.jobs()
	var clients := Roboty.clients()
	var state := Kontrakty.fresh()
	var clock := float(Czas.start_clock())
	var money := 1000.0
	var ledger := Ksiega.fresh()
	var key: String = Czas.date_of(clock).monthKey
	var acc := Kontrakty.accept(state, cid, clock, jobs, {}, 1)
	state = acc.state
	money += float(acc.deposit)
	ledger = Ksiega.book(ledger, key, "zlecenia", float(acc.deposit))
	var log: Array = []
	var stages: int = Kontrakty.contracts()[cid].stages.size()
	while state.active != null and int(state.active.stage) < stages:
		var lv := Kontrakty.stage_level(state, clock)
		clock = float(lv.startAt)
		var job: Dictionary = jobs[lv.job]
		var picks: Array = []
		for s in job.steps:
			var x: float = rng.next()
			var a: float = rng.next()
			picks.append({"stepId": s.id, "optionId": "dobrze" if x < 0.55 else ("skrot" if x < 0.85 else "fusz"), "accuracy": float(Mathx.round_js(a * 1000.0)) / 1000.0})
		var j: Dictionary = job.duplicate(true)
		j["base"] = Mathx.round_js(float(job.base) * float(lv.mult))
		var r := Fuszerka.evaluate(j, picks, clients[lv.client], {"payMult": lv.priceMult})
		clock += Czas.minutes(float(r.time), lv.slot == "noc")
		money += float(r.payout) - float(r.cost)
		ledger = Ksiega.book(ledger, key, "zlecenia", float(r.payout))
		ledger = Ksiega.book(ledger, key, "materialy", -float(r.cost))
		var rs := Kontrakty.record_stage(state, r, float(r.payout))
		state = rs.state
		log.append({"level": lv, "stars": r.stars, "index": r.index, "payout": r.payout, "cost": r.cost, "hidden": rs.result.hidden.size(), "last": rs.last})
	clock += 1440.0 * 2.0
	var cl: Dictionary = clients[Kontrakty.contracts()[cid].client]
	var f := Kontrakty.final(state, clock, cl, rng)
	state = f.state
	money += float(f.net) + float(f.wadiumBack)
	ledger = Ksiega.book(ledger, key, "zdarzenia", float(f.bonus))
	ledger = Ksiega.book(ledger, key, "reklamacje", -float(f.rework))
	ledger = Ksiega.book(ledger, key, "kary", -(float(f.latePenalty) + float(f.auditPenalty)))
	var final_info := {}
	for k in f.keys():
		if k != "state":
			final_info[k] = f[k]
	return {"log": log, "final": final_info, "money": money, "month": Ksiega.summary(ledger, key, 0.0), "clock": clock, "done": state.done, "active": state.active}
