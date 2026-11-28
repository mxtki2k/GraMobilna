extends RefCounted
## Skryptowane scenariusze silnika (parytet z JS): ten sam skrypt komend uruchamiany w silnik.js i silnik.gd,
## po komendach z snap=true porównywany jest cały stan gry. Opis komend: tools/golden.js (sekcja silnik).

const Silnik = preload("res://engine/silnik.gd")
const Rng = preload("res://core/rng.gd")
const Alledrogo = preload("res://core/alledrogo.gd")
const Czas = preload("res://core/czas.gd")
const Umowa = preload("res://core/umowa.gd")
const Kontrakty = preload("res://core/kontrakty.gd")
const Ekipa = preload("res://core/ekipa.gd")
const Roboty = preload("res://core/roboty.gd")


static func _set_path(d: Dictionary, path: String, v) -> void:
	var parts := path.split(".")
	var cur = d
	for i in parts.size() - 1:
		cur = cur[int(parts[i])] if cur is Array else cur[parts[i]]
	var last: String = parts[parts.size() - 1]
	if cur is Array:
		cur[int(last)] = v
	else:
		cur[last] = v


static func _play_job(e, level, call, mode: String, helper_idx: int) -> Dictionary:
	var cur: Dictionary = e.new_job(int(level) if level != null else -1, call)
	cur.umowa = Umowa.evaluate(cur.terms, cur.client, e.rnd)
	cur.deadline = Mathx_round(float(cur.job.deadline) * float(cur.umowa.deadlineFactor))
	if helper_idx >= 0 and e.st.crew.size() > helper_idx:
		cur.helper = e.st.crew[helper_idx]
		cur.helperOn = true
		cur.helperPaid = 50
	var guard := 0
	var res := {}
	while guard < 30:
		guard += 1
		var step: Dictionary = cur.job.steps[int(cur.step)]
		var want: String = mode
		if mode == "cycle":
			want = ["dobrze", "skrot", "fusz"][int(cur.step) % 3]
		var opt: Dictionary = step.options[0]
		for o in step.options:
			if o.id == want:
				opt = o
				break
		res = e.apply_option(cur, opt, 0.6)
		if res.has("done"):
			break
	var out: Dictionary = e.settle_job(cur)
	return {"stars": out.r.stars, "index": out.r.index, "payout": out.r.payout, "cost": out.r.cost, "net": out.eco.net, "minutes": out.minutes, "saved": out.saved.minutes, "notes": cur.notes, "night": cur.night}


static func Mathx_round(x: float) -> int:
	return int(floor(x + 0.5))


static func _prompt_view(e) -> Variant:
	if e.pending == null:
		return null
	var p: Dictionary = e.pending.prompt
	var ids: Array = []
	for c in p.choices:
		ids.append(str(c.id))
	return {"kind": p.get("kind"), "title": p.title, "text": p.text, "choices": ids}


## Odpowiednik nextEvent z widoku: odpowiada pierwszą opcją na każde okno i uruchamia kolejne sprawdzenia.
static func _drain(e) -> Dictionary:
	var steps: Array = []
	for _i in 24:
		if e.pending != null:
			var cv = _prompt_view(e)
			steps.append("answer:" + str(cv.kind))
			e.answer(cv.choices[0])
			continue
		if e.collect_crew():
			steps.append("crew")
		elif e.st.pendingMonths.is_empty() and e.check_year():
			steps.append("year")
		elif e.check_contract_final():
			steps.append("final")
		elif e.check_month_report():
			steps.append("month")
		elif int(e.st.done) >= int(e.st.nextPay):
			var p: Dictionary = e.start_payday()
			steps.append("payday:" + str(p.kind))
			if p.kind == "crew":
				e.confirm_pay(p.pay)
			elif p.kind != "none":
				pass
		elif e.check_claims():
			steps.append("claims")
		elif e.check_demands():
			steps.append("demands")
		else:
			break
	return {"steps": steps}


static func run(seed_value: int, script: Array) -> Dictionary:
	Alledrogo.set_seq(100000)
	var started: Array = []
	var e = Silnik.new(Rng.new(seed_value), {})
	var start_job := func(i, call):
		started.append({"i": i, "call": call})
	var snaps: Array = []
	for idx in script.size():
		var c: Dictionary = script[idx]
		var ret = null
		var kind: String = c.c
		var ev0: int = e.view_events.size()
		match kind:
			"set":
				_set_path(e.st, c.k, c.v)
			"setMeta":
				_set_path(e.meta, c.k, c.v)
			"call":
				match c.f:
					"sleepNow": e.sleep_now()
					"dayOffNow": e.day_off_now()
					"vacationNow": e.vacation_now()
					"ensureBoard": e.ensure_board()
					"checkYear": ret = e.check_year()
					"collectCrew": ret = e.collect_crew()
					"checkContractFinal": ret = e.check_contract_final()
					"checkClaims": ret = e.check_claims()
					"checkDemands": ret = e.check_demands()
					"checkMonthReport": ret = e.check_month_report()
					"askCancel": e.ask_cancel()
					"askNewGamePlus": e.ask_new_game_plus()
					"saveNow": e.save()
					"advanceClock": e.advance_clock(float(c.a[0]))
					"askContract": e.ask_contract(c.a[0])
					"askTender": e.ask_tender(c.a[0])
					"pickWorkerFor": e.pick_worker_for(int(c.a[0]))
					"switchContract": e.switch_contract(c.a[0])
					"buyPerk": ret = e.buy_perk(c.a[0])
					"wardrobeCmd": ret = e.wardrobe_cmd(c.a[0], c.a[1])
					"monthReport": e.month_report(c.a[0])
					"weekly": ret = e.weekly()
					"cash": ret = e.cash(c.a[0], float(c.a[1]))
					_: assert(false, "nieznana komenda " + str(c.f))
			"wait":
				var n0 := started.size()
				e.wait_hour(start_job)
				ret = {"prompt": _prompt_view(e), "started": started.size() - n0}
			"waitUntilCall":
				var rounds := 0
				while e.pending == null and rounds < int(c.max):
					rounds += 1
					e.wait_hour(start_job)
				ret = {"rounds": rounds}
				if e.pending != null:
					var ids: Array = _prompt_view(e).choices
					ret["prompt"] = _prompt_view(e)
					var n1 := started.size()
					e.answer(ids[mini(int(c.answer), ids.size() - 1)])
					ret["started"] = started.size() - n1
					if started.size() > n1:
						var call = started[started.size() - 1].call
						ret["job"] = _play_job(e, null, call, str(c.get("mode", "dobrze")), -1)
			"answer":
				ret = {"prompt": _prompt_view(e)}
				if e.pending != null:
					var ids2: Array = _prompt_view(e).choices
					ret["answered"] = e.answer(ids2[int(c.i)])
			"answerId":
				ret = e.answer(c.id)
			"job":
				ret = _play_job(e, c.get("level"), null, str(c.get("mode", "dobrze")), int(c.get("helper", -1)))
			"contractStages":
				var logs: Array = []
				while e.st.contracts.active != null and int(e.st.contracts.active.stage) < Kontrakty.contracts()[e.st.contracts.active.id].stages.size():
					var lv := Kontrakty.stage_level(e.kt(), e.st.clock)
					e.st.clock = float(lv.startAt)
					logs.append(_play_job(e, null, lv, str(c.get("mode", "dobrze")), int(c.get("helper", -1))))
				ret = logs
			"crewDispatch":
				e.ensure_board()
				var offer_id = null
				for o in e.st.board.offers:
					if offer_id == null and e.crew_free(o).size() > 0:
						offer_id = int(o.id)
				ret = {"offer": offer_id}
				if offer_id != null:
					e.pick_worker_for(offer_id)
					var cv = _prompt_view(e)
					ret["prompt"] = cv
					if cv != null:
						e.answer(cv.choices[int(c.get("i", 0))])
			"crewFinish":
				var last := float(e.st.clock)
				for j in e.st.crewJobs:
					last = maxf(last, float(j.endAt))
				e.advance_clock(last + 1.0)
				ret = {"collected": e.collect_crew(), "prompt": _prompt_view(e)}
				if e.pending != null:
					e.answer("ok")
			"drain":
				ret = _drain(e)
			"payday":
				var p: Dictionary = e.start_payday()
				ret = {"plan": p}
				if p.kind == "crew":
					ret["pay"] = e.confirm_pay(p.pay)
		var snap := {"i": idx, "ret": ret, "prompt": _prompt_view(e), "events": e.view_events.slice(ev0), "modal": e.modal_open}
		if c.get("snap", false):
			snap["state"] = e.st.duplicate(true)
			snap["meta"] = e.meta.duplicate(true)
		snaps.append(snap)
	return {"snaps": snaps, "state": e.st.duplicate(true), "meta": e.meta.duplicate(true), "started": started.size()}
