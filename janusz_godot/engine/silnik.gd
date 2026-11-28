extends RefCounted
## Silnik rozgrywki bez UI: port prototypes/janusz/silnik.js (etap G4 planu Godot).
## Stan gry to zwykły Dictionary zgodny z JSON (`st`), okna wyboru to dane (`ask` + `answer`), a generator
## losowy jest wstrzykiwany (Rng z core/rng.gd). Widok podpina wywołania zwrotne: on_menu, on_top, on_prompt, on_screen.

const Mathx = preload("res://core/mathx.gd")
const Rng = preload("res://core/rng.gd")
const Czas = preload("res://core/czas.gd")
const Sezon = preload("res://core/sezon.gd")
const Ksiega = preload("res://core/ksiega.gd")
const Rok = preload("res://core/rok.gd")
const Ubrania = preload("res://core/ubrania.gd")
const Stawka = preload("res://core/stawka.gd")
const Terminy = preload("res://core/terminy.gd")
const Bus = preload("res://core/bus.gd")
const Zmeczenie = preload("res://core/zmeczenie.gd")
const Klienci = preload("res://core/klienci.gd")
const Szkolenia = preload("res://core/szkolenia.gd")
const Ubezp = preload("res://core/ubezp.gd")
const Kontrakty = preload("res://core/kontrakty.gd")
const Spec = preload("res://core/spec.gd")
const Przetargi = preload("res://core/przetargi.gd")
const ZlecEkipy = preload("res://core/zlecenia_ekipy.gd")
const Wypalenie = preload("res://core/wypalenie.gd")
const Fuszerka = preload("res://core/fuszerka.gd")
const Roboty = preload("res://core/roboty.gd")
const Ekipa = preload("res://core/ekipa.gd")
const Swiat = preload("res://core/swiat.gd")
const Siedziba = preload("res://core/siedziba.gd")
const Kalendarz = preload("res://core/kalendarz.gd")
const Umowa = preload("res://core/umowa.gd")
const Finanse = preload("res://core/finanse.gd")
const Osiedle = preload("res://core/osiedle.gd")
const Fabula = preload("res://core/fabula.gd")
const Alledrogo = preload("res://core/alledrogo.gd")

var rnd
var st: Dictionary = {}
var meta: Dictionary = {}
var store: Dictionary = {}
var pending = null
var modal_open: bool = false
var on_menu: Callable = Callable()
var on_top: Callable = Callable()
var on_prompt: Callable = Callable()
var on_screen: Callable = Callable()
var view_events: Array = []


func _init(rng = null, storage: Dictionary = {}) -> void:
	rnd = rng if rng != null else Rng.new(1)
	store = storage
	meta = Rok.fresh_meta()
	if store.has("zlecenia_meta"):
		var m = JSON.parse_string(str(store["zlecenia_meta"]))
		if m != null:
			meta.merge(m, true)
	st = fresh()


# ---------- tekst jak w JS ----------
static func zl(n: float) -> String:
	return Mathx.zl(n)


static func stars_txt(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(5 - n)


static func signed(n: float) -> String:
	return ("+" if n >= 0.0 else "−") + zl(absf(n))


func _menu() -> void:
	view_events.append("menu")
	if on_menu.is_valid():
		on_menu.call()


func _top() -> void:
	view_events.append("top")
	if on_top.is_valid():
		on_top.call()


func _n(v, d: float = 0.0) -> float:
	return d if v == null else float(v)


# ---------- stan ----------
func fresh() -> Dictionary:
	return {"money": 0, "ratings": [], "best": {}, "unlocked": 1, "claims": [], "done": 0, "crew": [], "nextPay": Ekipa.PAYDAY_EVERY, "demandAt": {}, "world": Swiat.new_world(), "lastPayDone": -1,
		"hq": Siedziba.fresh(), "hist": [], "fin": Finanse.fresh(), "os": Osiedle.fresh(), "story": Fabula.fresh(), "day": 1, "clock": Czas.start_clock(), "wardrobe": Ubrania.fresh(), "pendingYears": [],
		"contracts": Kontrakty.fresh(), "xp": Spec.fresh(), "tenderCool": {}, "board": {"day": 0, "offers": []}, "crewJobs": [], "where": "baza", "waited": 0, "bus": Bus.fresh(), "fatigue": 10, "burnout": 0,
		"rel": Klienci.fresh(), "certs": {}, "oc": Ubezp.fresh(), "ledger": Ksiega.fresh(), "ledgerMoney": 0, "monthStart": {}, "monthEnd": {}, "pendingMonths": [], "fav": {}, "flash": [], "forceAudit": false,
		"inv": [Alledrogo.starter_kit()], "orders": [], "market": null, "starterGiven": true}


func save_meta() -> void:
	store["zlecenia_meta"] = JSON.stringify(meta)


func with_meta(s: Dictionary) -> Dictionary:
	var b := Rok.bonuses(meta)
	s.money = float(s.money) + float(b.startCash)
	s.ledgerMoney = s.money
	for id in Roboty.clients().keys():
		s.rel[id] = {"trust": b.trust, "jobs": 0}
	for c in b.certs:
		s.certs[c] = true
	return s


func replace(next: Dictionary) -> void:
	st.clear()
	for k in next.keys():
		st[k] = next[k]


func book_key() -> String:
	return Czas.date_of(st.clock).monthKey


func cash(cat: String, amt: float) -> float:
	var before := float(st.money)
	st.money = maxf(0.0, before + amt)
	var real: float = float(st.money) - before
	st.ledger = Ksiega.book(st.ledger, book_key(), cat, real)
	st.ledgerMoney = st.money
	return real


func sync_ledger() -> void:
	var d := float(st.money) - float(st.get("ledgerMoney", 0))
	if absf(d) > 0.004:
		st.ledger = Ksiega.book(st.ledger, book_key(), "inne", d)
	st.ledgerMoney = st.money


func month_summary(key = null) -> Dictionary:
	return Ksiega.summary(st.ledger, key if key != null else book_key(), 0.0)


func advance_clock(to: float) -> void:
	var old_key := book_key()
	var old_clock: float = st.clock
	st.clock = to
	var new_key := book_key()
	if new_key != old_key:
		st.monthEnd[old_key] = st.money
		st.monthStart[new_key] = st.money
		st.pendingMonths.append(old_key)
	var y0: int = Czas.date_of(old_clock).y
	var y1: int = Czas.date_of(st.clock).y
	for y in range(y0, y1):
		st.pendingYears.append(str(y))
	st.day = Czas.date_of(st.clock).dayIndex


func save() -> void:
	sync_ledger()
	store["zlecenia_v1"] = JSON.stringify(st)


func co() -> Dictionary:
	var r := Siedziba.rating(st.hq, st.hist, st.ratings, st.claims.size(), Alledrogo.tool_score(st.inv))
	var szyld: float = _n(st.hq.up.get("szyld"))
	r.stars = minf(5.0, float(Mathx.round_js((float(r.stars) + 0.15 * Ubrania.crew_cred(st.wardrobe, st.crew, szyld)) * 100.0)) / 100.0)
	return r


func kt() -> Dictionary:
	if not st.contracts.has("others") or st.contracts.others == null:
		st.contracts["others"] = []
	return st.contracts


func c_limit() -> int:
	return Kontrakty.slots(int(st.hq.tier))


func spec_m(job_id: String) -> Dictionary:
	return Spec.mods(st.xp, st.certs, job_id)


func spec_levels() -> Dictionary:
	var out := {}
	for k in Spec.areas().keys():
		out[k] = Spec.level(float(st.xp.get(k, 0)), k, st.certs)
	return out


func extra_pay(l: Dictionary, job_id: String) -> float:
	var pm := _n(l.get("priceMult"))
	return float(Rok.bonuses(meta).payMult) * float(Szkolenia.mods_for(st.certs, job_id).pay) * float(spec_m(job_id).pay) * Klienci.pay_mult(float(Klienci.get_rel(st.rel, l.client).trust)) * (pm if pm != 0.0 else 1.0)


func ref_bonus() -> float:
	var n := 0
	for r in st.rel.values():
		if float(r.trust) >= 50.0:
			n += 1
	return minf(0.06, n * 0.02)


func call_p(night: bool) -> float:
	return minf(0.6, Roboty.call_chance(night, co().stars, st.waited) + ref_bonus())


func clothes_price() -> float:
	return Sezon.clothes_price(st.clock)


# ---------- okna wyboru jako dane ----------
func ask(p: Dictionary, handler: Callable) -> void:
	modal_open = true
	pending = {"prompt": p, "handler": handler}
	view_events.append("prompt:" + str(p.get("kind", "")))
	if on_prompt.is_valid():
		on_prompt.call(p)


func answer(id) -> bool:
	if pending == null:
		return false
	var pn: Dictionary = pending
	pending = null
	modal_open = false
	pn.handler.call(id)
	return true


# ---------- szacunek stawki ----------
func estimate_for(l: Dictionary, o: Dictionary = {}) -> Dictionary:
	var job: Dictionary = Roboty.jobs()[l.job]
	var client: Dictionary = Roboty.clients()[l.client]
	var night: bool = l.get("slot") == "noc"
	var mods := Czas.mods(night)
	var start: float
	if l.get("startAt") != null and float(l.startAt) != 0.0:
		start = float(l.startAt)
	elif l.get("call", false):
		start = float(st.clock) + 20.0
	else:
		start = Czas.job_start(st.clock, str(l.time), 1.0)
	var season := Czas.season(start)
	var rt := co()
	var terms: Dictionary = o.get("terms", Umowa.DEFAULT)
	var um := Umowa.evaluate(terms, client, _ConstRng.new(1.0))
	var sea := Kalendarz.demand_mult(season, job.id) * Sezon.demand(start, job.id) * Sezon.pay(start)
	var gos := Osiedle.gossip_mult(st.os)
	var cut := 1.0 - Osiedle.undercut(st.os, {"rating": rt.stars, "tier": st.hq.tier})
	var units := float(job.deadline) * float(um.deadlineFactor)
	var helper_cost := 0.0
	if o.get("helper") != null:
		var states: Dictionary = o.get("states", {})
		var he := Ekipa.helper_effect(o.helper, states.get(o.helper.id))
		units *= float(he.timeFactor)
		helper_cost = float(Stawka.helper_share(o.helper, night))
	var due_pay := 1.0
	if l.get("due") != null and l.get("due") != "":
		due_pay = float(Terminy.KINDS[l.due].pay)
	var pay_mult := float(rt.payMult) * float(um.payMult) * sea * gos * cut * float(mods.payMult) * due_pay * extra_pay(l, l.job)
	return Stawka.estimate({"base": Mathx.round_js(float(job.base) * float(l.mult)), "payMult": pay_mult, "deadlineUnits": units, "night": night, "helper": helper_cost,
		"invoice": terms.get("invoice", true), "overhead": Stawka.overhead_share(float(Siedziba.effects(st.hq).upkeep) + float(Finanse.upkeep(st.fin))), "extraMinutes": 15})


func per_hour_txt(e: Dictionary) -> String:
	return "ok. " + signed(float(e.perHour)) + "/h"


## Generator stały (jak () => 1 w JS): do wycen bez losowania.
class _ConstRng:
	var v: float
	func _init(x: float) -> void:
		v = x
	func next() -> float:
		return v


# ---------- czekanie, odpoczynek, urlop, telefony ----------
func sleep_now() -> void:
	advance_clock(float(st.clock) + 480.0)
	st.fatigue = Zmeczenie.rest(st.fatigue, 480, true, Czas.is_night(float(st.clock) - 240.0))
	st.waited = 0
	st.flash.append("😴 Spałeś 8 godzin. Zmęczenie: " + Zmeczenie.label(st.fatigue) + " (" + str(Mathx.round_js(float(st.fatigue))) + "%).")
	save()
	_menu()


func day_off_now() -> void:
	advance_clock(float(st.clock) + float(Wypalenie.DAY_OFF.hours) * 60.0)
	st.fatigue = Zmeczenie.rest(st.fatigue, 24 * 60, true, true)
	st.burnout = Wypalenie.day_off(st.burnout)
	st.waited = 0
	st.flash.append("🛋️ Dzień wolny. Zmęczenie " + str(Mathx.round_js(float(st.fatigue))) + "%, wypalenie " + str(Mathx.round_js(float(st.burnout))) + "%. Nikt nie dzwonił, bo nikt cię nie szukał.")
	save()
	_menu()


func vacation_now() -> void:
	var VC: Dictionary = Wypalenie.VACATION
	if float(st.money) < float(VC.cost):
		return
	cash("urlop", -float(VC.cost))
	advance_clock(float(st.clock) + float(VC.days) * 1440.0)
	st.fatigue = 0
	st.burnout = Wypalenie.vacation()
	st.waited = 0
	st.rel = Klienci.decay(st.rel, VC.days, VC.trustDecay)
	st.os.rival.power = float(st.os.rival.power) + float(VC.rivalGain)
	var crew: Array = []
	for w in st.crew:
		var n: Dictionary = w.duplicate(true)
		n.mood = minf(100.0, float(w.mood) + float(VC.crewMood))
		crew.append(n)
	st.crew = crew
	st.flash.append("🏖️ Urlop: " + str(VC.days) + " dni nad jeziorem. Wypoczęty, ale klienci trochę zapomnieli o tobie, a " + str(st.os.rival.name) + " zbierał zlecenia.")
	save()
	_menu()


## Godzina czekania: czasem dzwoni klient (okno wyboru). start_job: Callable(i, call).
func wait_hour(start_job: Callable) -> void:
	advance_clock(float(st.clock) + 60.0)
	st.fatigue = Zmeczenie.rest(st.fatigue, 60, false)
	var night := Czas.is_night(st.clock)
	var hit: bool = rnd.next() < call_p(night)
	if hit and rnd.next() < Wypalenie.miss_call(st.burnout):
		st.flash.append("📵 Telefon dzwonił, ale nie miałeś siły odbierać (wypalenie " + str(Mathx.round_js(float(st.burnout))) + "%).")
		st.waited = int(st.waited) + 1
		save()
		_menu()
		return
	if not hit:
		st.waited = int(st.waited) + 1
		save()
		_menu()
		return
	st.waited = 0
	var call := Roboty.roll_call(rnd, co().stars, Czas.is_night(float(st.clock) + 20.0))
	call["client"] = Klienci.pick(rnd, Roboty.clients().keys(), st.rel)
	var cl: Dictionary = Roboty.clients()[call.client]
	var jb: Dictionary = Roboty.jobs()[call.job]
	call["intro"] = str(cl.name) + " dzwoni o " + Czas.hm(st.clock) + ": " + str(jb.intro)
	call["time"] = Czas.hm(float(st.clock) + 20.0)
	call["due"] = Terminy.roll(rnd, call.slot == "noc")
	var trust := float(Klienci.get_rel(st.rel, call.client).trust)
	var rv: Dictionary = st.os.rival
	var contested: bool = rnd.next() < Klienci.contest_chance(float(rv.power), Osiedle.strength({"rating": co().stars, "tier": st.hq.tier}), trust)
	var est := estimate_for(call)
	var night_call: bool = call.slot == "noc"
	var text := ("⚔️ " + str(rv.name) + " też dostał ten telefon! " if contested else "") + ("(" + Klienci.level(trust) + ".) " if trust >= 20.0 else "") + str(call.intro) + " (" + ("noc" if night_call else "dzień") + ", ok. " + zl(float(jb.base) * float(call.mult) * (float(Czas.NIGHT.payMult) if night_call else 1.0)) + ", stawka po kosztach " + per_hour_txt(est) + ")"
	var choices: Array
	if contested:
		choices = [{"id": "cut", "label": "Zbij cenę o 15% i jedź", "sub": "wygrywasz na pewno, ale zarabiasz mniej"},
			{"id": "normal", "label": "Jadę normalnie", "sub": "klient wybiera między wami (" + str(Mathx.round_js(maxf(20.0, minf(80.0, 50.0 + trust / 2.0)))) + "% że ciebie)"},
			{"id": "no", "label": "Odpuszczam", "sub": "niech Bogdan ma"}]
	else:
		choices = [{"id": "go", "label": "Jadę", "sub": "start za 20 minut"}, {"id": "no", "label": "Odmawiam", "sub": "czekasz dalej"}]
	save()
	_top()
	ask({"kind": "telefon", "title": "📞 Telefon! " + str(jb.title), "text": text, "choices": choices}, func(a):
		if a == "go":
			start_job.call(-1, call)
			return
		if a == "no":
			_menu()
			return
		var res := Klienci.contest(a, trust, rnd)
		if res.won:
			call["priceMult"] = res.priceMult
			start_job.call(-1, call)
		else:
			st.os.rival.power = float(st.os.rival.power) + 1.5
			st.flash.append("⚔️ Klient wybrał " + str(rv.name) + ". Szkoda.")
			save()
			_menu())


# ---------- ekipa na własnych zleceniach ----------
func crew_busy(w: Dictionary):
	for j in st.crewJobs:
		if j.workerId == w.id and float(j.endAt) > float(st.clock):
			return j
	for j in st.crewJobs:
		if j.workerId == w.id:
			return j
	return null


func crew_free(o: Dictionary) -> Array:
	var out: Array = []
	for w in st.crew:
		if crew_busy(w) == null and not (float(w.outJobs) > 0.0) and ZlecEkipy.can_do(w, o.job, st.certs):
			out.append(w)
	return out


func ensure_board() -> void:
	var day: int = Czas.date_of(st.clock).dayIndex
	if int(st.board.day) == day:
		return
	st.board = {"day": day, "offers": ZlecEkipy.make_board(day, rnd, co().stars, Roboty.jobs().keys(), Roboty.clients().keys(), ZlecEkipy.board_size(st.hq.tier))}


func pick_worker_for(id: int) -> void:
	var o = null
	for x in st.board.offers:
		if int(x.id) == id:
			o = x
			break
	if o == null:
		return
	var free := crew_free(o)
	if free.is_empty():
		return
	var choices: Array = []
	for w in free:
		var p := ZlecEkipy.preview(w, "trzezwy", o, {"from": "baza", "certs": st.certs})
		choices.append({"id": w.id, "label": str(w.em) + " " + str(w.name) + " · " + str(p.label), "sub": "nastrój " + str(Mathx.round_js(float(w.mood))) + "% · dojazd " + str(p.travelMin) + " min · umiejętności " + str(Mathx.round_js(float(w.skill) * 100.0)) + "% · poziom w obszarze " + str(ZlecEkipy.lvl(w, o.job, st.certs))})
	choices.append({"id": "", "label": "Anuluj", "sub": "zostaje na tablicy"})
	var ofr: Dictionary = o
	ask({"kind": "ekipa-wybor", "title": "👷 Kto jedzie: " + str(Roboty.jobs()[o.job].title), "text": str(Roboty.clients()[o.client].name) + ", " + str(ZlecEkipy.DISTRICTS[o.district]) + ". Pracownik pojedzie sam, wróci z wynikiem. Jakość to szacunek, trzeźwość sprawdzi się w drodze.", "choices": choices},
		func(wid):
			if str(wid) != "":
				var w = null
				for x in st.crew:
					if x.id == wid:
						w = x
						break
				dispatch_crew(ofr, w)
			else:
				_menu())


func _set_rel(client_id: String, trust: float, jobs: float) -> void:
	var r: Dictionary = st.rel.duplicate(true)
	r[client_id] = {"trust": trust, "jobs": jobs}
	st.rel = r


func dispatch_crew(o: Dictionary, w: Dictionary) -> void:
	var cl: Dictionary = Roboty.clients()[o.client]
	var hour: int = Czas.date_of(st.clock).hour
	var start: float = st.clock
	if hour < 7 or hour >= 17:
		start = Czas.next_at(st.clock, "08:00")
	var state := Swiat.roll_state(w, {"night": false}, rnd)
	var offers: Array = []
	for x in st.board.offers:
		if int(x.id) != int(o.id):
			offers.append(x)
	st.board.offers = offers
	if Ekipa.attendance(w, rnd, {}) == "absent":
		st.flash.append("👷 " + str(w.name) + " nie odebrał telefonu i nie pojechał do " + str(cl.name) + ". Zlecenie przepadło.")
		var c0 := Klienci.get_rel(st.rel, o.client)
		_set_rel(o.client, maxf(-100.0, float(c0.trust) - 4.0), float(c0.jobs))
		save()
		_menu()
		return
	var rt := co()
	var szyld: float = _n(st.hq.up.get("szyld"))
	var sim := ZlecEkipy.simulate(w, state, o, rnd, {"payMult": rt.payMult, "satBonus": float(rt.satBonus) + float(Ubrania.crew_sat(st.wardrobe, w.id, szyld)), "from": "baza", "clock": start, "certs": st.certs})
	var drive := 0.0
	var note := ""
	var dr := Swiat.resolve_drive(w, state, st.world, "worker", rnd)
	drive = float(dr.cost)
	if dr.notes.size() > 0 and dr.incident:
		note = str(dr.notes[dr.notes.size() - 1])
	if dr.claim != null:
		var cm: Dictionary = {"client": cl.name, "due": int(st.done) + 1}
		cm.merge(dr.claim, true)
		st.claims.append(cm)
	Swiat.tick_world(st.world, dr.heatDelta)
	if dr.driverPatch.size() > 0:
		var crew: Array = []
		for x in st.crew:
			if x.id == w.id:
				var nx: Dictionary = x.duplicate(true)
				nx.merge(dr.driverPatch, true)
				crew.append(nx)
			else:
				crew.append(x)
		st.crew = crew
	st.wardrobe = Ubrania.uniform_after_job(st.wardrobe, w.id, o.job)
	var end_at: float = float(sim.endAt) + maxf(0.0, float(dr.timeAdj))
	var failed: bool = dr.accident != null and dr.accident.severity == "ciezki"
	st.crewJobs.append({"id": o.id, "workerId": w.id, "offer": o, "startAt": start, "endAt": end_at, "stars": 1 if failed else sim.r.stars, "index": sim.r.index, "payout": 0 if failed else sim.payout, "cost": 0 if failed else sim.cost,
		"fuel": float(sim.fuel) + drive, "trav": sim.travelMin, "failed": failed, "claim": sim.claimInfo, "defects": sim.r.defects.size(), "drunk": state if state != "trzezwy" else null, "note": note, "finished": false})
	st.flash.append("👷 " + str(w.name) + " jedzie do " + str(cl.name) + " (" + str(Roboty.jobs()[o.job].title) + "), wróci ok. " + Czas.hm(end_at) + "." + (" Uwaga: " + str(Swiat.LABEL[state]) + "." if state != "trzezwy" else ""))
	save()
	_top()
	_menu()


func collect_crew() -> bool:
	if modal_open:
		return false
	var due: Array = []
	var rest: Array = []
	for j in st.crewJobs:
		if float(j.endAt) <= float(st.clock):
			due.append(j)
		else:
			rest.append(j)
	if due.is_empty():
		return false
	var lines: Array = []
	st.crewJobs = rest
	for j in due:
		var w = null
		for x in st.crew:
			if x.id == j.workerId:
				w = x
				break
		var cl: Dictionary = Roboty.clients()[j.offer.client]
		var wname: String = str(w.name) if w != null else "?"
		var jtitle: String = str(Roboty.jobs()[j.offer.job].title)
		if j.failed:
			cash("transport", -float(j.fuel))
			st.ratings.append(1)
			var c0 := Klienci.get_rel(st.rel, cl.id)
			_set_rel(cl.id, maxf(-100.0, float(c0.trust) - 8.0), float(c0.jobs))
			lines.append(wname + ": " + jtitle + " u " + str(cl.name) + ": wypadek w drodze, zlecenie nie doszło do skutku (klient wściekły, zaufanie −8).")
			continue
		cash("zlecenia", float(j.payout))
		cash("materialy", -float(j.cost))
		cash("transport", -float(j.fuel))
		st.ratings.append(j.stars)
		st.done = int(st.done) + 1
		st.hist.append({"index": j.index})
		st.hist = st.hist.slice(maxi(0, st.hist.size() - 12))
		st.fin = Finanse.add_income(st.fin, float(j.payout), true)
		st.rel = Klienci.after_job(st.rel, cl.id, int(j.stars), float(Osiedle.data().GOSSIP.get(cl.id, 1.0)))
		if j.claim != null:
			var cm: Dictionary = {"client": cl.name, "due": int(st.done) + 1}
			cm.merge(j.claim, true)
			st.claims.append(cm)
		if w != null:
			var crew: Array = []
			for x in st.crew:
				if x.id == w.id:
					var nx := ZlecEkipy.add_xp(x, j.offer.job, float(j.stars))
					nx = nx.duplicate(true)
					nx.mood = maxf(0.0, float(x.mood) - 2.0)
					crew.append(nx)
				else:
					crew.append(x)
			st.crew = crew
		lines.append(wname + ": " + jtitle + " u " + str(cl.name) + " " + stars_txt(int(j.stars)) + ", wpływ " + zl(float(j.payout) - float(j.cost) - float(j.fuel)) + (" (grozi reklamacja)" if j.claim != null else "") + (" " + str(j.note) if str(j.note) != "" else ""))
	save()
	_top()
	ask({"kind": "ekipa-wrocila", "title": "👷 Ekipa wróciła", "text": "\n".join(lines), "choices": [{"id": "ok", "label": "Dalej"}]}, func(_a): _menu())
	return true


# ---------- rok firmy, prestiż, Nowa Gra+ ----------
func year_stats() -> Dictionary:
	var rr: Array = st.ratings.slice(maxi(0, st.ratings.size() - 80))
	var hh: Array = st.hist.slice(maxi(0, st.hist.size() - 30))
	var done: Dictionary = kt().done
	var avg_stars := 0.0
	if rr.size() > 0:
		var s := 0.0
		for x in rr:
			s += float(x)
		avg_stars = s / rr.size()
	var avg_index = null
	if hh.size() > 0:
		var s2 := 0.0
		for x in hh:
			s2 += float(x.index)
		avg_index = s2 / hh.size()
	var tenders := 0.0
	var contracts := 0.0
	for k in done.keys():
		if str(k).begins_with("p_"):
			tenders += float(done[k].count)
		else:
			contracts += float(done[k].count)
	return {"avgStars": avg_stars, "claimsOpen": st.claims.size(), "avgIndex": avg_index, "tendersWon": tenders, "contractsDone": contracts}


func check_year() -> bool:
	if modal_open or st.pendingYears.is_empty():
		return false
	sync_ledger()
	var yr: String = st.pendingYears.pop_front()
	var sm := Rok.summary(st.ledger, yr)
	if int(sm.months) == 0:
		return check_year()
	var stt := year_stats()
	var rk := Rok.ranking(sm, float(st.os.rival.power), int(yr))
	var aw := Rok.awards(sm, stt)
	var pts := Rok.prestige(sm, stt, aw, int(rk.rank))
	meta.points = int(meta.points) + pts
	meta.years.append({"year": yr, "plus": sm.plus, "rank": rk.rank, "pts": pts})
	save_meta()
	save()
	var plus: float = float(sm.plus)
	var text := "Zysk roku: " + ("+" if plus >= 0.0 else "−") + zl(absf(plus)) + " (przychody " + zl(float(sm.income)) + ", koszty " + zl(-float(sm.costs)) + "). Zleceń: " + Mathx.num_str(float(sm.jobs)) + ", stawka po kosztach " + Mathx.num_str(float(sm.perHour)) + " zł/h."
	if sm.best != null:
		text += " Najlepszy miesiąc: " + Czas.month_name(sm.best.key) + " (" + zl(float(sm.best.plus)) + ")."
	var rows: Array = []
	for i in rk.rows.size():
		var r: Dictionary = rk.rows[i]
		rows.append({"label": str(i + 1) + ". " + str(r.name), "you": bool(r.you), "value": zl(float(r.plus)), "pos": float(r.plus) >= 0.0})
	var tail := ""
	if aw.size() > 0:
		var names: Array = []
		for a in aw:
			names.append("🏅 " + str(a.name))
		tail = "Nagrody: " + ", ".join(names) + ". "
	else:
		tail = "Bez nagród w tym roku. "
	tail += "Punkty prestiżu: +" + str(pts) + " (razem " + str(meta.points) + ")."
	ask({"kind": "rok", "title": "🏆 Podsumowanie roku " + yr, "text": text, "rows": rows, "tail": tail, "year": yr, "points": pts,
		"choices": [{"id": "ok", "label": "Dalej", "sub": "gramy dalej ten sam rok firmy"}, {"id": "pr", "label": "🏆 Prestiż i Nowa Gra+", "sub": "perki za punkty, nowy start z bonusami"}]},
		func(a):
			if a == "pr":
				view_events.append("screen:prestige")
				if on_screen.is_valid():
					on_screen.call("prestige")
			else:
				_menu())
	return true


func buy_perk(id: String) -> bool:
	var r := Rok.buy(meta, id)
	if r.ok:
		meta = r.meta
		save_meta()
	return bool(r.ok)


func ask_new_game_plus() -> void:
	var b := Rok.bonuses(meta)
	ask({"kind": "ngp", "title": "Nowa Gra+?", "text": "Obecna firma zostanie zamknięta. Zaczynasz od zera z bonusami z perków (" + ("+" + str(b.startCash) + " zł, " if int(b.startCash) != 0 else "") + "wypłaty ×" + ("%.2f" % float(b.payMult)).replace(".", ",") + ").",
		"choices": [{"id": "yes", "label": "Zaczynam nową grę", "sub": "prestiż i perki zostają"}, {"id": "no", "label": "Jeszcze nie", "sub": "wracasz"}]},
		func(a):
			if a == "yes":
				meta.games = int(meta.games) + 1
				save_meta()
				replace(with_meta(fresh()))
				save()
			_menu())


# ---------- przetargi i kontrakty ----------
func tender_ctx(cid: String) -> Dictionary:
	return {"stars": co().stars, "tier": st.hq.tier, "spec": spec_levels(), "trust": Klienci.get_rel(st.rel, cid).trust, "rivalPower": st.os.rival.power,
		"outfit": Ubrania.effect(Ubrania.current(st.wardrobe), cid, {"formal": true}).tender}


func ask_tender(id: String) -> void:
	var t: Dictionary = Przetargi.tenders()[id]
	var jobs := Roboty.jobs()
	var ctx := tender_ctx(t.client)
	var choices: Array = []
	for k in Przetargi.BIDS.keys():
		var b: Dictionary = Przetargi.BIDS[k]
		var tm := Przetargi.terms(t, k, jobs)
		choices.append({"id": k, "label": b.name, "sub": "szansa " + str(Mathx.round_js(Przetargi.win_chance(k, ctx) * 100.0)) + "% · wartość ok. " + zl(float(Mathx.round_js(float(tm.quote.expected) * float(b.mult)))) + " · wadium " + zl(float(tm.wadium))})
	choices.append({"id": "", "label": "Rezygnuję", "sub": "bez kosztów"})
	var short_title: String = str(t.title).replace("Przetarg: ", "")
	ask({"kind": "przetarg", "title": "🏛️ " + str(t.title), "text": str(t.desc) + " Wybierz ofertę: niższa cena zwiększa szansę, ale obniża wypłatę. Wadium płacisz przy wygranej, zwrot po zaliczonym audycie. Rywal: " + str(st.os.rival.name) + ".", "choices": choices},
		func(bid):
			if str(bid) == "":
				_menu()
				return
			var day: int = Czas.date_of(st.clock).dayIndex
			var res := Przetargi.bid(bid, ctx, rnd)
			st.tenderCool[id] = day
			if not res.won:
				st.os.rival.power = float(st.os.rival.power) + 1.5
				st.flash.append("🏛️ Przetarg „" + short_title + "” wygrał " + str(st.os.rival.name) + " (twoja szansa: " + str(Mathx.round_js(float(res.chance) * 100.0)) + "%).")
				save()
				_menu()
				return
			var tm := Przetargi.terms(t, bid, jobs)
			var r := Kontrakty.accept(kt(), Przetargi.cid(id), st.clock, jobs, {"priceMult": tm.priceMult, "wadium": tm.wadium}, c_limit())
			if not r.ok:
				st.flash.append(r.reason)
				_menu()
				return
			st.contracts = r.state
			cash("wadium", -float(tm.wadium))
			cash("zlecenia", float(r.deposit))
			st.flash.append("🏛️ Wygrany przetarg „" + short_title + "”! Wadium " + zl(float(tm.wadium)) + ", zaliczka " + zl(float(r.deposit)) + ".")
			save()
			_top()
			_menu())


func ask_contract(id: String) -> void:
	var jobs := Roboty.jobs()
	var c: Dictionary = Kontrakty.contracts()[id]
	var q := Kontrakty.quote(c, jobs)
	if not Kontrakty.can_accept(kt(), c_limit()):
		st.flash.append("Masz już aktywny kontrakt (limit " + str(c_limit()) + ").")
		_menu()
		return
	ask({"kind": "kontrakt", "title": "📋 " + str(c.title), "text": str(Roboty.clients()[c.client].name) + ": " + str(c.desc) + " Zaliczka " + zl(float(q.deposit)) + " wpływa od razu. Za każdy etap dostajesz transzę (" + str(Mathx.round_js(Kontrakty.TRANCHE * 100.0)) + "% zwykłej wypłaty). Termin całości: " + Mathx.num_str(float(c.deadline)) + " dni. Spóźnienie: kara " + str(Mathx.round_js(Kontrakty.LATE_PCT * 100.0)) + "% wartości za dzień. Czysty odbiór w terminie: premia " + str(Mathx.round_js(Kontrakty.BONUS * 100.0)) + "%. Ukryte wady z każdego etapu mogą wyjść dopiero przy odbiorze.",
		"choices": [{"id": "yes", "label": "Przyjmij kontrakt", "sub": "zaliczka " + zl(float(q.deposit))}, {"id": "no", "label": "Nie teraz", "sub": "wracasz do listy"}]},
		func(a):
			if a == "yes":
				var r := Kontrakty.accept(kt(), id, st.clock, jobs, {}, c_limit())
				if r.ok:
					st.contracts = r.state
					cash("zlecenia", float(r.deposit))
					st.flash.append("📋 Przyjęty kontrakt „" + str(c.title) + "”. Zaliczka " + zl(float(r.deposit)) + ".")
					save()
					_top()
			_menu())


func ask_cancel() -> void:
	var a: Dictionary = kt().active
	var pen := Mathx.round_js(float(a.deposit) + float(a.nominal) * 0.1 + _n(a.get("wadium")))
	ask({"kind": "kontrakt-rezygnacja", "title": "Zrezygnować z kontraktu?", "text": "Oddasz zaliczkę " + zl(float(a.deposit)) + " i zapłacisz karę umowną: razem " + zl(float(pen)) + ". Klient nie zapomni.",
		"choices": [{"id": "yes", "label": "Zrezygnuj", "sub": "−" + zl(float(pen)) + ", zaufanie klienta −15"}, {"id": "no", "label": "Zostaję", "sub": "kontrakt trwa"}]},
		func(ans):
			if ans == "yes":
				var cid: String = str(Roboty.clients()[Kontrakty.contracts()[a.id].client].id)
				var r := Kontrakty.cancel(kt())
				cash("kary", -float(r.penalty))
				st.contracts = r.state
				var c0 := Klienci.get_rel(st.rel, cid)
				_set_rel(cid, maxf(-100.0, float(c0.trust) - 15.0), float(c0.jobs))
				st.ratings.append(2)
				st.flash.append("📋 Zrezygnowałeś z kontraktu. Kara " + zl(float(r.penalty)) + ".")
				save()
				_top()
			_menu())


func switch_contract(id: String) -> void:
	st.contracts = Kontrakty.switch_to(kt(), id)
	save()
	_menu()


func check_contract_final() -> bool:
	var a = kt().active
	if a == null or modal_open or int(a.stage) < Kontrakty.contracts()[a.id].stages.size():
		return false
	var c: Dictionary = Kontrakty.contracts()[a.id]
	var cl: Dictionary = Roboty.clients()[c.client]
	var f := Kontrakty.final(kt(), st.clock, cl, rnd)
	st.contracts = f.state
	if float(f.bonus) != 0.0:
		cash("zdarzenia", float(f.bonus))
	if float(f.rework) != 0.0:
		cash("reklamacje", -float(f.rework))
	if float(f.latePenalty) != 0.0:
		cash("kary", -float(f.latePenalty))
	if float(f.auditPenalty) != 0.0:
		cash("kary", -float(f.auditPenalty))
	if float(f.wadiumBack) != 0.0:
		cash("wadium", float(f.wadiumBack))
	if f.failed:
		st.ratings.append(1)
	st.ratings.append(f.stars)
	st.rel = Klienci.after_job(st.rel, cl.id, int(f.stars), float(Osiedle.data().GOSSIP.get(cl.id, 1.0)))
	save()
	_top()
	var notes: String = " ".join(f.notes)
	if notes == "":
		notes = "Bez uwag."
	var net: float = float(f.net)
	ask({"kind": "odbior", "title": "📋 Odbiór końcowy: " + str(c.title), "text": str(cl.name) + " ocenia całość na " + stars_txt(int(f.stars)) + " (średnia etapów " + Przetargi.fixed1(float(f.avg)) + "). " + notes + (" Wadium " + zl(float(f.wadiumBack)) + " wraca." if float(f.wadiumBack) != 0.0 else "") + " Wynik odbioru: " + ("+" if net >= 0.0 else "−") + zl(absf(net)) + ".",
		"result": f, "choices": [{"id": "ok", "label": "Dalej"}]}, func(_a): _menu())
	return true


# ---------- szafa i sklep z ubraniami ----------
func wardrobe_cmd(op: String, arg) -> bool:
	var W: Dictionary = st.wardrobe
	var r: Dictionary
	if op == "wear":
		st.wardrobe = Ubrania.wear(W, int(arg))
		save()
		return true
	if op == "wash":
		r = Ubrania.wash(W, int(arg), st.money)
		if r.ok:
			cash("ubrania", -float(r.cost))
			st.wardrobe = r.w
			save()
			_top()
		return bool(r.ok)
	if op == "sell":
		r = Ubrania.sell(W, int(arg))
		if r.ok:
			cash("zakupy", float(r.price))
			st.wardrobe = r.w
			save()
			_top()
		return bool(r.ok)
	if op == "buy":
		r = Ubrania.buy(W, str(arg), st.money, clothes_price())
		if r.ok:
			cash("zakupy", -float(r.cost))
			st.wardrobe = Ubrania.wear(r.w, int(r.item.uid))
			save()
			_top()
		return bool(r.ok)
	if op == "lump":
		var l = null
		for x in Ubrania.lumpeks(Czas.date_of(st.clock).dayIndex):
			if int(x.id) == int(arg):
				l = x
				break
		if l == null:
			return false
		r = Ubrania.buy(W, l.outfit, st.money, 1.0, {"price": l.price, "cond": l.cond, "smell": l.smell})
		if r.ok:
			cash("zakupy", -float(r.cost))
			var nw: Dictionary = r.w.duplicate(true)
			var bought: Array = nw.get("bought", []).duplicate()
			bought.append(l.id)
			nw["bought"] = bought
			st.wardrobe = nw
			save()
			_top()
		return bool(r.ok)
	if op == "uni":
		var parts := str(arg).split(":")
		r = Ubrania.buy_uniform(W, parts[0], parts[1], st.money)
		if r.ok:
			cash("zakupy", -float(r.cost))
			st.wardrobe = r.w
			save()
			_top()
		return bool(r.ok)
	return false


# ---------- cały przebieg zlecenia: newJob -> applyOption -> settleJob ----------
func apply_tool_sale() -> void:
	var f := Sezon.tool_price(st.clock)
	if f < 1.0 and st.market != null:
		for l in st.market.listings:
			if not l.get("sale"):
				l.price = Mathx.round_js(float(l.price) * f)
				l["sale"] = f


func formal_ctx(l) -> bool:
	if l == null or l.get("contract") == null:
		return false
	var C := Kontrakty.contracts()
	var id: String = l.contract.id
	return C.has(id) and bool(C[id].get("tender", false))


func outfit_fx(cur: Dictionary) -> Dictionary:
	return Ubrania.effect(Ubrania.current(st.wardrobe), cur.client.id, {"formal": formal_ctx(cur.level), "job": cur.job.id})


func new_job(i: int, call = null) -> Dictionary:
	var jobs := Roboty.jobs()
	var clients := Roboty.clients()
	var l: Dictionary = call if call != null else Roboty.levels()[i]
	var night: bool = l.get("slot") == "noc"
	var cur := {"i": -1 if call != null else i, "level": l, "job": jobs[l.job], "client": clients[l.client], "mult": l.mult, "step": 0, "picks": [], "tokens": ["broken"], "time": 0, "cost": 0,
		"helper": null, "helperOn": false, "helperPaid": 0, "timeAdj": 0, "extraDefects": [], "notes": [], "states": {}, "night": night, "intro": l.get("intro") if (l.get("intro") != null and l.get("intro") != "") else jobs[l.job].intro, "transportCost": 0, "scandal": false}
	if call != null:
		var sa := _n(call.get("startAt"))
		cur["startClock"] = sa if sa != 0.0 else float(st.clock) + 20.0
	else:
		cur["startClock"] = Czas.job_start(st.clock, str(l.time), 1.0)
	if l.get("contract") != null:
		var ct: Dictionary = l.contract
		cur.notes.append("📋 Kontrakt „" + str(ct.title) + "”, etap " + str(int(ct.stage) + 1) + "/" + str(int(ct.of)) + ".")
		cur.intro = str(clients[l.client].name) + " (kontrakt „" + str(ct.title) + "”, etap " + str(int(ct.stage) + 1) + "): " + str(jobs[l.job].intro)
	cur["outfit"] = outfit_fx(cur)
	st.world["night"] = night
	if l.get("due") != null and l.get("due") != "":
		cur["dueSpec"] = Terminy.make(float(cur.job.deadline), cur.startClock, l.due, night)
	else:
		cur["dueSpec"] = null
	for w in st.crew:
		cur.states[w.id] = Swiat.roll_state(w, {"paydayEve": int(st.lastPayDone) == int(st.done), "night": night}, rnd)
	cur["season"] = Czas.season(cur.startClock)
	cur["deadline"] = cur.job.deadline
	cur["umowa"] = null
	cur["terms"] = Umowa.DEFAULT.duplicate(true)
	cur["mystery"] = Fabula.roll_mystery({"done": st.done}, rnd)
	cur["tools"] = Alledrogo.for_job(st.inv, cur.job.id)
	cur["failAt"] = {}
	cur["brokenTools"] = {}
	for tl in cur.tools:
		if rnd.next() < Alledrogo.fail_chance(tl):
			cur.failAt[tl.id] = int(floor(rnd.next() * cur.job.steps.size()))
		else:
			cur.failAt[tl.id] = -1
	var dist := ZlecEkipy.district_of(l.client)
	var in_contract: bool = l.get("contract") != null and int(l.contract.stage) > 0
	var trav := 0 if in_contract else ZlecEkipy.travel(st.where, dist)
	cur["district"] = dist
	cur["travelMin"] = trav
	if trav != 0:
		cur.timeAdj = float(cur.timeAdj) + float(trav) / float(Czas.TIME_SCALE)
		cur["fuel"] = Mathx.round_js(trav * ZlecEkipy.FUEL_PER_MIN)
		cash("transport", -float(cur.fuel))
		cur.transportCost = float(cur.transportCost) + float(cur.fuel)
		cur.notes.append("🚗 Dojazd z " + str(ZlecEkipy.DISTRICTS[st.where]) + " (" + str(trav) + " min, paliwo " + zl(float(cur.fuel)) + ").")
	if cur.tools.size() > 0:
		var brands: Array = []
		for tl in cur.tools:
			brands.append(str(tl.brand))
		cur.notes.append("🧰 Bierzesz ze sobą: " + ", ".join(brands) + ".")
	var wx := Kalendarz.weather(cur.season, rnd)
	if int(wx.delay) != 0:
		cur.timeAdj = float(cur.timeAdj) + float(wx.delay)
		cur.notes.append(wx.text)
	return cur


func _tokens_add(cur: Dictionary, t: String) -> void:
	if not (t in cur.tokens):
		cur.tokens.append(t)


func apply_option(cur: Dictionary, opt: Dictionary, accuracy: float) -> Dictionary:
	var mods := Czas.mods(cur.night)
	if cur.helperOn and cur.helper != null:
		var he := Ekipa.helper_effect(cur.helper, cur.states.get(cur.helper.id))
		var sl = Ekipa.sloppy(cur.helper, cur.states.get(cur.helper.id), rnd)
		if sl != null:
			cur.extraDefects.append(sl)
			cur.notes.append("🙄 " + str(sl.label) + ".")
		var fr := Ekipa.moral_friction(cur.helper, str(opt.id))
		if fr != 0:
			var nh: Dictionary = cur.helper.duplicate(true)
			nh.mood = maxf(0.0, float(cur.helper.mood) - fr)
			nh.grudge = minf(100.0, _n(cur.helper.get("grudge")) + 3.0)
			cur.helper = nh
			var crew: Array = []
			for x in st.crew:
				crew.append(nh if x.id == nh.id else x)
			st.crew = crew
			cur.notes.append("😒 " + str(nh.name) + " krzywi się na fuszerkę: „Ja tak nie robię.”")
		if opt.get("skill", false):
			accuracy = maxf(0.0, minf(1.0, accuracy + float(he.accBonus)))
		cur.timeAdj = float(cur.timeAdj) - float(Mathx.round_js(float(opt.time) * (1.0 - float(he.timeFactor)) * 10.0)) / 10.0
	for tl in cur.tools:
		if int(cur.failAt[tl.id]) == int(cur.step) and not cur.brokenTools.get(tl.id, false):
			cur.brokenTools[tl.id] = true
			var inv: Array = []
			for x in st.inv:
				inv.append(Alledrogo.break_item(x) if x.id == tl.id else x)
			st.inv = inv
			cur.timeAdj = float(cur.timeAdj) + 4.0
			cur.extraDefects.append({"label": "narzędzie „" + str(tl.brand) + "” padło w trakcie roboty", "sev": 1.5, "vis": 0.5})
			cur.notes.append("🔧💥 „" + str(tl.brand) + "” padło w trakcie roboty (kupione " + ("w sklepie" if tl.source == "sklep" else "od: " + str(tl.sellerName)) + "). Dwadzieścia minut w plecy.")
	var working: Array = []
	for tl in cur.tools:
		if not cur.brokenTools.get(tl.id, false):
			working.append(tl)
	var tb := Alledrogo.total_bonus(working)
	if opt.get("skill", false):
		accuracy = maxf(0.0, minf(1.0, accuracy + float(tb.acc) - float(mods.accPenalty) + Zmeczenie.acc_mod(st.fatigue) + Wypalenie.acc_mod(st.burnout) + float(Szkolenia.mods_for(st.certs, cur.job.id).acc) + float(spec_m(cur.job.id).acc)))
	if rnd.next() < Zmeczenie.nod_chance(st.fatigue):
		cur.extraDefects.append({"label": "przysnąłeś przy robocie i coś ci umknęło", "sev": 2, "vis": 0.5})
		cur.notes.append("😴 Zasnąłeś na stojąco. Zmęczenie " + str(Mathx.round_js(float(st.fatigue))) + "%. Czas na sen.")
	cur.timeAdj = float(cur.timeAdj) - float(Mathx.round_js(float(opt.time) * (float(tb.time) + float(spec_m(cur.job.id).time)) * 10.0)) / 10.0
	cur.picks.append({"stepId": cur.job.steps[int(cur.step)].id, "optionId": opt.id, "accuracy": accuracy})
	cur.time = float(cur.time) + float(opt.time)
	cur.cost = float(cur.cost) + float(opt.cost)
	cur.timeAdj = float(cur.timeAdj) + float(Mathx.round_js(float(opt.time) * (Zmeczenie.time_mult(st.fatigue) * Wypalenie.time_mult(st.burnout) - 1.0) * 10.0)) / 10.0
	if cur.helperOn and cur.helper != null and int(cur.step) + 1 == Mathx.fdiv(cur.job.steps.size(), 2) and Ekipa.walks_out(cur.helper, rnd):
		cur.helperOn = false
		cur.timeAdj = float(cur.timeAdj) + 6.0
		cur.extraDefects.append({"label": "bałagan po ekipie, która zniknęła w trakcie", "sev": 1.5, "vis": 0.6})
		cur.notes.append("🚪 " + str(cur.helper.name) + " rzucił robotę w połowie: „Za takie pieniądze to ja nie będę.” Kończysz sam i tracisz pół godziny.")
		var nh2: Dictionary = cur.helper.duplicate(true)
		nh2.mood = maxf(0.0, float(cur.helper.mood) - 10.0)
		cur.helper = nh2
		var crew2: Array = []
		for w in st.crew:
			crew2.append(nh2 if w.id == nh2.id else w)
		st.crew = crew2
	var fx: String = str(opt.fx)
	for t in fx.split(" "):
		_tokens_add(cur, t)
	if fx.contains("seal-") or fx == "tape" or fx == "glue":
		cur.tokens.erase("broken")
	cur.step = int(cur.step) + 1
	if int(cur.step) >= cur.job.steps.size():
		return {"done": true}
	var sp = Roboty.roll_surprise(cur.job.id, int(cur.step) - 1, rnd)
	if sp == null and cur.get("chain") != null and int(cur.chain.at) == int(cur.step) - 1 and rnd.next() < 0.75:
		sp = Roboty.get_surprise(cur.job.id, cur.chain.id)
	if cur.get("chain") != null and int(cur.chain.at) <= int(cur.step) - 1:
		cur["chain"] = null
	return {"surprise": sp} if sp != null else {}


func settle_job(cur: Dictionary) -> Dictionary:
	var night: bool = cur.night
	var mods := Czas.mods(night)
	var units := maxf(1.0, float(cur.time) + float(cur.timeAdj))
	var minutes := Czas.minutes(units, night)
	var end_clock: float = float(cur.startClock) + minutes
	advance_clock(end_clock)
	var job: Dictionary = cur.job.duplicate(true)
	job["base"] = Mathx.round_js(float(cur.job.base) * float(cur.mult))
	job["deadline"] = cur.deadline
	var rt := co()
	var um: Dictionary = cur.umowa if cur.umowa != null else {"payMult": 1, "satDelta": 0, "taxRiskDelta": 0}
	var sea := Kalendarz.demand_mult(cur.season, cur.job.id) * Sezon.demand(cur.startClock, cur.job.id) * Sezon.pay(cur.startClock)
	var gos := Osiedle.gossip_mult(st.os)
	var cut := 1.0 - Osiedle.undercut(st.os, {"rating": rt.stars, "tier": st.hq.tier})
	var due_pay := float(cur.dueSpec.pay) if cur.dueSpec != null else 1.0
	var pay_mult := float(Mathx.round_js(float(rt.payMult) * float(um.payMult) * sea * gos * cut * float(mods.payMult) * due_pay * extra_pay(cur.level, cur.job.id) * float(cur.outfit.pay) * 1000.0)) / 1000.0
	var working: Array = []
	for tl in cur.tools:
		if not cur.brokenTools.get(tl.id, false):
			working.append(tl)
	var hz := float(Alledrogo.total_bonus(working).hazardMult) * float(mods.hazard) * float(Szkolenia.mods_for(st.certs, cur.job.id).hazard) * float(spec_m(cur.job.id).hazard)
	var szyld: float = _n(st.hq.up.get("szyld"))
	var helper_sat := 0.0
	if cur.helperOn and cur.helper != null:
		helper_sat = float(Ubrania.crew_sat(st.wardrobe, cur.helper.id, szyld))
	var r := Fuszerka.evaluate(job, cur.picks, cur.client, {"time": Mathx.round_js(float(cur.timeAdj)), "defects": cur.extraDefects, "satBonus": float(rt.satBonus) + float(um.satDelta) + float(cur.outfit.satBonus) + helper_sat,
		"payMult": pay_mult, "hazardMult": hz, "attentionMult": float(mods.attention) * float(cur.outfit.attention)})
	var te := Terminy.evaluate(cur.dueSpec, minutes, float(r.payout))
	var comment := Fuszerka.client_comment(cur.client, r, rnd)
	var claim = Fuszerka.roll_claim(r, rnd)
	cash("zlecenia", float(r.payout))
	cash("materialy", -float(r.cost))
	if int(te.penalty) != 0:
		cash("kary", -float(te.penalty))
		cur.notes.append("⏰ Spóźniłeś się o " + Czas.fmt_min(float(te.lateMin)) + " (termin był do " + Czas.hm(cur.dueSpec.dueAt) + "). Kara umowna: −" + zl(float(te.penalty)) + ".")
	if int(te.bonus) != 0:
		cash("zdarzenia", float(te.bonus))
		cur.notes.append("⏰ Skończone przed czasem. Premia za terminowość: +" + zl(float(te.bonus)) + ".")
	if cur.dueSpec != null and te.onTime and int(te.bonus) == 0:
		cur.notes.append("⏰ Zdążyłeś na czas (do " + Czas.hm(cur.dueSpec.dueAt) + ").")
	st.ratings.append(r.stars)
	st.done = int(st.done) + 1
	if st.fav.get("materials", false):
		var back := Mathx.round_js(float(r.cost) * 0.1)
		cash("materialy", float(back))
		if back != 0:
			cur.notes.append("📦 Waldek dał zniżkę na materiały: +" + zl(float(back)) + ".")
		st.fav["materials"] = false
	st.fin = Finanse.add_income(st.fin, float(r.payout), bool(cur.terms.invoice))
	st.fin.tax.risk = minf(100.0, float(st.fin.tax.risk) + (float(cur.umowa.taxRiskDelta) if cur.umowa != null else 0.0))
	st.os = Osiedle.update_gossip(st.os, {"stars": r.stars, "gossipy": Osiedle.data().GOSSIP.get(cur.client.id), "scandal": bool(cur.scandal)})
	if cur.mystery:
		var my := Fabula.resolve_mystery(r)
		cash("zdarzenia", float(my.money))
		st.os.gossip = maxf(0.0, minf(100.0, float(st.os.gossip) + float(my.gossip)))
		cur.notes.append(my.text)
	st.hist.append({"index": r.index})
	st.hist = st.hist.slice(maxi(0, st.hist.size() - 12))
	var tool_wear_cost := 0
	if cur.tools.size() > 0:
		var ids: Array = []
		for tl in cur.tools:
			ids.append(tl.id)
		var before_t: Array = []
		for it in st.inv:
			if it.id in ids:
				before_t.append(it)
		var inv: Array = []
		for it in st.inv:
			inv.append(Alledrogo.wear(it) if it.id in ids else it)
		st.inv = inv
		var after_t: Array = []
		for it in st.inv:
			if it.id in ids:
				after_t.append(it)
		tool_wear_cost = Stawka.tool_wear(before_t, after_t, Alledrogo.value)
		for it in st.inv:
			if it.id in ids and it.status == "zepsute" and not cur.brokenTools.get(it.id, false):
				cur.notes.append("🔧 „" + str(it.brand) + "” po tej robocie przestało działać. Tak to bywa z używanym sprzętem.")
	if night and cur.helper != null and float(cur.helperPaid) != 0.0:
		var crew: Array = []
		for w in st.crew:
			if w.id == cur.helper.id:
				var nw: Dictionary = w.duplicate(true)
				nw.mood = maxf(0.0, float(w.mood) - float(mods.moodHit))
				crew.append(nw)
			else:
				crew.append(w)
		st.crew = crew
		cur.notes.append("😴 Praca w nocy zmęczyła ekipę (nastrój −" + Mathx.num_str(float(mods.moodHit)) + ").")
	var dl := Alledrogo.tick_orders(st.orders, rnd)
	st.orders = dl.orders
	for a in dl.arrived:
		if a.lost:
			var rf := Alledrogo.refund_lost(a.order)
			cash("zakupy", float(rf.refund))
			st.flash.append("📦 Paczka z „" + str(a.order.brand) + "” zaginęła. Sprzedawca oddał " + zl(float(rf.refund)) + ".")
		else:
			st.inv.append(a.item)
			st.flash.append("📦 Dotarła paczka: „" + str(a.item.brand) + "”. Rozpakuj w Alledrogo.")
	for e in dl.events:
		if e.type == "damaged":
			st.flash.append(e.text)
	st.market = Alledrogo.refresh(st.market, st.day)
	apply_tool_sale()
	var th = Siedziba.resolve_theft(st.hq, rnd, float(Alledrogo.inventory_value(st.inv)))
	if th != null:
		st.hq = th.hq
		cash("kradziez", -float(th.net))
		if th.itemStolen and st.inv.size() > 0:
			var top = st.inv[0]
			for x in st.inv:
				if Alledrogo.value(x) > Alledrogo.value(top):
					top = x
			var kept: Array = []
			for x in st.inv:
				if x.id != top.id:
					kept.append(x)
			st.inv = kept
			cur.notes.append("🕵️ Złodziej zabrał też „" + str(top.brand) + "”.")
		cur.notes.append("🕵️ W nocy ktoś włamał się do siedziby: strata " + zl(float(th.loss)) + (", ale kamery pomogły odzyskać " + zl(float(th.recovered)) if int(th.recovered) != 0 else "") + "." + ("" if th.cameras else " Kamery i mocniejsze drzwi by pomogły."))
	st.crew = Swiat.tick_workers(st.crew)
	Swiat.tick_world(st.world, 0.0)
	if cur.get("district") != null and cur.district != "":
		st.where = cur.district
	if int(cur.i) >= 0:
		var ki := str(int(cur.i))
		var prev = st.best.get(ki)
		if prev == null or float(r.stars) > float(prev.stars) or (float(r.stars) == float(prev.stars) and float(r.index) < float(prev.index)):
			st.best[ki] = {"stars": r.stars, "index": r.index}
		st.unlocked = maxi(int(st.unlocked), int(cur.i) + 2)
	st.waited = 0
	var a0: int = int(spec_m(cur.job.id).level)
	st.xp = Spec.add_xp(st.xp, cur.job.id, float(r.stars), cur.level.get("contract") != null)
	var a1: int = int(spec_m(cur.job.id).level)
	if a1 > a0:
		cur.notes.append("🎓 Specjalizacja „" + str(Spec.areas()[Spec.area_of(cur.job.id)].name) + "”: poziom " + str(a1) + "!")
	if cur.helperOn and cur.helper != null:
		var crew2: Array = []
		for x in st.crew:
			crew2.append(ZlecEkipy.add_xp(x, cur.job.id, float(r.stars), true) if x.id == cur.helper.id else x)
		st.crew = crew2
	var aj := Ubrania.after_job(st.wardrobe, cur.job.id, rnd)
	st.wardrobe = aj.w
	for n in aj.notes:
		cur.notes.append(n)
	if cur.helperOn and cur.helper != null:
		st.wardrobe = Ubrania.uniform_after_job(st.wardrobe, cur.helper.id, cur.job.id)
	if cur.level.get("contract") != null:
		var rs := Kontrakty.record_stage(kt(), r, float(r.payout))
		st.contracts = rs.state
		var ct: Dictionary = cur.level.contract
		cur.notes.append("📋 Kontrakt „" + str(ct.title) + "”: etap " + str(int(ct.stage) + 1) + "/" + str(int(ct.of)) + " zakończony (" + stars_txt(int(r.stars)) + ", transza " + zl(float(r.payout)) + ")." + (" To był ostatni etap, czas na odbiór." if rs.last else ""))
	var gossipy := float(Osiedle.data().GOSSIP.get(cur.client.id, 1.0))
	var lvl_before := Klienci.level(float(Klienci.get_rel(st.rel, cur.client.id).trust))
	st.rel = Klienci.after_job(st.rel, cur.client.id, int(r.stars), gossipy)
	var lvl_after := Klienci.level(float(Klienci.get_rel(st.rel, cur.client.id).trust))
	if lvl_before != lvl_after:
		cur.notes.append("🤝 " + str(cur.client.name) + ": teraz „" + lvl_after + "” (zaufanie " + Mathx.num_str(float(Klienci.get_rel(st.rel, cur.client.id).trust)) + ").")
	st.fatigue = Zmeczenie.gain(st.fatigue, minutes, night)
	st.burnout = Wypalenie.after_job(st.burnout, st.fatigue, night)
	if claim != null:
		var cm: Dictionary = {"client": cur.client.name, "due": int(st.done) + 1}
		cm.merge(claim, true)
		st.claims.append(cm)
	var eco := Stawka.job_economics({"payout": float(r.payout) + float(te.bonus), "penalty": te.penalty, "materials": r.cost, "transport": cur.transportCost, "helper": cur.helperPaid, "tools": tool_wear_cost,
		"tax": float(r.payout) * Umowa.TAX_RATE if cur.terms.invoice else 0.0, "overhead": Stawka.overhead_share(float(Siedziba.effects(st.hq).upkeep) + float(Finanse.upkeep(st.fin))), "minutes": minutes})
	st.ledger = Ksiega.note_job(st.ledger, book_key(), float(eco.net), float(eco.hours))
	var su := 0.0
	var sc := 0.0
	for i in cur.picks.size():
		var pk: Dictionary = cur.picks[i]
		if i >= cur.job.steps.size():
			continue
		var stp: Dictionary = cur.job.steps[i]
		var good = null
		var got = null
		for o in stp.options:
			if o.id == "dobrze" and good == null:
				good = o
			if o.id == pk.optionId and got == null:
				got = o
		if good != null and got != null:
			su += float(good.time) - float(got.time)
			sc += float(good.cost) - float(got.cost)
	var saved := {"units": maxf(0.0, su), "minutes": Czas.minutes(su, night) if su > 0.0 else 0, "cost": maxi(0, Mathx.round_js(sc)),
		"value": Mathx.round_js(float(Czas.minutes(su, night)) / 60.0 * maxf(0.0, float(eco.grossPerHour))) if su > 0.0 else 0}
	return {"night": night, "mods": mods, "units": units, "minutes": minutes, "endClock": end_clock, "rt": rt, "um": um, "sea": sea, "gos": gos, "cut": cut, "payMult": pay_mult, "r": r, "te": te, "comment": comment, "eco": eco, "saved": saved}


# ---------- płace, reklamacje, upomnienia, raporty ----------
func weekly() -> Array:
	var notes: Array = []
	if st.oc.active:
		var pr := Ubezp.premium(st.oc)
		cash("ubezpieczenie", -float(pr))
		notes.append("🛡️ Składka OC: −" + zl(float(pr)) + ".")
	st.oc = Ubezp.decay(st.oc)
	var s := Finanse.settle(st.fin, floor(float(st.money)))
	st.fin = s.fin
	cash("odsetki", -float(s.paid))
	if float(s.paid) != 0.0:
		notes.append("💳 Raty pożyczek: −" + zl(float(s.paid)) + ".")
	for l in st.fin.loans:
		var c = Finanse.collection(l)
		if c != null:
			var loss := Mathx.round_js(float(st.money) * float(c.moneyPct))
			cash("kary", -float(loss))
			notes.append(str(c.text) + (" −" + zl(float(loss)) + "." if loss != 0 else ""))
			l.missed = 1
			if l.lender == "gienek":
				st.os.gossip = maxf(0.0, float(st.os.gossip) - 4.0)
	var tp := Finanse.pay_tax(st.fin, float(st.money))
	st.fin = tp.fin
	cash("podatki", -float(tp.paid))
	if int(tp.paid) != 0:
		notes.append("🧾 Podatek od faktur: −" + zl(float(tp.paid)) + ".")
	var au := Finanse.roll_audit(st.fin, {"cover": bool(st.fav.get("audit", false)), "force": bool(st.forceAudit)}, rnd)
	st.fin = au.fin
	st.forceAudit = false
	if au.audit != null:
		cash("kary", -float(au.audit.penalty))
		notes.append(au.audit.text)
		st.os.gossip = maxf(0.0, float(st.os.gossip) - 5.0)
		st.fav["audit"] = false
	st.fin = Finanse.decay_risk(st.fin)
	var ac := Finanse.upkeep(st.fin)
	if ac != 0:
		cash("utrzymanie", -float(ac))
		notes.append("Księgowa: −" + zl(float(ac)) + ".")
	var rv := Osiedle.tick_rival(st.os, {"rating": co().stars, "tier": st.hq.tier, "crew": st.crew}, rnd)
	st.os = rv.os
	for ev in rv.events:
		if ev.type == "poach":
			var w = null
			for x in st.crew:
				if x.id == ev.id:
					w = x
					break
			if w != null:
				var kept: Array = []
				for x in st.crew:
					if x.id != ev.id:
						kept.append(x)
				st.crew = kept
				notes.append("🦈 " + str(st.os.rival.name) + " podkupił " + str(w.name) + ". Niezadowoleni odchodzą tam, gdzie płacą lepiej.")
		if ev.type == "sabotage":
			cash("kary", -float(ev.cost))
			notes.append("💥 Ktoś pociął opony w busie i pomazał szyld. Rachunek: " + zl(float(ev.cost)) + ". Wszyscy wiedzą, kto.")
	return notes


func ask_demand(w: Dictionary, d: Dictionary) -> void:
	var pay := minf(floor(float(st.money)), float(d.amount))
	ask({"kind": "upomnienie", "title": str(w.name) + " się upomina", "text": d.text, "choices": [
		{"id": "y", "label": "Daj " + zl(pay) + (" na poczet zaległości" if d.kind == "zaleglosc" else " zaliczki"), "sub": "nastrój +12" + (" (to wszystko, co masz)" if pay < float(d.amount) else "")},
		{"id": "n", "label": "Odmów", "sub": "nastrój −" + str(Mathx.round_js(12.0 * float(w.greed))) + ", ryzyko, że nie przyjdzie"}]},
		func(a):
			var yes: bool = a == "y"
			if yes:
				cash("pensje", -pay)
			var crew: Array = []
			for x in st.crew:
				crew.append(Ekipa.answer_demand(x, yes, pay) if x.id == w.id else x)
			st.crew = crew
			st.demandAt[w.id] = st.done
			save()
			_menu())


func check_demands() -> bool:
	if modal_open:
		return false
	for w in st.crew:
		var d = Ekipa.demand(w)
		if d != null:
			var last = st.demandAt.get(w.id)
			var since := float(st.done) - (-9.0 if last == null else float(last))
			if since >= 2.0:
				ask_demand(w, d)
				return true
	return false


func check_claims() -> bool:
	if modal_open:
		return false
	var k := -1
	for i in st.claims.size():
		if float(st.claims[i].due) <= float(st.done):
			k = i
			break
	if k < 0:
		return false
	var c: Dictionary = st.claims[k]
	var acc: bool = c.kind == "wypadek"
	var pay0 := minf(float(st.money), float(c.amount))
	var cvr := Ubezp.cover(st.oc, {"kind": c.kind, "amount": pay0})
	var pay: float = float(cvr.you)
	var defect: String = str(c.defect)
	var text := ""
	if acc:
		text = str(c.client) + " dzwoni z oddziału ratunkowego: „" + defect + "”. Ktoś musi za to odpowiedzieć."
	else:
		text = str(c.client) + " dzwoni: „Panie majster, wróciło. " + defect.substr(0, 1).to_upper() + defect.substr(1) + ".”"
	ask({"kind": "reklamacja", "title": "Wypadek!" if acc else "Reklamacja po tygodniu", "text": text, "choices": [
		{"id": "pay", "label": "Zapłać odszkodowanie" if acc else "Napraw na własny koszt", "sub": "−" + zl(pay) + (" (OC pokrywa " + zl(float(cvr.insurer)) + ")" if float(cvr.insurer) != 0.0 else "") + (" (wszystko, co masz)" if pay0 < float(c.amount) else "")},
		{"id": "ignore", "label": "Zniknij na tydzień" if acc else "Zignoruj, nie odbieraj telefonu", "sub": "reputacja −" + ("2" if acc else "1") + " ★, kasa −" + ("30" if acc else "0") + "%"}]},
		func(a):
			st.claims.remove_at(k)
			if a == "pay":
				cash("reklamacje", -pay)
				st.oc = cvr.oc
			else:
				st.ratings.append(1)
				if acc:
					st.ratings.append(1)
					cash("reklamacje", -float(st.money) * 0.3)
			save()
			_menu())
	return true


func month_report(key: String) -> void:
	var m := month_summary(key)
	ask({"kind": "miesiac", "key": key, "title": "Podsumowanie: " + Czas.month_name(key), "text": ("Miesiąc na plusie. " if float(m.plus) >= 0.0 else "Miesiąc na minusie. ") + "Stawka po wszystkich kosztach: " + signed(float(m.perHour)) + "/h (" + Mathx.num_str(float(m.jobs)) + " zlec.).", "choices": [{"id": "ok", "label": "Dalej"}]},
		func(_a):
			save()
			_menu())


func check_month_report() -> bool:
	if modal_open or st.pendingMonths.is_empty():
		return false
	month_report(st.pendingMonths.pop_front())
	return true


func start_payday() -> Dictionary:
	var weekly_notes := weekly()
	var up := float(Siedziba.effects(st.hq).upkeep)
	var tn: String = str(Siedziba.data().TIERS[int(st.hq.tier)].name)
	if st.crew.is_empty():
		st.nextPay = int(st.done) + Ekipa.PAYDAY_EVERY
		var paid := minf(floor(float(st.money)), up)
		cash("utrzymanie", -paid)
		save()
		_top()
		if paid > 0.0 or weekly_notes.size() > 0:
			return {"kind": "simple", "title": "Rozliczenie tygodnia", "text": (tn + ": " + zl(paid) + " za utrzymanie siedziby. " if paid > 0.0 else "") + " ".join(weekly_notes)}
		return {"kind": "none"}
	var bill := (("Utrzymanie siedziby (" + tn + "): −" + zl(minf(floor(float(st.money)), up)) + ". ") if up != 0.0 else "") + " ".join(weekly_notes) + " "
	cash("utrzymanie", -up)
	var side_pay := Ekipa.side_gigs(st.crew, rnd)
	cash("fuchy", float(side_pay.total))
	save()
	_top()
	return {"kind": "crew", "billText": bill, "sidePay": side_pay, "pay": Ekipa.default_pay(st.crew, floor(float(st.money)))}


func _rl(a: Array):
	return a[int(floor(rnd.next() * a.size()))]


func confirm_pay(pay: Dictionary) -> Dictionary:
	var szyld := Siedziba.effects(st.hq)
	var res := Ekipa.apply_pay(st.crew, pay, {"patienceBonus": Ubrania.crew_mood(st.wardrobe, st.crew) + float(szyld.comfort) * 0.5 - Kalendarz.mood_penalty(Czas.season(st.clock), float(szyld.comfort))})
	cash("pensje", -float(res.spent))
	st.crew = res.workers
	var lines: Array = []
	for d in res.details:
		var w = null
		for x in st.crew:
			if x.id == d.id:
				w = x
				break
		var weaker = null
		for o in st.crew:
			if o.id != d.id and float(o.skill) < float(w.skill) and float(pay.get(o.id, 0)) > float(pay.get(d.id, 0)):
				weaker = o
				break
		var say := ""
		if float(d.bonus) > 0.0:
			say = _rl(["„Szef ma głowę do ludzi!”", "„No, to się nazywa wypłata.”"])
		elif float(d.shortfall) > 0.0:
			say = _rl(["„To ma być wypłata?!”", "„Gdzie reszta? Mam rodzinę.”", "„Policzę, ile mi wisisz, i zapamiętam.”"])
		else:
			say = "„Zgadza się, dziękuję.”"
		if float(d.parts.envy) < 0.0 and weaker != null:
			say += " „A czemu " + str(weaker.name) + " dostał więcej?”"
		lines.append({"id": d.id, "name": w.name, "em": w.em, "mood": d.mood, "delta": d.delta, "paid": d.paid, "say": say})
	var quits: Array = []
	for w in st.crew:
		if Ekipa.quits(w):
			quits.append(w.name)
	for _q in quits:
		st.ratings.append(2)
	var kept: Array = []
	for w in st.crew:
		if not Ekipa.quits(w):
			kept.append(w)
	st.crew = kept
	st.nextPay = int(st.done) + Ekipa.PAYDAY_EVERY
	st.lastPayDone = st.done
	save()
	_top()
	return {"lines": lines, "quits": quits}


func load_game() -> void:
	var next := fresh()
	if store.has("zlecenia_v1"):
		var saved = JSON.parse_string(str(store["zlecenia_v1"]))
		if saved != null:
			next.merge(saved, true)
			if not saved.has("starterGiven"):
				next["starterGiven"] = false
			if not saved.has("clock"):
				next["clock"] = Czas.start_clock() + int(saved.get("done", 0)) * 2 * 1440
				next["ledgerMoney"] = next.money
	replace(next)
	if not st.get("starterGiven", false):
		var has_kit := false
		for i in st.inv:
			if i.type == "zestaw":
				has_kit = true
		if not has_kit:
			st.inv.append(Alledrogo.starter_kit())
		st.starterGiven = true
	var f := Siedziba.fresh()
	var hq: Dictionary = st.get("hq", {})
	f.merge(hq, true)
	f["up"] = Siedziba.fresh().up.duplicate()
	f.up.merge(hq.get("up", {}), true)
	f["assets"] = Siedziba.fresh().assets.duplicate()
	f.assets.merge(hq.get("assets", {}), true)
	st.hq = f
	if not st.has("hist"):
		st.hist = []
	if not st.monthStart.has(book_key()):
		st.monthStart[book_key()] = st.money
