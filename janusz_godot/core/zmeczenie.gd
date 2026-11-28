extends RefCounted
## Port zmeczenie.js: zmęczenie 0..100.

const Mathx = preload("res://core/mathx.gd")
const PER_HOUR_WORK := 6.0
const NIGHT_MULT := 1.6
const REST_PER_HOUR := 4.0
const SLEEP_NIGHT := 12.0
const SLEEP_DAY := 7.0


static func gain(f: float, minutes: float, night: bool) -> float:
	var v := f + minutes / 60.0 * PER_HOUR_WORK * (NIGHT_MULT if night else 1.0)
	return clampf(float(Mathx.round_js(v * 10.0)) / 10.0, 0.0, 100.0)


static func rest(f: float, minutes: float, sleep: bool, night: bool = false) -> float:
	var rate := (SLEEP_NIGHT if night else SLEEP_DAY) if sleep else REST_PER_HOUR
	return clampf(float(Mathx.round_js((f - minutes / 60.0 * rate) * 10.0)) / 10.0, 0.0, 100.0)


static func acc_mod(f: float) -> float:
	if f < 20.0:
		return 0.03
	if f <= 40.0:
		return 0.0
	return -float(Mathx.round_js((f - 40.0) / 60.0 * 0.3 * 1000.0)) / 1000.0


static func time_mult(f: float) -> float:
	return 1.0 + float(Mathx.round_js(maxf(0.0, f - 50.0) / 50.0 * 0.3 * 1000.0)) / 1000.0


static func nod_chance(f: float) -> float:
	if f < 70.0:
		return 0.0
	return float(Mathx.round_js((f - 70.0) / 30.0 * 0.35 * 1000.0)) / 1000.0


static func label(f: float) -> String:
	if f < 20.0:
		return "wypoczęty"
	if f < 40.0:
		return "w porządku"
	if f < 60.0:
		return "zmęczony"
	if f < 80.0:
		return "wykończony"
	return "ledwo żyjesz"
