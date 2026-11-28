extends RefCounted
## Port wypalenie.js: wypalenie 0..100, urlop i dzień wolny.

const Mathx = preload("res://core/mathx.gd")
const VACATION := {"days": 4, "cost": 200, "rivalGain": 3, "trustDecay": 0.5, "crewMood": 10}
const DAY_OFF := {"hours": 24, "relief": 25}


static func after_job(b: float, fatigue: float, night: bool) -> float:
	var extra := 3.0 if fatigue >= 70.0 else (1.5 if fatigue >= 50.0 else (-1.0 if fatigue < 30.0 else 0.0))
	var d := 1.5 + extra + (1.0 if night else 0.0)
	return clampf(float(Mathx.round_js((b + d) * 10.0)) / 10.0, 0.0, 100.0)


static func day_off(b: float) -> float:
	return clampf(b - float(DAY_OFF.relief), 0.0, 100.0)


static func vacation() -> int:
	return 0


static func acc_mod(b: float) -> float:
	if b <= 40.0:
		return 0.0
	return -float(Mathx.round_js((b - 40.0) / 60.0 * 0.1 * 1000.0)) / 1000.0


static func time_mult(b: float) -> float:
	return 1.0 + (0.0 if b <= 40.0 else float(Mathx.round_js((b - 40.0) / 60.0 * 0.2 * 1000.0)) / 1000.0)


static func miss_call(b: float) -> float:
	if b < 80.0:
		return 0.0
	return float(Mathx.round_js((b - 80.0) / 20.0 * 0.15 * 1000.0)) / 1000.0


static func label(b: float) -> String:
	if b < 20.0:
		return "chce się pracować"
	if b < 40.0:
		return "w porządku"
	if b < 60.0:
		return "ma dość"
	if b < 80.0:
		return "wypalony"
	return "wszystko wkurza"
