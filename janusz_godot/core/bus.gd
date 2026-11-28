extends RefCounted
## Port bus.js: stan busa, awarie, serwis.

const Mathx = preload("res://core/mathx.gd")
const WEAR := [1.0, 0.8, 0.6, 0.45]
const RISK := [1.0, 0.85, 0.7, 0.55]


static func _idx(a: Array, level: int) -> float:
	return float(a[level]) if level >= 0 and level < a.size() else 1.0


static func fresh() -> Dictionary:
	return {"cond": 80, "broken": false, "km": 0, "breakdowns": 0}


static func label(b: Dictionary) -> String:
	if b.broken:
		return "zepsuty"
	var c := float(b.cond)
	if c >= 75.0:
		return "dobry"
	if c >= 50.0:
		return "średni"
	if c >= 25.0:
		return "zły"
	return "ledwo jedzie"


static func chance(bus: Dictionary, level: int, night: bool, mult: float = 1.0) -> float:
	var c := float(bus.cond)
	var base := 0.02 if c >= 70.0 else (0.02 + (70.0 - c) * 0.004 if c >= 40.0 else 0.14 + (40.0 - c) * 0.008)
	var m := mult if mult != 0.0 else 1.0
	return clampf(base * (1.3 if night else 1.0) * _idx(RISK, level) * m, 0.0, 0.6)


static func roll_breakdown(bus: Dictionary, level: int, night: bool, rng, mult: float = 1.0) -> bool:
	return (not bus.broken) and rng.next() < chance(bus, level, night, mult)


static func drive(bus: Dictionary, level: int, night: bool) -> Dictionary:
	var n := bus.duplicate(true)
	n["cond"] = clampf(float(Mathx.round_js((float(bus.cond) - 4.0 * (1.25 if night else 1.0) * _idx(WEAR, level)) * 10.0)) / 10.0, 0.0, 100.0)
	n["km"] = bus.km + 1
	return n


static func resolve(kind: String, bus: Dictionary, night: bool, rng) -> Dictionary:
	var nb := bus.duplicate(true)
	nb["breakdowns"] = bus.breakdowns + 1
	var c := float(bus.cond)
	if kind == "laweta":
		nb["cond"] = clampf(c + 25.0, 0.0, 100.0)
		nb["broken"] = false
		return {"cost": 260 if night else 180, "timeAdj": 10, "bus": nb, "courier": false, "notes": ["🚛 Laweta zabrała busa do warsztatu. Czekasz, płacisz i jedziesz dalej."]}
	if kind == "sam":
		if rng.next() < 0.55:
			nb["cond"] = clampf(c + 10.0, 0.0, 100.0)
			nb["broken"] = false
			return {"cost": 40, "timeAdj": 8, "bus": nb, "courier": false, "notes": ["🔧 Udało ci się ruszyć busa drutem i dobrym słowem. 40 zł za części."]}
		nb["cond"] = clampf(c + 20.0, 0.0, 100.0)
		nb["broken"] = false
		return {"cost": 300 if night else 220, "timeAdj": 14, "bus": nb, "courier": false, "notes": ["🔧💥 Naprawa nie wyszła, więc i tak laweta. Rachunek większy, czas stracony."]}
	nb["broken"] = true
	return {"cost": 70, "timeAdj": 4, "bus": nb, "courier": true, "notes": ["🚚 Zostawiasz busa przy drodze, a materiały przywozi kurier. Bus stoi zepsuty do serwisu."]}


static func service_cost(bus: Dictionary, kind: String) -> int:
	return 90 if kind == "przeglad" else Mathx.round_js(60.0 + (100.0 - float(bus.cond)) * 4.0)


static func service(bus: Dictionary, kind: String, money: float) -> Dictionary:
	if kind == "przeglad" and bus.broken:
		return {"ok": false, "reason": "Zepsuty bus wymaga remontu."}
	var cost := service_cost(bus, kind)
	if money < cost:
		return {"ok": false, "reason": "Za mało gotówki."}
	if kind == "przeglad" and float(bus.cond) >= 95.0:
		return {"ok": false, "reason": "Bus jest w świetnym stanie."}
	var nb := bus.duplicate(true)
	nb["cond"] = clampf(float(bus.cond) + 30.0, 0.0, 100.0) if kind == "przeglad" else 100.0
	nb["broken"] = false
	return {"ok": true, "cost": cost, "bus": nb}
