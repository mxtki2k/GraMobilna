extends RefCounted
## Port swiat.js: kierowcy, alkohol, policja, wypadki.

const Mathx = preload("res://core/mathx.gd")
const ALC := {"trzezwy": 0.0, "kac": 0.35, "po-piwie": 0.6, "pijany": 1.0}
const LABEL := {"trzezwy": "trzeźwy", "kac": "na kacu", "po-piwie": "po piwie", "pijany": "pijany"}


static func _n(v, d: float = 0.0) -> float:
	return d if v == null else float(v)


static func _alc(state) -> float:
	return float(ALC.get(str(state), 0.0)) if state != null else 0.0


static func new_world() -> Dictionary:
	return {"heat": 0.25}


static func roll_state(w: Dictionary, ctx: Dictionary, rng) -> String:
	var al := _n(w.get("alcohol"), 0.2)
	var mood := float(w.mood)
	var p := clampf(al * 0.5 + ((40.0 - mood) / 100.0 * 0.8 if mood < 40.0 else 0.0) + ((0.25 * al + 0.1) if ctx.get("paydayEve", false) else 0.0) + ((0.15 * (0.4 + al)) if ctx.get("night", false) else 0.0), 0.0, 0.95)
	if rng.next() > p:
		return "trzezwy"
	var sr: float = rng.next() + al * 0.25
	return "kac" if sr < 0.55 else ("po-piwie" if sr < 0.9 else "pijany")


static func drive_risk(w, state, world: Dictionary, mode: String) -> Dictionary:
	if mode == "courier":
		return {"accident": 0, "police": 0}
	var night: bool = bool(world.get("night", false))
	if mode == "owner":
		return {"accident": 0.03 * (1.5 if night else 1.0), "police": 0}
	var alc := _alc(state)
	var skill := _n(w.get("driving"), 0.5)
	var acc_mult := _n(world.get("accMult"), 1.0)
	var accident := clampf((0.03 + alc * 0.40 * (1.0 - 0.5 * skill) + (1.0 - skill) * 0.05) * acc_mult * (1.5 if night else 1.0), 0.0, 0.8)
	var police := clampf(float(world.heat) * (0.35 + alc * 0.35) * (1.25 if night else 1.0), 0.0, 0.8)
	return {"accident": accident, "police": police}


static func band(p: float) -> String:
	if p < 0.08:
		return "niskie"
	if p < 0.2:
		return "średnie"
	return "wysokie"


static func resolve_drive(w, state, world: Dictionary, mode: String, rng) -> Dictionary:
	var res := {"mode": mode, "driverId": w.id if w != null else null, "state": state, "cost": 0, "timeAdj": 0, "accident": null, "police": null,
		"heatDelta": 0.0, "claim": null, "driverPatch": {}, "notes": [], "incident": false}
	if mode == "courier":
		res.cost = 70
		res.timeAdj = 2
		res.notes.append("🚚 Kurier przywiózł wszystko. Kosztowało 70 zł i 2 minuty.")
		return res
	if mode == "owner":
		res.timeAdj = 3
		res.notes.append("🚗 Sam zawiozłeś materiały. Trzy minuty w plecy.")
		if rng.next() < 0.03:
			res.accident = {"severity": "blacha", "repair": 120}
			res.cost = int(res.cost) + 120
			res.timeAdj = int(res.timeAdj) + 6
			res.notes.append("💥 Obtarłeś zderzak na parkingu. 120 zł.")
		return res
	var alc := _alc(state)
	var r := drive_risk(w, state, world, mode)
	res.timeAdj = -2 if alc >= 0.6 else 0
	var name := str(w.name)
	if rng.next() < float(r.police):
		res.incident = true
		res.heatDelta = float(res.heatDelta) + 0.1
		if alc >= 0.6 or (alc > 0.0 and rng.next() < 0.5):
			if alc >= 0.6:
				res.police = {"kind": "zatrzymanie", "fine": 500, "impound": true}
				res.driverPatch["license"] = false
				res.cost = int(res.cost) + 500
				res.timeAdj = int(res.timeAdj) + 10
				res.notes.append("🚔 Patrol zatrzymał " + name + ". Dmuchanie wyszło dużo ponad normę, prawo jazdy zabrane, auto na parkingu. 500 zł.")
			else:
				res.police = {"kind": "dmuchanie", "fine": 200, "impound": false}
				res.cost = int(res.cost) + 200
				res.timeAdj = int(res.timeAdj) + 4
				res.notes.append("🚔 Dmuchanie: " + name + " ma jeszcze coś po wczorajszym. Mandat 200 zł i pouczenie.")
		elif not w.get("license", false):
			var strikes := int(_n(w.get("licenseStrikes")))
			res.police = {"kind": "mandat", "fine": 300, "impound": strikes >= 1}
			res.cost = int(res.cost) + 300
			res.timeAdj = int(res.timeAdj) + 5
			res.driverPatch["licenseStrikes"] = strikes + 1
			res.notes.append("🚔 Kontrola drogowa: " + name + " nie ma prawa jazdy. Mandat 300 zł" + (", a auto zostaje na parkingu." if res.police.impound else "."))
			if res.police.impound:
				res.timeAdj = int(res.timeAdj) + 8
		else:
			res.incident = false
			res.heatDelta = 0.0
			res.notes.append("🚔 Policja zatrzymała do kontroli. Papiery w porządku, jedziecie dalej.")
	if res.police == null or res.police.kind != "zatrzymanie":
		if rng.next() < float(r.accident):
			res.incident = true
			var heavy: bool = rng.next() < 0.1 + alc * 0.5
			if heavy:
				var am := _n(world.get("accMult"), 1.0)
				var repair := Mathx.round_js((500.0 + rng.next() * 500.0) * (am if world.get("accMult") == null else maxf(0.6, am)))
				res.accident = {"severity": "ciezki", "repair": repair}
				res.cost = int(res.cost) + repair
				res.timeAdj = int(res.timeAdj) + 12
				res.driverPatch["outJobs"] = 2
				res.claim = {"kind": "wypadek", "amount": Mathx.round_js(repair * 1.2), "riskDelta": 25, "defect": "wypadek służbowego auta"}
				res.notes.append("🚑 " + name + " wylądował w szpitalu, a auto nadaje się na złom. Naprawa " + str(repair) + " zł, " + name + " wypada na dwa zlecenia.")
			else:
				var repair2 := Mathx.round_js(150.0 + rng.next() * 150.0)
				res.accident = {"severity": "blacha", "repair": repair2}
				res.cost = int(res.cost) + repair2
				res.timeAdj = int(res.timeAdj) + 6
				res.notes.append("💥 " + name + " „tylko lekko” zahaczył słupek. Blacha do poprawki: " + str(repair2) + " zł.")
	if not res.incident and res.police == null:
		res.notes.append("🚗 " + name + " dowiózł wszystko w jednym kawałku (tym razem).")
	return res


static func aftermath_options(w, res: Dictionary) -> Array:
	if w == null or not res.incident:
		return []
	var bill := float(res.cost)
	return [
		{"id": "kryj", "label": "Kryj go", "sub": "bez potrącenia, wdzięczność +25, ale może to nie jest dobra lekcja"},
		{"id": "potracaj", "label": "Potrąć z pensji", "sub": "odzyskujesz " + str(Mathx.round_js(bill * 0.5)) + " zł, nastrój −12, uraz +20"},
		{"id": "ostrzez", "label": "Ostrzeż i daruj", "sub": "nastrój −4, mały uraz, trochę mniej pije"},
		{"id": "zwolnij", "label": "Zwolnij", "sub": "odchodzi i opowiada po osiedlu"},
	]


static func apply_aftermath(w: Dictionary, choice: String, res: Dictionary) -> Dictionary:
	var wk: Dictionary = w.duplicate(true)
	var out := {"worker": wk, "money": 0, "rep": 0, "fired": false, "note": ""}
	var name := str(wk.name)
	if choice == "kryj":
		wk["gratitude"] = clampf(_n(wk.get("gratitude")) + 25.0, 0.0, 100.0)
		if _alc(res.get("state")) >= 0.35:
			wk["alcohol"] = clampf(_n(wk.get("alcohol")) + 0.05, 0.0, 1.0)
		out.note = name + " patrzy na ciebie z wdzięcznością. I trochę z ulgą."
	elif choice == "potracaj":
		out.money = Mathx.round_js(float(res.cost) * 0.5)
		wk["mood"] = clampf(float(wk.mood) - 12.0, 0.0, 100.0)
		wk["grudge"] = clampf(_n(wk.get("grudge")) + 20.0, 0.0, 100.0)
		out.note = "Odzyskałeś " + str(out.money) + " zł. " + name + " notuje sobie to w pamięci."
	elif choice == "ostrzez":
		wk["mood"] = clampf(float(wk.mood) - 4.0, 0.0, 100.0)
		wk["grudge"] = clampf(_n(wk.get("grudge")) + 5.0, 0.0, 100.0)
		wk["alcohol"] = clampf(_n(wk.get("alcohol")) - 0.03, 0.0, 1.0)
		out.note = name + " kiwa głową. Do następnego razu."
	elif choice == "zwolnij":
		out.fired = true
		out.rep = 2
		out.note = name + " odchodzi i opowiada po osiedlu, jaki z ciebie szef."
	return out


static func tick_world(world: Dictionary, heat_delta: float = 0.0) -> Dictionary:
	var h := float(world.heat)
	world.heat = clampf(h + heat_delta + (0.25 - h) * 0.2, 0.05, 0.9)
	return world


static func tick_workers(workers: Array) -> Array:
	var out: Array = []
	for w in workers:
		if float(w.outJobs) > 0.0:
			var n: Dictionary = w.duplicate(true)
			n["outJobs"] = float(w.outJobs) - 1.0
			out.append(n)
		else:
			out.append(w)
	return out
