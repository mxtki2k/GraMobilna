extends RefCounted
## Port terminy.js: zlecenia terminowe (kary i premie za czas).

const Mathx = preload("res://core/mathx.gd")
const KINDS := {
	"luzny": {"name": "Bez pośpiechu", "factor": 1.25, "pct": 0.04, "pay": 0.95},
	"normalny": {"name": "Na umówioną godzinę", "factor": 1.0, "pct": 0.05, "pay": 1.0},
	"ostry": {"name": "Na wczoraj, termin nieprzekraczalny", "factor": 0.75, "pct": 0.08, "pay": 1.2},
}
const CAP := 0.6
const BONUS := 0.1
const BLOCK := 15
const EARLY := 0.8
const TIME_SCALE := 5


static func make(deadline_units: float, start_clock: float, kind: String, night: bool) -> Dictionary:
	var k: Dictionary = KINDS[kind]
	var allowed := Mathx.round_js(deadline_units * TIME_SCALE * k.factor * (1.1 if night else 1.0))
	return {"kind": kind, "name": k.name, "allowed": allowed, "dueAt": start_clock + allowed, "pct": k.pct, "pay": k.pay}


## due może być null (brak terminu).
static func evaluate(due, minutes_used: float, payout: float) -> Dictionary:
	if due == null:
		return {"onTime": true, "lateMin": 0, "penalty": 0, "bonus": 0}
	var late_min := maxf(0.0, minutes_used - float(due.allowed))
	var blocks := ceili(late_min / BLOCK)
	var penalty := Mathx.round_js(payout * minf(CAP, blocks * float(due.pct))) if late_min > 0.0 else 0
	var bonus := Mathx.round_js(payout * BONUS) if (late_min == 0.0 and minutes_used <= float(due.allowed) * EARLY) else 0
	return {"onTime": late_min == 0.0, "lateMin": late_min, "penalty": penalty, "bonus": bonus}


## rng: obiekt z next(); zwraca nazwę terminu albo null.
static func roll(rng, night: bool):
	var x: float = rng.next()
	if x < (0.35 if night else 0.5):
		return null
	var y: float = rng.next()
	if y < 0.25:
		return "luzny"
	return "normalny" if y < (0.55 if night else 0.75) else "ostry"
